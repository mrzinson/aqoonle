import 'dart:async';
import 'dart:math' as math;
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
  final VoidCallback? onResend;
  final VoidCallback? onOpenPreferences;
  final void Function(String prompt)? onQuickReply;

  const ChatMessageItem({
    super.key,
    required this.message,
    this.onSourceTap,
    this.onRegenerate,
    this.onResend,
    this.onOpenPreferences,
    this.onQuickReply,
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

  /// Clean user message: standalone natural-aspect images (no frame) + text bubble below.
  Widget _buildUserBubble(BuildContext context) {
    final images = widget.message.images;
    final hasText = widget.message.content.isNotEmpty;
    final hasImages = images.isNotEmpty;
    final status = widget.message.sendStatus;
    final bottomMargin =
        status == MessageSendStatus.sent ? AppSpacing.s12 : AppSpacing.s4;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (hasImages)
            Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.s4,
                bottom: hasText ? AppSpacing.s8 : bottomMargin,
                left: 44,
              ),
              child: _buildUserImageStrip(context, images),
            ),
          if (hasText)
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              margin: EdgeInsets.only(
                top: hasImages ? 0 : AppSpacing.s4,
                bottom: bottomMargin,
                left: 56,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary(context),
                borderRadius: BorderRadius.circular(14.0),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary(context).withValues(alpha: 0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                widget.message.content,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: CupertinoColors.white,
                ),
              ),
            ),
          if (status == MessageSendStatus.sending)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8, right: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CupertinoActivityIndicator(radius: 6),
                  const SizedBox(width: 6),
                  Text(
                    hasImages ? 'Uploading & sending...' : 'Sending...',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.secondaryLabel(context),
                    ),
                  ),
                ],
              ),
            ),
          if (status == MessageSendStatus.failedNoInternet ||
              status == MessageSendStatus.failedError)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12, right: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    status == MessageSendStatus.failedNoInternet
                        ? CupertinoIcons.wifi_slash
                        : CupertinoIcons.exclamationmark_circle,
                    size: 13,
                    color: AppColors.destructive,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      status == MessageSendStatus.failedNoInternet
                          ? 'No internet'
                          : (widget.message.sendErrorText ?? 'Failed to send'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.destructive,
                      ),
                    ),
                  ),
                  if (widget.onResend != null) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onResend!();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary(context)
                              .withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.arrow_clockwise,
                              size: 11,
                              color: AppColors.primary(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Resend',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUserImageStrip(BuildContext context, List<Uint8List> images) {
    if (images.length == 1) {
      return GestureDetector(
        onTap: () => _openImageLightbox(context, images.first),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 196,
              maxHeight: 196,
            ),
            child: Image.memory(
              images.first,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width - 56,
        maxHeight: 148,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var idx = 0; idx < images.length; idx++) ...[
              if (idx > 0) const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _openImageLightbox(context, images[idx]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 185,
                      maxHeight: 144,
                    ),
                    child: Image.memory(
                      images[idx],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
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

  /// Structured AI response with Telegram-style thinking dissolve + accent Markdown formatting.
  Widget _buildAiText(BuildContext context) {
    final accent = AppColors.primary(context);
    final muted = AppColors.secondaryLabel(context);
    final isThinking =
        widget.message.content.isEmpty && widget.message.thinkingPhase != null;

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
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale:
                      Tween<double>(begin: 0.95, end: 1.0).animate(animation),
                  alignment: AlignmentDirectional.topStart
                      .resolve(Directionality.of(context)),
                  child: child,
                ),
              );
            },
            child: isThinking
                ? _RotatingThinkingStatus(
                    key: const ValueKey('thinking_loader'),
                    phase: widget.message.thinkingPhase ?? 'thinking',
                  )
                : _FormattedAiContent(
                    key: const ValueKey('formatted_ai'),
                    content: widget.message.content,
                    onQuickReply: widget.onQuickReply,
                  ),
          ),
          if (!isThinking && widget.message.sources.isNotEmpty) ...[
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
          if (!isThinking && widget.message.textbooksOnlyApplied) ...[
            const SizedBox(height: AppSpacing.s8),
            GestureDetector(
              onTap: widget.onOpenPreferences,
              child: Text(
                'Textbooks Only is ON — tap the header above to turn it off.',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.tertiaryLabel(context),
                ),
              ),
            ),
          ],
          if (!isThinking && widget.message.content.isNotEmpty) ...[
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
        ],
      ),
    );
  }
}

/// Animated 3-orbiting-dots thinking / reading-image loader.
class _RotatingThinkingStatus extends StatefulWidget {
  final String phase;

  const _RotatingThinkingStatus({
    super.key,
    required this.phase,
  });

  @override
  State<_RotatingThinkingStatus> createState() =>
      _RotatingThinkingStatusState();
}

