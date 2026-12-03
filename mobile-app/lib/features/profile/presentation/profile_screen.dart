import 'package:flutter/cupertino.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);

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
                IosCard(
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.primary(context),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (student.name?.isNotEmpty ?? false)
                                ? student.name![0].toUpperCase()
                                : 'A',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(student.name ?? "Arday",
                                style: AppTypography.title2(context)),
                            const SizedBox(height: 2),
                            Text(
                              student.phone ?? "+252 61 •••••••",
                              style: AppTypography.footnote(context),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary(context)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill),
                              ),
                              child: Text(
                                "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'} · Fasal ${student.grade}",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                IosGroupedSection(
                  header: 'WAXBARASHADA',
                  children: [
                    _ProfileRow(
                      icon: CupertinoIcons.arrow_2_squarepath,
                      title: "Beddel Manhajka",
                      subtitle: student.curriculum == 'somaliland'
                          ? 'Somaliland'
                          : 'Somalia Federal',
                      onTap: () => context.push(AppRoutes.onboardingCurriculum),
                    ),
                    _ProfileRow(
                      icon: CupertinoIcons.number,
                      title: "Beddel Fasalka",
                      subtitle: "Fasal ${student.grade}",
                      onTap: () => context.push(AppRoutes.onboardingGrade),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s24),
                IosGroupedSection(
                  header: 'HABAYNTA APP-KA',
                  children: [
                    _ProfileRow(
                      icon: CupertinoIcons.globe,
                      title: "Luuqadda App-ka",
                      subtitle: "Af-Soomaali",
                      onTap: () {},
                    ),
                    _ProfileRow(
                      icon: CupertinoIcons.cloud_download,
                      title: "Buugaagta Offline-ka",
                      subtitle: "3 buug ayaa soo degsan",
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s24),
                IosGroupedSection(
                  header: 'AKOONKA',
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                      onPressed: () {
                        notifier.logout();
                        context.go(AppRoutes.login);
                      },
                      child: const Row(
                        children: [
                          Icon(CupertinoIcons.square_arrow_left,
                              size: 20, color: AppColors.warning),
                          SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              "Ka bax Akoonka (Sign Out)",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                      onPressed: () {
                        showCupertinoDialog<void>(
                          context: context,
                          builder: (ctx) => CupertinoAlertDialog(
                            title: const Text(
                                "Ma hubtaa inaad tirtirto akoonkaaga?"),
                            content: const Text(
                              "Dhammaan taariikhdaada waxbarasho, dhibcahaaga, iyo su'aalahaagii hore waa la tirtiri doonaa si aan dib loogu soo celin karin.",
                            ),
                            actions: [
                              CupertinoDialogAction(
                                child: const Text("Jooji"),
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                              CupertinoDialogAction(
                                isDestructiveAction: true,
                                child: const Text("Tirtir"),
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
                          Icon(CupertinoIcons.trash,
                              size: 20, color: AppColors.destructive),
                          SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              "Tirtir Akoonka (Delete Account)",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                semanticLabel: 'Dib u noqo',
                onPressed: () => context.pop(),
              ),
              title: 'Habaynta & Profile-ka',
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
      onPressed: onTap,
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
          Icon(CupertinoIcons.chevron_forward,
              size: 14, color: AppColors.secondaryLabel(context)),
        ],
      ),
    );
  }
}
