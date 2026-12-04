import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../domain/chat_message.dart';

class ChatMessageItem extends StatefulWidget {
  final ChatMessageModel message;
  final Function(BookSource source)? onSourceTap;
  final VoidCallback? onRegenerate;

  const ChatMessageItem({
    super.key,
    required this.message,
    this.onSourceTap,
    this.onRegenerate,
  });

  @override
  State<ChatMessageItem> createState() => _ChatMessageItemState();
}

class _ChatMessageItemState extends State<ChatMessageItem> {
  bool _copied = false;
  String? _reaction; // 'like', 'dislike', or null

  void _handleCopy() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: widget.message.content));
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _handleLike() {
    HapticFeedback.selectionClick();
    setState(() {
      _reaction = _reaction == 'like' ? null : 'like';
    });
  }

  Future<void> _handleDislike() async {
    HapticFeedback.selectionClick();
    if (_reaction == 'dislike') {
      setState(() => _reaction = null);
      return;
    }

    final submitted = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => const _DislikeFeedbackSheet(),
    );

    if (submitted == true && mounted) {
      setState(() => _reaction = 'dislike');
    }
  }

  void _showMessageActions(BuildContext context) {
    HapticFeedback.mediumImpact();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              _handleCopy();
            },
            child: const Text('Koobiyeey Qoraalka'),
          ),
          if (!widget.message.isUser && widget.onRegenerate != null)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onRegenerate!();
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
      child: widget.message.isUser
          ? _buildUserBubble(context)
          : _buildAiText(context),
    );
  }

  /// Telegram-style user message bubble (thin 1.5px accent border + tight hairline mosaic).
  Widget _buildUserBubble(BuildContext context) {
    final images = widget.message.images;
    final hasText = widget.message.content.isNotEmpty;
    final hasImages = images.isNotEmpty;
    final outerRadius = hasImages ? 18.0 : 22.0;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.of(context).size.width * (hasImages ? 0.76 : 0.78),
        ),
        margin: const EdgeInsets.only(
          top: AppSpacing.s8,
          bottom: AppSpacing.s12,
          left: 56,
        ),
        padding: hasImages
            ? const EdgeInsets.all(1.5)
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: 11,
              ),
        decoration: BoxDecoration(
          color: AppColors.primary(context),
          borderRadius: BorderRadius.circular(outerRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary(context).withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (hasImages)
              ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(16.5),
                  bottom: Radius.circular(hasText ? 4.0 : 16.5),
                ),
                child: _buildTelegramMosaic(context, images),
              ),
            if (hasImages && hasText)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Text(
                  widget.message.content,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: CupertinoColors.white,
                  ),
                ),
              ),
            if (!hasImages && hasText)
              Text(
                widget.message.content,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: CupertinoColors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMosaicTile(BuildContext context, Uint8List bytes) {
    return GestureDetector(
      onTap: () => _openImageLightbox(context, bytes),
      child: SizedBox.expand(
        child: Image.memory(
          bytes,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildTelegramMosaic(BuildContext context, List<Uint8List> images) {
    const gap = 1.5;

    if (images.length == 1) {
      return SizedBox(
        width: 248,
        height: 204,
        child: _buildMosaicTile(context, images.first),
      );
    }

    if (images.length == 2) {
      return SizedBox(
        width: 266,
        height: 186,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildMosaicTile(context, images[0])),
            const SizedBox(width: gap),
            Expanded(child: _buildMosaicTile(context, images[1])),
          ],
        ),
      );
    }

    if (images.length == 3) {
      return SizedBox(
        width: 266,
        height: 214,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: _buildMosaicTile(context, images[0]),
            ),
            const SizedBox(width: gap),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMosaicTile(context, images[1])),
                  const SizedBox(height: gap),
                  Expanded(child: _buildMosaicTile(context, images[2])),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (images.length == 4) {
      return SizedBox(
        width: 266,
        height: 230,
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMosaicTile(context, images[0])),
                  const SizedBox(width: gap),
                  Expanded(child: _buildMosaicTile(context, images[1])),
                ],
              ),
            ),
            const SizedBox(height: gap),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMosaicTile(context, images[2])),
                  const SizedBox(width: gap),
                  Expanded(child: _buildMosaicTile(context, images[3])),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 5 images: 2 wide on top + 3 equal on bottom (edge-to-edge Telegram collage)
    return SizedBox(
      width: 268,
      height: 236,
      child: Column(
        children: [
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMosaicTile(context, images[0])),
                const SizedBox(width: gap),
                Expanded(child: _buildMosaicTile(context, images[1])),
              ],
            ),
          ),
          const SizedBox(height: gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMosaicTile(context, images[2])),
                const SizedBox(width: gap),
                Expanded(child: _buildMosaicTile(context, images[3])),
                const SizedBox(width: gap),
                Expanded(child: _buildMosaicTile(context, images[4])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openImageLightbox(BuildContext context, Uint8List bytes) {
    HapticFeedback.selectionClick();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        color: CupertinoColors.black.withValues(alpha: 0.94),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 12,
                right: 16,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 40),
                  color: CupertinoColors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Icon(
                    CupertinoIcons.xmark,
                    color: CupertinoColors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Plain full-width AI response (no header, no box, no internet notice) + Copy/Like/Dislike actions.
  Widget _buildAiText(BuildContext context) {
    final haloColor = AppColors.chatWallpaper(context);
    final accent = AppColors.primary(context);
    final muted = AppColors.secondaryLabel(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(
        top: AppSpacing.s4,
        bottom: AppSpacing.s16,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.message.content,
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

          if (widget.message.sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: widget.message.sources.map((source) {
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
                    widget.onSourceTap?.call(source);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.book_fill,
                        size: 13,
                        color: accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${source.bookTitle} · b.${source.pageNumber}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: AppSpacing.s8),

          // Copy, Like, Dislike action row
          Row(
            children: [
              _ActionIconButton(
                icon: _copied
                    ? CupertinoIcons.checkmark_alt
                    : CupertinoIcons.doc_on_doc,
                color: _copied ? accent : muted,
                semanticLabel: 'Koobiyeey',
                onPressed: _handleCopy,
              ),
              const SizedBox(width: AppSpacing.s4),
              _ActionIconButton(
                icon: _reaction == 'like'
                    ? CupertinoIcons.hand_thumbsup_fill
                    : CupertinoIcons.hand_thumbsup,
                color: _reaction == 'like' ? accent : muted,
                semanticLabel: 'Waa fiican tahay',
                onPressed: _handleLike,
              ),
              const SizedBox(width: AppSpacing.s4),
              _ActionIconButton(
                icon: _reaction == 'dislike'
                    ? CupertinoIcons.hand_thumbsdown_fill
                    : CupertinoIcons.hand_thumbsdown,
                color: _reaction == 'dislike' ? accent : muted,
                semanticLabel: 'Ma fiicna',
                onPressed: _handleDislike,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String semanticLabel;
  final VoidCallback onPressed;

  const _ActionIconButton({
    required this.icon,
    required this.color,
    required this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: const EdgeInsets.all(6),
        minimumSize: const Size(34, 34),
        onPressed: onPressed,
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }
}

class _DislikeFeedbackSheet extends StatefulWidget {
  const _DislikeFeedbackSheet();

  @override
  State<_DislikeFeedbackSheet> createState() => _DislikeFeedbackSheetState();
}

class _DislikeFeedbackSheetState extends State<_DislikeFeedbackSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _selectedReason;
  double _dragOffset = 0.0;

  static const List<String> _reasons = [
    'Jawaabtu ma saxna',
    'Sharraxaaddu ma cadda',
    'Buugga kuma jirto',
    'Khalad kale',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset = (_dragOffset + details.delta.dy).clamp(0.0, 320.0);
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 80 || velocity > 450) {
      Navigator.of(context).pop(false);
    } else {
      setState(() => _dragOffset = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return GestureDetector(
      onVerticalDragUpdate: _handleDragUpdate,
      onVerticalDragEnd: _handleDragEnd,
      child: AnimatedContainer(
        duration: _dragOffset == 0.0
            ? const Duration(milliseconds: 220)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dragOffset, 0),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusSheet),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: const EdgeInsets.only(
                  top: AppSpacing.s12,
                  bottom: AppSpacing.s24,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background(context).withValues(alpha: 0.94),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppSpacing.radiusSheet),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.glassBorder(context),
                      width: 0.6,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: DefaultTextStyle(
                    style: AppTypography.body(context).copyWith(
                      decoration: TextDecoration.none,
                    ),
                    child: Padding(
                      padding: AppSpacing.screenPadding,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 38,
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppColors.separator(context),
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Maxaa qaldamay?',
                                  style: AppTypography.title2(context),
                                ),
                              ),
                              IosGlassCircleButton(
                                icon: CupertinoIcons.xmark,
                                size: 36,
                                semanticLabel: 'Xir',
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          Wrap(
                            spacing: AppSpacing.s8,
                            runSpacing: AppSpacing.s8,
                            children: _reasons.map((reason) {
                              final isSelected = _selectedReason == reason;
                              return CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                color: isSelected
                                    ? accent
                                    : AppColors.cardBackground(context),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusPill,
                                ),
                                minimumSize: const Size(44, 34),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedReason = reason);
                                },
                                child: Text(
                                  reason,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? CupertinoColors.white
                                        : AppColors.label(context),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          Container(
                            decoration: ShapeDecoration(
                              color: AppColors.cardBackground(context),
                              shape: AppSpacing.continuousShape(
                                AppSpacing.radiusCard,
                                side: BorderSide(
                                  color: AppColors.separator(context),
                                  width: 0.6,
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.all(AppSpacing.s12),
                            child: CupertinoTextField(
                              controller: _controller,
                              placeholder: 'Faahfaahin dheeraad ah qor...',
                              placeholderStyle: TextStyle(
                                color: AppColors.secondaryLabel(context),
                                fontSize: 15,
                              ),
                              style: TextStyle(
                                color: AppColors.label(context),
                                fontSize: 15,
                              ),
                              maxLines: 3,
                              minLines: 2,
                              decoration: null,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          IosPrimaryButton(
                            label: 'Dir Feedback',
                            onPressed: () {
                              Navigator.of(context).pop(true);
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
      ),
    );
  }
}
