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

class _WhatsAppVerifyScreenState extends ConsumerState<WhatsAppVerifyScreen>
    with WidgetsBindingObserver {
  String _verificationCode = 'A+V924185';
  String? _sessionToken;
  String? _whatsappUrl;
  String? _errorText;
  bool _isLoading = false;
  bool _launchedOnce = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVerificationOnce();
    }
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
      if (!_launchedOnce) {
        _launchedOnce = true;
        unawaited(_openWhatsApp());
      }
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
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _checkVerificationOnce();
    });
  }

  Future<void> _checkVerificationOnce() async {
    final token = _sessionToken;
    if (token == null || !mounted) return;
    try {
      final auth = await AuthApiService.instance.checkWhatsApp(token);
      if (auth != null && mounted) {
        _pollTimer?.cancel();
        ref.read(studentProvider.notifier).completeAuth(
              name: auth.name,
              phone:
                  auth.phone ?? (widget.phone.isNotEmpty ? widget.phone : null),
              email: auth.email,
              acceptedTerms: auth.acceptedTerms,
            );
        context.go(
          auth.acceptedTerms ? AppRoutes.chat : AppRoutes.onboardingCurriculum,
        );
      }
    } on ApiFailure {
      // Keep polling silently until expired or user retries
    }
  }

  Future<void> _openWhatsApp() async {
    final target = _whatsappUrl;
    if (target == null) return;
    final uri = Uri.parse(target);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        setState(() {
          _errorText =
              'Could not open WhatsApp automatically. Please tap Open WhatsApp below.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorText =
              'Could not open WhatsApp automatically. Please tap Open WhatsApp below.';
        });
      }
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
                    'Continue with WhatsApp',
                    style: AppTypography.title1(context),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    'Just tap Send on the pre-filled message in WhatsApp, then return here — we will sign you in automatically.',
                    style: AppTypography.subhead(context),
                  ),
                  const SizedBox(height: AppSpacing.s32),
                  IosCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s24,
                      horizontal: AppSpacing.s16,
                    ),
                    child: Column(
                      children: [
                        const CupertinoActivityIndicator(radius: 14),
                        const SizedBox(height: AppSpacing.s16),
                        Text(
                          _isLoading
                              ? 'Opening WhatsApp...'
                              : 'Waiting for your WhatsApp message...',
                          textAlign: TextAlign.center,
                          style: AppTypography.headline(context),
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
                    label: _errorText != null ? 'Try Again' : 'Open WhatsApp',
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    onPressed: _isLoading
                        ? null
                        : (_whatsappUrl != null
                            ? _openWhatsApp
                            : _initiateVerification),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  IosCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StepLine(
                          number: '1',
                          text: 'Choose WhatsApp when prompted by your phone.',
                        ),
                        SizedBox(height: AppSpacing.s12),
                        _StepLine(
                          number: '2',
                          text:
                              'Tap Send on the pre-filled code (do not edit it).',
                        ),
                        SizedBox(height: AppSpacing.s12),
                        _StepLine(
                          number: '3',
                          text:
                              'Return to Aqoonle or tap "Ku noqo Aqoonle" in WhatsApp.',
                        ),
                      ],
                    ),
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

class _StepLine extends StatelessWidget {
  final String number;
  final String text;

  const _StepLine({
    required this.number,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Text(
            text,
            style: AppTypography.subhead(context),
          ),
        ),
      ],
    );
  }
}
