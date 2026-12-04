import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Edit Name'),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Your full name',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Save'),
            onPressed: () {
              ref.read(studentProvider.notifier).setName(controller.text);
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    final curriculumName =
        student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal';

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
                // Student Identity Card
                IosCard(
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.12),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.28),
                            width: 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              (student.name?.isNotEmpty ?? false)
                                  ? student.name![0].toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                color: CupertinoColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Text(
                        student.name ?? 'Student',
                        style: AppTypography.title2(context),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student.phone ?? student.email ?? '+252 61 •••••••',
                        style: AppTypography.footnote(context),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16,
                          vertical: 7,
                        ),
                        color: AppColors.background(context),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        minimumSize: const Size(44, 34),
                        onPressed: () => _showEditNameDialog(
                          context,
                          ref,
                          student.name ?? 'Student',
                        ),
                        child: Text(
                          'Edit Name',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),

                // Education & Curriculum
                IosGroupedSection(
                  header: 'EDUCATION',
                  children: [
                    _ProfileRow(
                      icon: CupertinoIcons.arrow_2_squarepath,
                      title: 'Change Curriculum',
                      subtitle: curriculumName,
                      onTap: () => context.push(AppRoutes.onboardingCurriculum),
                    ),
                    _ProfileRow(
                      icon: CupertinoIcons.number,
                      title: 'Change Grade',
                      subtitle: 'Grade ${student.grade}',
                      onTap: () => context.push(AppRoutes.onboardingGrade),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s24),

                // Account Sign Out (moved here from Settings)
                IosGroupedSection(
                  header: 'SESSION',
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        showCupertinoDialog<void>(
                          context: context,
                          builder: (ctx) => CupertinoAlertDialog(
                            title: const Text('Sign Out?'),
                            content: const Text(
                              'You will need to verify with WhatsApp or Google to sign back in.',
                            ),
                            actions: [
                              CupertinoDialogAction(
                                child: const Text('Cancel'),
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                              CupertinoDialogAction(
                                isDestructiveAction: true,
                                child: const Text('Sign Out'),
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  notifier.logout();
                                  context.go(AppRoutes.login);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Row(
                        children: [
                          Icon(
                            CupertinoIcons.square_arrow_left,
                            size: 20,
                            color: AppColors.destructive,
                          ),
                          SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              'Sign Out',
                              style: TextStyle(
                                fontSize: 16,
                                color: AppColors.destructive,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                semanticLabel: 'Back',
                onPressed: () => context.pop(),
              ),
              title: 'Profile',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary(context)),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, color: AppColors.label(context)),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: AppTypography.footnote(context),
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 14,
            color: AppColors.secondaryLabel(context),
          ),
        ],
      ),
    );
  }
}
