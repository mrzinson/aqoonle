import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../data/billing_api_service.dart';
import '../domain/billing_models.dart';
import 'billing_provider.dart';

enum _VerifyPhase { idle, verifying, approved, failed, pendingAdmin }

/// Step-by-step horizontal Checkout wizard using Aqoonle's Liquid Glass
/// floating header and design tokens.
class CheckoutScreen extends ConsumerStatefulWidget {
  final BillingPlanSpec plan;
  final int slshRate;

  const CheckoutScreen({
    super.key,
    required this.plan,
    this.slshRate = BillingApiService.slshRate,
  });

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with TickerProviderStateMixin {
  final PageController _stepCtrl = PageController();
  final TextEditingController _phoneCtrl = TextEditingController();

  late final AnimationController _spinCtrl;
  late final AnimationController _confettiCtrl;
  Timer? _autoNavTimer;
  bool _disposed = false;

  int _step = 0; // 0 = Method, 1 = Pay, 2 = Confirm phone
  bool _isCard = false;
  String _providerId = 'zaad';
  String _currency = 'USD';
  bool _submitting = false;
  String? _error;

  _VerifyPhase _verifyPhase = _VerifyPhase.idle;
  PaymentRequestModel? _submittedPayment;
  String? _failedMessage;
  bool _manualChecking = false;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _autoNavTimer?.cancel();
    _spinCtrl.dispose();
    _confettiCtrl.dispose();
    _stepCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  PaymentProviderSpec get _provider => BillingApiService.providers.firstWhere(
        (p) => p.id == _providerId,
        orElse: () => BillingApiService.providers.first,
      );

  int get _slshAmount => (widget.plan.priceUsd * widget.slshRate).round();

  String get _displayAmount => _currency == 'SLSH'
      ? 'SL.Sh $_slshAmount'
      : '\$${widget.plan.priceUsd.toStringAsFixed(2)}';

  String get _ussdCode {
    final phone = _provider.receiverPhone;
    final amt = _currency == 'SLSH'
        ? _slshAmount.toString()
        : widget.plan.priceUsd.toStringAsFixed(2);
    if (_providerId == 'zaad') {
      return _currency == 'SLSH' ? '*220*$phone*$amt#' : '*880*$phone*$amt#';
    } else if (_providerId == 'edahab') {
      return _currency == 'SLSH' ? '*770*$phone*$amt#' : '*110*$phone*$amt#';
    }
    return '*712*$phone*$amt#';
  }

  void _goToStep(int index) {
    setState(() {
      _step = index;
      _error = null;
    });
    _stepCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _selectLocal(String providerId) {
    HapticFeedback.selectionClick();
    final spec = BillingApiService.providers.firstWhere(
      (p) => p.id == providerId,
      orElse: () => BillingApiService.providers.first,
    );
    setState(() {
      _isCard = false;
      _providerId = providerId;
      if (!spec.supportsShilling) {
        _currency = 'USD';
      }
    });
    _goToStep(1);
  }

  void _selectCard() {
    HapticFeedback.selectionClick();
    setState(() => _isCard = true);
    _goToStep(1);
  }

  Future<void> _dialUssd() async {
    final encoded = Uri.encodeComponent(_ussdCode);
    final uri = Uri.parse('tel:$encoded');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _ussdCode));
      if (!mounted) return;
      _showToast('USSD code la koobiyeyey: $_ussdCode');
    }
  }

  Future<void> _showToast(String message) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitPayment() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 6) {
      setState(() => _error = 'Fadlan geli lambar sax ah.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
      _failedMessage = null;
      _verifyPhase = _VerifyPhase.verifying;
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      _spinCtrl.repeat();
    }

    try {
      final created = await BillingApiService.instance.submitPayment(
        plan: widget.plan.id,
        provider: _providerId,
        currency: _currency,
        senderPhone: phone,
      );
      if (!mounted || _disposed) return;
      _submittedPayment = created;

      if (created.status == 'approved') {
        await _enterApprovedState();
        return;
      }
      if (created.status == 'rejected') {
        _enterFailedState(created.adminNote);
        return;
      }

      // Live auto-verification polling (2.5s intervals up to ~35s)
      for (var i = 0; i < 14; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2500));
        if (!mounted || _disposed || _verifyPhase != _VerifyPhase.verifying) {
          return;
        }
        final status = await BillingApiService.instance.fetchStatus();
        if (!mounted || _disposed || _verifyPhase != _VerifyPhase.verifying) {
          return;
        }
        if (status == null) continue;
        final latest = status.latestPayment;
        final matchedId = latest != null && latest.id == created.id;
        if ((matchedId && latest.status == 'approved') ||
            (status.plan == widget.plan.id &&
                status.isActive &&
                !status.isExpired &&
                latest?.status != 'rejected')) {
          await _enterApprovedState();
          return;
        }
        if (matchedId && latest.status == 'rejected') {
          _enterFailedState(latest.adminNote);
          return;
        }
      }

      // Timed out waiting for SMS (e.g. eDahab or offline phone) -> clean pending review view
      if (!mounted || _disposed) return;
      _spinCtrl.stop();
      setState(() {
        _submitting = false;
        _verifyPhase = _VerifyPhase.pendingAdmin;
      });
    } catch (e) {
      if (!mounted || _disposed) return;
      _enterFailedState(e.toString().replaceFirst('ApiFailure: ', ''));
    }
  }

  Future<void> _enterApprovedState() async {
    _spinCtrl.stop();
    HapticFeedback.mediumImpact();
    await ref.read(billingProvider.notifier).refresh();
    if (!mounted || _disposed) return;
    setState(() {
      _submitting = false;
      _verifyPhase = _VerifyPhase.approved;
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      _confettiCtrl.forward(from: 0);
    }
    _autoNavTimer?.cancel();
    _autoNavTimer = Timer(const Duration(milliseconds: 2100), () {
      if (!mounted || _disposed) return;
      _openChatNow();
    });
  }

  void _enterFailedState(String? reason) {
    _spinCtrl.stop();
    HapticFeedback.heavyImpact();
    setState(() {
      _submitting = false;
      _failedMessage = reason;
      _verifyPhase = _VerifyPhase.failed;
    });
  }

  void _openChatNow() {
    _autoNavTimer?.cancel();
    final router = GoRouter.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    router.go(AppRoutes.chat);
  }

  Future<void> _openSupportWhatsApp() async {
    final supportPhone = ref.read(billingProvider).supportWhatsapp;
    final clean = supportPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse(
      'https://wa.me/$clean?text=${Uri.encodeComponent("Asc, waxaan caawimo uga baahanahay lacag-bixinta qorshaha ${widget.plan.name}.")}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _recheckPendingStatus() async {
    setState(() => _manualChecking = true);
    await ref.read(billingProvider.notifier).refresh();
    if (!mounted || _disposed) return;
    final status = ref.read(billingProvider);
    final latest = status.latestPayment;
    final created = _submittedPayment;
    final matchedId =
        created != null && latest != null && latest.id == created.id;
    setState(() => _manualChecking = false);
    if ((matchedId && latest.status == 'approved') ||
        (status.plan == widget.plan.id &&
            status.isActive &&
            !status.isExpired)) {
      await _enterApprovedState();
    } else if (matchedId && latest.status == 'rejected') {
      _enterFailedState(latest.adminNote);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final totalSteps = _isCard ? 2 : 3;
    final isDark = AppColors.isDark(context);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 66),
              child: Column(
                children: [
                  // Step progress indicator bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                    child: Row(
                      children: List.generate(totalSteps, (i) {
                        final active = i <= _step;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            height: 4,
                            margin: EdgeInsets.only(
                              right: i == totalSteps - 1 ? 0 : 8,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? accent
                                  : AppColors.separator(context),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  Expanded(
                    child: PageView(
                      controller: _stepCtrl,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildMethodStep(context, accent),
                        _isCard
                            ? _buildCardBlurredStep(context, accent)
                            : _buildLocalSendStep(context, accent),
                        _buildConfirmPhoneStep(context, accent),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Aqoonle standard floating Liquid Glass header
          if (_verifyPhase == _VerifyPhase.idle)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IosFloatingHeader(
                leading: IosGlassCircleButton(
                  icon: CupertinoIcons.back,
                  semanticLabel: 'Back',
                  onPressed: () {
                    if (_step > 0) {
                      _goToStep(_step - 1);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                title:
                    '${widget.plan.name} · \$${widget.plan.priceUsd.toStringAsFixed(2)}',
              ),
            ),

          // Blurred Verifying Overlay — identical visual language to Coming Soon blur
          // with ONLY a clean rotating loading ring animation centered (no emojis/slop).
          if (_verifyPhase == _VerifyPhase.verifying)
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Container(
                    color:
                        (isDark ? CupertinoColors.black : CupertinoColors.white)
                            .withValues(alpha: isDark ? 0.42 : 0.36),
                    alignment: Alignment.center,
                    child: _RotatingGlassLoader(
                      controller: _spinCtrl,
                      accent: accent,
                    ),
                  ),
                ),
              ),
            ),

          // Approved celebration screen with top-down confetti/flowers -> auto opens Chat
          if (_verifyPhase == _VerifyPhase.approved)
            Positioned.fill(
              child: _ApprovedCelebrationView(
                planName: widget.plan.name,
                accent: accent,
                confettiController: _confettiCtrl,
                onOpenChat: _openChatNow,
              ),
            ),

          // Payment failed view built strictly with Aqoonle design tokens (not copied look)
          if (_verifyPhase == _VerifyPhase.failed)
            Positioned.fill(
              child: _PaymentFailedView(
                accent: accent,
                reason: _failedMessage,
                onWhatsApp: _openSupportWhatsApp,
                onTryAgain: () {
                  setState(() {
                    _verifyPhase = _VerifyPhase.idle;
                    _error = null;
                  });
                },
                onClose: () => Navigator.of(context).pop(_submittedPayment),
              ),
            ),

          // Pending manual/delayed review fallback if >35s without instant SMS match
          if (_verifyPhase == _VerifyPhase.pendingAdmin)
            Positioned.fill(
              child: _PendingReviewView(
                planName: widget.plan.name,
                providerLabel: _provider.label,
                senderPhone: _phoneCtrl.text.trim(),
                accent: accent,
                checking: _manualChecking,
                onRefresh: _recheckPendingStatus,
                onWhatsApp: _openSupportWhatsApp,
                onDone: () => Navigator.of(context).pop(_submittedPayment),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stepHeader(
    BuildContext context,
    int num,
    String title, {
    String? subtitle,
  }) {
    final accent = AppColors.primary(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$num',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CupertinoColors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: AppTypography.title2(context)),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle, style: AppTypography.subhead(context)),
        ],
      ],
    );
  }

  /// Liquid Glass card wrapper with generous iOS-native rounding.
  Widget _glassCard(BuildContext context,
      {required Widget child,
      EdgeInsets? padding,
      VoidCallback? onTap,
      double radius = 24}) {
    final isDark = AppColors.isDark(context);
    final inner = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding ?? const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF222228).withValues(alpha: 0.85),
                      const Color(0xFF16161B).withValues(alpha: 0.90),
                    ]
                  : [
                      CupertinoColors.white.withValues(alpha: 0.90),
                      const Color(0xFFF6F6F9).withValues(alpha: 0.84),
                    ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isDark
                  ? CupertinoColors.white.withValues(alpha: 0.14)
                  : CupertinoColors.white.withValues(alpha: 0.92),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black
                    .withValues(alpha: isDark ? 0.28 : 0.05),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return inner;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: inner,
    );
  }

  /// STEP 1 — Payment Method Picker: full-width stacked Liquid Glass cards
  /// with official telecom logos inside smooth pill frames (no AI-slop boxes).
  Widget _buildMethodStep(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _stepHeader(
          context,
          1,
          'Habka Lacag-bixinta',
          subtitle: 'Dooro adeegga aad ku bixinayso ${widget.plan.name} Plan.',
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('MOBILE MONEY', style: AppTypography.caption(context)),
        ),
        _methodCard(
          context,
          title: 'ZAAD Service',
          subtitle: 'Telesom Mobile Money · USD & SL.Sh',
          logo: const _ProviderLogoBadge(providerId: 'zaad'),
          onTap: () => _selectLocal('zaad'),
        ),
        const SizedBox(height: 12),
        _methodCard(
          context,
          title: 'eDahab',
          subtitle: 'Dahabshiil Mobile Money · USD & SL.Sh',
          logo: const _ProviderLogoBadge(providerId: 'edahab'),
          onTap: () => _selectLocal('edahab'),
        ),
        const SizedBox(height: 12),
        _methodCard(
          context,
          title: 'EVC Plus',
          subtitle: 'Hormuud Mobile Money · USD',
          logo: const _ProviderLogoBadge(providerId: 'evc_plus'),
          onTap: () => _selectLocal('evc_plus'),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('ONLINE CARD', style: AppTypography.caption(context)),
        ),
        _methodCard(
          context,
          title: 'Credit / Debit Card',
          subtitle: 'Visa & Mastercard',
          logo: const _ProviderLogoBadge(providerId: 'card'),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: Text(
              'Soon',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
          onTap: _selectCard,
        ),
      ],
    );
  }

  Widget _methodCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget logo,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return _glassCard(
      context,
      radius: 26,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          logo,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.label(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.footnote(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (trailing != null)
            trailing
          else
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: AppColors.tertiaryLabel(context),
            ),
        ],
      ),
    );
  }

  /// STEP 2 (Local) — Refined, spacious Liquid Glass transfer instructions
  Widget _buildLocalSendStep(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _stepHeader(
          context,
          2,
          'Dir lacagta · ${_provider.label}',
          subtitle: 'Ku dir lacagta lambarkan, kadibna taabo badhanka hoose.',
        ),
        const SizedBox(height: 20),

        if (_provider.supportsShilling) ...[
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: _currency,
              children: {
                'USD': Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'USD (\$${widget.plan.priceUsd.toStringAsFixed(2)})',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                'SLSH': Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'SL.Sh $_slshAmount',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              },
              onValueChanged: (v) {
                if (v != null) setState(() => _currency = v);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        _glassCard(
          context,
          radius: 26,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Provider emblem + Due amount
              Row(
                children: [
                  _ProviderLogoBadge(providerId: _providerId),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _provider.label,
                          style: AppTypography.headline(context),
                        ),
                        Text(
                          _currency == 'SLSH'
                              ? 'Rate: 1 USD = ${widget.slshRate} SL.Sh'
                              : 'USD Mobile Transfer',
                          style: AppTypography.caption(context),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      _displayAmount,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(height: 0.6, color: AppColors.separator(context)),
              const SizedBox(height: 16),

              // Receiver Phone + compact Copy pill
              Text('Loo dirayo', style: AppTypography.caption(context)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _provider.receiverPhone,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.label(context),
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    color: AppColors.background(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minimumSize: const Size(44, 34),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _provider.receiverPhone),
                      );
                      HapticFeedback.lightImpact();
                      if (mounted) _showToast('Lambarka waa la koobiyeyey.');
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.doc_on_doc,
                            size: 14, color: accent),
                        const SizedBox(width: 5),
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(height: 0.6, color: AppColors.separator(context)),
              const SizedBox(height: 14),

              // USSD row with clean compact Dial pill button
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('USSD Code',
                            style: AppTypography.caption(context)),
                        const SizedBox(height: 2),
                        Text(
                          _ussdCode,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.label(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minimumSize: const Size(44, 38),
                    onPressed: _dialUssd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.phone_fill,
                            size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          'Garaac',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Single clean primary Aqoonle pill CTA
        SizedBox(
          width: double.infinity,
          child: IosPrimaryButton(
            label: 'Waxaan Diray Lacagta ✓',
            onPressed: () => _goToStep(2),
          ),
        ),
      ],
    );
  }

  /// STEP 3 (Local) — Confirm sender phone & submit
  Widget _buildConfirmPhoneStep(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _stepHeader(
          context,
          3,
          'Xaqiiji lambarkaaga',
          subtitle:
              'Geli lambarka ${_provider.label} ee aad lacagta ($_displayAmount) ka soo dirtay.',
        ),
        const SizedBox(height: 22),
        _glassCard(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sender Phone Number',
                  style: AppTypography.caption(context)),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _phoneCtrl,
                autofocus: true,
                keyboardType: TextInputType.phone,
                placeholder: 'Tusaale: 063 400 0000',
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.separator(context)),
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.destructive,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: IosPrimaryButton(
            label: 'Gudbi Codsiga',
            isLoading: _submitting,
            onPressed: _submitting ? null : _submitPayment,
          ),
        ),
      ],
    );
  }

  /// STEP 2 (Card) — Fully built Visa / Mastercard UI behind pure frosted blur
  /// displaying ONLY plain "Coming Soon" text.
  Widget _buildCardBlurredStep(BuildContext context, Color accent) {
    final isDark = AppColors.isDark(context);
    return Stack(
      children: [
        IgnorePointer(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            children: [
              _stepHeader(context, 2, 'Card details'),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: CupertinoColors.black,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        ' Pay',
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(color: AppColors.separator(context)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'G Pay',
                        style: TextStyle(
                          color: AppColors.label(context),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Visa / Mastercard',
                            style: AppTypography.headline(context)),
                        Row(
                          children: [
                            _brandBadge('VISA', const Color(0xFF1A1F71)),
                            const SizedBox(width: 6),
                            _brandBadge('MC', const Color(0xFFEB001B)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _fakeField(context, 'Cardholder Name', 'Hamze Mohamuud'),
                    const SizedBox(height: 12),
                    _fakeField(context, 'Card Number', '•••• •••• •••• 4242'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                            child: _fakeField(context, 'Expiry', '09 / 29')),
                        const SizedBox(width: 10),
                        Expanded(child: _fakeField(context, 'CVV', '•••')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Pay \$${widget.plan.priceUsd.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
              child: Container(
                color: (isDark ? CupertinoColors.black : CupertinoColors.white)
                    .withValues(alpha: isDark ? 0.35 : 0.30),
                alignment: Alignment.center,
                child: Text(
                  'Coming Soon',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: AppColors.label(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fakeField(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption(context)),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.background(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.separator(context)),
          ),
          child: Text(value, style: AppTypography.subhead(context)),
        ),
      ],
    );
  }

  Widget _brandBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: CupertinoColors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Official Somali telecom & card logo rendered inside a smooth pill capsule
/// (no blocky half-square containers).
class _ProviderLogoBadge extends StatelessWidget {
  final String providerId;

  const _ProviderLogoBadge({required this.providerId});

  @override
  Widget build(BuildContext context) {
    if (providerId == 'card') {
      return Container(
        width: 72,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF14151A),
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(
            color: CupertinoColors.white.withValues(alpha: 0.14),
            width: 0.6,
          ),
        ),
        child: Center(
          child: SizedBox(
            width: 30,
            height: 20,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEB001B),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF79E1B).withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final String assetPath;
    switch (providerId) {
      case 'evc_plus':
        assetPath = 'assets/images/logo_evc_plus.png';
        break;
      case 'edahab':
        assetPath = 'assets/images/logo_edahab.png';
        break;
      default:
        assetPath = 'assets/images/logo_zaad.png';
    }

    return Container(
      width: 72,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: AppColors.separator(context),
          width: 0.5,
        ),
      ),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Clean rotating Liquid Glass loading ring shown centered over the blurred checkout view.
class _RotatingGlassLoader extends StatelessWidget {
  final AnimationController controller;
  final Color accent;

  const _RotatingGlassLoader({
    required this.controller,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.glassFill(context),
        border: Border.all(
          color: AppColors.glassBorder(context),
          width: 0.7,
        ),
        boxShadow: [
          BoxShadow(
            color:
                CupertinoColors.black.withValues(alpha: isDark ? 0.35 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, __) => CustomPaint(
          painter: _ArcRingPainter(
            progress: controller.value,
            accent: accent,
            trackColor: AppColors.separator(context),
          ),
        ),
      ),
    );
  }
}

class _ArcRingPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final Color trackColor;

  _ArcRingPainter({
    required this.progress,
    required this.accent,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;
    const stroke = 3.5;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final startAngle = (progress * math.pi * 2) - (math.pi / 2);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: 0.55),
          accent,
        ],
        stops: const [0.0, 0.55, 1.0],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      math.pi * 1.45,
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.accent != accent;
}

class _PaymentFailedView extends StatelessWidget {
  final Color accent;
  final String? reason;
  final VoidCallback onWhatsApp;
  final VoidCallback onTryAgain;
  final VoidCallback onClose;

  const _PaymentFailedView({
    required this.accent,
    required this.reason,
    required this.onWhatsApp,
    required this.onTryAgain,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 76, 20, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.destructive.withValues(alpha: 0.28),
                        width: 0.8,
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.xmark_circle,
                      color: AppColors.destructive,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  Text(
                    'Payment failed',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.label(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    (reason != null && reason!.trim().isNotEmpty)
                        ? reason!.trim()
                        : 'Lacag-bixinta lama xaqiijin karin ama way fashilantay.',
                    textAlign: TextAlign.center,
                    style: AppTypography.subhead(context).copyWith(height: 1.4),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  IosCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Lacag-bixintu ma fashilantay? Nagala soo xiriir WhatsApp, waan ku caawinaynaa.',
                          style: AppTypography.subhead(context).copyWith(
                            color: AppColors.label(context),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        IosPrimaryButton(
                          label: 'WhatsApp nagala soo xiriir',
                          onPressed: onWhatsApp,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  SizedBox(
                    width: double.infinity,
                    child: IosSecondaryButton(
                      label: 'Try again',
                      onPressed: onTryAgain,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.xmark,
                semanticLabel: 'Close',
                onPressed: onClose,
              ),
              title: 'Xaqiijinta',
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingReviewView extends StatelessWidget {
  final String planName;
  final String providerLabel;
  final String senderPhone;
  final Color accent;
  final bool checking;
  final VoidCallback onRefresh;
  final VoidCallback onWhatsApp;
  final VoidCallback onDone;

  const _PendingReviewView({
    required this.planName,
    required this.providerLabel,
    required this.senderPhone,
    required this.accent,
    required this.checking,
    required this.onRefresh,
    required this.onWhatsApp,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 76, 20, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.30),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(
                      CupertinoIcons.clock_fill,
                      color: accent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  Text(
                    'Dalabkaagu wuu sugayaa xaqiijin',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: AppColors.label(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    '$planName · $providerLabel ($senderPhone). Isla marka SMS-ka lacagta la xaqiijiyo qorshahaagu si toos ah ayuu u furmayaa.',
                    textAlign: TextAlign.center,
                    style: AppTypography.subhead(context).copyWith(height: 1.4),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  SizedBox(
                    width: double.infinity,
                    child: IosPrimaryButton(
                      label: 'Hubi Hadda',
                      isLoading: checking,
                      onPressed: checking ? null : onRefresh,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  SizedBox(
                    width: double.infinity,
                    child: IosSecondaryButton(
                      label: 'WhatsApp nagala soo xiriir',
                      onPressed: onWhatsApp,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  CupertinoButton(
                    onPressed: onDone,
                    child: Text(
                      'Ku laabo Billing',
                      style: AppTypography.subhead(context).copyWith(
                        color: AppColors.secondaryLabel(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.back,
                semanticLabel: 'Back',
                onPressed: onDone,
              ),
              title: planName,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovedCelebrationView extends StatelessWidget {
  final String planName;
  final Color accent;
  final AnimationController confettiController;
  final VoidCallback onOpenChat;

  const _ApprovedCelebrationView({
    required this.planName,
    required this.accent,
    required this.confettiController,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      color: AppColors.background(context),
      child: Stack(
        children: [
          if (!reduceMotion)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: confettiController,
                  builder: (_, __) => CustomPaint(
                    painter: _CelebrationConfettiPainter(
                      progress: confettiController.value,
                      accent: accent,
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.36),
                        width: 1.0,
                      ),
                    ),
                    child: Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      color: accent,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  Text(
                    'Hambalyo!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: AppColors.label(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    'Qorshahaaga $planName si guul leh ayaa loo furay. Waxaan kuu furaynaa Chat-ka...',
                    textAlign: TextAlign.center,
                    style: AppTypography.body(context).copyWith(
                      color: AppColors.secondaryLabel(context),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  SizedBox(
                    width: double.infinity,
                    child: IosPrimaryButton(
                      label: 'Fur Chat-ka Hadda',
                      onPressed: onOpenChat,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiParticle {
  final double xFraction;
  final double speed;
  final double swayAmp;
  final double swayFreq;
  final double phase;
  final double size;
  final int shape; // 0 petal, 1 ribbon, 2 dot
  final int colorIndex;

  const _ConfettiParticle({
    required this.xFraction,
    required this.speed,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.size,
    required this.shape,
    required this.colorIndex,
  });
}

class _CelebrationConfettiPainter extends CustomPainter {
  final double progress;
  final Color accent;

  static final List<_ConfettiParticle> _particles = List.generate(48, (i) {
    final rng = math.Random(2026 + i * 37);
    return _ConfettiParticle(
      xFraction: rng.nextDouble(),
      speed: 0.72 + rng.nextDouble() * 0.65,
      swayAmp: 10 + rng.nextDouble() * 22,
      swayFreq: 2.0 + rng.nextDouble() * 3.0,
      phase: rng.nextDouble() * math.pi * 2,
      size: 6 + rng.nextDouble() * 6,
      shape: i % 3,
      colorIndex: i % 4,
    );
  });

  _CelebrationConfettiPainter({
    required this.progress,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final palette = [
      accent,
      const Color(0xFFFFB020),
      const Color(0xFFFF6B4A),
      const Color(0xFF34C759),
    ];
    final fade =
        progress > 0.75 ? ((1.0 - progress) / 0.25).clamp(0.0, 1.0) : 1.0;

    for (final p in _particles) {
      final t = (progress * p.speed).clamp(0.0, 1.15);
      final y = -30 + t * (size.height + 60);
      final x = (p.xFraction * size.width) +
          math.sin((progress * math.pi * 2 * p.swayFreq) + p.phase) * p.swayAmp;
      final paint = Paint()
        ..color = palette[p.colorIndex].withValues(alpha: 0.9 * fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((progress * 6.5) + p.phase);
      if (p.shape == 0) {
        // Flower petal / teardrop
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 1.45,
        );
        canvas.drawOval(rect, paint);
      } else if (p.shape == 1) {
        // Confetti ribbon
        final rrect = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: p.size * 1.35, height: p.size * 0.55),
          const Radius.circular(2),
        );
        canvas.drawRRect(rrect, paint);
      } else {
        canvas.drawCircle(Offset.zero, p.size * 0.45, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
