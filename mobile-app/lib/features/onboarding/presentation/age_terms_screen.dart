import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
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
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../settings/presentation/settings_detail_screens.dart';

class AgeTermsScreen extends ConsumerStatefulWidget {
  const AgeTermsScreen({super.key});

  @override
  ConsumerState<AgeTermsScreen> createState() => _AgeTermsScreenState();
}

class _AgeTermsScreenState extends ConsumerState<AgeTermsScreen> {
  final TextEditingController _ageController = TextEditingController();
  bool _acceptedTerms = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ageController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (_errorText != null) {
      setState(() => _errorText = null);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ageController.removeListener(_onFieldChanged);
    _ageController.dispose();
    super.dispose();
  }

  int? get _parsedAge => int.tryParse(_ageController.text.trim());

  bool get _isValidAge {
    final age = _parsedAge;
    return age != null && age >= 5 && age <= 99;
  }

  bool get _canComplete => _isValidAge && _acceptedTerms;

  Future<void> _handleFinish() async {
    final age = _parsedAge;
    if (age == null || age < 5 || age > 99) {
      setState(() {
        _errorText = 'Please enter a valid age between 5 and 99.';
      });
      return;
    }
    if (!_acceptedTerms) {
      setState(() {
        _errorText = 'You must agree to the Terms of Use to continue.';
      });
      return;
    }

    HapticFeedback.lightImpact();
    final student = ref.read(studentProvider);
    if (AuthApiService.isConfigured) {
      try {
        await AuthApiService.instance.completeOnboarding(
          curriculum: student.curriculum,
          state: student.state,
          grade: student.grade,
          age: age,
        );
      } on ApiFailure catch (e) {
        if (!mounted) return;
        setState(() => _errorText = e.message);
        return;
      }
    }

    if (!mounted) return;
    ref.read(studentProvider.notifier).completeAgeAndTerms(
          age: age,
          acceptedTerms: true,
        );
    context.go(AppRoutes.chat);
  }

  void _openTermsOfUse() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => const TermsOfUseScreen(),
      ),
    );
  }

  void _openPrivacyPolicy() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => const PrivacyPolicyScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final age = _parsedAge;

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
                  Expanded(
                    child: ListView(
                      children: [
                        Text(
                          'One Last Step',
                          style: AppTypography.title1(context),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          'Enter your age and accept our Terms of Use to finish creating your account.',
                          style: AppTypography.subhead(context),
                        ),
                        const SizedBox(height: AppSpacing.s24),

                        // Age Section
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.s16,
                            bottom: AppSpacing.s8,
                          ),
                          child: Text(
                            'YOUR AGE (REQUIRED)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                              color: AppColors.secondaryLabel(context),
                            ),
                          ),
                        ),
                        IosCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s16,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  CupertinoIcons.calendar,
                                  size: 17,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _ageController,
                                  keyboardType: TextInputType.number,
                                  maxLength: 2,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  placeholder: 'Enter your age (e.g. 17)',
                                  placeholderStyle: TextStyle(
                                    fontSize: 16,
                                    color: AppColors.tertiaryLabel(context),
                                  ),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.label(context),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  decoration: null,
                                ),
                              ),
                              Text(
                                'years',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.secondaryLabel(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_ageController.text.isNotEmpty && !_isValidAge)
                          const Padding(
                            padding: EdgeInsets.only(
                              top: AppSpacing.s8,
                              left: AppSpacing.s16,
                            ),
                            child: Text(
                              'Enter an age between 5 and 99.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.destructive,
                              ),
                            ),
                          )
                        else if (age != null && age < 13)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.s8,
                              left: AppSpacing.s16,
                            ),
                            child: Text(
                              'Parental guidance is recommended for learners under 13.',
                              style: AppTypography.footnote(context),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.s24),

                        // Mandatory Terms of Use Checkbox Section
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.s16,
                            bottom: AppSpacing.s8,
                          ),
                          child: Text(
                            'TERMS & AGREEMENT (REQUIRED)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                              color: AppColors.secondaryLabel(context),
                            ),
                          ),
                        ),
                        IosCard(
                          padding: const EdgeInsets.all(AppSpacing.s16),
                          borderSide: BorderSide(
                            color: _acceptedTerms
                                ? accent.withValues(alpha: 0.45)
                                : AppColors.separator(context),
                            width: _acceptedTerms ? 1.2 : 0.6,
                          ),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _acceptedTerms = !_acceptedTerms;
                              _errorText = null;
                            });
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Semantics(
                                  checked: _acceptedTerms,
                                  label: 'Agree to Terms of Use',
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    curve: Curves.easeOut,
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: _acceptedTerms
                                          ? accent
                                          : CupertinoColors.transparent,
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                        color: _acceptedTerms
                                            ? accent
                                            : AppColors.tertiaryLabel(context),
                                        width: 1.6,
                                      ),
                                    ),
                                    child: _acceptedTerms
                                        ? const Icon(
                                            CupertinoIcons.checkmark_alt,
                                            size: 16,
                                            color: CupertinoColors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style:
                                        AppTypography.subhead(context).copyWith(
                                      color: AppColors.label(context),
                                      height: 1.4,
                                    ),
                                    children: [
                                      const TextSpan(text: 'I agree to the '),
                                      TextSpan(
                                        text: 'Terms of Use',
                                        style: TextStyle(
                                          color: accent,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.underline,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = _openTermsOfUse,
                                      ),
                                      const TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: TextStyle(
                                          color: accent,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.underline,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = _openPrivacyPolicy,
                                      ),
                                      const TextSpan(text: ' of Aqoonle.'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_errorText != null) ...[
                          const SizedBox(height: AppSpacing.s12),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s4,
                            ),
                            child: Text(
                              _errorText!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.destructive,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  IosPrimaryButton(
                    label: 'Complete Sign Up',
                    onPressed: _canComplete ? _handleFinish : null,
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
              title: 'Age & Terms',
            ),
          ),
        ],
      ),
    );
  }
}
