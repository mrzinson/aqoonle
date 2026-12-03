import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class ChatInputBar extends ConsumerStatefulWidget {
  final Function(String text) onSend;
  final VoidCallback? onOpenFilters;

  const ChatInputBar({
    super.key,
    required this.onSend,
    this.onOpenFilters,
  });

  @override
  ConsumerState<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends ConsumerState<ChatInputBar> {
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
    HapticFeedback.lightImpact();
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(studentProvider.select((s) => s.language));
    final strings = AppStrings(lang);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          AppSpacing.s4,
          AppSpacing.s12,
          AppSpacing.s12,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
              decoration: BoxDecoration(
                color: AppColors.glassFill(context),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.glassBorder(context),
                  width: 0.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.black.withValues(
                      alpha: AppColors.isDark(context) ? 0.36 : 0.08,
                    ),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.onOpenFilters != null)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(38, 38),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        widget.onOpenFilters!();
                      },
                      child: Icon(
                        CupertinoIcons.slider_horizontal_3,
                        size: 19,
                        color: AppColors.secondaryLabel(context),
                      ),
                    ),
                  Expanded(
                    child: CupertinoTextField(
                      controller: _controller,
                      placeholder: strings.messagePlaceholder,
                      placeholderStyle: TextStyle(
                        color: AppColors.secondaryLabel(context),
                        fontSize: 16,
                      ),
                      style: TextStyle(
                        color: AppColors.label(context),
                        fontSize: 16,
                      ),
                      maxLines: 5,
                      minLines: 1,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: 9,
                      ),
                      decoration: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _handleSend(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s4),
                  AnimatedScale(
                    scale: _canSend ? 1.0 : 0.92,
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(38, 38),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      color: _canSend
                          ? AppColors.primary(context)
                          : AppColors.separator(context),
                      onPressed: _canSend ? _handleSend : null,
                      child: Icon(
                        CupertinoIcons.arrow_up,
                        size: 19,
                        color: _canSend
                            ? CupertinoColors.white
                            : AppColors.secondaryLabel(context),
                      ),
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
