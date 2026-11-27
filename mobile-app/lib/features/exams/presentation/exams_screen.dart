import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class ExamsScreen extends ConsumerStatefulWidget {
  const ExamsScreen({super.key});

  @override
  ConsumerState<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends ConsumerState<ExamsScreen> {
  int _selectedYear = 2024;

  static const List<int> years = [2024, 2023, 2022, 2021, 2020];

  static const List<Map<String, dynamic>> examSubjects = [
    {"subject": "Bayooloji", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Fiisigis", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Kiimiko", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Xisaab", "questions": 50, "duration": 75, "verified": true},
    {"subject": "Af-Soomaali", "questions": 50, "duration": 60, "verified": true},
    {"subject": "English", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Taariikh", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Juqraafi", "questions": 50, "duration": 60, "verified": true},
    {"subject": "Tarbiyo", "questions": 50, "duration": 60, "verified": true},
  ];

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: "Chat",
        middle: Text("Imtixaanaadkii Hore", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            const SizedBox(height: AppSpacing.s16),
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

            // Year selector
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: years.length,
                separatorBuilder: (context, index) => const SizedBox(width: AppSpacing.s8),
                itemBuilder: (context, index) {
                  final year = years[index];
                  final isSelected = _selectedYear == year;
                  return CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    color: isSelected ? AppColors.primary(context) : AppColors.cardBackground(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minSize: 36,
                    onPressed: () {
                      setState(() {
                        _selectedYear = year;
                      });
                    },
                    child: Text(
                      "$year",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? CupertinoColors.white : AppColors.label(context),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.s20),

            // Exam Subjects Inset List
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.separator(context), width: 0.5),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: examSubjects.length,
                separatorBuilder: (context, index) => Container(
                  height: 0.5,
                  color: AppColors.separator(context),
                  margin: const EdgeInsets.only(left: AppSpacing.s16),
                ),
                itemBuilder: (context, index) {
                  final exam = examSubjects[index];
                  return CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                    onPressed: () {
                      // Launch quiz session
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primary(context).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(CupertinoIcons.doc_text_fill, color: AppColors.primary(context), size: 20),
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
                                  const SizedBox(width: AppSpacing.s6),
                                  Icon(CupertinoIcons.checkmark_seal_fill, size: 14, color: AppColors.primary(context)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${exam["questions"]} su'aalood · ${_selectedYear} · ${exam["duration"]} daqiiqo",
                                style: AppTypography.caption(context),
                              ),
                            ],
                          ),
                        ),
                        Icon(CupertinoIcons.chevron_forward, size: 16, color: AppColors.secondaryLabel(context)),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.s40),
          ],
        ),
      ),
    );
  }
}
