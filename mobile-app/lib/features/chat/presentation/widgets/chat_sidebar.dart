import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/auth_api_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../data/chat_api_service.dart';

class ChatSidebar extends ConsumerStatefulWidget {
  final VoidCallback onNewChat;
  final VoidCallback onClose;
  final ValueChanged<ChatThreadSummary>? onSelectThread;
  final double width;

  const ChatSidebar({
    super.key,
    required this.onNewChat,
    required this.onClose,
    this.onSelectThread,
    required this.width,
  });

  @override
  ConsumerState<ChatSidebar> createState() => _ChatSidebarState();
}

class _ChatSidebarState extends ConsumerState<ChatSidebar> {
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  Future<void> _showThreadOverflowMenu({
    required BuildContext itemContext,
    required ChatThreadSummary thread,
  }) async {
    HapticFeedback.mediumImpact();
    final box = itemContext.findRenderObject() as RenderBox?;
    final offset = box?.localToGlobal(Offset.zero) ?? const Offset(24, 240);
    final size = box?.size ?? const Size(240, 40);
    final screenHeight = MediaQuery.of(context).size.height;
    final top = (offset.dy + size.height + 4).clamp(80.0, screenHeight - 140);

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Xir liiska',
      barrierColor: CupertinoColors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 210),
      pageBuilder: (dialogCtx, animation, _) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.of(dialogCtx).pop(),
                behavior: HitTestBehavior.translucent,
              ),
            ),
            Positioned(
              top: top,
              left: AppSpacing.s16,
              child: FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
                  alignment: Alignment.topLeft,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: Container(
                        width: 216,
                        decoration: BoxDecoration(
                          color: const Color(0xD918181D),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                CupertinoColors.white.withValues(alpha: 0.16),
                            width: 0.7,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  CupertinoColors.black.withValues(alpha: 0.45),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: DefaultTextStyle(
                          style: AppTypography.body(context).copyWith(
                            decoration: TextDecoration.none,
                            color: CupertinoColors.white,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ThreadActionRow(
                                icon: CupertinoIcons.pencil,
                                label: 'Magaca Beddel (Rename)',
                                color: CupertinoColors.white,
                                onTap: () {
                                  Navigator.of(dialogCtx).pop();
                                  _showRenameDialog(thread);
                                },
                              ),
                              Container(
                                height: 0.5,
                                color: CupertinoColors.white
                                    .withValues(alpha: 0.12),
                              ),
                              _ThreadActionRow(
                                icon: CupertinoIcons.trash,
                                label: 'Tirtir (Delete)',
                                color: AppColors.destructive,
                                onTap: () {
                                  Navigator.of(dialogCtx).pop();
                                  ref
                                      .read(studentProvider.notifier)
                                      .deleteThread(thread.id);
                                  final parsedId = int.tryParse(thread.id);
                                  if (AuthApiService.isConfigured &&
                                      parsedId != null) {
                                    ChatApiService.instance
                                        .deleteThread(parsedId);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showRenameDialog(ChatThreadSummary thread) async {
    final controller = TextEditingController(text: thread.title);
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Magaca Wadahadalka Beddel'),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Qor magaca cusub...',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Jooji'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Kaydi'),
            onPressed: () {
              final nextTitle = controller.text.trim();
              if (nextTitle.isNotEmpty) {
                ref
                    .read(studentProvider.notifier)
                    .renameThread(thread.id, nextTitle);
                final parsedId = int.tryParse(thread.id);
                if (AuthApiService.isConfigured && parsedId != null) {
                  ChatApiService.instance.renameThread(parsedId, nextTitle);
                }
              }
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final strings = AppStrings(student.language);
    final accent = AppColors.primary(context);

    final filteredThreads = _searchQuery.trim().isEmpty
        ? student.threads
        : student.threads
            .where(
              (t) => t.title
                  .toLowerCase()
                  .contains(_searchQuery.trim().toLowerCase()),
            )
            .toList();

    final isDark = AppColors.isDark(context);
    final labelColor = AppColors.label(context);
    final secondaryColor = AppColors.secondaryLabel(context);
    final highlightColor = isDark
        ? CupertinoColors.white.withValues(alpha: 0.09)
        : CupertinoColors.black.withValues(alpha: 0.06);

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(right: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          width: widget.width,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF09090C), Color(0xFF121217)]
                  : const [Color(0xFFF9F9FB), Color(0xFFF2F2F7)],
            ),
            border: Border(
              right: BorderSide(
                color: isDark
                    ? CupertinoColors.white.withValues(alpha: 0.14)
                    : CupertinoColors.black.withValues(alpha: 0.08),
                width: 0.7,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withValues(
                  alpha: isDark ? 0.60 : 0.14,
                ),
                blurRadius: 28,
                offset: const Offset(6, 0),
              ),
            ],
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Collapsible Header + Actions (hidden smoothly when Search is active)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _showSearch ? 0.0 : 1.0,
                        child: _showSearch
                            ? const SizedBox(width: double.infinity, height: 0)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.s16,
                                      AppSpacing.s16,
                                      AppSpacing.s12,
                                      AppSpacing.s12,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              widget.onClose();
                                              context.push(AppRoutes.profile);
                                            },
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 46,
                                                  height: 46,
                                                  padding:
                                                      const EdgeInsets.all(3),
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: isDark
                                                        ? CupertinoColors.white
                                                            .withValues(
                                                                alpha: 0.08)
                                                        : CupertinoColors.black
                                                            .withValues(
                                                                alpha: 0.05),
                                                    border: Border.all(
                                                      color: isDark
                                                          ? CupertinoColors
                                                              .white
                                                              .withValues(
                                                                  alpha: 0.18)
                                                          : CupertinoColors
                                                              .black
                                                              .withValues(
                                                                  alpha: 0.10),
                                                      width: 0.8,
                                                    ),
                                                  ),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: accent,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        (student.name
                                                                    ?.isNotEmpty ??
                                                                false)
                                                            ? student.name![0]
                                                                .toUpperCase()
                                                            : 'A',
                                                        style: const TextStyle(
                                                          fontSize: 18,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: CupertinoColors
                                                              .white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                    width: AppSpacing.s12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        student.name ?? "Arday",
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 16.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: labelColor,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia'} · ${student.gradeLabel}",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: secondaryColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.s8),
                                        IosGlassCircleButton(
                                          icon: CupertinoIcons.xmark,
                                          size: 40,
                                          iconColor: labelColor,
                                          semanticLabel: 'Xir liiska',
                                          onPressed: widget.onClose,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.s12),
                                    child: Column(
                                      children: [
                                        _SidebarActionRow(
                                          icon: CupertinoIcons.plus_bubble,
                                          label: strings.newChat,
                                          isHighlighted: true,
                                          accent: accent,
                                          onTap: () {
                                            widget.onClose();
                                            widget.onNewChat();
                                          },
                                        ),
                                        const SizedBox(height: 4),
                                        _SidebarActionRow(
                                          icon: CupertinoIcons.search,
                                          label: strings.searchChats,
                                          isHighlighted: _showSearch,
                                          accent: accent,
                                          onTap: _toggleSearch,
                                        ),
                                        const SizedBox(height: 4),
                                        _SidebarActionRow(
                                          icon: CupertinoIcons.doc_text_search,
                                          label: 'AI Exam Generator',
                                          badge: 'NEW',
                                          isHighlighted: false,
                                          accent: accent,
                                          onTap: () {
                                            widget.onClose();
                                            context.push(AppRoutes.aiExam);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    // 2. Liquid Pull-Down Search Bar
                    AnimatedSize(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      child: _showSearch
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.s12,
                                AppSpacing.s16,
                                AppSpacing.s12,
                                AppSpacing.s4,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: CupertinoSearchTextField(
                                      controller: _searchController,
                                      autofocus: true,
                                      placeholder:
                                          strings.searchChatsPlaceholder,
                                      style: TextStyle(
                                          color: labelColor, fontSize: 14),
                                      placeholderStyle: TextStyle(
                                        color: secondaryColor,
                                        fontSize: 14,
                                      ),
                                      backgroundColor: highlightColor,
                                      borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusPill),
                                      onChanged: (val) =>
                                          setState(() => _searchQuery = val),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                    minimumSize: const Size(44, 36),
                                    onPressed: _toggleSearch,
                                    child: Text(
                                      'Xir',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: AppSpacing.s12),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16),
                      child: Text(
                        strings.recentChats,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: secondaryColor,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),

                    // 3. Pull-down enabled Chat History List
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (!_showSearch &&
                              notification is ScrollUpdateNotification &&
                              notification.metrics.pixels < -38) {
                            _toggleSearch();
                          }
                          return false;
                        },
                        child: filteredThreads.isEmpty
                            ? ListView(
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                padding:
                                    const EdgeInsets.only(top: 40, bottom: 180),
                                children: [
                                  Center(
                                    child: Text(
                                      _searchQuery.isEmpty
                                          ? 'Wadahadal ma jiro'
                                          : 'Waxba lagama helin "$_searchQuery"',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: secondaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.s12,
                                  0,
                                  AppSpacing.s12,
                                  172,
                                ),
                                itemCount: filteredThreads.length,
                                itemBuilder: (context, index) {
                                  final thread = filteredThreads[index];
                                  final isActive =
                                      thread.id == student.activeThreadId;
                                  return Builder(
                                    builder: (itemContext) => GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        if (widget.onSelectThread != null) {
                                          widget.onSelectThread!(thread);
                                        } else {
                                          ref
                                              .read(studentProvider.notifier)
                                              .selectThread(thread.id);
                                          widget.onClose();
                                        }
                                      },
                                      onLongPress: () =>
                                          _showThreadOverflowMenu(
                                        itemContext: itemContext,
                                        thread: thread,
                                      ),
                                      child: Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 2),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.s12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? highlightColor
                                              : CupertinoColors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          thread.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: isActive
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                            color: isActive
                                                ? labelColor
                                                : labelColor.withValues(
                                                    alpha: 0.78),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),

                // 4. Frosted Blur + Soft Shadow Bottom Navigation Footer
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IgnorePointer(
                        child: Container(
                          height: 28,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                (isDark
                                        ? const Color(0xFF121217)
                                        : const Color(0xFFF2F2F7))
                                    .withValues(alpha: 0.0),
                                (isDark
                                        ? const Color(0xFF121217)
                                        : const Color(0xFFF2F2F7))
                                    .withValues(alpha: 0.85),
                              ],
                            ),
                          ),
                        ),
                      ),
                      ClipRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Container(
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? const Color(0xFF101015)
                                      : const Color(0xFFF4F4F8))
                                  .withValues(alpha: 0.86),
                              border: Border(
                                top: BorderSide(
                                  color: AppColors.separator(context),
                                  width: 0.6,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: CupertinoColors.black.withValues(
                                    alpha: isDark ? 0.45 : 0.08,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, -4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _SidebarFooterLink(
                                  icon: CupertinoIcons.calendar_today,
                                  label: 'Study Coach',
                                  onTap: () {
                                    widget.onClose();
                                    context.push(AppRoutes.studyCoach);
                                  },
                                ),
                                _SidebarFooterLink(
                                  icon: CupertinoIcons.book_fill,
                                  label: strings.library,
                                  onTap: () {
                                    widget.onClose();
                                    context.push(AppRoutes.library);
                                  },
                                ),
                                _SidebarFooterLink(
                                  icon: CupertinoIcons.doc_text_fill,
                                  label: strings.exams,
                                  onTap: () {
                                    widget.onClose();
                                    context.push(AppRoutes.exams);
                                  },
                                ),
                                _SidebarFooterLink(
                                  icon: CupertinoIcons.gear_alt_fill,
                                  label: strings.settings,
                                  onTap: () {
                                    widget.onClose();
                                    context.push(AppRoutes.settings);
                                  },
                                ),
                                const SizedBox(height: AppSpacing.s8),
                              ],
                            ),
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
      ),
    );
  }
}

class _SidebarActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final bool isHighlighted;
  final Color accent;
  final VoidCallback onTap;

  const _SidebarActionRow({
    required this.icon,
    required this.label,
    this.badge,
    required this.isHighlighted,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final labelColor = AppColors.label(context);
    final highlightColor = isDark
        ? CupertinoColors.white.withValues(alpha: 0.10)
        : CupertinoColors.black.withValues(alpha: 0.06);

    return CupertinoButton(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: 10),
      minimumSize: const Size(double.infinity, 42),
      color: isHighlighted ? highlightColor : null,
      borderRadius: BorderRadius.circular(12),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isHighlighted ? accent : labelColor.withValues(alpha: 0.78),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w500,
                color: isHighlighted
                    ? labelColor
                    : labelColor.withValues(alpha: 0.85),
              ),
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: CupertinoColors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarFooterLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SidebarFooterLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = AppColors.label(context);
    final secondaryColor = AppColors.secondaryLabel(context);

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
          Icon(icon, size: 19, color: AppColors.primary(context)),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: labelColor,
              ),
            ),
          ),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 14,
            color: secondaryColor,
          ),
        ],
      ),
    );
  }
}

class _ThreadActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ThreadActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: 11),
      minimumSize: const Size(double.infinity, 42),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
