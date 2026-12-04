import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class WhatsAppVerifyScreen extends ConsumerStatefulWidget {
  final String phone;
  final String nextRoute;

  const WhatsAppVerifyScreen({
    super.key,
    required this.phone,
    this.nextRoute = AppRoutes.onboardingCurriculum,
  });

  @override
  ConsumerState<WhatsAppVerifyScreen> createState() =>
      _WhatsAppVerifyScreenState();
}

class _WhatsAppVerifyScreenState extends ConsumerState<WhatsAppVerifyScreen> {
  final String _verificationCode = 'A+V924185';
  final String _botNumber = '252610000000';

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse(
      'https://wa.me/$_botNumber?text=${Uri.encodeComponent(_verificationCode)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _onVerifiedSimulated() {
    ref.read(studentProvider.notifier).completeAuth(
          phone: widget.phone,
          acceptedTerms: widget.nextRoute == AppRoutes.chat,
        );
    context.go(widget.nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s20,
                74,
                AppSpacing.s20,
                AppSpacing.s20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Verify with WhatsApp',
                    style: AppTypography.title1(context),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    'We will verify ${widget.phone} in one tap when you send the code below to the official Aqoonle bot.',
                    style: AppTypography.subhead(context),
                  ),
                  const SizedBox(height: AppSpacing.s32),
                  IosCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s24,
                      horizontal: AppSpacing.s16,
                    ),
                    borderSide: BorderSide(
                      color: AppColors.primary(context).withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'VERIFICATION CODE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            color: AppColors.secondaryLabel(context),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          _verificationCode,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.0,
                            color: AppColors.primary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  IosPrimaryButton(
                    label: 'Open WhatsApp & Send Code',
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    onPressed: _openWhatsApp,
                  ),
                  const SizedBox(height: AppSpacing.s32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CupertinoActivityIndicator(),
                      const SizedBox(width: AppSpacing.s12),
                      Text(
                        'Waiting for your message...',
                        style: AppTypography.callout(context),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IosSecondaryButton(
                    label: 'Confirm & Continue',
                    textColor: AppColors.primary(context),
                    onPressed: _onVerifiedSimulated,
                  ),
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
                onPressed: () => context.pop(),
              ),
              title: 'WhatsApp Verification',
            ),
          ),
        ],
      ),
    );
  }
}
