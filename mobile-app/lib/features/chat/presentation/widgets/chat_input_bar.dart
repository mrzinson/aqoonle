import 'dart:ui';
import 'package:flutter/cupertino.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class ChatInputBar extends StatefulWidget {
  final Function(String text) onSend;

  const ChatInputBar({super.key, required this.onSend});

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final canSend = _controller.text.trim().isNotEmpty;
      if (canSend != _canSend) {
        setState(() {
          _canSend = canSend;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.only(
            left: AppSpacing.s16,
            right: AppSpacing.s16,
            top: AppSpacing.s8,
            bottom: AppSpacing.s16,
          ),
          decoration: BoxDecoration(
            color: AppColors.cardBackground(context).withOpacity(0.85),
            border: Border(
              top: BorderSide(color: AppColors.separator(context), width: 0.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: CupertinoTextField(
                    controller: _controller,
                    placeholder: "Waydii su'aal manhajkaaga ku saabsan...",
                    placeholderStyle: TextStyle(
                      color: AppColors.secondaryLabel(context),
                      fontSize: 15,
                    ),
                    style: TextStyle(
                      color: AppColors.label(context),
                      fontSize: 15,
                    ),
                    maxLines: 5,
                    minLines: 1,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.background(context),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 40,
                  borderRadius: BorderRadius.circular(20),
                  color: _canSend ? AppColors.primary(context) : AppColors.background(context),
                  onPressed: _canSend ? _handleSend : null,
                  child: Icon(
                    CupertinoIcons.arrow_up,
                    size: 20,
                    color: _canSend ? CupertinoColors.white : AppColors.secondaryLabel(context),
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
