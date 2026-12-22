import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../data/billing_api_service.dart';
import '../../domain/billing_models.dart';

Future<PaymentRequestModel?> showPaymentCheckoutSheet({
  required BuildContext context,
  required BillingPlanSpec plan,
}) {
  return showCupertinoModalPopup<PaymentRequestModel>(
    context: context,
    builder: (ctx) => _PaymentCheckoutSheet(plan: plan),
  );
}

class _PaymentCheckoutSheet extends StatefulWidget {
  final BillingPlanSpec plan;

  const _PaymentCheckoutSheet({required this.plan});

  @override
  State<_PaymentCheckoutSheet> createState() => _PaymentCheckoutSheetState();
}

class _PaymentCheckoutSheetState extends State<_PaymentCheckoutSheet> {
  String _providerId = 'zaad';
  String _currency = 'USD';
  final TextEditingController _phoneCtrl = TextEditingController();
  bool _copiedNumber = false;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  PaymentProviderSpec get _provider =>
      BillingApiService.providers.firstWhere((p) => p.id == _providerId);

  String get _effectiveCurrency =>
      _provider.supportsShilling ? _currency : 'USD';

  String get _ussdCode => BillingApiService.buildUssdCode(
        priceUsd: widget.plan.priceUsd,
        providerId: _providerId,
        currency: _effectiveCurrency,
      );

  String get _displayAmount {
    if (_effectiveCurrency == 'SLSH') {
      final slsh = (widget.plan.priceUsd * BillingApiService.slshRate).round();
      return 'SL.Sh $slsh';
    }
    return '\$${widget.plan.priceUsd.toStringAsFixed(2)}';
  }

  Future<void> _copyNumber() async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _provider.receiverPhone));
    if (!mounted) return;
    setState(() => _copiedNumber = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedNumber = false);
    });
  }

  Future<void> _launchDialer() async {
    HapticFeedback.mediumImpact();
    final encoded = _ussdCode.replaceAll('#', '%23');
    final uri = Uri.parse('tel:$encoded');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openConfirmPhonePopup() async {
    HapticFeedback.lightImpact();
    setState(() => _errorText = null);
    final confirmedPhone = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogCtx) {
        String? dialogErr;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => CupertinoAlertDialog(
            title: const Text('Xaqiiji Lacag-bixinta'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 6),
                const Text(
                  'Geli lambarka telefoonka ee aad lacagta ka soo dirtay si aan u hubinno:',
                ),
                const SizedBox(height: 12),
                CupertinoTextField(
                  controller: _phoneCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  placeholder: 'Tusaale: 634000000',
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                if (dialogErr != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogErr!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.destructive,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () {
                  final sender = _phoneCtrl.text.trim();
                  if (sender.length < 6) {
                    setDialogState(
                      () => dialogErr =
                          'Fadlan geli lambarka aad lacagta ka soo dirtay.',
                    );
                    return;
                  }
                  Navigator.of(dialogCtx).pop(sender);
                },
                child: const Text('Xaqiiji'),
              ),
            ],
          ),
        );
      },
    );
    if (confirmedPhone == null || !mounted) return;
    await _submitPayment(confirmedPhone);
  }

  Future<void> _submitPayment(String sender) async {
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final created = await BillingApiService.instance.submitPayment(
        plan: widget.plan.id,
        provider: _providerId,
        currency: _effectiveCurrency,
        senderPhone: sender,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final bg = AppColors.cardBackground(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s20,
        AppSpacing.s12,
        AppSpacing.s20,
        AppSpacing.s24 + bottomInset,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.separator(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.plan.name} Plan',
                          style: AppTypography.title2(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.plan.summary} · $_displayAmount',
                          style: AppTypography.subhead(context),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(34, 34),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: AppColors.secondaryLabel(context),
                      size: 26,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),

              // 1. Mobile Money Provider Picker
              Text(
                'DOORO ADEEGGA LACAGTA',
                style: AppTypography.caption(context),
              ),
              const SizedBox(height: AppSpacing.s8),
              CupertinoSlidingSegmentedControl<String>(
                groupValue: _providerId,
                children: const {
                  'zaad': Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Zaad'),
                  ),
                  'edahab': Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('eDahab'),
                  ),
                  'evc_plus': Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('EVC Plus'),
                  ),
                },
                onValueChanged: (val) {
                  if (val == null) return;
                  HapticFeedback.selectionClick();
                  setState(() {
                    _providerId = val;
                    _copiedNumber = false;
                  });
                },
              ),

              // 2. Currency Selector (only for Somaliland services Zaad & eDahab)
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _provider.supportsShilling
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LACAGTA AAD KU DIRAYSO (\$1 = SL.Sh 14,000)',
                              style: AppTypography.caption(context),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoSlidingSegmentedControl<String>(
                                groupValue: _currency,
                                children: {
                                  'USD': Text(
                                    'Dollar (\$${widget.plan.priceUsd.toStringAsFixed(2)})',
                                  ),
                                  'SLSH': Text(
                                    'SL.Sh ${(widget.plan.priceUsd * BillingApiService.slshRate).round()}',
                                  ),
                                },
                                onValueChanged: (val) {
                                  if (val == null) return;
                                  HapticFeedback.selectionClick();
                                  setState(() => _currency = val);
                                },
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: AppSpacing.s16),

              // 3. Receiver Number + USSD Box with Copy & Big Send Button
              Container(
                padding: const EdgeInsets.all(AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColors.background(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.separator(context),
                    width: 0.6,
                  ),
                ),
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
                                style: AppTypography.caption(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _provider.receiverPhone,
                                style: AppTypography.title2(context).copyWith(
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          color: accent.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          onPressed: _copyNumber,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _copiedNumber
                                    ? CupertinoIcons.checkmark_alt
                                    : CupertinoIcons.doc_on_doc,
                                size: 15,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _copiedNumber ? 'Copied' : 'Copy',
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
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      'USSD: $_ussdCode  ($_displayAmount)',
                      style: AppTypography.subhead(context).copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.label(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    SizedBox(
                      width: double.infinity,
                      child: IosPrimaryButton(
                        label: 'Dir Lacagta ($_displayAmount)',
                        onPressed: _launchDialer,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.s16),

              if (_errorText != null) ...[
                Text(
                  _errorText!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.destructive,
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],

              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(14),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  onPressed: _submitting ? null : _openConfirmPhonePopup,
                  child: _submitting
                      ? const CupertinoActivityIndicator(
                          color: CupertinoColors.white,
                        )
                      : const Text(
                          'Waxaan Diray Lacagta ✓',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
