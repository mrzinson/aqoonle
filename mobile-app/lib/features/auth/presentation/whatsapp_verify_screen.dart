import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/auth_api_service.dart';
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
  String _verificationCode = 'A+V924185';
  String? _sessionToken;
  String? _whatsappUrl;
  String? _errorText;
  bool _isLoading = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    if (AuthApiService.isConfigured) {
      _initiateVerification();
    } else {
      const botNumber = '252610000000';
      _whatsappUrl =
          'https://wa.me/$botNumber?text=${Uri.encodeComponent(_verificationCode)}';
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _initiateVerification() async {
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      final session =
          await AuthApiService.instance.initiateWhatsApp(widget.phone);
      if (!mounted) return;
      setState(() {
        _verificationCode = session.code;
        _sessionToken = session.sessionToken;
        _whatsappUrl = session.whatsappUrl;
        _isLoading = false;
      });
      _startPolling();
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = e.message;
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final token = _sessionToken;
      if (token == null || !mounted) return;
      try {
        final auth = await AuthApiService.instance.checkWhatsApp(token);
        if (auth != null && mounted) {
          _pollTimer?.cancel();
          ref.read(studentProvider.notifier).completeAuth(
                name: auth.name,
                phone: auth.phone ?? widget.phone,
                email: auth.email,
                acceptedTerms: auth.acceptedTerms,
              );
          context.go(
            auth.acceptedTerms
                ? AppRoutes.chat
                : AppRoutes.onboardingCurriculum,
          );
        }
      } on ApiFailure {
        // Keep polling silently until expired or user retries
      }
    });
  }

  Future<void> _openWhatsApp() async {
    final target = _whatsappUrl;
    if (target == null) return;
    final uri = Uri.parse(target);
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
                    child: _isLoading
                        ? const Center(child: CupertinoActivityIndicator())
                        : Column(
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
                  if (_errorText != null) ...[
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      _errorText!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.destructive,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s24),
                  IosPrimaryButton(
                    label: 'Open WhatsApp & Send Code',
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    onPressed: _isLoading ? null : _openWhatsApp,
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
                  if (!AuthApiService.isConfigured)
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
