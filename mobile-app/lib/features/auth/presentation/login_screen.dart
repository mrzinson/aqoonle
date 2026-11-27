import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController(text: "+252 ");

  void _handleContinueWhatsApp() {
    final phone = _phoneController.text.trim();
    if (phone.length < 9) return;
    context.push(AppRoutes.whatsappVerify, extra: phone);
  }

  void _handleContinueGoogle() {
    // Navigate straight to Onboarding Curriculum or Chat
    context.push(AppRoutes.onboardingCurriculum);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: const CupertinoNavigationBar(
        border: null,
        backgroundColor: CupertinoColors.transparent,
      ),
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // App Logo / Symbol
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primary(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary(context).withOpacity(0.25),
                        blurRadius: 20,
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

              // Title & Subtitle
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

              // Phone Number Input
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground(context),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                  border: Border.all(color: AppColors.separator(context), width: 0.5),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s4),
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

              // Continue with WhatsApp Button
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                color: AppColors.primary(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                onPressed: _handleContinueWhatsApp,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.chat_bubble_fill, color: CupertinoColors.white, size: 20),
                    SizedBox(width: AppSpacing.s8),
                    Text(
                      "Ku sii wad WhatsApp",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              // Divider "AMA"
              Row(
                children: [
                  Expanded(child: Container(height: 0.5, color: AppColors.separator(context))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                    child: Text(
                      "AMA",
                      style: TextStyle(fontSize: 12, color: AppColors.secondaryLabel(context)),
                    ),
                  ),
                  Expanded(child: Container(height: 0.5, color: AppColors.separator(context))),
                ],
              ),
              const SizedBox(height: AppSpacing.s20),

              // Continue with Google Button
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 14),
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                onPressed: _handleContinueGoogle,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.globe, color: AppColors.label(context), size: 20),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      "Ku gal Google",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.label(context),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Legal note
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
