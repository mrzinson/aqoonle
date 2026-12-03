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
      child: message.isUser ? _buildUserBubble(context) : _buildAiText(context),
    );
  }

  /// Fully rounded pill-like user message bubble without timestamp/checkmarks.
  Widget _buildUserBubble(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(
          top: AppSpacing.s8,
          bottom: AppSpacing.s12,
          left: 56,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary(context),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary(context).withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          message.content,
          style: const TextStyle(
            fontSize: 16,
            height: 1.4,
            color: CupertinoColors.white,
          ),
        ),
      ),
    );
  }

  /// Clean, full-width AI response (no box/bubble) with subtle halo shadow for crisp legibility over wallpaper.
  Widget _buildAiText(BuildContext context) {
    final haloColor = AppColors.chatWallpaper(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(
        top: AppSpacing.s4,
        bottom: AppSpacing.s20,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.primary(context),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    'A',
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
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
          const SizedBox(height: AppSpacing.s8),

          // Full-width readable text without container box
          Text(
            message.content,
            style: TextStyle(
              fontSize: 16.5,
              height: 1.52,
              color: AppColors.label(context),
              shadows: [
                Shadow(
                  color: haloColor.withValues(alpha: 0.95),
                  blurRadius: 8,
                ),
                Shadow(
                  color: haloColor.withValues(alpha: 0.85),
                  blurRadius: 16,
                ),
              ],
            ),
          ),

          // Tappable source chips
          if (message.sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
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
            const SizedBox(height: AppSpacing.s8),
            Text(
              'Xogtan waxaa laga soo xigtay internetka — kuma jirto buugaagtaada rasmiga ah.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.secondaryLabel(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
