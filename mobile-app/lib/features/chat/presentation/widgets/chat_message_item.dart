import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/chat_message.dart';

class ChatMessageItem extends StatelessWidget {
  final ChatMessageModel message;
  final Function(BookSource source)? onSourceTap;
  final VoidCallback? onRegenerate;

  const ChatMessageItem({
    super.key,
    required this.message,
    this.onSourceTap,
    this.onRegenerate,
  });

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _showMessageActions(BuildContext context) {
    HapticFeedback.mediumImpact();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message.content));
              Navigator.of(ctx).pop();
            },
            child: const Text('Koobiyeey Qoraalka'),
          ),
          if (!message.isUser && onRegenerate != null)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(ctx).pop();
                onRegenerate!();
              },
              child: const Text('Dib u samee Jawaabta'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Jooji'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _showMessageActions(context),
      child:
          message.isUser ? _buildUserBubble(context) : _buildAiBubble(context),
    );
  }

  Widget _buildUserBubble(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(
          top: AppSpacing.s4,
          bottom: AppSpacing.s8,
          left: 56,
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.primary(context),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppSpacing.radiusBubble),
            topRight: Radius.circular(AppSpacing.radiusBubble),
            bottomLeft: Radius.circular(AppSpacing.radiusBubble),
            bottomRight: Radius.circular(AppSpacing.radiusBubbleTail),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary(context).withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.content,
              style: const TextStyle(
                fontSize: 16,
                height: 1.38,
                color: CupertinoColors.white,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: CupertinoColors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  CupertinoIcons.checkmark_alt,
                  size: 13,
                  color: CupertinoColors.white.withValues(alpha: 0.9),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiBubble(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        margin: const EdgeInsets.only(
          top: AppSpacing.s4,
          bottom: AppSpacing.s12,
          right: 28,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 9),
              decoration: BoxDecoration(
                color: AppColors.aiBubble(context),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppSpacing.radiusBubble),
                  topRight: Radius.circular(AppSpacing.radiusBubble),
                  bottomRight: Radius.circular(AppSpacing.radiusBubble),
                  bottomLeft: Radius.circular(AppSpacing.radiusBubbleTail),
                ),
                border: Border.all(
                  color: AppColors.separator(context),
                  width: 0.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.black.withValues(
                      alpha: AppColors.isDark(context) ? 0.24 : 0.05,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Aqoonle AI',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary(context),
                        ),
                      ),
                      if (message.isInternetFallback) ...[
                        const SizedBox(width: AppSpacing.s8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: const Text(
                            'Internetka',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    message.content,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: AppColors.label(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      _formatTime(message.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.tertiaryLabel(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Source chips under AI bubble
            if (message.sources.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: message.sources.map((source) {
                  return CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: 6,
                    ),
                    color: AppColors.glassFill(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    minimumSize: const Size(44, 30),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onSourceTap?.call(source);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.book_fill,
                          size: 13,
                          color: AppColors.primary(context),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${source.bookTitle} · b.${source.pageNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary(context),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],

            if (message.isInternetFallback) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                'Xogtan waxaa laga soo xigtay internetka — kuma jirto buugaagtaada rasmiga ah.',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: AppColors.secondaryLabel(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
