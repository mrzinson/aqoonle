import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/chat/presentation/widgets/chat_message_item.dart';
import 'aqoonle_logo.dart';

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

enum _DragHandle {
  none,
  move,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
  lasso
}

/// TikTok Visual Search style crop overlay: supports both freehand lasso
/// drawing (glowing cyan/white stroke) and draggable rounded corner brackets.
class VisualCropOverlay extends StatefulWidget {
  final Rect? cropRect;
  final ValueChanged<Rect?> onCropChanged;
  final ValueChanged<Rect?> onCropCommitted;

  const VisualCropOverlay({
    super.key,
    required this.cropRect,
    required this.onCropChanged,
    required this.onCropCommitted,
  });

  @override
  State<VisualCropOverlay> createState() => _VisualCropOverlayState();
}

class _VisualCropOverlayState extends State<VisualCropOverlay> {
  _DragHandle _activeHandle = _DragHandle.none;
  Offset? _lastPos;
  Rect? _localRect;
  List<Offset> _lassoPoints = [];

  @override
  void initState() {
    super.initState();
    _localRect = widget.cropRect;
  }

  @override
  void didUpdateWidget(covariant VisualCropOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cropRect != oldWidget.cropRect &&
        _activeHandle == _DragHandle.none) {
      _localRect = widget.cropRect;
    }
  }

  _DragHandle _hitTest(Offset pos, Rect r) {
    const hit = 28.0;
    if ((pos - r.topLeft).distance <= hit) return _DragHandle.topLeft;
    if ((pos - r.topRight).distance <= hit) return _DragHandle.topRight;
    if ((pos - r.bottomLeft).distance <= hit) return _DragHandle.bottomLeft;
    if ((pos - r.bottomRight).distance <= hit) return _DragHandle.bottomRight;
    if (r.contains(pos)) return _DragHandle.move;
    return _DragHandle.none;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final rect = _localRect ??
            Rect.fromCenter(
              center: Offset(maxW / 2, maxH * 0.42),
              width: (maxW * 0.78).clamp(160.0, 340.0),
              height: (maxH * 0.28).clamp(120.0, 240.0),
            );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            HapticFeedback.selectionClick();
            _lastPos = details.localPosition;
            final handle = _hitTest(details.localPosition, rect);
            if (handle == _DragHandle.none) {
              _activeHandle = _DragHandle.lasso;
              final p = Offset(
                details.localPosition.dx.clamp(0.0, maxW),
                details.localPosition.dy.clamp(0.0, maxH),
              );
              setState(() => _lassoPoints = [p]);
            } else {
              _activeHandle = handle;
              _localRect = rect;
              _lassoPoints = [];
              widget.onCropChanged(_localRect);
            }
          },
          onPanUpdate: (details) {
            if (_activeHandle == _DragHandle.lasso) {
              final p = Offset(
                details.localPosition.dx.clamp(0.0, maxW),
                details.localPosition.dy.clamp(0.0, maxH),
              );
              setState(() => _lassoPoints = [..._lassoPoints, p]);
              return;
            }
            final cur = _localRect ?? rect;
            final dx = details.localPosition.dx -
                (_lastPos?.dx ?? details.localPosition.dx);
            final dy = details.localPosition.dy -
                (_lastPos?.dy ?? details.localPosition.dy);
            _lastPos = details.localPosition;

            const minSize = 56.0;
            Rect next = cur;
            switch (_activeHandle) {
              case _DragHandle.move:
                final nx = (cur.left + dx).clamp(0.0, maxW - cur.width);
                final ny = (cur.top + dy).clamp(0.0, maxH - cur.height);
                next = Rect.fromLTWH(nx, ny, cur.width, cur.height);
                break;
              case _DragHandle.topLeft:
                next = Rect.fromLTRB(
                  (cur.left + dx).clamp(0.0, cur.right - minSize),
                  (cur.top + dy).clamp(0.0, cur.bottom - minSize),
                  cur.right,
                  cur.bottom,
                );
                break;
              case _DragHandle.topRight:
                next = Rect.fromLTRB(
                  cur.left,
                  (cur.top + dy).clamp(0.0, cur.bottom - minSize),
                  (cur.right + dx).clamp(cur.left + minSize, maxW),
                  cur.bottom,
                );
                break;
              case _DragHandle.bottomLeft:
                next = Rect.fromLTRB(
                  (cur.left + dx).clamp(0.0, cur.right - minSize),
                  cur.top,
                  cur.right,
                  (cur.bottom + dy).clamp(cur.top + minSize, maxH),
                );
                break;
              case _DragHandle.bottomRight:
                next = Rect.fromLTRB(
                  cur.left,
                  cur.top,
                  (cur.right + dx).clamp(cur.left + minSize, maxW),
                  (cur.bottom + dy).clamp(cur.top + minSize, maxH),
                );
                break;
              case _DragHandle.lasso:
              case _DragHandle.none:
                break;
            }
            setState(() => _localRect = next);
            widget.onCropChanged(next);
          },
          onPanEnd: (_) {
            if (_activeHandle == _DragHandle.lasso && _lassoPoints.length > 2) {
              var minX = double.infinity;
              var minY = double.infinity;
              var maxX = -double.infinity;
              var maxY = -double.infinity;
              for (final p in _lassoPoints) {
                if (p.dx < minX) minX = p.dx;
                if (p.dy < minY) minY = p.dy;
                if (p.dx > maxX) maxX = p.dx;
                if (p.dy > maxY) maxY = p.dy;
              }
              final lassoRect = Rect.fromLTRB(
                (minX - 10).clamp(0.0, maxW),
                (minY - 10).clamp(0.0, maxH),
                (maxX + 10).clamp(0.0, maxW),
                (maxY + 10).clamp(0.0, maxH),
              );
              _activeHandle = _DragHandle.none;
              if (lassoRect.width >= 36 && lassoRect.height >= 36) {
                setState(() {
                  _lassoPoints = [];
                  _localRect = lassoRect;
                });
                widget.onCropChanged(lassoRect);
                widget.onCropCommitted(lassoRect);
                return;
              }
              setState(() => _lassoPoints = []);
              return;
            }
            _activeHandle = _DragHandle.none;
            final finalRect = _localRect ?? rect;
            if (finalRect.width < 48 || finalRect.height < 48) {
              final reset = Rect.fromCenter(
                center: finalRect.center,
                width: 180,
                height: 120,
              );
              setState(() => _localRect = reset);
              widget.onCropCommitted(reset);
            } else {
              widget.onCropCommitted(finalRect);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _TikTokCropPainter(
                  cropRect: rect,
                  lassoPoints: _lassoPoints,
                ),
              ),
              Positioned(
                bottom: 14,
                left: 20,
                right: 20,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: CupertinoColors.black.withValues(alpha: 0.65),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: const Text(
                      'Ku xariiq ama ku beeg su’aasha',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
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

class _TikTokCropPainter extends CustomPainter {
  final Rect cropRect;
  final List<Offset> lassoPoints;

  _TikTokCropPainter({required this.cropRect, this.lassoPoints = const []});

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(cropRect, const Radius.circular(18));
    final path = Path()
      ..addRect(fullRect)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      path,
      Paint()..color = CupertinoColors.black.withValues(alpha: 0.56),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = CupertinoColors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final cornerPaint = Paint()
      ..color = CupertinoColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    const arm = 22.0;
    const r = 16.0;

    canvas.drawPath(
      Path()
        ..moveTo(cropRect.left, cropRect.top + arm)
        ..lineTo(cropRect.left, cropRect.top + r)
        ..quadraticBezierTo(
            cropRect.left, cropRect.top, cropRect.left + r, cropRect.top)
        ..lineTo(cropRect.left + arm, cropRect.top),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.right - arm, cropRect.top)
        ..lineTo(cropRect.right - r, cropRect.top)
        ..quadraticBezierTo(
            cropRect.right, cropRect.top, cropRect.right, cropRect.top + r)
        ..lineTo(cropRect.right, cropRect.top + arm),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.left, cropRect.bottom - arm)
        ..lineTo(cropRect.left, cropRect.bottom - r)
        ..quadraticBezierTo(
            cropRect.left, cropRect.bottom, cropRect.left + r, cropRect.bottom)
        ..lineTo(cropRect.left + arm, cropRect.bottom),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.right - arm, cropRect.bottom)
        ..lineTo(cropRect.right - r, cropRect.bottom)
        ..quadraticBezierTo(cropRect.right, cropRect.bottom, cropRect.right,
            cropRect.bottom - r)
        ..lineTo(cropRect.right, cropRect.bottom - arm),
      cornerPaint,
    );

    if (lassoPoints.length > 1) {
      final lassoPath = Path()
        ..moveTo(lassoPoints.first.dx, lassoPoints.first.dy);
      for (var i = 1; i < lassoPoints.length; i++) {
        lassoPath.lineTo(lassoPoints[i].dx, lassoPoints[i].dy);
      }
      canvas.drawPath(
        lassoPath,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.70)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawPath(
        lassoPath,
        Paint()
          ..color = CupertinoColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TikTokCropPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect ||
        oldDelegate.lassoPoints != lassoPoints;
  }
}

/// True Liquid-Glass Ask Aqoonle sheet: translucent frosted glass so the book
/// page remains visible behind it, with rounded glowing controls and mini-chat.
class PdfAskAiSheet extends StatefulWidget {
  final Uint8List? previewThumbnail;
  final bool isVisualCropActive;
  final int currentPage;
  final int totalPages;
  final int autoCollapseToken;
  final List<AskAiTurn> turns;
  final bool isGenerating;
  final String? errorText;
  final VoidCallback onToggleVisualCrop;
  final VoidCallback? onOpenChapters;
  final void Function(String prompt) onSend;
  final VoidCallback onClose;

  const PdfAskAiSheet({
    super.key,
    required this.previewThumbnail,
    required this.isVisualCropActive,
    required this.currentPage,
    required this.totalPages,
    this.autoCollapseToken = 0,
    required this.turns,
    required this.isGenerating,
    required this.errorText,
    required this.onToggleVisualCrop,
    this.onOpenChapters,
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
  double? _manualHeight;

  static const List<String> _quickPrompts = [
    'Xalli su’aashan',
    'Ii sharax boggan',
    'Soo koob cutubkan',
  ];

  @override
  void didUpdateWidget(covariant PdfAskAiSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isVisualCropActive && widget.isVisualCropActive) {
      _collapsedToPeek = true;
      _manualHeight = null;
    }
    if (oldWidget.autoCollapseToken != widget.autoCollapseToken) {
      _collapsedToPeek = true;
      _manualHeight = null;
    }
    if (!oldWidget.isGenerating && widget.isGenerating) {
      _collapsedToPeek = false;
      _manualHeight = null;
    }
    if (oldWidget.turns.isEmpty && widget.turns.isNotEmpty) {
      _collapsedToPeek = false;
      _manualHeight = null;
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
    final hasCroppedPreview = widget.previewThumbnail != null;
    if (text.isEmpty && !hasCroppedPreview && widget.turns.isNotEmpty) return;
    HapticFeedback.lightImpact();
    if (preset == null) _controller.clear();
    setState(() {
      _collapsedToPeek = false;
      _manualHeight = null;
    });
    widget.onSend(
      text.isEmpty
          ? (hasCroppedPreview
              ? 'Xalli qaybta sawirka ku jirta.'
              : 'Ii sharax waxa boggan ku qoran.')
          : text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final isDark = AppColors.isDark(context);
    final hasConversation = widget.turns.isNotEmpty;
    final screenH = MediaQuery.of(context).size.height;
    final expandedH = (screenH * 0.72).clamp(360.0, 640.0);
    const peekH = 156.0;
    final targetHeight = !hasConversation
        ? null
        : (_manualHeight ?? (_collapsedToPeek ? peekH : expandedH));

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 36, sigmaY: 36),
        child: AnimatedContainer(
          duration: _manualHeight != null
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: targetHeight,
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF101014) : CupertinoColors.white)
                .withValues(alpha: isDark ? 0.50 : 0.64),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: CupertinoColors.white.withValues(
                  alpha: isDark ? 0.22 : 0.80,
                ),
                width: 1.0,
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
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: hasConversation
                        ? (details) {
                            final current = _manualHeight ??
                                (_collapsedToPeek ? peekH : expandedH);
                            setState(() {
                              _manualHeight = (current - details.delta.dy)
                                  .clamp(peekH, screenH * 0.86);
                            });
                          }
                        : null,
                    onVerticalDragEnd: hasConversation
                        ? (details) {
                            final current = _manualHeight ??
                                (_collapsedToPeek ? peekH : expandedH);
                            final vy = details.primaryVelocity ?? 0;
                            setState(() {
                              _manualHeight = null;
                              if (vy > 280) {
                                _collapsedToPeek = true;
                              } else if (vy < -280) {
                                _collapsedToPeek = false;
                              } else {
                                _collapsedToPeek =
                                    current < (peekH + expandedH) * 0.45;
                              }
                            });
                          }
                        : null,
                    child: Column(
                      children: [
                        Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(top: 8, bottom: 2),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryLabel(context)
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
                          child: Row(
                            children: [
                              const AqoonleLogo(size: 34, radius: 10),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ask Aqoonle',
                                      style: AppTypography.headline(context),
                                    ),
                                    Text(
                                      widget.isVisualCropActive
                                          ? 'Qaybta la jaray waa diyaar'
                                          : 'Page ${widget.currentPage}${widget.totalPages > 0 ? ' / ${widget.totalPages}' : ''} · Toos u weydii',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption(context),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.onOpenChapters != null)
                                CupertinoButton(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: const Size(36, 36),
                                  onPressed: widget.onOpenChapters,
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBackground(context)
                                          .withValues(alpha: 0.55),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.separator(context),
                                        width: 0.6,
                                      ),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.list_bullet,
                                      size: 16,
                                      color: AppColors.label(context),
                                    ),
                                  ),
                                ),
                              if (hasConversation)
                                CupertinoButton(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: const Size(36, 36),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _manualHeight = null;
                                      _collapsedToPeek = !_collapsedToPeek;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBackground(context)
                                          .withValues(alpha: 0.55),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _collapsedToPeek
                                          ? CupertinoIcons.chevron_up
                                          : CupertinoIcons.chevron_down,
                                      size: 16,
                                      color: AppColors.label(context),
                                    ),
                                  ),
                                ),
                              CupertinoButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: const Size(36, 36),
                                onPressed: widget.onClose,
                                child: Icon(
                                  CupertinoIcons.xmark_circle_fill,
                                  size: 24,
                                  color: AppColors.secondaryLabel(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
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
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.30),
                                      blurRadius: 12,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (turn.imageBytes != null) ...[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 180,
                                            maxHeight: 130,
                                          ),
                                          child: Image.memory(
                                            turn.imageBytes!,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      if (turn.text.isNotEmpty)
                                        const SizedBox(height: 6),
                                    ],
                                    if (turn.text.isNotEmpty)
                                      Text(
                                        turn.text,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          color: CupertinoColors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: turn.text.isEmpty && turn.isStreaming
                                ? Row(
                                    children: [
                                      CupertinoActivityIndicator(
                                        radius: 10,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Aqoonle wuu akhrinayaa boggan...',
                                        style: AppTypography.subhead(context),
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
                              horizontal: 14,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                            color: accent.withValues(alpha: 0.18),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (isDark
                                ? const Color(0xFF1E1E24)
                                : CupertinoColors.white)
                            .withValues(alpha: isDark ? 0.72 : 0.85),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(
                          color: AppColors.separator(context)
                              .withValues(alpha: 0.55),
                          width: 0.7,
                        ),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onToggleVisualCrop();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: widget.isVisualCropActive
                                    ? accent
                                    : accent.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                                boxShadow: widget.isVisualCropActive
                                    ? [
                                        BoxShadow(
                                          color: accent.withValues(alpha: 0.45),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                CupertinoIcons.viewfinder,
                                size: 18,
                                color: widget.isVisualCropActive
                                    ? CupertinoColors.white
                                    : accent,
                              ),
                            ),
                          ),
                          if (widget.previewThumbnail != null) ...[
                            const SizedBox(width: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                widget.previewThumbnail!,
                                width: 34,
                                height: 34,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(width: 6),
                          Expanded(
                            child: CupertinoTextField(
                              controller: _controller,
                              placeholder: hasConversation
                                  ? 'Su’aal kale weydii...'
                                  : 'Weydii boggan ama su’aal qor...',
                              placeholderStyle: TextStyle(
                                fontSize: 14.5,
                                color: AppColors.tertiaryLabel(context),
                              ),
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.label(context),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              decoration: null,
                              onSubmitted: (_) => _submit(),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: widget.isGenerating ? null : () => _submit(),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.45),
                                    blurRadius: 12,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: widget.isGenerating
                                  ? const Center(
                                      child: CupertinoActivityIndicator(
                                        radius: 9,
                                        color: CupertinoColors.white,
                                      ),
                                    )
                                  : const Icon(
                                      CupertinoIcons.arrow_up,
                                      size: 19,
                                      color: CupertinoColors.white,
                                    ),
                            ),
                          ),
                        ],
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
