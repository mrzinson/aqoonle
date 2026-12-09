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
import '../../billing/presentation/billing_provider.dart';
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
  bool _isLoadingThread = false;
  bool _isLoadingOlder = false;
  bool _hasMoreOlder = false;
  int? _oldestBackendId;
  int? _activeBackendThreadId;
  Timer? _revealTimer;
  Timer? _busyCountdownTimer;
  int _busySecondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _sidebarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadThreadsFromServer();
    });
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _busyCountdownTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _sidebarController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels <= 60 &&
        _hasMoreOlder &&
        !_isLoadingOlder &&
        !_isLoadingThread &&
        _activeBackendThreadId != null) {
      _loadOlderMessages();
    }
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

    final cached = ChatApiService.instance.getCachedThread(parsedId);
    if (cached != null) {
      setState(() {
        _activeBackendThreadId = parsedId;
        _isGenerating = false;
        _isLoadingThread = false;
        _isLoadingOlder = false;
        _hasMoreOlder = cached.hasMore;
        _oldestBackendId = cached.oldestBackendId;
        _messages
          ..clear()
          ..addAll(cached.messages);
      });
      _scrollToBottom();
      return;
    }

    setState(() {
      _activeBackendThreadId = parsedId;
      _isGenerating = false;
      _isLoadingThread = true;
      _isLoadingOlder = false;
      _hasMoreOlder = false;
      _oldestBackendId = null;
      _messages.clear();
    });
    if (!AuthApiService.isConfigured) {
      setState(() => _isLoadingThread = false);
      return;
    }
    final page = await ChatApiService.instance.loadThreadMessagesPage(
      parsedId,
      limit: 3,
    );
    if (!mounted || _activeBackendThreadId != parsedId) return;
    setState(() {
      _isLoadingThread = false;
      _hasMoreOlder = page.hasMore;
      _oldestBackendId = page.oldestBackendId;
      _messages
        ..clear()
        ..addAll(page.messages);
    });
    _scrollToBottom();
  }

  Future<void> _loadOlderMessages() async {
    final threadId = _activeBackendThreadId;
    final beforeId = _oldestBackendId;
    if (threadId == null || beforeId == null || _isLoadingOlder) return;
    setState(() => _isLoadingOlder = true);

    final oldMaxExtent = _scrollController.hasClients
        ? _scrollController.position.maxScrollExtent
        : 0.0;
    final oldPixels =
        _scrollController.hasClients ? _scrollController.position.pixels : 0.0;

    final page = await ChatApiService.instance.loadThreadMessagesPage(
      threadId,
      limit: 4,
      beforeId: beforeId,
      useCache: false,
    );
    if (!mounted || _activeBackendThreadId != threadId) return;

    setState(() {
      _isLoadingOlder = false;
      _hasMoreOlder = page.hasMore;
      if (page.oldestBackendId != null) {
        _oldestBackendId = page.oldestBackendId;
      }
      if (page.messages.isNotEmpty) {
        _messages.insertAll(0, page.messages);
      }
    });

    if (page.messages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        final newMaxExtent = _scrollController.position.maxScrollExtent;
        final delta = (newMaxExtent - oldMaxExtent).clamp(0.0, double.infinity);
        _scrollController.jumpTo(oldPixels + delta);
      });
    }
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
    _revealTimer?.cancel();
    ref.read(studentProvider.notifier).selectThread('');
    setState(() {
      _messages.clear();
      _activeBackendThreadId = null;
      _isLoadingThread = false;
      _isLoadingOlder = false;
      _hasMoreOlder = false;
      _oldestBackendId = null;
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
    var suppressFailedUserBubble = false;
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
      _revealTimer = Timer.periodic(const Duration(milliseconds: 12), (timer) {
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
        final takeCount = (pendingReveal.length ~/ 6).clamp(8, 36);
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
          ref.read(billingProvider.notifier).refresh();
        } else if (event.type == 'error') {
          if (event.errorCode == 'trial_pool_busy') {
            suppressFailedUserBubble = true;
            _startTrialBusyCountdown(
              event.retryAfterSeconds > 0 ? event.retryAfterSeconds : 15,
              () => _handleSendMessage(text,
                  images: images, resendMessageId: userMsgId),
            );
          } else if (event.errorCode == 'trial_limit_reached' ||
              event.errorCode == 'trial_no_images' ||
              event.errorCode == 'plan_expired' ||
              event.errorCode == 'balance_exhausted') {
            suppressFailedUserBubble = true;
            ref.read(billingProvider.notifier).refresh();
            _showUpgradePrompt(event.text ?? 'Fadlan qorshe cusub dooro.');
          }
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
        ChatApiService.instance.invalidateThreadCache(_activeBackendThreadId!);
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
        if (suppressFailedUserBubble) {
          _messages.removeWhere((m) => m.id == userMsgId);
        } else {
          final uIdx = _messages.indexWhere((m) => m.id == userMsgId);
          if (uIdx != -1) {
            _messages[uIdx] = _messages[uIdx].copyWith(
              sendStatus: MessageSendStatus.failedError,
              sendErrorText: e.message,
            );
          }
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

  void _startTrialBusyCountdown(int seconds, VoidCallback onRetry) {
    _busyCountdownTimer?.cancel();
    setState(() => _busySecondsLeft = seconds);
    _busyCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_busySecondsLeft <= 1) {
        timer.cancel();
        setState(() => _busySecondsLeft = 0);
        onRetry();
      } else {
        setState(() => _busySecondsLeft -= 1);
      }
    });
  }

  void _showUpgradePrompt(String message) {
    if (!mounted) return;
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Qorshahaaga Cusboonaysii'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('Hadhow'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Dooro Qorshe'),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppRoutes.billing);
            },
          ),
        ],
      ),
    );
  }

  void _handleSourceTap(BookSource source) {
    context.push(AppRoutes.library, extra: source.pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final billing = ref.watch(billingProvider);
    final strings = AppStrings(student.language);
    final topPadding = MediaQuery.of(context).padding.top + 68;
    final sidebarWidth = _sidebarWidth(context);

    final isFreeExhausted = billing.plan == 'free_trial' &&
        billing.trialMessagesUsedToday >= billing.trialDailyLimit;
    final isPaidBlocked = billing.plan != 'free_trial' && !billing.isActive;
    final isQuotaBlocked = isFreeExhausted || isPaidBlocked;
    final quotaMessage = isFreeExhausted
        ? 'Fariimihii bilaashka ahaa ee maanta way kaa dhammaadeen (${billing.trialMessagesUsedToday}/${billing.trialDailyLimit}). Barri sug si ay dib ugu furmaan, ama u gudub Starter (\$0.50/week)!'
        : 'Qorshahaagii wuu dhacay ama hadhaagu wuu dhammaaday. Fadlan cusboonaysii si aad u sii wadato!';

    return CupertinoPageScaffold(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (d) =>
            _handleHorizontalDragUpdate(d, sidebarWidth),
        onHorizontalDragEnd: _handleHorizontalDragEnd,
        child: Stack(
          children: [
            TelegramWallpaper(
              child: _isLoadingThread && _messages.isEmpty
                  ? _ChatHistorySkeleton(topPadding: topPadding)
                  : _messages.isEmpty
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
                          itemCount:
                              _messages.length + (_isLoadingOlder ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_isLoadingOlder && index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppSpacing.s12),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.glassFill(context),
                                      borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusPill),
                                      border: Border.all(
                                        color: AppColors.glassBorder(context),
                                        width: 0.6,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const CupertinoActivityIndicator(
                                            radius: 7),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Soo dejinaya fariimihii hore...',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.secondaryLabel(
                                                context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }
                            final msgIdx = _isLoadingOlder ? index - 1 : index;
                            final msg = _messages[msgIdx];
                            return ChatMessageItem(
                              message: msg,
                              onSourceTap: _handleSourceTap,
                              onOpenPreferences: _openToggleSheet,
                              onResend: msg.isUser &&
                                      (msg.sendStatus ==
                                              MessageSendStatus
                                                  .failedNoInternet ||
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

            // Floating Pill Input Bar at Bottom (+ Free Trial busy countdown banner)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busySecondsLeft > 0)
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.55),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          const CupertinoActivityIndicator(radius: 8),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Free Trial waa mashquul · Dib u dirid: ${_busySecondsLeft}s',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.label(context),
                              ),
                            ),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            color: AppColors.primary(context),
                            borderRadius: BorderRadius.circular(10),
                            onPressed: () {
                              _busyCountdownTimer?.cancel();
                              setState(() => _busySecondsLeft = 0);
                              context.push(AppRoutes.billing);
                            },
                            child: const Text(
                              'Upgrade',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isQuotaBlocked)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        0,
                        AppSpacing.s16,
                        AppSpacing.s8,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s16,
                              vertical: AppSpacing.s12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.glassFill(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primary(context)
                                    .withValues(alpha: 0.35),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.lock_circle_fill,
                                  size: 22,
                                  color: AppColors.primary(context),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    isFreeExhausted
                                        ? 'Fariimaha bilaashka ah ee maanta way dhammaadeen (${billing.trialMessagesUsedToday}/${billing.trialDailyLimit}). Barri sug ama qorshe ku shubo.'
                                        : 'Qorshahaagu wuu dhammaaday. Cusboonaysii si aad u sii wadato.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.35,
                                      color: AppColors.label(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  color: AppColors.primary(context),
                                  borderRadius: BorderRadius.circular(12),
                                  onPressed: () =>
                                      context.push(AppRoutes.billing),
                                  child: Text(
                                    isFreeExhausted
                                        ? 'Ku shubo'
                                        : 'Cusboonaysii',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ChatInputBar(
                    isGenerating: _isGenerating,
                    isQuotaBlocked: isQuotaBlocked,
                    onBlockedTap: () => _showUpgradePrompt(quotaMessage),
                    onSend: (text, images) =>
                        _handleSendMessage(text, images: images),
                  ),
                ],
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

/// Pulsing iOS-style skeleton shown while loading the latest messages of a chat.
class _ChatHistorySkeleton extends StatefulWidget {
  final double topPadding;

  const _ChatHistorySkeleton({required this.topPadding});

  @override
  State<_ChatHistorySkeleton> createState() => _ChatHistorySkeletonState();
}

class _ChatHistorySkeletonState extends State<_ChatHistorySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final alpha = 0.08 + (_pulse.value * 0.10);
        final bone = (isDark ? CupertinoColors.white : CupertinoColors.black)
            .withValues(alpha: alpha);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s16,
            widget.topPadding + 8,
            AppSpacing.s16,
            104,
          ),
          children: [
            // User bubble skeleton
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                width: 170,
                height: 36,
                margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColors.primary(context).withValues(alpha: 0.22),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                    bottomRight: Radius.circular(4),
                  ),
                ),
              ),
            ),
            // AI multi-line skeleton
            _boneBar(bone, widthFactor: 0.52, height: 16),
            const SizedBox(height: 10),
            _boneBar(bone, widthFactor: 0.92, height: 13),
            const SizedBox(height: 8),
            _boneBar(bone, widthFactor: 0.84, height: 13),
            const SizedBox(height: 8),
            _boneBar(bone, widthFactor: 0.65, height: 13),
            const SizedBox(height: AppSpacing.s24),
            // Second user bubble skeleton
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                width: 210,
                height: 36,
                margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColors.primary(context).withValues(alpha: 0.22),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                    bottomRight: Radius.circular(4),
                  ),
                ),
              ),
            ),
            _boneBar(bone, widthFactor: 0.45, height: 16),
            const SizedBox(height: 10),
            _boneBar(bone, widthFactor: 0.88, height: 13),
            const SizedBox(height: 8),
            _boneBar(bone, widthFactor: 0.72, height: 13),
          ],
        );
      },
    );
  }

  Widget _boneBar(Color color,
      {required double widthFactor, required double height}) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
