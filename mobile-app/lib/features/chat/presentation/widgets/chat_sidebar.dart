import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';

class ChatSidebar extends ConsumerWidget {
  final VoidCallback onNewChat;
  final VoidCallback onClose;

  const ChatSidebar({
    super.key,
    required this.onNewChat,
    required this.onClose,
  });

  static const List<String> dummyThreads = [
    "Sidee wadnuhu dhiigga u wareejiyaa?",
    "Formula-yada Newton ee Dhaqdhaqaaqa",
    "Imtixaanka Qaranka 2023 Biology G12",
    "Jawaabaha Buugga Kiimikada Bogga 88",
    "Xeerarka Tarbiyada & Aadaabta Islaamka",
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final width = MediaQuery.of(context).size.width * 0.82;

    return Container(
      width: width.clamp(280.0, 340.0),
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        border: Border(
          right: BorderSide(color: AppColors.separator(context), width: 0.6),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Student Header
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary(context).withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (student.name?.isNotEmpty ?? false)
                            ? student.name![0].toUpperCase()
                            : 'A',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary(context),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student.name ?? "Arday",
                            style: AppTypography.headline(context)),
                        const SizedBox(height: AppSpacing.s4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary(context)
                                .withValues(alpha: 0.12),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: Text(
                            "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia'} · Fasal ${student.grade}",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                    onPressed: onClose,
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: AppColors.tertiaryLabel(context),
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // Start New Chat Pill Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: SizedBox(
                width: double.infinity,
                child: IosPrimaryButton(
                  label: "Wadahadal Cusub",
                  icon: CupertinoIcons.plus,
                  onPressed: () {
                    onClose();
                    onNewChat();
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s20),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Text(
                "WADAHADALLADII HORE",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryLabel(context),
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s8),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                itemCount: dummyThreads.length,
                itemBuilder: (context, index) {
                  final title = dummyThreads[index];
                  final isCurrent = index == 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: AppSpacing.s12,
                      ),
                      color: isCurrent ? AppColors.background(context) : null,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusMedium),
                      onPressed: onClose,
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.chat_bubble_2_fill,
                            size: 16,
                            color: isCurrent
                                ? AppColors.primary(context)
                                : AppColors.secondaryLabel(context),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: AppColors.label(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Container(height: 0.5, color: AppColors.separator(context)),

            _SidebarNavLink(
              icon: CupertinoIcons.book_fill,
              label: "Maktabadda Buugaagta",
              onTap: () {
                onClose();
                context.push(AppRoutes.library);
              },
            ),
            _SidebarNavLink(
              icon: CupertinoIcons.doc_text_fill,
              label: "Imtixaanaadkii Hore",
              onTap: () {
                onClose();
                context.push(AppRoutes.exams);
              },
            ),
            _SidebarNavLink(
              icon: CupertinoIcons.settings_solid,
              label: "Habaynta & Profile-ka",
              onTap: () {
                onClose();
                context.push(AppRoutes.profile);
              },
            ),
            const SizedBox(height: AppSpacing.s8),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SidebarNavLink({
    required this.icon,
    required this.label,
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
          Icon(icon, size: 19, color: AppColors.primary(context)),
          const SizedBox(width: AppSpacing.s12),
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.label(context),
            ),
          ),
          const Spacer(),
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
