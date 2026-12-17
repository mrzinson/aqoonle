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

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  AuthMethod _method = AuthMethod.phone;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _errorText;
  bool _isSubmitting = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    final name = _nameController.text.trim();
    final phoneDigits =
        _phoneController.text.replaceAll(RegExp(r'\D'), '').trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.length < 2) {
      setState(() => _errorText = 'Please enter your full name.');
      return;
    }

    if (_method == AuthMethod.phone) {
      if (phoneDigits.length < 7) {
        setState(() => _errorText = 'Enter a valid Somali phone number.');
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
        final auth = await AuthApiService.instance.signup(
          name: name,
          phone: phoneFormatted,
          email: emailFormatted,
          password: password,
        );
        if (!mounted) return;
        ref.read(studentProvider.notifier).completeAuth(
              name: auth.name ?? name,
              phone: auth.phone ?? phoneFormatted,
              email: auth.email ?? emailFormatted,
              acceptedTerms: false,
            );
      } else {
        await Future.delayed(const Duration(milliseconds: 280));
        if (!mounted) return;
        ref.read(studentProvider.notifier).completeAuth(
              name: name,
              phone: phoneFormatted,
              email: emailFormatted,
              acceptedTerms: false,
            );
      }

      setState(() => _isSubmitting = false);
      context.push(AppRoutes.onboardingCurriculum);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.message;
      });
    }
  }

  Future<void> _handleGoogleSignup() async {
    setState(() {
      _errorText = null;
      _isGoogleLoading = true;
    });
    if (!AuthApiService.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(studentProvider.notifier).completeAuth(
            name: _nameController.text.trim().isNotEmpty
                ? _nameController.text.trim()
                : 'Student',
            email: 'student@gmail.com',
            acceptedTerms: false,
          );
      setState(() => _isGoogleLoading = false);
      context.push(AppRoutes.onboardingCurriculum);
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

  Future<void> _handleWhatsAppSignup() async {
    setState(() => _errorText = null);
    context.push(
      AppRoutes.whatsappVerify,
      extra: {
        'phone': '',
        'nextRoute': AppRoutes.onboardingCurriculum,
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
                  title: 'Create Account',
                  subtitle:
                      'Sign up with your phone number or email to personalize your books and exams.',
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
                  nameController: _nameController,
                  phoneController: _phoneController,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  passwordPlaceholder: 'Create password (6+ chars)',
                  onSubmit: _handleSignup,
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.destructive,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s20),
                IosPrimaryButton(
                  label: 'Create Account',
                  isLoading: _isSubmitting,
                  onPressed: _handleSignup,
                ),
                const SizedBox(height: AppSpacing.s24),
                AuthSocialButtons(
                  isGoogleLoading: _isGoogleLoading,
                  onGoogleTap: _handleGoogleSignup,
                  onWhatsAppTap: _handleWhatsAppSignup,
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
                      context.pushReplacement(AppRoutes.login);
                    },
                    child: RichText(
                      text: TextSpan(
                        style: AppTypography.subhead(context),
                        children: [
                          const TextSpan(text: 'Already have an account? '),
                          TextSpan(
                            text: 'Log In',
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
                title: 'Sign Up',
              ),
            ),
        ],
      ),
    );
  }
}
