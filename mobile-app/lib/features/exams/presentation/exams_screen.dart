import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class ExamsScreen extends ConsumerStatefulWidget {
  const ExamsScreen({super.key});

  @override
  ConsumerState<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends ConsumerState<ExamsScreen> {
  int _selectedYear = 2024;

  static const List<int> years = [2024, 2023, 2022, 2021, 2020];

  static const List<Map<String, dynamic>> examSubjects = [
    {"subject": "Bayooloji", "questions": 50, "duration": 60},
    {"subject": "Fiisigis", "questions": 50, "duration": 60},
    {"subject": "Kiimiko", "questions": 50, "duration": 60},
    {"subject": "Xisaab", "questions": 50, "duration": 75},
    {"subject": "Af-Soomaali", "questions": 50, "duration": 60},
    {"subject": "English", "questions": 50, "duration": 60},
    {"subject": "Taariikh", "questions": 50, "duration": 60},
    {"subject": "Juqraafi", "questions": 50, "duration": 60},
    {"subject": "Tarbiyo", "questions": 50, "duration": 60},
  ];

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s40,
              ),
              children: [
                Text(
                  "Imtixaanaadka Shahaadiga ee ${student.curriculum == 'somaliland' ? 'Somaliland' : 'Dawladda Federaalka'}",
                  style: AppTypography.title2(context),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  "Dooro sanadka iyo maaddada aad doonayso inaad ku tababarato.",
                  style: AppTypography.subhead(context),
                ),
                const SizedBox(height: AppSpacing.s16),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: years.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.s8),
                    itemBuilder: (context, index) {
                      final year = years[index];
                      final isSelected = _selectedYear == year;
                      return CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s16),
                        color: isSelected
                            ? AppColors.primary(context)
                            : AppColors.cardBackground(context),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        minimumSize: const Size(44, 36),
                        onPressed: () => setState(() => _selectedYear = year),
                        child: Text(
                          "$year",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? CupertinoColors.white
                                : AppColors.label(context),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                IosGroupedSection(
                  children: examSubjects.map((exam) {
                    return CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                      onPressed: () {},
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: ShapeDecoration(
                              color: AppColors.primary(context)
                                  .withValues(alpha: 0.12),
                              shape: AppSpacing.continuousShape(
                                  AppSpacing.radiusSmall),
                            ),
                            child: Icon(
                              CupertinoIcons.doc_text_fill,
                              color: AppColors.primary(context),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      exam["subject"] as String,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.label(context),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.s8),
                                    Icon(
                                      CupertinoIcons.checkmark_seal_fill,
                                      size: 14,
                                      color: AppColors.primary(context),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "${exam["questions"]} su'aalood · $_selectedYear · ${exam["duration"]} daqiiqo",
                                  style: AppTypography.caption(context),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            CupertinoIcons.chevron_forward,
                            size: 16,
                            color: AppColors.secondaryLabel(context),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.back,
                semanticLabel: 'Dib u noqo',
                onPressed: () => context.pop(),
              ),
              title: 'Imtixaanaadkii Hore',
            ),
          ),
        ],
      ),
    );
  }
}
