import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class GradeScreen extends ConsumerStatefulWidget {
  const GradeScreen({super.key});

  @override
  ConsumerState<GradeScreen> createState() => _GradeScreenState();
}

class _GradeScreenState extends ConsumerState<GradeScreen> {
  int _selectedGrade = 12;

  void _handleStartLearning() {
    ref.read(studentProvider.notifier).setGrade(_selectedGrade);
    context.go(AppRoutes.chat); // Navigate straight to Home (Chat)!
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: "Dib",
        middle: Text("Dooro Fasalkaaga", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.s24),
              Text("Fasalkee dhigataa?", style: AppTypography.title1(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                "Dooro fasalka aad hadda ku jirto si AI-gu ugu saleeyo heerkaaga waxbarasho.",
                style: AppTypography.subhead(context),
              ),
              const SizedBox(height: AppSpacing.s24),

              // Grade Grid
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: AppSpacing.s12,
                    mainAxisSpacing: AppSpacing.s12,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    final grade = index + 1;
                    final isSelected = _selectedGrade == grade;
                    final isSecondary = grade >= 9;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedGrade = grade;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary(context) : AppColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                          border: Border.all(
                            color: isSelected ? AppColors.primary(context) : AppColors.separator(context),
                            width: isSelected ? 2.0 : 0.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Fasal $grade",
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? CupertinoColors.white : AppColors.label(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isSecondary ? "Form ${grade - 8}" : "Dhexe",
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected ? CupertinoColors.white.withOpacity(0.85) : AppColors.secondaryLabel(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Start Learning Button
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                color: AppColors.primary(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                onPressed: _handleStartLearning,
                child: const Text(
                  "Bilaaw Waxbarashada",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: CupertinoColors.white),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
          ),
        ),
      ),
    );
  }
}
