import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController =
      TextEditingController(text: "+252 ");

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _handleContinueWhatsApp() {
    final phone = _phoneController.text.trim();
    if (phone.length < 9) return;
    context.push(AppRoutes.whatsappVerify, extra: phone);
  }

  void _handleContinueGoogle() {
    context.push(AppRoutes.onboardingCurriculum);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: ShapeDecoration(
                    color: AppColors.primary(context),
                    shape: AppSpacing.continuousShape(AppSpacing.radiusSheet),
                    shadows: [
                      BoxShadow(
                        color:
                            AppColors.primary(context).withValues(alpha: 0.25),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      CupertinoIcons.book_fill,
                      color: CupertinoColors.white,
                      size: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              Center(
                child: Text(
                  "Ku soo dhowaw Aqoonle",
                  style: AppTypography.largeTitle(context),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Center(
                child: Text(
                  "Baro casharradaada adigoo adeegsanaya buugaagta manhajka rasmiga ah iyo AI xigasho leh.",
                  style: AppTypography.subhead(context),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.s40),
              IosCard(
                radius: AppSpacing.radiusPill,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s4,
                ),
                child: CupertinoTextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.label(context),
                  ),
                  decoration: null,
                  prefix: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s8),
                    child: Icon(
                      CupertinoIcons.phone_fill,
                      size: 20,
                      color: AppColors.primary(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              IosPrimaryButton(
                label: "Ku sii wad WhatsApp",
                icon: CupertinoIcons.chat_bubble_fill,
                onPressed: _handleContinueWhatsApp,
              ),
              const SizedBox(height: AppSpacing.s20),
              Row(
                children: [
                  Expanded(
                      child: Container(
                          height: 0.5, color: AppColors.separator(context))),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                    child: Text(
                      "AMA",
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryLabel(context)),
                    ),
                  ),
                  Expanded(
                      child: Container(
                          height: 0.5, color: AppColors.separator(context))),
                ],
              ),
              const SizedBox(height: AppSpacing.s20),
              IosSecondaryButton(
                label: "Ku gal Google",
                icon: CupertinoIcons.globe,
                onPressed: _handleContinueGoogle,
              ),
              const Spacer(),
              Text(
                "Markaad gasho, waxaad aqbashay Shuruudaha Adeegga iyo Xeerka Ilaalinta Xogta ee Aqoonle.",
                style: AppTypography.caption(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
          ),
        ),
      ),
    );
  }
}
