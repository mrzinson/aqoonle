import 'package:flutter/cupertino.dart';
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

    return Container(
      padding:
          const EdgeInsets.only(top: AppSpacing.s12, bottom: AppSpacing.s32),
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheet)),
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
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Padding(
              padding: AppSpacing.screenPadding,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Habaynta AI-ga & Maaddada",
                      style: AppTypography.title2(context)),
                  CupertinoButton(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    color: AppColors.background(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minimumSize: const Size(44, 34),
                    child: Text(
                      "Xir",
                      style: TextStyle(
                        color: AppColors.primary(context),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Padding(
              padding: AppSpacing.screenPadding,
              child: IosCard(
                backgroundColor: AppColors.background(context),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Buugaagta Manhajka oo Qura",
                              style: AppTypography.headline(context)),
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
                      activeTrackColor: AppColors.primary(context),
                      onChanged: notifier.toggleTextbooksOnly,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s20),
            Padding(
              padding: AppSpacing.screenPadding,
              child: Text("Dooro Maaddada (Subject Focus)",
                  style: AppTypography.headline(context)),
            ),
            const SizedBox(height: AppSpacing.s12),
            SizedBox(
              height: 40,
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    color: isSelected
                        ? AppColors.primary(context)
                        : AppColors.background(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minimumSize: const Size(44, 38),
                    onPressed: () => notifier.setActiveSubject(subject),
                    child: Text(
                      subject,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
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
                    Icon(CupertinoIcons.book_fill,
                        color: AppColors.primary(context), size: 20),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'} · Fasal ${student.grade}",
                        style: AppTypography.callout(context),
                      ),
                    ),
                    Text("Manhajkaaga", style: AppTypography.caption(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
