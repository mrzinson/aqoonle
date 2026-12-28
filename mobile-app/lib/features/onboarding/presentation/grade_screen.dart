import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class GradeScreen extends ConsumerStatefulWidget {
  const GradeScreen({super.key});

  @override
  ConsumerState<GradeScreen> createState() => _GradeScreenState();
}

class _GradeScreenState extends ConsumerState<GradeScreen> {
  int _selectedGrade = 12;

  void _handleStartLearning() {
    ref.read(studentProvider.notifier).setGrade(_selectedGrade);
    final acceptedTerms = ref.read(studentProvider).acceptedTerms;
    if (!acceptedTerms) {
      context.push(AppRoutes.onboardingAgeTerms);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.chat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final acceptedTerms =
        ref.watch(studentProvider.select((s) => s.acceptedTerms));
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
                  Text('Select Your Class',
                      style: AppTypography.title1(context)),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    'Choose your current grade or form so Aqoonle tailors textbooks and answers to your level.',
                    style: AppTypography.subhead(context),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: AppSpacing.s12,
                        mainAxisSpacing: AppSpacing.s12,
                        childAspectRatio: 1.25,
                      ),
                      itemCount: 6,
                      itemBuilder: (context, index) {
                        final grade = index + 7;
                        final isSelected = _selectedGrade == grade;
                        final isSecondary = grade >= 9;

                        return IosCard(
                          padding: EdgeInsets.zero,
                          radius: AppSpacing.radiusCard,
                          backgroundColor: isSelected
                              ? AppColors.primary(context)
                              : AppColors.cardBackground(context),
                          borderSide: BorderSide(
                            color: isSelected
                                ? AppColors.primary(context)
                                : AppColors.separator(context),
                            width: isSelected ? 2.0 : 0.6,
                          ),
                          onTap: () => setState(() => _selectedGrade = grade),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isSecondary
                                    ? 'Form ${grade - 8}'
                                    : 'Class $grade',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? CupertinoColors.white
                                      : AppColors.label(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isSecondary ? 'Secondary' : 'Upper Primary',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isSelected
                                      ? CupertinoColors.white
                                          .withValues(alpha: 0.85)
                                      : AppColors.secondaryLabel(context),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  IosPrimaryButton(
                    label: acceptedTerms ? 'Save Grade' : 'Continue',
                    onPressed: _handleStartLearning,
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
              title: 'Class & Grade',
            ),
          ),
        ],
      ),
    );
  }
}
