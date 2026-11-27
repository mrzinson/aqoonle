import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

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
    final uri = Uri.parse("https://wa.me/$_botNumber?text=${Uri.encodeComponent(_verificationCode)}");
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
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: "Dib u noqo",
        middle: Text("Xaqiijinta WhatsApp", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.s24),

              Text("Ku xaqiiji 1-Guji", style: AppTypography.title1(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                "Waxaan kuugu xaqiijinaynaa lambarkaaga (${widget.phone}) si nabadgelyo ah adigoo fariintan hoose u diraya bot-ka rasmiga ah ee Aqoonle.",
                style: AppTypography.subhead(context),
              ),
              const SizedBox(height: AppSpacing.s32),

              // Code Display Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24, horizontal: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground(context),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                  border: Border.all(color: AppColors.primary(context).withOpacity(0.3), width: 1.5),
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

              // Open WhatsApp Button
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                color: AppColors.primary(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                onPressed: _openWhatsApp,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.chat_bubble_2_fill, color: CupertinoColors.white, size: 20),
                    SizedBox(width: AppSpacing.s8),
                    Text(
                      "Fur WhatsApp & Dir Furaha",
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: CupertinoColors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s32),

              // Waiting Indicator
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

              // Dev Bypass / Continue Button
              CupertinoButton(
                child: Text(
                  "U gudub tallaabada xigta (Ansixi)",
                  style: TextStyle(color: AppColors.primary(context), fontWeight: FontWeight.w600),
                ),
                onPressed: _onVerifiedSimulated,
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
          ),
        ),
      ),
    );
  }
}
