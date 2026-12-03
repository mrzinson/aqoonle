import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class WhatsAppVerifyScreen extends StatefulWidget {
  final String phone;

  const WhatsAppVerifyScreen({super.key, required this.phone});

  @override
  State<WhatsAppVerifyScreen> createState() => _WhatsAppVerifyScreenState();
}

class _WhatsAppVerifyScreenState extends State<WhatsAppVerifyScreen> {
  final String _verificationCode = "A+V924185";
  final String _botNumber = "252610000000";

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse(
      "https://wa.me/$_botNumber?text=${Uri.encodeComponent(_verificationCode)}",
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _onVerifiedSimulated() {
    context.go(AppRoutes.onboardingCurriculum);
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
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Ku xaqiiji 1-Guji",
                      style: AppTypography.title1(context)),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    "Waxaan kuugu xaqiijinaynaa lambarkaaga (${widget.phone}) adigoo fariintan hoose u diraya bot-ka rasmiga ah ee Aqoonle.",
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
                          "FURAHAA GAARKA AH",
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
                            fontSize: 36,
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
                    label: "Fur WhatsApp & Dir Furaha",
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
                        "Waxaan sugeynaa fariintaada...",
                        style: AppTypography.callout(context),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IosSecondaryButton(
                    label: "U gudub tallaabada xigta (Ansixi)",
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
                semanticLabel: 'Dib u noqo',
                onPressed: () => context.pop(),
              ),
              title: 'Xaqiijinta WhatsApp',
            ),
          ),
        ],
      ),
    );
  }
}
