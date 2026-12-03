import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/ios_buttons.dart';

class ChatSidebar extends ConsumerWidget {
  final VoidCallback onNewChat;
  final VoidCallback onClose;
  final double width;

  const ChatSidebar({
    super.key,
    required this.onNewChat,
    required this.onClose,
    required this.width,
  });

  static const List<Map<String, String>> _recentThreads = [
    {"title": "Sidee wadnuhu dhiigga u wareejiyaa?", "subject": "Bayooloji"},
    {"title": "Formula-yada Newton ee Dhaqdhaqaaqa", "subject": "Fiisigis"},
    {"title": "Imtixaanka Qaranka 2023 Biology G12", "subject": "Imtixaan"},
    {"title": "Jawaabaha Buugga Kiimikada Bogga 88", "subject": "Kiimiko"},
    {"title": "Xeerarka Tarbiyada & Aadaabta Islaamka", "subject": "Tarbiyo"},
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final accent = AppColors.primary(context);

    // Deep, glossy obsidian dark surface regardless of light/dark mode for striking contrast
    const surfaceTop = Color(0xFF07070A);
    const surfaceBottom = Color(0xFF101016);

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(right: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          width: width,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [surfaceTop, surfaceBottom],
            ),
            border: Border(
              right: BorderSide(
                color: CupertinoColors.white.withValues(alpha: 0.14),
                width: 0.7,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withValues(alpha: 0.65),
                blurRadius: 32,
                offset: const Offset(8, 0),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle glossy ambient accent glow at the top-left
              Positioned(
                top: -60,
                left: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: 0.22),
                          accent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Student Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        AppSpacing.s16,
                        AppSpacing.s12,
                        AppSpacing.s12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accent,
                                  accent.withValues(alpha: 0.7),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.45),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                (student.name?.isNotEmpty ?? false)
                                    ? student.name![0].toUpperCase()
                                    : 'A',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  student.name ?? "Arday",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: CupertinoColors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.white
                                        .withValues(alpha: 0.09),
                                    borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill),
                                    border: Border.all(
                                      color: CupertinoColors.white
                                          .withValues(alpha: 0.14),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Text(
                                    "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia'} · Fasal ${student.grade}",
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(38, 38),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onClose();
                            },
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: CupertinoColors.white
                                    .withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: CupertinoColors.white
                                      .withValues(alpha: 0.12),
                                  width: 0.5,
                                ),
                              ),
                              child: Icon(
                                CupertinoIcons.xmark,
                                color: CupertinoColors.white
                                    .withValues(alpha: 0.75),
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Primary New Chat Pill Button
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16),
                      child: Text(
                        "WADAHADALLADII HORE",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: CupertinoColors.white.withValues(alpha: 0.45),
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),

                    // Recent Chat Threads
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12),
                        itemCount: _recentThreads.length,
                        itemBuilder: (context, index) {
                          final item = _recentThreads[index];
                          final isCurrent = index == 0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s12,
                                vertical: 10,
                              ),
                              color: isCurrent
                                  ? CupertinoColors.white
                                      .withValues(alpha: 0.08)
                                  : null,
                              borderRadius: BorderRadius.circular(14),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                onClose();
                              },
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? accent.withValues(alpha: 0.18)
                                          : CupertinoColors.white
                                              .withValues(alpha: 0.06),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.chat_bubble_2_fill,
                                      size: 14,
                                      color: isCurrent
                                          ? accent
                                          : CupertinoColors.white
                                              .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item["title"]!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: isCurrent
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                            color: isCurrent
                                                ? CupertinoColors.white
                                                : CupertinoColors.white
                                                    .withValues(alpha: 0.82),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item["subject"]!,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: CupertinoColors.white
                                                .withValues(alpha: 0.42),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Glossy Navigation Cards Footer
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s12,
                        AppSpacing.s8,
                        AppSpacing.s12,
                        AppSpacing.s12,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: CupertinoColors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                CupertinoColors.white.withValues(alpha: 0.10),
                            width: 0.6,
                          ),
                        ),
                        child: Column(
                          children: [
                            _SidebarNavLink(
                              icon: CupertinoIcons.book_fill,
                              label: "Maktabadda Buugaagta",
                              accent: accent,
                              onTap: () {
                                onClose();
                                context.push(AppRoutes.library);
                              },
                            ),
                            Container(
                              height: 0.5,
                              margin: const EdgeInsets.only(left: 46),
                              color:
                                  CupertinoColors.white.withValues(alpha: 0.08),
                            ),
                            _SidebarNavLink(
                              icon: CupertinoIcons.doc_text_fill,
                              label: "Imtixaanaadkii Hore",
                              accent: accent,
                              onTap: () {
                                onClose();
                                context.push(AppRoutes.exams);
                              },
                            ),
                            Container(
                              height: 0.5,
                              margin: const EdgeInsets.only(left: 46),
                              color:
                                  CupertinoColors.white.withValues(alpha: 0.08),
                            ),
                            _SidebarNavLink(
                              icon: CupertinoIcons.settings_solid,
                              label: "Habaynta & Profile-ka",
                              accent: accent,
                              onTap: () {
                                onClose();
                                context.push(AppRoutes.profile);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _SidebarNavLink({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: 11,
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: accent),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: CupertinoColors.white.withValues(alpha: 0.92),
              ),
            ),
          ),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 14,
            color: CupertinoColors.white.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
