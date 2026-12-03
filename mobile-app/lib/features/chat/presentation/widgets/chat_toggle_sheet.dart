import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class ChatToggleSheet extends ConsumerStatefulWidget {
  const ChatToggleSheet({super.key});

  @override
  ConsumerState<ChatToggleSheet> createState() => _ChatToggleSheetState();
}

class _ChatToggleSheetState extends ConsumerState<ChatToggleSheet> {
  double _dragOffset = 0.0;

  static const List<String> subjects = [
    "All Subjects",
    "Biology",
    "Chemistry",
    "Physics",
    "Mathematics",
    "History",
    "Geography",
    "Somali",
    "English",
    "Islamic Studies",
  ];

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    final next = (_dragOffset + details.delta.dy).clamp(0.0, 320.0);
    setState(() => _dragOffset = next);
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 80 || velocity > 450) {
      Navigator.of(context).pop();
    } else {
      setState(() => _dragOffset = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final strings = AppStrings(student.language);
    final accent = AppColors.primary(context);

    return GestureDetector(
      onVerticalDragUpdate: _handleVerticalDragUpdate,
      onVerticalDragEnd: _handleVerticalDragEnd,
      child: AnimatedContainer(
        duration: _dragOffset == 0.0
            ? const Duration(milliseconds: 220)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dragOffset, 0),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheet),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.only(
                top: AppSpacing.s12,
                bottom: AppSpacing.s24,
              ),
              decoration: BoxDecoration(
                color: AppColors.background(context).withValues(alpha: 0.94),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusSheet),
                ),
                border: Border(
                  top: BorderSide(
                      color: AppColors.glassBorder(context), width: 0.6),
                ),
              ),
              child: SafeArea(
                top: false,
                child: DefaultTextStyle(
                  style: AppTypography.body(context).copyWith(
                    decoration: TextDecoration.none,
                  ),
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
                      const SizedBox(height: AppSpacing.s12),
                      Padding(
                        padding: AppSpacing.screenPadding,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.preferences,
                                style: AppTypography.title2(context),
                              ),
                            ),
                            IosGlassCircleButton(
                              icon: CupertinoIcons.xmark,
                              size: 36,
                              semanticLabel: 'Xir',
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      Padding(
                        padding: AppSpacing.screenPadding,
                        child: IosGroupedSection(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      strings.textbooksOnly,
                                      style: AppTypography.callout(context),
                                    ),
                                  ),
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
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    strings.curriculum,
                                    style: AppTypography.callout(context),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Text(
                                      "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'} · ${strings.gradeWord} ${student.grade}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: AppTypography.subhead(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s20),
                      Padding(
                        padding: AppSpacing.screenPadding,
                        child: Text(
                          strings.subject,
                          style: AppTypography.headline(context)
                              .copyWith(fontSize: 16),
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
                                horizontal: AppSpacing.s16,
                              ),
                              color: isSelected
                                  ? accent
                                  : AppColors.cardBackground(context),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
