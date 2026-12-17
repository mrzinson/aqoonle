import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import 'widgets/auth_shared_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  AuthMethod _method = AuthMethod.phone;
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _errorText;
  bool _isSubmitting = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final phoneDigits =
        _phoneController.text.replaceAll(RegExp(r'\D'), '').trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_method == AuthMethod.phone) {
      if (phoneDigits.length < 7) {
        setState(() => _errorText = 'Enter a valid phone number.');
        return;
      }
    } else {
      if (!email.contains('@') || !email.contains('.')) {
        setState(() => _errorText = 'Enter a valid email address.');
        return;
      }
    }

    if (password.length < 6) {
      setState(() => _errorText = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    final phoneFormatted =
        _method == AuthMethod.phone ? '+252 $phoneDigits' : null;
    final emailFormatted = _method == AuthMethod.email ? email : null;

    try {
      if (AuthApiService.isConfigured) {
        final auth = await AuthApiService.instance.login(
          phone: phoneFormatted,
          email: emailFormatted,
          password: password,
        );
        if (!mounted) return;
        ref.read(studentProvider.notifier).completeAuth(
              name: auth.name,
              phone: auth.phone ?? phoneFormatted,
              email: auth.email ?? emailFormatted,
              acceptedTerms: auth.acceptedTerms,
            );
      } else {
        await Future.delayed(const Duration(milliseconds: 280));
        if (!mounted) return;
        ref.read(studentProvider.notifier).completeAuth(
              phone: phoneFormatted,
              email: emailFormatted,
              acceptedTerms: true,
            );
      }

      setState(() => _isSubmitting = false);
      context.go(AppRoutes.chat);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.message;
      });
    }
  }

  Future<void> _handleForgotPassword() async {
    final resetController = TextEditingController(
      text: _method == AuthMethod.email
          ? _emailController.text.trim()
          : _phoneController.text.trim(),
    );
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Reset Password'),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter your registered phone number or email to receive a reset link.',
              ),
              const SizedBox(height: AppSpacing.s12),
              CupertinoTextField(
                controller: resetController,
                autofocus: true,
                placeholder: 'Phone or email',
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              showCupertinoDialog<void>(
                context: context,
                builder: (confirmCtx) => CupertinoAlertDialog(
                  title: const Text('Instructions Sent'),
                  content: const Text(
                    'If an account matches those details, reset instructions have been sent.',
                  ),
                  actions: [
                    CupertinoDialogAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(confirmCtx).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
    resetController.dispose();
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _errorText = null;
      _isGoogleLoading = true;
    });
    if (!AuthApiService.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(studentProvider.notifier).completeAuth(
            email: 'student@gmail.com',
            acceptedTerms: true,
          );
      setState(() => _isGoogleLoading = false);
      context.go(AppRoutes.chat);
      return;
    }

    try {
      final auth = await AuthApiService.instance.signInWithGoogle();
      if (!mounted) return;
      if (auth == null) {
        setState(() => _isGoogleLoading = false);
        return;
      }
      ref.read(studentProvider.notifier).completeAuth(
            name: auth.name,
            phone: auth.phone,
            email: auth.email,
            acceptedTerms: auth.acceptedTerms,
          );
      setState(() => _isGoogleLoading = false);
      context.go(
        auth.acceptedTerms ? AppRoutes.chat : AppRoutes.onboardingCurriculum,
      );
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isGoogleLoading = false;
        _errorText = e.message;
      });
    }
  }

  Future<void> _handleWhatsAppLogin() async {
    setState(() => _errorText = null);
    context.push(
      AppRoutes.whatsappVerify,
      extra: {
        'phone': '',
        'nextRoute': AppRoutes.chat,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s20,
                74,
                AppSpacing.s20,
                AppSpacing.s24,
              ),
              children: [
                const AuthBrandHeader(
                  title: 'Welcome Back',
                  subtitle:
                      'Sign in with your phone number or email to continue studying.',
                ),
                const SizedBox(height: AppSpacing.s24),
                AuthMethodSwitcher(
                  method: _method,
                  onChanged: (next) => setState(() {
                    _method = next;
                    _errorText = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.s16),
                AuthGroupedFieldsCard(
                  method: _method,
                  phoneController: _phoneController,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  passwordPlaceholder: 'Password',
                  onSubmit: _handleLogin,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_errorText != null)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s8),
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.destructive,
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: AppSpacing.s8,
                      ),
                      minimumSize: const Size(44, 36),
                      onPressed: _handleForgotPassword,
                      child: Text(
                        'Forgot password?',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                IosPrimaryButton(
                  label: 'Log In',
                  isLoading: _isSubmitting,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: AppSpacing.s24),
                AuthSocialButtons(
                  isGoogleLoading: _isGoogleLoading,
                  onGoogleTap: _handleGoogleLogin,
                  onWhatsAppTap: _handleWhatsAppLogin,
                ),
                const SizedBox(height: AppSpacing.s24),
                Center(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context.pushReplacement(AppRoutes.signup);
                    },
                    child: RichText(
                      text: TextSpan(
                        style: AppTypography.subhead(context),
                        children: [
                          const TextSpan(text: "Don't have an account? "),
                          TextSpan(
                            text: 'Sign Up',
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (context.canPop())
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
                title: 'Log In',
              ),
            ),
        ],
      ),
    );
  }
}
