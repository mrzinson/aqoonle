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

/// Full-page Checkout screen separating Local Mobile Money from Online Cards.
/// The Online Card checkout UI is fully designed underneath a frosted glass
/// blur overlay displaying "Coming Soon".
class CheckoutScreen extends StatefulWidget {
  final BillingPlanSpec plan;

  const CheckoutScreen({super.key, required this.plan});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int _methodTab = 0; // 0 = Local, 1 = Online (Card)
  String _providerId = 'zaad';
  String _currency = 'USD';
  bool _submitting = false;
  String? _error;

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

  Future<void> _confirmAndSubmit() async {
    final controller = TextEditingController();
    final phone = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Xaqiiji Lambarkaaga'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              const Text(
                'Geli lambarka aad lacagta ka soo dirtay si codsigaaga loo xaqiijiyo:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.phone,
                placeholder: 'Tusaale: 063 400 0000',
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Jooji'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Gudbi'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (phone == null || phone.length < 6) return;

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

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text('Checkout · ${widget.plan.name}'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Plan summary header strip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: IosCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.plan.name} Plan',
                            style: AppTypography.headline(context),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.plan.periodLabel,
                            style: AppTypography.footnote(context),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '\$${widget.plan.priceUsd.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Local vs Online switcher
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _methodTab,
                  children: const {
                    0: Padding(
                      padding: EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        'Local (Mobile Money)',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    1: Padding(
                      padding: EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        'Online (Card)',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  },
                  onValueChanged: (v) {
                    if (v != null) {
                      HapticFeedback.selectionClick();
                      setState(() => _methodTab = v);
                    }
                  },
                ),
              ),
            ),

            Expanded(
              child: _methodTab == 0
                  ? _buildLocalTab(context, accent)
                  : _buildOnlineCardBlurred(context, accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalTab(BuildContext context, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child:
              Text('1. DOORO ADEEGGA', style: AppTypography.caption(context)),
        ),
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: _providerId,
            children: {
              for (final p in BillingApiService.providers)
                p.id: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(p.label, style: const TextStyle(fontSize: 13.5)),
                ),
            },
            onValueChanged: (v) {
              if (v == null) return;
              setState(() {
                _providerId = v;
                if (!_provider.supportsShilling) _currency = 'USD';
              });
            },
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child:
              Text('2. DOORO LACAGTA', style: AppTypography.caption(context)),
        ),
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: _currency,
            children: {
              'USD': Text(
                'Dollar (\$${widget.plan.priceUsd.toStringAsFixed(2)})',
                style: const TextStyle(fontSize: 13.5),
              ),
              if (_provider.supportsShilling)
                'SLSH': Text(
                  'SL.Sh $_slshAmount',
                  style: const TextStyle(fontSize: 13.5),
                ),
            },
            onValueChanged: (v) {
              if (v != null) setState(() => _currency = v);
            },
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('3. DIR LACAGTA', style: AppTypography.caption(context)),
        ),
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
                        Text(
                          '${_provider.label} Number',
                          style: AppTypography.footnote(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _provider.receiverPhone,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.label(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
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
              const SizedBox(height: 14),
              IosPrimaryButton(
                label: 'Dir Lacagta ($_displayAmount)',
                onPressed: _dialUssd,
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
        const SizedBox(height: 20),
        CupertinoButton(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(vertical: 15),
          onPressed: _submitting ? null : _confirmAndSubmit,
          child: _submitting
              ? const CupertinoActivityIndicator(color: CupertinoColors.white)
              : const Text(
                  'Waxaan Diray Lacagta ✓',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CupertinoColors.white,
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Text(
          'Markaad taabato “Waxaan Diray Lacagta”, waxaad gelinaysaa lambarka aad ka dirtay si degdeg ah loogu xaqiijiyo.',
          style: AppTypography.caption(context),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// Fully designed Visa / Mastercard / Apple Pay / Google Pay checkout
  /// visible subtly behind a frosted Liquid Glass "Coming Soon" blur overlay.
  Widget _buildOnlineCardBlurred(BuildContext context, Color accent) {
    final isDark = AppColors.isDark(context);
    return Stack(
      children: [
        // 100% Designed Card Checkout UI underneath
        IgnorePointer(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              // Express Pay buttons row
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
                        Text('Card Details',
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
              const SizedBox(height: 16),
              IosCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Encrypted 256-bit SSL',
                        style: AppTypography.footnote(context)),
                    Icon(CupertinoIcons.lock_shield_fill,
                        color: AppColors.success, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Frosted Glass Blur Overlay with "Coming Soon" radiating over UI
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: (isDark ? CupertinoColors.black : CupertinoColors.white)
                    .withValues(alpha: isDark ? 0.42 : 0.36),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark
                            ? const Color(0xFF1C1C22)
                            : CupertinoColors.white)
                        .withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.25),
                        blurRadius: 32,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.creditcard_fill,
                          size: 28, color: accent),
                      const SizedBox(height: 8),
                      Text(
                        'Coming Soon',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColors.label(context),
                        ),
                      ),
                    ],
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
