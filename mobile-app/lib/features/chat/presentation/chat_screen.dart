import 'dart:async';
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
import '../../../../shared/widgets/telegram_wallpaper.dart';
import '../data/chat_api_service.dart';
import '../domain/chat_message.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_item.dart';
import 'widgets/chat_overflow_menu.dart';
import 'widgets/chat_sidebar.dart';
import 'widgets/chat_toggle_sheet.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with SingleTickerProviderStateMixin {
  final List<ChatMessageModel> _messages = [];
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _sidebarController;
  bool _isGenerating = false;
  int? _activeBackendThreadId;
  Timer? _revealTimer;

  @override
  void initState() {
    super.initState();
    _sidebarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadThreadsFromServer();
    });
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _sidebarController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadThreadsFromServer() async {
    if (!AuthApiService.isConfigured) return;
    final threads = await ChatApiService.instance.listThreads();
    if (!mounted) return;
    ref.read(studentProvider.notifier).setThreads(threads);
  }

  Future<void> _handleSelectThread(ChatThreadSummary thread) async {
    _closeSidebar();
    final parsedId = int.tryParse(thread.id);
    ref.read(studentProvider.notifier).selectThread(thread.id);
    if (parsedId == null) return;
    _revealTimer?.cancel();
    setState(() {
      _activeBackendThreadId = parsedId;
      _isGenerating = false;
      _messages.clear();
    });
    if (!AuthApiService.isConfigured) return;
    final loaded = await ChatApiService.instance.loadThreadMessages(parsedId);
    if (!mounted || _activeBackendThreadId != parsedId) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(loaded);
    });
    _scrollToBottom();
  }

  double _sidebarWidth(BuildContext context) {
    final w = MediaQuery.of(context).size.width * 0.82;
    return w.clamp(280.0, 336.0);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void _openSidebar() {
    _sidebarController.animateTo(1.0, curve: Curves.easeOutCubic);
  }

  void _closeSidebar() {
    _sidebarController.animateTo(0.0, curve: Curves.easeOutCubic);
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details, double width) {
    _sidebarController.value =
        (_sidebarController.value + details.delta.dx / width).clamp(0.0, 1.0);
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 320) {
      _openSidebar();
    } else if (velocity < -320) {
      _closeSidebar();
    } else if (_sidebarController.value >= 0.4) {
      _openSidebar();
    } else {
      _closeSidebar();
    }
  }

  void _openToggleSheet() {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => const ChatToggleSheet(),
    );
  }

  void _handleNewChat() {
    if (_isGenerating) return;
    setState(() {
      _messages.clear();
      _activeBackendThreadId = null;
    });
  }

  Future<void> _handleSendMessage(
    String text, {
    List<Uint8List> images = const [],
    String? resendMessageId,
  }) async {
    if (_isGenerating) return;
    final student = ref.read(studentProvider);
    ref.read(studentProvider.notifier).incrementUsage();

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final userMsgId = resendMessageId ?? nowMs.toString();
    final aiMsgId = '${nowMs + 1}_ai';

    final historySnapshot = List<ChatMessageModel>.from(
      _messages.where((m) => m.id != userMsgId),
    );

    setState(() {
      _isGenerating = true;
      if (resendMessageId != null) {
        final idx = _messages.indexWhere((m) => m.id == resendMessageId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            sendStatus: MessageSendStatus.sent,
            clearSendErrorText: true,
          );
        }
      } else {
        _messages.add(
          ChatMessageModel(
            id: userMsgId,
            role: 'user',
            content: text,
            images: images,
            sendStatus: MessageSendStatus.sent,
            createdAt: DateTime.now(),
          ),
        );
      }
    });
    _scrollToBottom();

    if (!AuthApiService.isConfigured) {
      setState(() {
        _messages.add(
          ChatMessageModel(
            id: aiMsgId,
            role: 'assistant',
            content: '',
            textbooksOnlyApplied: student.textbooksOnly,
            thinkingPhase: images.isNotEmpty ? 'reading_image' : 'thinking',
            createdAt: DateTime.now(),
          ),
        );
      });
      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      final replyContent = images.isNotEmpty
          ? "### Sawirradaada Waa La Helay\n\n1. Hubi qeexidda iyo erey-bixinta aasaasiga ah ee casharka.\n2. Raac tusaalayaasha la xiriira mawduuca ku jira sawirka.\n3. Haddii aad u baahan tahay faahfaahin dheeraad ah, i weydii!"
          : "### Sharaxaadda Casharka\n\nSu'aashaadu waxay ku saabsan tahay **manhajkaaga**. Waa kuwan saddexda qodob ee muhiimka ah:\n\n1. **Qeexidda** aasaasiga ah ee mawduuca.\n2. **Tusaalayaasha** lagu bixiyey casharka.\n3. **Xalka** iyo natiijada kama dambaysta ah.";
      setState(() {
        final aiIdx = _messages.indexWhere((m) => m.id == aiMsgId);
        if (aiIdx != -1) {
          _messages[aiIdx] = _messages[aiIdx].copyWith(
            content: replyContent,
            clearThinkingPhase: true,
          );
        }
        _isGenerating = false;
      });
      _scrollToBottom();
      return;
    }

    var acknowledgedByServer = false;
    var receivedAnyDelta = false;
    var pendingReveal = '';
    var streamFinished = false;
    String? doneTitle;

    // Only show "Sending..." if upload/connection genuinely takes > 450ms.
    final slowSendTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted || acknowledgedByServer) return;
      setState(() {
        final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
        if (uIdx != -1) {
          _messages[uIdx] = _messages[uIdx].copyWith(
            sendStatus: MessageSendStatus.sending,
          );
        }
      });
    });

    void ensureAiPlaceholder(String phase) {
      final aiIdx = _messages.indexWhere((m) => m.id == aiMsgId);
      if (aiIdx == -1) {
        _messages.add(
          ChatMessageModel(
            id: aiMsgId,
            role: 'assistant',
            content: '',
            textbooksOnlyApplied: student.textbooksOnly,
            thinkingPhase: phase,
            createdAt: DateTime.now(),
          ),
        );
      }
    }

    void startRevealPump() {
      if (_revealTimer != null && _revealTimer!.isActive) return;
      _revealTimer = Timer.periodic(const Duration(milliseconds: 18), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (pendingReveal.isEmpty) {
          if (streamFinished) {
            timer.cancel();
            setState(() => _isGenerating = false);
          }
          return;
        }
        final takeCount = pendingReveal.length > 60
            ? 24
            : (pendingReveal.length > 18 ? 10 : 4);
        final chunk = pendingReveal.substring(
            0, takeCount.clamp(1, pendingReveal.length));
        pendingReveal = pendingReveal.substring(chunk.length);

        setState(() {
          ensureAiPlaceholder('thinking');
          final aiIdx = _messages.indexWhere((m) => m.id == aiMsgId);
          if (aiIdx != -1) {
            _messages[aiIdx] = _messages[aiIdx].copyWith(
              content: _messages[aiIdx].content + chunk,
              clearThinkingPhase: true,
            );
          }
        });
        _scrollToBottom();
      });
    }

    try {
      await for (final event in ChatApiService.instance.streamChat(
        message: text,
        threadId: _activeBackendThreadId,
        curriculum: student.curriculum,
        grade: student.grade,
        subject: student.activeSubject,
        textbooksOnly: student.textbooksOnly,
        history: historySnapshot,
        images: images,
      )) {
        if (!mounted) break;

        if (event.type == 'status') {
          acknowledgedByServer = true;
          slowSendTimer.cancel();
          setState(() {
            final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
            if (uIdx != -1) {
              _messages[uIdx] = _messages[uIdx].copyWith(
                sendStatus: MessageSendStatus.sent,
                clearSendErrorText: true,
              );
            }
            // Start AI 3-dot loader ONLY after user message finished sending.
            ensureAiPlaceholder(event.phase ?? 'thinking');
          });
          _scrollToBottom();
        } else if (event.type == 'delta' && (event.text?.isNotEmpty ?? false)) {
          acknowledgedByServer = true;
          slowSendTimer.cancel();
          receivedAnyDelta = true;
          setState(() {
            final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
            if (uIdx != -1 &&
                _messages[uIdx].sendStatus != MessageSendStatus.sent) {
              _messages[uIdx] = _messages[uIdx].copyWith(
                sendStatus: MessageSendStatus.sent,
                clearSendErrorText: true,
              );
            }
          });
          pendingReveal += event.text!;
          startRevealPump();
        } else if (event.type == 'done') {
          if (event.threadId != null) {
            _activeBackendThreadId = event.threadId;
            doneTitle = event.title;
          }
        } else if (event.type == 'error') {
          throw ApiFailure(event.text ?? 'AI error. Please try again.');
        }
      }

      slowSendTimer.cancel();
      streamFinished = true;
      if (!mounted) return;

      if (_activeBackendThreadId != null) {
        final fallbackTitle =
            text.trim().isNotEmpty ? text.trim() : 'Image Study Question';
        ref.read(studentProvider.notifier).upsertThread(
              ChatThreadSummary(
                id: '$_activeBackendThreadId',
                title: (doneTitle != null && doneTitle.trim().isNotEmpty)
                    ? doneTitle.trim()
                    : fallbackTitle,
              ),
            );
      }

      setState(() {
        final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
        if (uIdx != -1) {
          _messages[uIdx] = _messages[uIdx].copyWith(
            sendStatus: MessageSendStatus.sent,
            clearSendErrorText: true,
          );
        }
        if (!receivedAnyDelta) {
          _messages.removeWhere((m) => m.id == aiMsgId);
          _isGenerating = false;
        } else if (pendingReveal.isEmpty) {
          _revealTimer?.cancel();
          _isGenerating = false;
        }
      });
    } on NoInternetFailure {
      slowSendTimer.cancel();
      _revealTimer?.cancel();
      if (!mounted) return;
      setState(() {
        final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
        if (uIdx != -1) {
          _messages[uIdx] = _messages[uIdx].copyWith(
            sendStatus: MessageSendStatus.failedNoInternet,
          );
        }
        if (!receivedAnyDelta) {
          _messages.removeWhere((m) => m.id == aiMsgId);
        }
        _isGenerating = false;
      });
    } on ApiFailure catch (e) {
      slowSendTimer.cancel();
      _revealTimer?.cancel();
      if (!mounted) return;
      setState(() {
        final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
        if (uIdx != -1) {
          _messages[uIdx] = _messages[uIdx].copyWith(
            sendStatus: MessageSendStatus.failedError,
            sendErrorText: e.message,
          );
        }
        if (!receivedAnyDelta) {
          _messages.removeWhere((m) => m.id == aiMsgId);
        }
        _isGenerating = false;
      });
    } catch (_) {
      slowSendTimer.cancel();
      if (!mounted) return;
      setState(() {
        final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
        if (uIdx != -1) {
          _messages[uIdx] = _messages[uIdx].copyWith(
            sendStatus: MessageSendStatus.failedError,
            sendErrorText: 'Could not complete request.',
          );
        }
        if (!receivedAnyDelta) {
          _messages.removeWhere((m) => m.id == aiMsgId);
        }
        _isGenerating = false;
      });
    }
  }

  void _handleSourceTap(BookSource source) {
    context.push(AppRoutes.library, extra: source.pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final strings = AppStrings(student.language);
    final topPadding = MediaQuery.of(context).padding.top + 68;
    final sidebarWidth = _sidebarWidth(context);

    return CupertinoPageScaffold(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (d) =>
            _handleHorizontalDragUpdate(d, sidebarWidth),
        onHorizontalDragEnd: _handleHorizontalDragEnd,
        child: Stack(
          children: [
            TelegramWallpaper(
              child: _messages.isEmpty
                  ? _NewChatWelcomeView(
                      studentName: student.name ?? 'Student',
                      curriculumLabel: student.curriculum == 'somaliland'
                          ? 'Somaliland'
                          : 'Somalia Federal',
                      grade: student.grade,
                      strings: strings,
                      onPromptTap: _handleSendMessage,
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        topPadding,
                        AppSpacing.s16,
                        104,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return ChatMessageItem(
                          message: msg,
                          onSourceTap: _handleSourceTap,
                          onOpenPreferences: _openToggleSheet,
                          onResend: msg.isUser &&
                                  (msg.sendStatus ==
                                          MessageSendStatus.failedNoInternet ||
                                      msg.sendStatus ==
                                          MessageSendStatus.failedError)
                              ? () => _handleSendMessage(
                                    msg.content,
                                    images: msg.images,
                                    resendMessageId: msg.id,
                                  )
                              : null,
                        );
                      },
                    ),
            ),

            // Floating iOS Liquid-Glass Telegram-style Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IosFloatingHeader(
                leading: IosGlassCircleButton(
                  icon: CupertinoIcons.sidebar_left,
                  iconColor: AppColors.primary(context),
                  semanticLabel: 'Fur liiska',
                  onPressed: _openSidebar,
                ),
                middle: _TelegramBrandPill(
                  title: strings.aiTitle,
                  subtitle:
                      '${student.activeSubject} · ${strings.gradeWord} ${student.grade}',
                  onTap: _openToggleSheet,
                ),
                trailing: IosGlassActionPill(
                  actions: [
                    IosPillAction(
                      icon: CupertinoIcons.plus_bubble,
                      color: AppColors.primary(context),
                      semanticLabel: 'Wadahadal cusub',
                      onPressed: _handleNewChat,
                    ),
                    IosPillAction(
                      icon: CupertinoIcons.ellipsis_vertical,
                      color: AppColors.primary(context),
                      semanticLabel: 'Menu-ga',
                      onPressed: () => showChatOverflowMenu(
                        context: context,
                        onOpenFilters: _openToggleSheet,
                        onClearChat: _handleNewChat,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Floating Pill Input Bar at Bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ChatInputBar(
                isGenerating: _isGenerating,
                onSend: (text, images) =>
                    _handleSendMessage(text, images: images),
              ),
            ),

            // Interactive Animated Sidebar Drawer
            AnimatedBuilder(
              animation: _sidebarController,
              builder: (context, child) {
                final value = _sidebarController.value;
                if (value == 0.0) return const SizedBox.shrink();

                return Stack(
                  children: [
                    GestureDetector(
                      onTap: _closeSidebar,
                      child: Container(
                        color: CupertinoColors.black
                            .withValues(alpha: 0.48 * value),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(-sidebarWidth * (1.0 - value), 0),
                      child: child,
                    ),
                  ],
                );
              },
              child: ChatSidebar(
                width: sidebarWidth,
                onNewChat: _handleNewChat,
                onSelectThread: _handleSelectThread,
                onClose: _closeSidebar,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered frosted glass welcome card (inspired by Claude's calm welcome & Telegram's center card).
class _NewChatWelcomeView extends StatelessWidget {
  final String studentName;
  final String curriculumLabel;
  final int grade;
  final AppStrings strings;
  final Function(String prompt) onPromptTap;

  const _NewChatWelcomeView({
    required this.studentName,
    required this.curriculumLabel,
    required this.grade,
    required this.strings,
    required this.onPromptTap,
  });

  List<String> get _quickPrompts => strings.isSo
      ? const [
          'Sharaxaad ka bixi casharka Bayoolojiga',
          'Igu caawi xallinta su’aalaha Xisaabta',
          'Diyaari imtixaan tijaabo ah oo Fasal 12 ah',
        ]
      : const [
          'Explain cell division from Biology',
          'Help me solve this Math equation',
          'Practice Grade 12 National Exam',
        ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24,
          76,
          AppSpacing.s24,
          100,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 282),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s16,
                AppSpacing.s16,
                AppSpacing.s12,
              ),
              decoration: BoxDecoration(
                color: AppColors.glassFill(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.glassBorder(context),
                  width: 0.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.black.withValues(
                      alpha: AppColors.isDark(context) ? 0.30 : 0.07,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary(context),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        CupertinoIcons.book_fill,
                        color: CupertinoColors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    '${strings.welcomePrefix}, $studentName',
                    style: AppTypography.headline(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$curriculumLabel · ${strings.gradeWord} $grade',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  for (final prompt in _quickPrompts)
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s4,
                        vertical: 6,
                      ),
                      minimumSize: const Size(double.infinity, 30),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        onPromptTap(prompt);
                      },
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 14,
                            color: AppColors.primary(context),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(
                            child: Text(
                              prompt,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.label(context),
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
      ),
    );
  }
}

class _TelegramBrandPill extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TelegramBrandPill({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 44,
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
            decoration: BoxDecoration(
              color: AppColors.glassFill(context),
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              border: Border.all(
                color: AppColors.glassBorder(context),
                width: 0.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: CupertinoColors.black.withValues(
                    alpha: AppColors.isDark(context) ? 0.3 : 0.07,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary(context),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      'A',
                      style: TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.label(context),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.secondaryLabel(context),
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