class _RotatingThinkingStatusState extends State<_RotatingThinkingStatus>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  Timer? _phraseTimer;
  int _phraseIndex = 0;

  static const List<String> _thinkingPhrases = [
    'Thinking...',
    'Reading your textbooks...',
    'Checking curriculum notes...',
    'Preparing a clear explanation...',
  ];

  static const List<String> _imagePhrases = [
    'Reading image...',
    'Analyzing details in your photo...',
    'Matching with curriculum...',
  ];

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _phraseTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
      if (mounted) {
        setState(() => _phraseIndex++);
      }
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final phrases =
        widget.phase == 'reading_image' ? _imagePhrases : _thinkingPhrases;
    final label = phrases[_phraseIndex % phrases.length];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(
            turns: _spinController,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CustomPaint(
                painter: _ThreeOrbitDotsPainter(color: accent),
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              label,
              key: ValueKey(label),
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppColors.secondaryLabel(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreeOrbitDotsPainter extends CustomPainter {
  final Color color;

  _ThreeOrbitDotsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.32;
    final alphas = [1.0, 0.65, 0.35];

    for (var i = 0; i < 3; i++) {
      final angle = (i * 2 * math.pi) / 3;
      final dotCenter = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final paint = Paint()..color = color.withValues(alpha: alphas[i]);
      canvas.drawCircle(dotCenter, 3.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThreeOrbitDotsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Renders AI responses cleanly with Headings, Subheadings, Lists, and Accent Highlights.
class AiMarkdownContent extends StatelessWidget {
  final String content;
  final void Function(String prompt)? onQuickReply;

  const AiMarkdownContent({
    super.key,
    required this.content,
    this.onQuickReply,
  });

  @override
  Widget build(BuildContext context) {
    return _FormattedAiContent(
      content: content,
      onQuickReply: onQuickReply,
    );
  }
}

class _FormattedAiContent extends StatelessWidget {
  final String content;
  final void Function(String prompt)? onQuickReply;

  const _FormattedAiContent({
    super.key,
    required this.content,
    this.onQuickReply,
  });

  static String _cleanMathAndArtifacts(String raw) {
    var s = raw.replaceAll(RegExp(r'<(?:bos|eos|pad|unk)>'), '');
    // Strip block/inline LaTeX delimiters without touching currency like $5 or $2.00
    s = s.replaceAll(r'\[', '').replaceAll(r'\]', '');
    s = s.replaceAll(r'\(', '').replaceAll(r'\)', '');
    s = s.replaceAllMapped(
      RegExp(r'\$\$([^$]+)\$\$'),
      (m) => m.group(1)!.trim(),
    );
    s = s.replaceAllMapped(
      RegExp(r'\$([^$\n]*[\\^_=+\-*/a-zA-Z][^$\n]*)\$'),
      (m) => m.group(1)!.trim(),
    );

    // Unwrap \text{...}, \mathrm{...}, \mathbf{...}
    s = s.replaceAllMapped(
      RegExp(r'\\(?:text|mathrm|mathbf|mathit)\{([^{}]*)\}'),
      (m) => m.group(1)!,
    );
    // Fractions: \frac{a}{b} -> a/b or (a)/(b)
    for (var i = 0; i < 3; i++) {
      s = s.replaceAllMapped(
        RegExp(r'\\d?frac\{([^{}]+)\}\{([^{}]+)\}'),
        (m) {
          final numStr = m.group(1)!.trim();
          final denStr = m.group(2)!.trim();
          final n = numStr.contains(' ') ? '($numStr)' : numStr;
          final d = denStr.contains(' ') ? '($denStr)' : denStr;
          return '$n/$d';
        },
      );
    }
    // Roots: \sqrt{x} -> √(x)
    s = s.replaceAllMapped(
      RegExp(r'\\sqrt\{([^{}]+)\}'),
      (m) => '√(${m.group(1)!.trim()})',
    );

    const replacements = <String, String>{
      r'\times': '×',
      r'\div': '÷',
      r'\cdot': '·',
      r'\pm': '±',
      r'\approx': '≈',
      r'\neq': '≠',
      r'\leq': '≤',
      r'\le': '≤',
      r'\geq': '≥',
      r'\ge': '≥',
      r'\rightarrow': '→',
      r'\Rightarrow': '⇒',
      r'\to': '→',
      r'\pi': 'π',
      r'\theta': 'θ',
      r'\alpha': 'α',
      r'\beta': 'β',
      r'\gamma': 'γ',
      r'\Delta': 'Δ',
      r'\sigma': 'σ',
      r'\omega': 'ω',
      r'\infty': '∞',
      r'\circ': '°',
      r'\left': '',
      r'\right': '',
      r'\,': ' ',
      r'\;': ' ',
      r'\quad': '  ',
    };
    replacements.forEach((k, v) => s = s.replaceAll(k, v));

    s = s
        .replaceAll(RegExp(r'\^\s*\{?\s*\\?circ\s*\}?'), '°')
        .replaceAll(RegExp(r'\^\{?2\}?(?!\d)'), '²')
        .replaceAll(RegExp(r'\^\{?3\}?(?!\d)'), '³')
        .replaceAll(RegExp(r'\^\{?1\}?(?!\d)'), '¹')
        .replaceAll(RegExp(r'\^\{?0\}?(?!\d)'), '⁰');

    // Convert multiplication "2 * 3" into "2 × 3" so it doesn't trigger broken italics
    s = s.replaceAllMapped(
      RegExp(r'(\d)\s*\*\s*(\d)'),
      (m) => '${m.group(1)} × ${m.group(2)}',
    );
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final lines = _cleanMathAndArtifacts(content).split('\n');
    final widgets = <Widget>[];
    final haloColor = AppColors.chatWallpaper(context);
    final labelColor = AppColors.label(context);
    final accent = AppColors.primary(context);

    final shadows = isDark
        ? [
            Shadow(color: haloColor.withValues(alpha: 0.95), blurRadius: 8),
            Shadow(color: haloColor.withValues(alpha: 0.85), blurRadius: 16),
          ]
        : null;

    var inCodeBlock = false;
    final codeLines = <String>[];

    void flushCodeBlock() {
      if (codeLines.isEmpty) return;
      final codeText = codeLines.join('\n');
      codeLines.clear();
      widgets.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark
                ? CupertinoColors.white.withValues(alpha: 0.07)
                : CupertinoColors.black.withValues(alpha: 0.045),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.separator(context),
              width: 0.6,
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              codeText,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                height: 1.4,
                color: labelColor,
              ),
            ),
          ),
        ),
      );
    }

    final tableLines = <String>[];
    final separatorRegex = RegExp(r'^\|?[\s:\-|]+\|?$');

    void flushTable() {
      if (tableLines.isEmpty) return;
      final parsedRows = <List<String>>[];
      for (final line in tableLines) {
        if (separatorRegex.hasMatch(line)) continue;
        var stripped = line.trim();
        if (stripped.startsWith('|')) stripped = stripped.substring(1);
        if (stripped.endsWith('|')) {
          stripped = stripped.substring(0, stripped.length - 1);
        }
        final cells = stripped.split('|').map((c) => c.trim()).toList();
        if (cells.isNotEmpty) {
          parsedRows.add(cells);
        }
      }
      tableLines.clear();
      if (parsedRows.isEmpty) return;

      final colCount = parsedRows.first.length;
      final thirdHeader =
          colCount >= 3 ? parsedRows.first[2].toLowerCase() : '';
      final isFollowUpTable = onQuickReply != null &&
          colCount == 3 &&
          (thirdHeader.contains('weydii') ||
              thirdHeader.contains('ask') ||
              thirdHeader.contains('tap') ||
              thirdHeader.contains('fariin') ||
              thirdHeader.contains('qori'));

      widgets.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.separator(context),
              width: 0.8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: AppColors.separator(context),
                  width: 0.6,
                ),
                verticalInside: BorderSide(
                  color: AppColors.separator(context),
                  width: 0.6,
                ),
              ),
              children: [
                for (int r = 0; r < parsedRows.length; r++)
                  TableRow(
                    decoration: BoxDecoration(
                      color: r == 0
                          ? accent.withValues(alpha: 0.14)
                          : (r.isOdd
                              ? AppColors.cardBackground(context)
                                  .withValues(alpha: 0.45)
                              : null),
                    ),
                    children: [
                      for (int c = 0; c < colCount; c++)
                        if (isFollowUpTable && r > 0 && c == 2)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            child: _FollowUpTableButton(
                              prompt: c < parsedRows[r].length
                                  ? parsedRows[r][c]
                                      .replaceAll('**', '')
                                      .replaceAll('`', '')
                                      .trim()
                                  : '',
                              accent: accent,
                              onTap: onQuickReply!,
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: _buildRichLine(
                              c < parsedRows[r].length ? parsedRows[r][c] : '',
                              labelColor: r == 0 ? accent : labelColor,
                              accent: accent,
                              shadows: shadows,
                            ),
                          ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();

      if (trimmed.startsWith('```')) {
        flushTable();
        if (inCodeBlock) {
          flushCodeBlock();
          inCodeBlock = false;
        } else {
          inCodeBlock = true;
        }
        continue;
      }

      if (inCodeBlock) {
        codeLines.add(rawLine);
        continue;
      }

      if (trimmed.startsWith('|') && trimmed.indexOf('|', 1) != -1) {
        tableLines.add(trimmed);
        continue;
      }
      flushTable();

      if (trimmed.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }

      // Grey sub-line (> Selected option text or subtle note)
      if (trimmed.startsWith('> ')) {
        final subText = trimmed.substring(2).trim();
        if (subText.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 6, top: 1),
              child: _buildRichLine(
                subText,
                labelColor: AppColors.secondaryLabel(context),
                accent: AppColors.secondaryLabel(context),
                shadows: null,
                baseFontSize: 13.5,
              ),
            ),
          );
        }
        continue;
      }

      // Horizontal Divider (---, ***, ___)
      if (trimmed == '---' || trimmed == '***' || trimmed == '___') {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(
              height: 0.6,
              color: AppColors.separator(context),
            ),
          ),
        );
        continue;
      }

      // Main Heading (# or ##)
      if (trimmed.startsWith('## ') || trimmed.startsWith('# ')) {
        final heading = trimmed
            .replaceFirst(RegExp(r'^#{1,2}\s+'), '')
            .replaceAll('**', '')
            .trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Text(
              heading,
              style: TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: labelColor,
                shadows: shadows,
              ),
            ),
          ),
        );
        continue;
      }

      // Subheading (### or #### or #####)
      if (RegExp(r'^#{3,6}\s+').hasMatch(trimmed)) {
        final sub = trimmed
            .replaceFirst(RegExp(r'^#{3,6}\s+'), '')
            .replaceAll('**', '')
            .trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 3),
            child: Text(
              sub,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: accent,
                shadows: shadows,
              ),
            ),
          ),
        );
        continue;
      }

      // Numbered list (1. ...)
      final numMatch = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(trimmed);
      if (numMatch != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    numMatch.group(1)!,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                      color: accent,
                      shadows: shadows,
                    ),
                  ),
                ),
                Expanded(
                  child: _buildRichLine(
                    numMatch.group(2)!,
                    labelColor: labelColor,
                    accent: accent,
                    shadows: shadows,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Bullet list (- ... or * ...)
      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9, right: 9, left: 4),
                  child: Container(
                    width: 5.5,
                    height: 5.5,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: _buildRichLine(
                    trimmed.substring(2),
                    labelColor: labelColor,
                    accent: accent,
                    shadows: shadows,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Normal paragraph
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 2),
          child: _buildRichLine(
            trimmed,
            labelColor: labelColor,
            accent: accent,
            shadows: shadows,
          ),
        ),
      );
    }
    flushCodeBlock();
    flushTable();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _buildRichLine(
    String line, {
    required Color labelColor,
    required Color accent,
    required List<Shadow>? shadows,
    double baseFontSize = 16,
  }) {
    final spans = <InlineSpan>[];
    final tokenRegex = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)');
    var lastEnd = 0;

    for (final match in tokenRegex.allMatches(line)) {
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: line.substring(lastEnd, match.start).replaceAll('*', ''),
          ),
        );
      }
      final raw = match.group(0)!;
      if (raw.startsWith('**')) {
        spans.add(
          TextSpan(
            text: raw.substring(2, raw.length - 2),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        );
      } else if (raw.startsWith('*')) {
        spans.add(
          TextSpan(
            text: raw.substring(1, raw.length - 1),
            style: const TextStyle(
              fontStyle: FontStyle.italic,
            ),
          ),
        );
      } else if (raw.startsWith('`')) {
        spans.add(
          TextSpan(
            text: raw.substring(1, raw.length - 1),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        );
      }
      lastEnd = match.end;
    }

    final sanitized = line.replaceAll('**', '');
    // Fallback if unmatched ** remained
    if (lastEnd < line.length) {
      spans.add(
        TextSpan(text: line.substring(lastEnd).replaceAll('*', '')),
      );
    }

    // Only set RTL when the line actually starts with Arabic (after leading symbols)
    // so "1 = أ" or Somali sentences with Arabic quotes do not reverse punctuation.
    final leadStripped =
        sanitized.replaceFirst(RegExp(r'^[\s\*\-#\d\.\)>]+'), '');
    final startsWithArabic = RegExp(r'^[\u0600-\u06FF]').hasMatch(leadStripped);

    return RichText(
      textDirection: startsWithArabic ? TextDirection.rtl : null,
      text: TextSpan(
        style: TextStyle(
          fontSize: baseFontSize,
          height: 1.52,
          color: labelColor,
          shadows: shadows,
        ),
        children: spans,
      ),
    );
  }
}

class _FollowUpTableButton extends StatelessWidget {
  final String prompt;
  final Color accent;
  final void Function(String prompt) onTap;

  const _FollowUpTableButton({
    required this.prompt,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (prompt.isEmpty) return const SizedBox.shrink();
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      minimumSize: const Size(0, 34),
      color: accent.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
      onPressed: () {
        HapticFeedback.lightImpact();
        onTap(prompt);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              prompt,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            CupertinoIcons.arrow_up_circle_fill,
            size: 16,
            color: accent,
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
