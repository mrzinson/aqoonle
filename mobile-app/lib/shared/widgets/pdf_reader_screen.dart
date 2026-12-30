import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/auth_api_service.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/billing/presentation/billing_provider.dart';
import '../../features/catalog/data/catalog_api_service.dart';
import '../../features/catalog/data/download_manager.dart';
import '../../features/chat/data/chat_api_service.dart';
import '../../features/chat/domain/chat_message.dart';
import 'aqoonle_logo.dart';
import 'ios_buttons.dart';
import 'ios_glass_pill.dart';
import 'pdf_ask_ai_sheet.dart';

class PdfReaderScreen extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final String pdfUrl;
  final String cacheKey;
  final int initialPage;
  final String? initialPagesMode;
  final int? initialTotalPages;

  const PdfReaderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.pdfUrl,
    required this.cacheKey,
    this.initialPage = 1,
    this.initialPagesMode,
    this.initialTotalPages,
  });

  @override
  ConsumerState<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends ConsumerState<PdfReaderScreen>
    with SingleTickerProviderStateMixin {
  final PdfViewerController _controller = PdfViewerController();
  final ScrollController _webpScrollCtrl = ScrollController();
  final GlobalKey _pdfRepaintKey = GlobalKey();
  late final AnimationController _perimeterCtrl;

  String? _localPath;
  bool _checkingCache = true;
  bool _useFastWebp = false;
  int _fastTotalPages = 0;
  double _webpItemExtent = 480.0;
  int _currentPage = 1;
  int _totalPages = 0;
  List<PdfOutlineNode> _outline = const [];

  // Ask Aqoonle state
  bool _askAiMode = false;
  bool _visualCropActive = false;
  Rect? _cropRect;
  Uint8List? _croppedThumbnail;
  List<AskAiTurn> _turns = const [];
  bool _isGeneratingAi = false;
  String? _aiErrorText;
  int _autoCollapseToken = 0;

  static final RegExp _goToPageRegex = RegExp(r'\[\[GO_TO_PAGE:(\d+)\]\]');

  @override
  void initState() {
    super.initState();
    _perimeterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _checkLocalCache();
  }

  @override
  void dispose() {
    _perimeterCtrl.dispose();
    _webpScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkLocalCache() async {
    final cachedManifest =
        CatalogApiService.instance.getCachedPagesManifest(widget.cacheKey);
    final knownWebp = widget.initialPagesMode == 'webp' &&
        (widget.initialTotalPages ?? 0) > 0;
    final immediateManifest = knownWebp
        ? (mode: 'webp', totalPages: widget.initialTotalPages!)
        : cachedManifest;

    final pathFuture =
        CatalogApiService.instance.getLocalPdfPath(widget.cacheKey);
    final manifestFuture = immediateManifest != null
        ? Future.value(immediateManifest)
        : CatalogApiService.instance.fetchPagesManifest(widget.cacheKey);

    final path = await pathFuture;
    final manifest =
        path == null ? await manifestFuture : (mode: 'pdf', totalPages: 0);

    int? savedPage;
    if (widget.initialPage <= 1) {
      try {
        final prefs = await SharedPreferences.getInstance();
        savedPage = prefs.getInt('aqoonle_pdf_page_${widget.cacheKey}');
      } catch (_) {}
    }
    if (!mounted) return;
    final isWebp =
        path == null && manifest.mode == 'webp' && manifest.totalPages > 0;
    final startPage = widget.initialPage > 1
        ? widget.initialPage
        : (savedPage != null && savedPage > 1 ? savedPage : 1);

    setState(() {
      _localPath = path;
      _useFastWebp = isWebp;
      _fastTotalPages = manifest.totalPages;
      if (isWebp) {
        _totalPages = manifest.totalPages;
        _currentPage = startPage.clamp(1, manifest.totalPages);
      } else if (startPage > 1) {
        _currentPage = startPage;
      }
      _checkingCache = false;
    });

    if (isWebp && _currentPage > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpToPage(_currentPage, animate: false);
      });
    }
  }

  void _jumpToPage(int pageNumber, {bool animate = true}) {
    final clamped =
        _totalPages > 0 ? pageNumber.clamp(1, _totalPages) : pageNumber;
    if (_useFastWebp) {
      if (!_webpScrollCtrl.hasClients) return;
      final offset = ((clamped - 1) * _webpItemExtent)
          .clamp(0.0, _webpScrollCtrl.position.maxScrollExtent);
      if (animate) {
        _webpScrollCtrl.animateTo(
          offset,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      } else {
        _webpScrollCtrl.jumpTo(offset);
      }
      setState(() => _currentPage = clamped);
      _saveLastPage(clamped);
    } else {
      _controller.goToPage(pageNumber: clamped);
    }
  }

  Future<void> _saveLastPage(int pageNumber) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('aqoonle_pdf_page_${widget.cacheKey}', pageNumber);
    } catch (_) {}
  }

  Future<void> _toggleOfflineDownload() async {
    HapticFeedback.lightImpact();
    final saved = await ref
        .read(downloadManagerProvider.notifier)
        .toggleDownload(cacheKey: widget.cacheKey, url: widget.pdfUrl);
    if (!mounted) return;
    final notifier = ref.read(studentProvider.notifier);
    final hasId =
        ref.read(studentProvider).downloadedBookIds.contains(widget.cacheKey);
    if (saved && !hasId) {
      notifier.toggleBookDownload(widget.cacheKey);
    } else if (!saved && hasId) {
      notifier.toggleBookDownload(widget.cacheKey);
    }
    if (saved) {
      await _checkLocalCache();
    } else if (mounted) {
      setState(() => _localPath = null);
    }
  }

  void _openAskAi() {
    HapticFeedback.mediumImpact();
    final billing = ref.read(billingProvider);
    if (!billing.canUseAskAi) {
      showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Ask Aqoonle (Plus & Pro)'),
          content: const Text(
            'Qalabka Ask Aqoonle ee buugaagta iyo imtixaanaadka waxaa loogu talagalay qorshayaasha Plus (\$2) iyo Pro (\$5).',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push(AppRoutes.billing);
              },
              child: const Text('U gudub Plus / Pro'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() {
      _askAiMode = true;
      _visualCropActive = false;
      _cropRect = null;
      _croppedThumbnail = null;
      _aiErrorText = null;
    });
  }

  void _closeAskAi() {
    HapticFeedback.lightImpact();
    _perimeterCtrl.stop();
    setState(() {
      _askAiMode = false;
      _visualCropActive = false;
      _cropRect = null;
      _croppedThumbnail = null;
      _turns = const [];
      _isGeneratingAi = false;
      _aiErrorText = null;
    });
  }

  void _toggleVisualCrop() {
    setState(() {
      _visualCropActive = !_visualCropActive;
      if (!_visualCropActive) {
        _cropRect = null;
        _croppedThumbnail = null;
      }
    });
    if (_visualCropActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final box =
            _pdfRepaintKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !mounted) return;
        final s = box.size;
        final initial = Rect.fromCenter(
          center: Offset(s.width / 2, s.height * 0.42),
          width: (s.width * 0.78).clamp(160.0, 340.0),
          height: (s.height * 0.26).clamp(110.0, 220.0),
        );
        await _onCropCommitted(initial);
      });
    }
  }

  Future<Uint8List?> _capturePdfRegion(Rect? cropLogicalRect) async {
    final boundary = _pdfRepaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;

    const pixelRatio = 1.5;
    final fullImage = await boundary.toImage(pixelRatio: pixelRatio);

    if (cropLogicalRect == null ||
        cropLogicalRect.width < 20 ||
        cropLogicalRect.height < 20) {
      final byteData =
          await fullImage.toByteData(format: ui.ImageByteFormat.png);
      fullImage.dispose();
      return byteData?.buffer.asUint8List();
    }

    final srcRect = Rect.fromLTWH(
      (cropLogicalRect.left * pixelRatio)
          .clamp(0.0, fullImage.width.toDouble() - 1),
      (cropLogicalRect.top * pixelRatio)
          .clamp(0.0, fullImage.height.toDouble() - 1),
      (cropLogicalRect.width * pixelRatio)
          .clamp(1.0, fullImage.width.toDouble()),
      (cropLogicalRect.height * pixelRatio)
          .clamp(1.0, fullImage.height.toDouble()),
    );

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
      fullImage,
      srcRect,
      Rect.fromLTWH(0, 0, srcRect.width, srcRect.height),
      Paint()..filterQuality = FilterQuality.high,
    );
    final cropped = await recorder
        .endRecording()
        .toImage(srcRect.width.round(), srcRect.height.round());
    fullImage.dispose();

    final byteData = await cropped.toByteData(format: ui.ImageByteFormat.png);
    cropped.dispose();
    return byteData?.buffer.asUint8List();
  }

  Future<void> _onCropCommitted(Rect? rect) async {
    setState(() => _cropRect = rect);
    if (rect != null && rect.width >= 32 && rect.height >= 32) {
      final bytes = await _capturePdfRegion(rect);
      if (mounted && _cropRect == rect) {
        setState(() => _croppedThumbnail = bytes);
      }
    } else if (mounted) {
      setState(() => _croppedThumbnail = null);
    }
  }

  void _openChaptersSheet() {
    HapticFeedback.selectionClick();
    final pageCtrl = TextEditingController(text: '$_currentPage');
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Cutubyada & Bogga (Go to Page)'),
        message: Column(
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: CupertinoTextField(
                    controller: pageCtrl,
                    keyboardType: TextInputType.number,
                    placeholder:
                        'Page 1 - ${_totalPages > 0 ? _totalPages : 1}',
                  ),
                ),
                const SizedBox(width: 8),
                CupertinoButton.filled(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 36),
                  onPressed: () {
                    final target = int.tryParse(pageCtrl.text.trim());
                    Navigator.of(ctx).pop();
                    if (target != null && target >= 1) {
                      _jumpToPage(target);
                    }
                  },
                  child: const Text('Tag'),
                ),
              ],
            ),
          ],
        ),
        actions: [
          for (final node in _outline.take(12))
            if (node.dest != null)
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _jumpToPage(node.dest!.pageNumber);
                },
                child: Text(
                  '${node.title} (p.${node.dest!.pageNumber})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ),
    );
  }

  String _outlineSummary() {
    if (_outline.isEmpty) return '';
    final items = _outline
        .where((n) => n.dest != null)
        .take(20)
        .map((n) => '${n.title}:p.${n.dest!.pageNumber}')
        .join(', ');
    return items.isNotEmpty ? '\n[Chapters/Outline: $items]' : '';
  }

  Future<void> _sendAskAiPrompt(String prompt) async {
    if (_isGeneratingAi) return;
    final student = ref.read(studentProvider);

    // Even if visual crop isn't open, capture the current full page so Ask Aqoonle "sees" it!
    Uint8List? imageBytes =
        _visualCropActive ? _croppedThumbnail : await _capturePdfRegion(null);
    if (_visualCropActive && imageBytes == null) {
      imageBytes = await _capturePdfRegion(_cropRect);
    }
    if (!mounted) return;

    final priorHistory = _turns
        .where((t) => t.text.trim().isNotEmpty)
        .map(
          (t) => ChatMessageModel(
            id: '${t.hashCode}',
            role: t.isUser ? 'user' : 'assistant',
            content: t.text,
            createdAt: DateTime.now(),
          ),
        )
        .toList();

    _perimeterCtrl.repeat();
    final isCroppedTurn = _visualCropActive && _croppedThumbnail != null;
    setState(() {
      _aiErrorText = null;
      _isGeneratingAi = true;
      _visualCropActive = false;
      _cropRect = null;
      _croppedThumbnail = null;
      _turns = [
        ..._turns,
        AskAiTurn(
          isUser: true,
          text: prompt,
          imageBytes: isCroppedTurn ? imageBytes : null,
        ),
        const AskAiTurn(isUser: false, text: '', isStreaming: true),
      ];
    });

    final contextHeader =
        '[Book/Exam: ${widget.title} · ${widget.subtitle} | Page $_currentPage of $_totalPages]${_outlineSummary()}';
    final fullMessage = '$contextHeader\n$prompt';

    try {
      var accumulated = '';
      await for (final ev in ChatApiService.instance.streamChat(
        message: fullMessage,
        curriculum: student.curriculum,
        grade: student.grade,
        subject: student.activeSubject,
        textbooksOnly: student.textbooksOnly,
        history: priorHistory,
        images: imageBytes != null ? [imageBytes] : const [],
        mode: 'ask_ai',
      )) {
        if (!mounted) return;
        if (ev.type == 'delta' && (ev.text?.isNotEmpty ?? false)) {
          accumulated += ev.text!;
          final display =
              accumulated.replaceAll(_goToPageRegex, '').trimRight();
          setState(() {
            final updated = List<AskAiTurn>.from(_turns);
            updated[updated.length - 1] = updated.last.copyWith(
              text: display,
              isStreaming: true,
            );
            _turns = updated;
          });
        } else if (ev.type == 'error') {
          throw ApiFailure(ev.text ?? 'Ask Aqoonle error. Please try again.');
        } else if (ev.type == 'done') {
          ref.read(billingProvider.notifier).refresh();
        }
      }

      if (!mounted) return;
      final navMatch = _goToPageRegex.firstMatch(accumulated);
      final targetPage =
          navMatch != null ? int.tryParse(navMatch.group(1) ?? '') : null;

      _perimeterCtrl.stop();
      setState(() {
        final updated = List<AskAiTurn>.from(_turns);
        if (updated.isNotEmpty && !updated.last.isUser) {
          updated[updated.length - 1] = updated.last.copyWith(
            text: accumulated.replaceAll(_goToPageRegex, '').trim(),
            isStreaming: false,
          );
        }
        _turns = updated;
        _isGeneratingAi = false;
      });

      if (targetPage != null && targetPage >= 1 && targetPage <= _totalPages) {
        _jumpToPage(targetPage);
        if (mounted) {
          setState(() => _autoCollapseToken++);
        }
      }
    } on ApiFailure catch (e) {
      if (!mounted) return;
      _perimeterCtrl.stop();
      setState(() {
        _isGeneratingAi = false;
        _aiErrorText = e.message;
        if (_turns.isNotEmpty &&
            !_turns.last.isUser &&
            _turns.last.text.isEmpty) {
          _turns = _turns.sublist(0, _turns.length - 1);
        }
      });
    } catch (_) {
      if (!mounted) return;
      _perimeterCtrl.stop();
      setState(() {
        _isGeneratingAi = false;
        _aiErrorText = 'Could not reach Aqoonle AI. Check your internet.';
        if (_turns.isNotEmpty &&
            !_turns.last.isUser &&
            _turns.last.text.isEmpty) {
          _turns = _turns.sublist(0, _turns.length - 1);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final dlState = ref.watch(downloadManagerProvider)[widget.cacheKey];
    final isDownloading = dlState?.isDownloading ?? false;
    final isDownloaded =
        (_localPath != null) || (dlState?.isDownloaded ?? false);

    final viewerParams = PdfViewerParams(
      backgroundColor: AppColors.background(context),
      scrollPhysics: const BouncingScrollPhysics(),
      panAxis: PanAxis.free,
      pageDropShadow: null,
      margin: 8.0,
      onPageChanged: (pageNumber) {
        if (!mounted || pageNumber == null) return;
        setState(() {
          _currentPage = pageNumber;
          _totalPages = _controller.pageCount;
        });
        _saveLastPage(pageNumber);
      },
      onViewerReady: (document, controller) async {
        if (!mounted) return;
        final resumePage =
            widget.initialPage > 1 ? widget.initialPage : _currentPage;
        setState(() {
          _totalPages = document.pages.length;
        });
        if (resumePage > 1 && resumePage <= document.pages.length) {
          controller.goToPage(pageNumber: resumePage);
        }
        try {
          final outline = await document.loadOutline();
          if (mounted && outline.isNotEmpty) {
            setState(() => _outline = outline);
          }
        } catch (_) {}
      },
      loadingBannerBuilder: (context, bytesDownloaded, totalBytes) {
        final total = totalBytes;
        final hasTotal = total != null && total > 0;
        final pct = hasTotal
            ? ((bytesDownloaded / total) * 100).clamp(0, 100).round()
            : null;
        final mbDown = (bytesDownloaded / (1024 * 1024)).toStringAsFixed(1);
        final mbTotal =
            hasTotal ? (total / (1024 * 1024)).toStringAsFixed(1) : null;
        final ratio =
            hasTotal ? (bytesDownloaded / total).clamp(0.02, 1.0) : 0.02;
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CupertinoActivityIndicator(radius: 14),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  pct != null && pct > 0
                      ? 'Bogga waa la soo furayaa... $pct%'
                      : 'Bogga waa la soo furayaa...',
                  style: AppTypography.headline(context),
                ),
                if (mbTotal != null) ...[
                  const SizedBox(height: AppSpacing.s8),
                  SizedBox(
                    width: 180,
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      child: Container(
                        height: 5,
                        color: AppColors.separator(context),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: Container(color: accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$mbDown MB / $mbTotal MB',
                    style: AppTypography.caption(context),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    CupertinoIcons.doc_text,
                    size: 32,
                    color: accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                Text(
                  'Faylkan hadda lama furi karo',
                  textAlign: TextAlign.center,
                  style: AppTypography.headline(context),
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Buuggan ama imtixaankan weli waa la soo diyaarinayaa, ama hubi in khadkaaga internet-ku shaqaynayo.',
                  textAlign: TextAlign.center,
                  style: AppTypography.subhead(context).copyWith(height: 1.4),
                ),
                const SizedBox(height: AppSpacing.s20),
                IosSecondaryButton(
                  label: 'Dib u tijaabi',
                  textColor: accent,
                  onPressed: () {
                    setState(() => _checkingCache = true);
                    _checkLocalCache();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 66),
              child: _checkingCache
                  ? const Center(child: CupertinoActivityIndicator(radius: 14))
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        IgnorePointer(
                          ignoring: _askAiMode,
                          child: RepaintBoundary(
                            key: _pdfRepaintKey,
                            child: _localPath != null
                                ? PdfViewer.file(
                                    _localPath!,
                                    controller: _controller,
                                    params: viewerParams,
                                  )
                                : _useFastWebp
                                    ? _FastWebpPageReader(
                                        cacheKey: widget.cacheKey,
                                        totalPages: _fastTotalPages,
                                        scrollController: _webpScrollCtrl,
                                        accent: accent,
                                        onItemExtentChanged: (extent) {
                                          _webpItemExtent = extent;
                                        },
                                        onPageChanged: (page) {
                                          if (page != _currentPage) {
                                            setState(() => _currentPage = page);
                                            _saveLastPage(page);
                                          }
                                        },
                                      )
                                    : PdfViewer.uri(
                                        Uri.parse(widget.pdfUrl),
                                        controller: _controller,
                                        params: viewerParams,
                                        preferRangeAccess: true,
                                        useProgressiveLoading: true,
                                        timeout: const Duration(seconds: 25),
                                      ),
                          ),
                        ),
                        if (_askAiMode && _visualCropActive)
                          VisualCropOverlay(
                            cropRect: _cropRect,
                            onCropChanged: (r) => setState(() => _cropRect = r),
                            onCropCommitted: _onCropCommitted,
                          ),
                        if (_isGeneratingAi)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  BackdropFilter(
                                    filter: ui.ImageFilter.blur(
                                      sigmaX: 5.5,
                                      sigmaY: 5.5,
                                    ),
                                    child: Container(
                                      color: (AppColors.isDark(context)
                                              ? CupertinoColors.black
                                              : CupertinoColors.white)
                                          .withValues(alpha: 0.14),
                                    ),
                                  ),
                                  AnimatedBuilder(
                                    animation: _perimeterCtrl,
                                    builder: (context, _) {
                                      return CustomPaint(
                                        painter: _PerimeterReadingPainter(
                                          progress: _perimeterCtrl.value,
                                          accent: accent,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.back,
                semanticLabel: 'Back',
                onPressed: () {
                  if (_askAiMode) {
                    _closeAskAi();
                  } else {
                    context.pop();
                  }
                },
              ),
              title: widget.title,
              trailing: isDownloading
                  ? Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context)
                            .withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.5),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${((dlState?.progress ?? 0) * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    )
                  : IosGlassCircleButton(
                      icon: isDownloaded
                          ? CupertinoIcons.checkmark_alt_circle_fill
                          : CupertinoIcons.arrow_down_circle,
                      iconColor: accent,
                      semanticLabel: 'Save offline',
                      onPressed: _toggleOfflineDownload,
                    ),
            ),
          ),
          if (_totalPages > 0 && !_askAiMode)
            Positioned(
              left: AppSpacing.s16,
              bottom: AppSpacing.s20,
              child: GestureDetector(
                onTap: _openChaptersSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: AppSpacing.s8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground(context)
                        .withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    border: Border.all(
                      color: AppColors.separator(context),
                      width: 0.6,
                    ),
                  ),
                  child: Text(
                    'Page $_currentPage / $_totalPages',
                    style: AppTypography.footnote(context),
                  ),
                ),
              ),
            ),
          if (!_askAiMode)
            Positioned(
              right: AppSpacing.s16,
              bottom: AppSpacing.s20,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 10,
                ),
                color: accent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                onPressed: _openAskAi,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AqoonleLogo(size: 22, radius: 7),
                    SizedBox(width: 8),
                    Text(
                      'Ask Aqoonle',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_askAiMode)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: PdfAskAiSheet(
                previewThumbnail: _croppedThumbnail,
                isVisualCropActive: _visualCropActive,
                currentPage: _currentPage,
                totalPages: _totalPages,
                autoCollapseToken: _autoCollapseToken,
                turns: _turns,
                isGenerating: _isGeneratingAi,
                errorText: _aiErrorText,
                onToggleVisualCrop: _toggleVisualCrop,
                onOpenChapters: _openChaptersSheet,
                onSend: _sendAskAiPrompt,
                onClose: _closeAskAi,
              ),
            ),
        ],
      ),
    );
  }
}

/// Multi-color AI glowing border around the PDF page while Ask Aqoonle
/// is actively reading and analyzing the page.
class _PerimeterReadingPainter extends CustomPainter {
  final double progress;
  final Color accent;

  _PerimeterReadingPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(3.5),
      const Radius.circular(16),
    );
    final sweep = SweepGradient(
      colors: [
        accent,
        const Color(0xFFEC4899),
        const Color(0xFF8B5CF6),
        const Color(0xFF06B6D4),
        accent,
      ],
      stops: const [0.0, 0.25, 0.50, 0.75, 1.0],
      transform: GradientRotation(progress * math.pi * 2),
    );

    final glowPaint = Paint()
      ..shader = sweep.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawRRect(rrect, glowPaint);

    final crispPaint = Paint()
      ..shader = sweep.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawRRect(rrect, crispPaint);
  }

  @override
  bool shouldRepaint(covariant _PerimeterReadingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.accent != accent;
  }
}

/// Ultra-fast page-by-page WebP textbook reader with pinch-zoom, silent
/// background prefetching of upcoming pages, and smooth skeleton placeholders.
class _FastWebpPageReader extends StatefulWidget {
  final String cacheKey;
  final int totalPages;
  final ScrollController scrollController;
  final Color accent;
  final ValueChanged<double> onItemExtentChanged;
  final ValueChanged<int> onPageChanged;

  const _FastWebpPageReader({
    required this.cacheKey,
    required this.totalPages,
    required this.scrollController,
    required this.accent,
    required this.onItemExtentChanged,
    required this.onPageChanged,
  });

  @override
  State<_FastWebpPageReader> createState() => _FastWebpPageReaderState();
}

class _FastWebpPageReaderState extends State<_FastWebpPageReader> {
  final Set<int> _prefetched = <int>{};
  int _retryEpoch = 0;

  void _prefetchAround(int currentIndex) {
    const offsets = [-1, 1, 2, 3];
    for (final off in offsets) {
      final pageNum = currentIndex + 1 + off;
      if (pageNum < 1 || pageNum > widget.totalPages) continue;
      if (!_prefetched.add(pageNum)) continue;
      if (kIsWeb) {
        final url =
            CatalogApiService.instance.pageImageUrl(widget.cacheKey, pageNum);
        if (url != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              precacheImage(NetworkImage(url), context).catchError((_) {
                _prefetched.remove(pageNum);
              });
            }
          });
        }
      } else {
        CatalogApiService.instance
            .getOrFetchWebpPageFile(widget.cacheKey, pageNum)
            .then((file) {
          if (file == null) _prefetched.remove(pageNum);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 20).clamp(240.0, 900.0);
        final cardHeight = cardWidth * 1.34;
        const spacing = 10.0;
        final itemExtent = cardHeight + spacing;
        widget.onItemExtentChanged(itemExtent);

        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollUpdateNotification && itemExtent > 0) {
              final approxPage =
                  ((n.metrics.pixels + (cardHeight * 0.35)) / itemExtent)
                          .floor() +
                      1;
              widget.onPageChanged(approxPage.clamp(1, widget.totalPages));
            }
            return false;
          },
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.5,
            panEnabled: true,
            scaleEnabled: true,
            child: ListView.builder(
              controller: widget.scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 76),
              itemExtent: itemExtent,
              itemCount: widget.totalPages,
              cacheExtent: itemExtent * 2,
              itemBuilder: (context, index) {
                final pageNum = index + 1;
                _prefetchAround(index);
                final baseUrl = CatalogApiService.instance
                    .pageImageUrl(widget.cacheKey, pageNum);
                final url = _retryEpoch == 0 || baseUrl == null
                    ? baseUrl
                    : '$baseUrl?r=$_retryEpoch';

                return Padding(
                  padding: const EdgeInsets.only(bottom: spacing),
                  child: Container(
                    width: cardWidth,
                    height: cardHeight,
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.separator(context),
                        width: 0.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: url == null
                        ? Center(
                            child: Text(
                              'Bogga $pageNum',
                              style: AppTypography.subhead(context),
                            ),
                          )
                        : kIsWeb
                            ? Image.network(
                                url,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                gaplessPlayback: true,
                                frameBuilder: (ctx, child, frame, wasSync) {
                                  if (wasSync || frame != null) {
                                    return child;
                                  }
                                  return _PageSkeletonPlaceholder(
                                    pageNumber: pageNum,
                                    accent: widget.accent,
                                  );
                                },
                                errorBuilder: (_, __, ___) => _PageErrorBox(
                                  pageNumber: pageNum,
                                  accent: widget.accent,
                                  onRetry: () => setState(() => _retryEpoch++),
                                ),
                              )
                            : _DiskCachedWebpPage(
                                key: ValueKey('${widget.cacheKey}_$pageNum'),
                                cacheKey: widget.cacheKey,
                                pageNumber: pageNum,
                                retryEpoch: _retryEpoch,
                                accent: widget.accent,
                                onRetry: () => setState(() => _retryEpoch++),
                              ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _PageErrorBox extends StatelessWidget {
  final int pageNumber;
  final Color accent;
  final VoidCallback onRetry;

  const _PageErrorBox({
    required this.pageNumber,
    required this.accent,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.wifi_slash,
            size: 28,
            color: AppColors.secondaryLabel(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Bogga $pageNumber lama soo dejin karin',
            style: AppTypography.footnote(context),
          ),
          const SizedBox(height: 8),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            onPressed: onRetry,
            child: Text(
              'Dib u tijaabi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiskCachedWebpPage extends StatefulWidget {
  final String cacheKey;
  final int pageNumber;
  final int retryEpoch;
  final Color accent;
  final VoidCallback onRetry;

  const _DiskCachedWebpPage({
    super.key,
    required this.cacheKey,
    required this.pageNumber,
    required this.retryEpoch,
    required this.accent,
    required this.onRetry,
  });

  @override
  State<_DiskCachedWebpPage> createState() => _DiskCachedWebpPageState();
}

class _DiskCachedWebpPageState extends State<_DiskCachedWebpPage> {
  late Future<File?> _fileFuture;

  @override
  void initState() {
    super.initState();
    _fileFuture = CatalogApiService.instance
        .getOrFetchWebpPageFile(widget.cacheKey, widget.pageNumber);
  }

  @override
  void didUpdateWidget(covariant _DiskCachedWebpPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.retryEpoch != widget.retryEpoch ||
        oldWidget.pageNumber != widget.pageNumber ||
        oldWidget.cacheKey != widget.cacheKey) {
      _fileFuture = CatalogApiService.instance
          .getOrFetchWebpPageFile(widget.cacheKey, widget.pageNumber);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File?>(
      future: _fileFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _PageSkeletonPlaceholder(
            pageNumber: widget.pageNumber,
            accent: widget.accent,
          );
        }
        final file = snap.data;
        if (file == null) {
          return _PageErrorBox(
            pageNumber: widget.pageNumber,
            accent: widget.accent,
            onRetry: widget.onRetry,
          );
        }
        return Image.file(
          file,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        );
      },
    );
  }
}

class _PageSkeletonPlaceholder extends StatefulWidget {
  final int pageNumber;
  final Color accent;

  const _PageSkeletonPlaceholder({
    required this.pageNumber,
    required this.accent,
  });

  @override
  State<_PageSkeletonPlaceholder> createState() =>
      _PageSkeletonPlaceholderState();
}

class _PageSkeletonPlaceholderState extends State<_PageSkeletonPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final base = AppColors.background(context);
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, _) {
        final alpha = reduceMotion ? 0.55 : (0.35 + (_pulseCtrl.value * 0.45));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 90,
                    height: 12,
                    decoration: BoxDecoration(
                      color: base.withValues(alpha: alpha),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  Text(
                    'p.${widget.pageNumber}',
                    style: AppTypography.caption(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < 6; i++) ...[
                Container(
                  width: i == 5 ? 160 : double.infinity,
                  height: 12,
                  decoration: BoxDecoration(
                    color: base.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const Spacer(),
              Center(
                child: CupertinoActivityIndicator(
                  radius: 11,
                  color: widget.accent,
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      },
    );
  }
}
