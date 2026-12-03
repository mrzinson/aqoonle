import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class ChatToggleSheet extends ConsumerWidget {
  const ChatToggleSheet({super.key});

  static const List<String> subjects = [
    "Dhammaan",
    "Bayooloji",
    "Kiimiko",
    "Fiisigis",
    "Xisaab",
    "Taariikh",
    "Juqraafi",
    "Af-Soomaali",
    "English",
    "Tarbiyo",
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.only(
              top: AppSpacing.s12, bottom: AppSpacing.s24),
          decoration: BoxDecoration(
            color: AppColors.cardBackground(context).withValues(alpha: 0.94),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusSheet)),
            border: Border(
              top:
                  BorderSide(color: AppColors.glassBorder(context), width: 0.6),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.separator(context),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Habaynta AI-ga & Maaddada",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title2(context),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        color: AppColors.background(context),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        minimumSize: const Size(44, 34),
                        child: Text(
                          "Xir",
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: IosCard(
                    backgroundColor: AppColors.background(context),
                    borderSide: BorderSide(
                      color: student.textbooksOnly
                          ? accent.withValues(alpha: 0.35)
                          : AppColors.separator(context),
                      width: 0.8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: ShapeDecoration(
                            color: accent.withValues(alpha: 0.14),
                            shape: AppSpacing.continuousShape(
                                AppSpacing.radiusSmall),
                          ),
                          child: Icon(
                            CupertinoIcons.book_circle_fill,
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Buugaagta Manhajka oo Qura",
                                style: AppTypography.headline(context)
                                    .copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: AppSpacing.s4),
                              Text(
                                student.textbooksOnly
                                    ? "AI-gu wuxuu kaliya wax ka soo baarayaa buugaagtaada rasmiga ah."
                                    : "Haddii buugaagta laga waayo, AI-gu internetka ayuu ka baari doonaa.",
                                style: AppTypography.footnote(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        CupertinoSwitch(
                          value: student.textbooksOnly,
                          activeTrackColor: accent,
                          onChanged: (val) {
                            HapticFeedback.selectionClick();
                            notifier.toggleTextbooksOnly(val);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: Text(
                    "Dooro Maaddada (Subject Focus)",
                    style:
                        AppTypography.headline(context).copyWith(fontSize: 16),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: AppSpacing.screenPadding,
                    itemCount: subjects.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.s8),
                    itemBuilder: (context, index) {
                      final subject = subjects[index];
                      final isSelected = student.activeSubject == subject;
                      return CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s16),
                        color:
                            isSelected ? accent : AppColors.background(context),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        minimumSize: const Size(44, 38),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          notifier.setActiveSubject(subject);
                        },
                        child: Text(
                          subject,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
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
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: IosCard(
                    backgroundColor: AppColors.background(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.book_fill, color: accent, size: 20),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Text(
                            "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'} · Fasal ${student.grade}",
                            style: AppTypography.callout(context),
                          ),
                        ),
                        Text("Manhajkaaga",
                            style: AppTypography.caption(context)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
