import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/chat/presentation/widgets/chat_message_item.dart';

class AskAiTurn {
  final bool isUser;
  final String text;
  final Uint8List? imageBytes;
  final bool isStreaming;

  const AskAiTurn({
    required this.isUser,
    required this.text,
    this.imageBytes,
    this.isStreaming = false,
  });

  AskAiTurn copyWith({
    String? text,
    bool? isStreaming,
  }) {
    return AskAiTurn(
      isUser: isUser,
      text: text ?? this.text,
      imageBytes: imageBytes,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

/// Interactive TikTok Visual Search / Circle-to-Search style crop overlay
/// placed over the locked PDF page.
class VisualCropOverlay extends StatelessWidget {
  final Rect? cropRect;
  final ValueChanged<Rect?> onCropChanged;

  const VisualCropOverlay({
    super.key,
    required this.cropRect,
    required this.onCropChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        Offset? dragStart;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            HapticFeedback.selectionClick();
            dragStart = details.localPosition;
            onCropChanged(
              Rect.fromPoints(details.localPosition, details.localPosition),
            );
          },
          onPanUpdate: (details) {
            final start = dragStart ?? details.localPosition;
            final clamped = Offset(
              details.localPosition.dx.clamp(0.0, constraints.maxWidth),
              details.localPosition.dy.clamp(0.0, constraints.maxHeight),
            );
            onCropChanged(Rect.fromPoints(start, clamped));
          },
          onPanEnd: (_) {
            if (cropRect != null &&
                (cropRect!.width < 24 || cropRect!.height < 24)) {
              onCropChanged(null);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _CropScrimPainter(
                  cropRect: cropRect,
                  accent: accent,
                ),
              ),
              if (cropRect == null)
                Positioned(
                  top: 16,
                  left: 20,
                  right: 20,
                  child: Center(
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                CupertinoColors.black.withValues(alpha: 0.62),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.55),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.viewfinder,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 8),
                              const Flexible(
                                child: Text(
                                  'Ku xarriiq su’aasha aad rabto (ama toos u dir bogga)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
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
                ),
              if (cropRect != null)
                Positioned(
                  top: (cropRect!.top - 36)
                      .clamp(12.0, constraints.maxHeight - 44),
                  right: (constraints.maxWidth - cropRect!.right)
                      .clamp(12.0, constraints.maxWidth - 96),
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                    color: CupertinoColors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onCropChanged(null);
                    },
                    child: const Text(
                      'Nadiifi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CropScrimPainter extends CustomPainter {
  final Rect? cropRect;
  final Color accent;

  _CropScrimPainter({required this.cropRect, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    if (cropRect == null || cropRect!.width < 8 || cropRect!.height < 8) {
      canvas.drawRect(
        fullRect,
        Paint()..color = CupertinoColors.black.withValues(alpha: 0.16),
      );
      return;
    }

    final rrect = RRect.fromRectAndRadius(cropRect!, const Radius.circular(14));
    final path = Path()
      ..addRect(fullRect)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      path,
      Paint()..color = CupertinoColors.black.withValues(alpha: 0.48),
    );

    // Glowing accent border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Corner indicator dots
    final dotPaint = Paint()..color = CupertinoColors.white;
    for (final pt in [
      cropRect!.topLeft,
      cropRect!.topRight,
      cropRect!.bottomLeft,
      cropRect!.bottomRight,
    ]) {
      canvas.drawCircle(pt, 4.5, Paint()..color = accent);
      canvas.drawCircle(pt, 2.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CropScrimPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect || oldDelegate.accent != accent;
  }
}

/// Liquid Glass bottom bar that expands smoothly into a mini-chat sheet once
/// the student sends their cropped question or prompt.
class PdfAskAiSheet extends StatefulWidget {
  final Uint8List? previewThumbnail;
  final bool hasCrop;
  final List<AskAiTurn> turns;
  final bool isGenerating;
  final String? errorText;
  final void Function(String prompt) onSend;
  final VoidCallback onClose;

  const PdfAskAiSheet({
    super.key,
    required this.previewThumbnail,
    required this.hasCrop,
    required this.turns,
    required this.isGenerating,
    required this.errorText,
    required this.onSend,
    required this.onClose,
  });

  @override
  State<PdfAskAiSheet> createState() => _PdfAskAiSheetState();
}

class _PdfAskAiSheetState extends State<PdfAskAiSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _collapsedToPeek = false;

  static const List<String> _quickPrompts = [
    'Xalli su’aashan',
    'Ii sharax',
    'Soo koob',
  ];

  @override
  void didUpdateWidget(covariant PdfAskAiSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.turns.isEmpty && widget.turns.isNotEmpty) {
      _collapsedToPeek = false;
    }
    if (widget.turns.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _submit([String? preset]) {
    if (widget.isGenerating) return;
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty && widget.turns.isNotEmpty) return;
    HapticFeedback.lightImpact();
    if (preset == null) _controller.clear();
    widget.onSend(text.isEmpty ? 'Ii sharax qaybtan sawirka ku jirta.' : text);
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final isDark = AppColors.isDark(context);
    final hasConversation = widget.turns.isNotEmpty;
    final screenH = MediaQuery.of(context).size.height;
    final targetHeight = !hasConversation
        ? null
        : (_collapsedToPeek ? 150.0 : (screenH * 0.72).clamp(360.0, 620.0));

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: targetHeight,
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF141416) : const Color(0xFFFDFDFD))
                .withValues(alpha: 0.78),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(
              top: BorderSide(
                color: CupertinoColors.white
                    .withValues(alpha: isDark ? 0.16 : 0.65),
                width: 0.9,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top grabber + header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                    child: Row(
                      children: [
                        if (widget.previewThumbnail != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              widget.previewThumbnail!,
                              width: 34,
                              height: 34,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ] else ...[
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              CupertinoIcons.sparkles,
                              size: 16,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ask AI',
                                style: AppTypography.headline(context),
                              ),
                              Text(
                                widget.hasCrop
                                    ? 'Qaybta la jaray waa diyaar'
                                    : 'Ku xarriiq su’aasha ama bogga weydii',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption(context),
                              ),
                            ],
                          ),
                        ),
                        if (hasConversation)
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(36, 36),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(
                                  () => _collapsedToPeek = !_collapsedToPeek);
                            },
                            child: Icon(
                              _collapsedToPeek
                                  ? CupertinoIcons.chevron_up
                                  : CupertinoIcons.chevron_down,
                              size: 18,
                              color: AppColors.secondaryLabel(context),
                            ),
                          ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(36, 36),
                          onPressed: widget.onClose,
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 22,
                            color: AppColors.secondaryLabel(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Expanded conversation list
                  if (hasConversation && !_collapsedToPeek)
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        itemCount: widget.turns.length,
                        itemBuilder: (context, idx) {
                          final turn = widget.turns[idx];
                          if (turn.isUser) {
                            return Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  turn.text,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    color: CupertinoColors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: turn.text.isEmpty && turn.isStreaming
                                ? const Row(
                                    children: [
                                      CupertinoActivityIndicator(radius: 10),
                                      SizedBox(width: 8),
                                      Text(
                                        'Aqoonle AI wuu ka fakarayaa...',
                                        style: TextStyle(fontSize: 13.5),
                                      ),
                                    ],
                                  )
                                : AiMarkdownContent(
                                    content: turn.text,
                                    onQuickReply: (q) => _submit(q),
                                  ),
                          );
                        },
                      ),
                    ),

                  if (widget.errorText != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Text(
                        widget.errorText!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.destructive,
                        ),
                      ),
                    ),

                  // Quick-action chips before first send
                  if (!hasConversation)
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _quickPrompts.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final p = _quickPrompts[idx];
                          return CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 32),
                            color: accent.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            onPressed:
                                widget.isGenerating ? null : () => _submit(p),
                            child: Text(
                              p,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Custom caption / follow-up input bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            controller: _controller,
                            placeholder: hasConversation
                                ? 'Su’aal kale weydii...'
                                : 'Qor su’aashaada ama caption (ikhtiyaari)...',
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cardBackground(context)
                                  .withValues(alpha: 0.85),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                              border: Border.all(
                                color: AppColors.separator(context),
                                width: 0.6,
                              ),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(42, 42),
                          color: accent,
                          borderRadius: BorderRadius.circular(21),
                          onPressed:
                              widget.isGenerating ? null : () => _submit(),
                          child: widget.isGenerating
                              ? const CupertinoActivityIndicator(
                                  color: CupertinoColors.white,
                                )
                              : const Icon(
                                  CupertinoIcons.arrow_up,
                                  size: 20,
                                  color: CupertinoColors.white,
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
