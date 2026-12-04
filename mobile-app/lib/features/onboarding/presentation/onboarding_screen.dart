import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _heroFade;
  late final Animation<Offset> _heroSlide;
  late final Animation<double> _listFade;
  late final Animation<double> _ctaFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _heroFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _listFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.85, curve: Curves.easeOut),
    );
    _ctaFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          // Subtle top ambient accent halo (no neon/rainbow gradients)
          Positioned(
            top: -110,
            left: -40,
            right: -40,
            height: 300,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.85,
                    colors: [
                      accent.withValues(
                        alpha: AppColors.isDark(context) ? 0.16 : 0.10,
                      ),
                      accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s16,
                AppSpacing.s24,
                AppSpacing.s20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: Text(
                            'Aqoonle · Grades 1–12',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        minimumSize: const Size(44, 36),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          context.go(AppRoutes.chat);
                        },
                        child: Text(
                          'Explore',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondaryLabel(context),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Scrollable Hero + Feature List
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.s20,
                        bottom: AppSpacing.s16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FadeTransition(
                            opacity: _heroFade,
                            child: SlideTransition(
                              position: _heroSlide,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 62,
                                    height: 62,
                                    decoration: ShapeDecoration(
                                      color: accent,
                                      shape: AppSpacing.continuousShape(18),
                                      shadows: [
                                        BoxShadow(
                                          color: accent.withValues(alpha: 0.25),
                                          blurRadius: 22,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        CupertinoIcons.book_fill,
                                        color: CupertinoColors.white,
                                        size: 29,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s20),
                                  Text(
                                    'Your Official\nCurriculum, Made Clear',
                                    style: AppTypography.largeTitle(context)
                                        .copyWith(
                                      fontSize: 31,
                                      height: 1.12,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s8),
                                  Text(
                                    'Built for Somali students across Somaliland and Somalia Federal schools.',
                                    style:
                                        AppTypography.subhead(context).copyWith(
                                      fontSize: 15.5,
                                      height: 1.38,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s24),
                          FadeTransition(
                            opacity: _listFade,
                            child: const Column(
                              children: [
                                _OnboardingFeatureRow(
                                  icon: CupertinoIcons.chat_bubble_text_fill,
                                  title: 'AI Study Tutor',
                                  description:
                                      'Step-by-step explanations grounded in your textbooks with exact page sources.',
                                ),
                                SizedBox(height: AppSpacing.s16),
                                _OnboardingFeatureRow(
                                  icon: CupertinoIcons.book_solid,
                                  title: 'Offline Book Reader',
                                  description:
                                      'Read curriculum textbooks inside the app anytime, even without internet.',
                                ),
                                SizedBox(height: AppSpacing.s16),
                                _OnboardingFeatureRow(
                                  icon: CupertinoIcons.doc_checkmark_fill,
                                  title: 'National Past Exams',
                                  description:
                                      'Practice verified exam papers by year and subject with clear solutions.',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Fixed Bottom Primary & Secondary CTAs (always above the fold)
                  const SizedBox(height: AppSpacing.s8),
                  FadeTransition(
                    opacity: _ctaFade,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        IosPrimaryButton(
                          label: 'Get Started',
                          onPressed: () => context.push(AppRoutes.signup),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        IosSecondaryButton(
                          label: 'Already have an account? Log In',
                          onPressed: () => context.push(AppRoutes.login),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _OnboardingFeatureRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: ShapeDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: AppSpacing.continuousShape(12),
          ),
          child: Center(
            child: Icon(icon, size: 20, color: accent),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.headline(context),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: AppTypography.footnote(context).copyWith(
                  fontSize: 13.5,
                  height: 1.36,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
