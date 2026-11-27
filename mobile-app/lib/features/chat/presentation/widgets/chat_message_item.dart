import 'package:flutter/cupertino.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/chat_message.dart';

class ChatMessageItem extends StatelessWidget {
  final ChatMessageModel message;
  final Function(BookSource source)? onSourceTap;

  const ChatMessageItem({
    super.key,
    required this.message,
    this.onSourceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return _buildUserBubble(context);
    } else {
      return _buildAiResponse(context);
    }
  }

  Widget _buildUserBubble(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s8, left: 60),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
        decoration: BoxDecoration(
          color: AppColors.primary(context),
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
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

  Widget _buildAiResponse(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Brand Identifier
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.primary(context),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Center(
                  child: Text(
                    "A",
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                "Aqoonle AI",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryLabel(context),
                ),
              ),
              if (message.isInternetFallback) ...[
                const SizedBox(width: AppSpacing.s8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    "Internetka",
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.warning),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s8),

          // Message Content (Full width, no bubble as required by AGENTS.md)
          Text(
            message.content,
            style: AppTypography.body(context),
          ),

          // Source Chips (Tappable citations)
          if (message.sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: message.sources.map((source) {
                return CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s6),
                  color: AppColors.background(context),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  minSize: 28,
                  onPressed: () {
                    if (onSourceTap != null) onSourceTap!(source);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.book, size: 13, color: AppColors.primary(context)),
                      const SizedBox(width: 4),
                      Text(
                        "${source.bookTitle} · b.${source.pageNumber}",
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
              "Xogtan waxaa laga soo xigtay internetka — kuma jirto buugaagtaada rasmiga ah.",
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.secondaryLabel(context)),
            ),
          ],
        ],
      ),
    );
  }
}
