import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: "Chat",
        middle: Text("Habaynta & Profile-ka", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            const SizedBox(height: AppSpacing.s20),

            // Profile Header Card
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.separator(context), width: 0.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primary(context),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (student.name?.isNotEmpty ?? false) ? student.name![0].toUpperCase() : 'A',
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
                        Text(student.name ?? "Arday", style: AppTypography.title2(context)),
                        const SizedBox(height: 2),
                        Text(student.phone ?? "+252 61 •••••••", style: AppTypography.footnote(context)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary(context).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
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

            // Section 1: Waxbarashada & Manhajka
            Text("WAXBARASHADA", style: AppTypography.footnote(context)),
            const SizedBox(height: AppSpacing.s8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.separator(context), width: 0.5),
              ),
              child: Column(
                children: [
                  _ProfileRow(
                    icon: CupertinoIcons.arrow_2_squarepath,
                    title: "Beddel Manhajka",
                    subtitle: student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal',
                    onTap: () => context.push(AppRoutes.onboardingCurriculum),
                  ),
                  _Divider(),
                  _ProfileRow(
                    icon: CupertinoIcons.number,
                    title: "Beddel Fasalka",
                    subtitle: "Fasal ${student.grade}",
                    onTap: () => context.push(AppRoutes.onboardingGrade),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // Section 2: App Settings
            Text("HABAYNTA APP-KA", style: AppTypography.footnote(context)),
            const SizedBox(height: AppSpacing.s8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.separator(context), width: 0.5),
              ),
              child: Column(
                children: [
                  _ProfileRow(
                    icon: CupertinoIcons.globe,
                    title: "Luuqadda App-ka",
                    subtitle: "Af-Soomaali",
                    onTap: () {},
                  ),
                  _Divider(),
                  _ProfileRow(
                    icon: CupertinoIcons.cloud_download,
                    title: "Buugaagta Offline-ka",
                    subtitle: "3 buug ayaa soo degsan",
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // Section 3: Legal & Account Actions
            Text("AKOONKA", style: AppTypography.footnote(context)),
            const SizedBox(height: AppSpacing.s8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.separator(context), width: 0.5),
              ),
              child: Column(
                children: [
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s14),
                    onPressed: () {
                      notifier.logout();
                      context.go(AppRoutes.login);
                    },
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.square_arrow_left, size: 20, color: AppColors.warning),
                        const SizedBox(width: AppSpacing.s12),
                        const Text(
                          "Ka bax Akoonka (Sign Out)",
                          style: TextStyle(fontSize: 16, color: AppColors.warning, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  _Divider(),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s14),
                    onPressed: () {
                      // Apple Store compliance mandatory account deletion dialog
                      showCupertinoDialog(
                        context: context,
                        builder: (ctx) => CupertinoAlertDialog(
                          title: const Text("Ma hubtaa inaad tirtirto akoonkaaga?"),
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
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.trash, size: 20, color: AppColors.destructive),
                        const SizedBox(width: AppSpacing.s12),
                        const Text(
                          "Tirtir Akoonka (Delete Account)",
                          style: TextStyle(fontSize: 16, color: AppColors.destructive, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s40),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
      onPressed: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.label(context)),
          const SizedBox(width: AppSpacing.s12),
          Text(title, style: TextStyle(fontSize: 16, color: AppColors.label(context))),
          const Spacer(),
          Text(subtitle, style: AppTypography.footnote(context)),
          const SizedBox(width: AppSpacing.s4),
          Icon(CupertinoIcons.chevron_forward, size: 14, color: AppColors.secondaryLabel(context)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      color: AppColors.separator(context),
      margin: const EdgeInsets.only(left: 48),
    );
  }
}
