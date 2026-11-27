import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../domain/chat_message.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_item.dart';
import 'widgets/chat_sidebar.dart';
import 'widgets/chat_toggle_sheet.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final List<ChatMessageModel> _messages = [];
  bool _isSidebarOpen = false;

  @override
  void initState() {
    super.initState();
    // Starter welcome message from Aqoonle AI
    _messages.add(
      ChatMessageModel(
        id: "msg_1",
        role: "assistant",
        content:
            "Asc! Waxaan ahay Aqoonle AI, macallinkaaga waxbarashada. Waxaad i waydiin kartaa su'aal kasta oo ku saabsan buugaagtaada manhajka rasmiga ah.",
        sources: [
          const BookSource(bookTitle: "Bayooloji Fasalka 12aad", pageNumber: 45),
        ],
        createdAt: DateTime.now(),
      ),
    );
  }

  void _openSidebar() {
    setState(() {
      _isSidebarOpen = true;
    });
  }

  void _closeSidebar() {
    setState(() {
      _isSidebarOpen = false;
    });
  }

  void _openToggleSheet() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => const ChatToggleSheet(),
    );
  }

  void _handleNewChat() {
    setState(() {
      _messages.clear();
      _messages.add(
        ChatMessageModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: "assistant",
          content: "Wadahadal cusub ayaa bilaabmay. Maxaan maanta isla eegnaa?",
          createdAt: DateTime.now(),
        ),
      );
    });
  }

  void _handleSendMessage(String text) {
    final student = ref.read(studentProvider);
    final userMessage = ChatMessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: "user",
      content: text,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
    });

    // Simulate grounded tutor streaming response
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessageModel(
            id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
            role: "assistant",
            content:
                "Su'aashaadu waxay si toos ah ugu jirtaa buugga manhajkaaga. Qodobka ugu muhiimsan waa in habka loo maro uu ka kooban yahay saddex heer:\n\n1. Qeexidda aasaasiga ah ee mawduuca.\n2. Tusaalayaasha lagu bixiyey casharka.\n3. Xalka iyo natiijada kama dambaysta ah.",
            sources: [
              BookSource(
                bookTitle: "${student.activeSubject == 'Dhammaan' ? 'Bayooloji' : student.activeSubject} Fasalka ${student.grade}aad",
                pageNumber: 38,
              ),
            ],
            isInternetFallback: !student.textbooksOnly,
            createdAt: DateTime.now(),
          ),
        );
      });
    });
  }

  void _handleSourceTap(BookSource source) {
    // Open reader at specific book and page
    context.push(AppRoutes.library, extra: source.pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground(context).withOpacity(0.9),
        border: Border(bottom: BorderSide(color: AppColors.separator(context), width: 0.5)),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _openSidebar,
          child: Icon(
            CupertinoIcons.sidebar_left,
            color: AppColors.primary(context),
            size: 24,
          ),
        ),
        middle: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Aqoonle AI", style: AppTypography.headline(context)),
            Text(
              "${student.activeSubject} · Fasal ${student.grade}",
              style: TextStyle(
                fontSize: 11,
                color: AppColors.secondaryLabel(context),
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Button 1: New Chat
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              onPressed: _handleNewChat,
              child: Icon(
                CupertinoIcons.square_pencil,
                color: AppColors.primary(context),
                size: 22,
              ),
            ),
            const SizedBox(width: 4),
            // Button 2: Toggle / Filters Sheet
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              onPressed: _openToggleSheet,
              child: Icon(
                CupertinoIcons.slider_horizontal_3,
                color: AppColors.primary(context),
                size: 22,
              ),
            ),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Main Chat Body
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    AppSpacing.s16,
                    AppSpacing.s16,
                    100, // Bottom clearance for floating input bar
                  ),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return ChatMessageItem(
                      message: message,
                      onSourceTap: _handleSourceTap,
                    );
                  },
                ),
              ),
            ],
          ),

          // Floating Blurred Input Bar at Bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ChatInputBar(onSend: _handleSendMessage),
          ),

          // Animated Sidebar Overlay (when opened)
          if (_isSidebarOpen) ...[
            // Dismissible backdrop
            GestureDetector(
              onTap: _closeSidebar,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _isSidebarOpen ? 1.0 : 0.0,
                child: Container(
                  color: CupertinoColors.black.withOpacity(0.35),
                ),
              ),
            ),
            // Sidebar Drawer Content
            Align(
              alignment: Alignment.centerLeft,
              child: ChatSidebar(
                onNewChat: _handleNewChat,
                onClose: _closeSidebar,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
