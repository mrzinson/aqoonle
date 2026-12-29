import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../data/billing_api_service.dart';
import '../domain/billing_models.dart';

/// Step-by-step horizontal Checkout wizard:
/// Step 1: Choose Payment Method (Zaad, eDahab, EVC Plus, or Card)
/// Step 2: Currency + Send Money (Local) OR Blurred "Coming Soon" Card UI
/// Step 3: Enter Sender Phone & Submit (Local only)
class CheckoutScreen extends StatefulWidget {
  final BillingPlanSpec plan;

  const CheckoutScreen({super.key, required this.plan});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final PageController _stepCtrl = PageController();
  final TextEditingController _phoneCtrl = TextEditingController();

  int _step = 0; // 0 = Method, 1 = Pay, 2 = Confirm phone
  bool _isCard = false;
  String _providerId = 'zaad';
  String _currency = 'USD';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _stepCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  PaymentProviderSpec get _provider => BillingApiService.providers.firstWhere(
        (p) => p.id == _providerId,
        orElse: () => BillingApiService.providers.first,
      );

  int get _slshAmount =>
      (widget.plan.priceUsd * BillingApiService.slshRate).round();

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
      duration: const Duration(milliseconds: 280),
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
      // Avoids crash on EVC Plus (only USD supported)
      if (!spec.supportsShilling) {
        _currency = 'USD';
      }
    });
    _goToStep(1);
  }

  void _selectCard() {
    HapticFeedback.selectionClick();
    setState(() {
      _isCard = true;
    });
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
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await BillingApiService.instance.submitPayment(
        plan: widget.plan.id,
        provider: _providerId,
        currency: _currency,
        senderPhone: phone,
      );
      if (!mounted) return;
      Navigator.of(context).pop<PaymentRequestModel>(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('ApiFailure: ', '');
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final totalSteps = _isCard ? 2 : 3;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            if (_step > 0) {
              _goToStep(_step - 1);
            } else {
              Navigator.of(context).pop();
            }
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.back, color: accent),
              const SizedBox(width: 2),
              Text(_step > 0 ? 'Back' : 'Plans',
                  style: TextStyle(color: accent, fontSize: 16)),
            ],
          ),
        ),
        middle: Text(
            '${widget.plan.name} · \$${widget.plan.priceUsd.toStringAsFixed(2)}'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Horizontal step progress dots
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                children: List.generate(totalSteps, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      margin:
                          EdgeInsets.only(right: i == totalSteps - 1 ? 0 : 8),
                      decoration: BoxDecoration(
                        color: active ? accent : AppColors.separator(context),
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
    );
  }

  Widget _stepHeader(BuildContext context, int num, String title,
      {String? subtitle}) {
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
                color: AppColors.label(context),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$num',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.background(context),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: AppTypography.title2(context),
              ),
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

  /// STEP 1 — Payment Method Picker (clean mobile money & card tiles)
  Widget _buildMethodStep(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _stepHeader(
          context,
          1,
          'Payment method',
          subtitle: 'Dooro habka aad ku bixinayso ${widget.plan.name} Plan.',
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text('MOBILE MONEY', style: AppTypography.caption(context)),
        ),
        Row(
          children: [
            Expanded(
              child: _methodCard(
                context,
                title: 'EVC Plus',
                subtitle: 'Hormuud mobile money',
                icon: CupertinoIcons.device_phone_portrait,
                onTap: () => _selectLocal('evc_plus'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _methodCard(
                context,
                title: 'ZAAD',
                subtitle: 'Telesom mobile money',
                icon: CupertinoIcons.device_phone_portrait,
                onTap: () => _selectLocal('zaad'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _methodCard(
          context,
          title: 'eDahab',
          subtitle: 'Dahabshiil mobile money',
          icon: CupertinoIcons.device_phone_portrait,
          onTap: () => _selectLocal('edahab'),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text('CARD', style: AppTypography.caption(context)),
        ),
        _methodCard(
          context,
          title: 'Credit / Debit Card',
          subtitle: 'Visa, Mastercard',
          icon: CupertinoIcons.creditcard,
          trailing: Text(
            'Soon',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent,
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
    required IconData icon,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return IosCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.secondaryLabel(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.caption(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  /// STEP 2 (Local) — Send Money instructions (NO crash on EVC Plus!)
  Widget _buildLocalSendStep(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _stepHeader(
          context,
          2,
          'Dir lacagta (${_provider.label})',
          subtitle: 'Geli lacagta hoose, kadibna taabo “Waxaan Diray Lacagta”.',
        ),
        const SizedBox(height: 20),

        // Safe currency selector (never puts <2 items in CupertinoSlidingSegmentedControl!)
        if (_provider.supportsShilling) ...[
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text('LACAGTA', style: AppTypography.caption(context)),
          ),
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
                        fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
                'SLSH': Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'SL.Sh $_slshAmount',
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              },
              onValueChanged: (v) {
                if (v != null) setState(() => _currency = v);
              },
            ),
          ),
          const SizedBox(height: 18),
        ] else ...[
          IosCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Currency', style: AppTypography.subhead(context)),
                Text(
                  'USD (\$${widget.plan.priceUsd.toStringAsFixed(2)})',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_provider.label} Number',
                            style: AppTypography.caption(context)),
                        const SizedBox(height: 4),
                        Text(
                          _provider.receiverPhone,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _provider.receiverPhone),
                      );
                      HapticFeedback.lightImpact();
                      if (mounted) _showToast('Lambarka waa la koobiyeyey.');
                    },
                    child: Text(
                      'Copy',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'USSD: $_ussdCode  ($_displayAmount)',
                style: AppTypography.footnote(context).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              IosPrimaryButton(
                label: 'Dir Lacagta ($_displayAmount)',
                onPressed: _dialUssd,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CupertinoButton(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(vertical: 15),
          onPressed: () => _goToStep(2),
          child: const Text(
            'Waxaan Diray Lacagta ✓',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: CupertinoColors.white,
            ),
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
        IosCard(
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
                  borderRadius: BorderRadius.circular(12),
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
        CupertinoButton(
          color: accent,
          borderRadius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(vertical: 15),
          onPressed: _submitting ? null : _submitPayment,
          child: _submitting
              ? const CupertinoActivityIndicator(color: CupertinoColors.white)
              : const Text(
                  'Gudbi Codsiga',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CupertinoColors.white,
                  ),
                ),
        ),
      ],
    );
  }

  /// STEP 2 (Card) — Fully crafted Card Checkout behind pure frosted blur
  /// displaying ONLY the plain "Coming Soon" text (no surrounding card/box).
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
                        borderRadius: BorderRadius.circular(14),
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
                        borderRadius: BorderRadius.circular(14),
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
                        borderRadius: BorderRadius.circular(14),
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

        // Pure blur with ONLY "Coming Soon" text — zero box/card/button around it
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
