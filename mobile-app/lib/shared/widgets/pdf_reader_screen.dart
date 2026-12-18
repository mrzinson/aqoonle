import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/network/auth_api_service.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/billing/presentation/billing_provider.dart';
import '../../features/catalog/data/catalog_api_service.dart';
import '../../features/chat/data/chat_api_service.dart';
import '../../features/chat/domain/chat_message.dart';
import 'ios_buttons.dart';
import 'ios_glass_pill.dart';
import 'pdf_ask_ai_sheet.dart';

class PdfReaderScreen extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final String pdfUrl;
  final String cacheKey;

  const PdfReaderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.pdfUrl,
    required this.cacheKey,
  });

  @override
  ConsumerState<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends ConsumerState<PdfReaderScreen> {
  final PdfViewerController _controller = PdfViewerController();
  final GlobalKey _pdfRepaintKey = GlobalKey();

  String? _localPath;
  bool _checkingCache = true;
  bool _isDownloading = false;
  int _currentPage = 1;
  int _totalPages = 0;

  // Ask AI state
  bool _askAiMode = false;
  Rect? _cropRect;
  Uint8List? _croppedThumbnail;
  List<AskAiTurn> _turns = const [];
  bool _isGeneratingAi = false;
  String? _aiErrorText;

  @override
  void initState() {
    super.initState();
    _checkLocalCache();
  }

  Future<void> _checkLocalCache() async {
    final path =
        await CatalogApiService.instance.getLocalPdfPath(widget.cacheKey);
    if (!mounted) return;
    setState(() {
      _localPath = path;
      _checkingCache = false;
    });
  }

  Future<void> _saveOffline() async {
    if (_isDownloading || _localPath != null) return;
    HapticFeedback.lightImpact();
    setState(() => _isDownloading = true);
    try {
      final path = await CatalogApiService.instance.downloadPdfToCache(
        url: widget.pdfUrl,
        cacheKey: widget.cacheKey,
      );
      if (!mounted) return;
      setState(() {
        _localPath = path;
        _isDownloading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDownloading = false);
    }
  }

  void _openAskAi() {
    HapticFeedback.mediumImpact();
    final billing = ref.read(billingProvider);
    if (!billing.canUseAskAi) {
      showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Ask AI (Plus & Pro)'),
          content: const Text(
            'Qalabka Ask AI ee buugaagta iyo imtixaanaadka waxaa loogu talagalay qorshayaasha Plus (\$2) iyo Pro (\$5).',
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
      _cropRect = null;
      _croppedThumbnail = null;
      _aiErrorText = null;
    });
  }

  void _closeAskAi() {
    HapticFeedback.lightImpact();
    setState(() {
      _askAiMode = false;
      _cropRect = null;
      _croppedThumbnail = null;
      _turns = const [];
      _isGeneratingAi = false;
      _aiErrorText = null;
    });
  }

  Future<Uint8List?> _capturePdfRegion(Rect? cropLogicalRect) async {
    final boundary = _pdfRepaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;

    const pixelRatio = 2.0;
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

  Future<void> _onCropChanged(Rect? rect) async {
    setState(() => _cropRect = rect);
    if (rect != null && rect.width >= 24 && rect.height >= 24) {
      final bytes = await _capturePdfRegion(rect);
      if (mounted && _cropRect == rect) {
        setState(() => _croppedThumbnail = bytes);
      }
    } else if (mounted) {
      setState(() => _croppedThumbnail = null);
    }
  }

  Future<void> _sendAskAiPrompt(String prompt) async {
    if (_isGeneratingAi) return;
    final student = ref.read(studentProvider);

    Uint8List? imageBytes = _croppedThumbnail;
    imageBytes ??= await _capturePdfRegion(_cropRect);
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

    setState(() {
      _aiErrorText = null;
      _isGeneratingAi = true;
      _turns = [
        ..._turns,
        AskAiTurn(isUser: true, text: prompt, imageBytes: imageBytes),
        const AskAiTurn(isUser: false, text: '', isStreaming: true),
      ];
    });

    final contextHeader =
        '[Book/Exam: ${widget.title} · ${widget.subtitle} · Page $_currentPage]';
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
          setState(() {
            final updated = List<AskAiTurn>.from(_turns);
            updated[updated.length - 1] = updated.last.copyWith(
              text: accumulated,
              isStreaming: true,
            );
            _turns = updated;
          });
        } else if (ev.type == 'error') {
          throw ApiFailure(ev.text ?? 'Ask AI error. Please try again.');
        } else if (ev.type == 'done') {
          ref.read(billingProvider.notifier).refresh();
        }
      }
      if (!mounted) return;
      setState(() {
        final updated = List<AskAiTurn>.from(_turns);
        if (updated.isNotEmpty && !updated.last.isUser) {
          updated[updated.length - 1] = updated.last.copyWith(
            isStreaming: false,
          );
        }
        _turns = updated;
        _isGeneratingAi = false;
      });
    } on ApiFailure catch (e) {
      if (!mounted) return;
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
    final viewerParams = PdfViewerParams(
      backgroundColor: AppColors.background(context),
      onPageChanged: (pageNumber) {
        if (!mounted || pageNumber == null) return;
        setState(() {
          _currentPage = pageNumber;
          _totalPages = _controller.pageCount;
        });
      },
      onViewerReady: (document, controller) {
        if (!mounted) return;
        setState(() {
          _totalPages = document.pages.length;
        });
      },
      loadingBannerBuilder: (context, bytesDownloaded, totalBytes) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CupertinoActivityIndicator(radius: 14),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Loading PDF...',
                style: AppTypography.subhead(context),
              ),
            ],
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
                Icon(
                  CupertinoIcons.doc_text,
                  size: 44,
                  color: AppColors.secondaryLabel(context),
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'Could not open this PDF yet.',
                  textAlign: TextAlign.center,
                  style: AppTypography.headline(context),
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Check your internet connection or verify Cloudflare R2 storage settings on the server.',
                  textAlign: TextAlign.center,
                  style: AppTypography.subhead(context),
                ),
                const SizedBox(height: AppSpacing.s16),
                IosSecondaryButton(
                  label: 'Try Again',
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
                        // Lock page scroll/zoom while Ask AI is open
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
                                : PdfViewer.uri(
                                    Uri.parse(widget.pdfUrl),
                                    controller: _controller,
                                    params: viewerParams,
                                  ),
                          ),
                        ),
                        if (_askAiMode)
                          VisualCropOverlay(
                            cropRect: _cropRect,
                            onCropChanged: _onCropChanged,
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
              trailing: IosGlassCircleButton(
                icon: _localPath != null
                    ? CupertinoIcons.checkmark_alt_circle_fill
                    : (_isDownloading
                        ? CupertinoIcons.hourglass
                        : CupertinoIcons.arrow_down_circle),
                iconColor: accent,
                semanticLabel: 'Save offline',
                onPressed: _saveOffline,
              ),
            ),
          ),
          if (_totalPages > 0 && !_askAiMode)
            Positioned(
              left: AppSpacing.s16,
              bottom: AppSpacing.s20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color:
                      AppColors.cardBackground(context).withValues(alpha: 0.92),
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
          if (!_askAiMode)
            Positioned(
              right: AppSpacing.s16,
              bottom: AppSpacing.s20,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 11,
                ),
                color: accent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                onPressed: _openAskAi,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.sparkles,
                      size: 18,
                      color: CupertinoColors.white,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Ask AI',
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
                hasCrop: _cropRect != null,
                turns: _turns,
                isGenerating: _isGeneratingAi,
                errorText: _aiErrorText,
                onSend: _sendAskAiPrompt,
                onClose: _closeAskAi,
              ),
            ),
        ],
      ),
    );
  }
}
