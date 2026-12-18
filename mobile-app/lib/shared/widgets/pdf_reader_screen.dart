import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/catalog/data/catalog_api_service.dart';
import 'ios_buttons.dart';
import 'ios_glass_pill.dart';

class PdfReaderScreen extends StatefulWidget {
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
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  final PdfViewerController _controller = PdfViewerController();
  String? _localPath;
  bool _checkingCache = true;
  bool _isDownloading = false;
  int _currentPage = 1;
  int _totalPages = 0;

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
                  : (_localPath != null
                      ? PdfViewer.file(
                          _localPath!,
                          controller: _controller,
                          params: viewerParams,
                        )
                      : PdfViewer.uri(
                          Uri.parse(widget.pdfUrl),
                          controller: _controller,
                          params: viewerParams,
                        )),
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
                onPressed: () => context.pop(),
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
          if (_totalPages > 0)
            Positioned(
              left: AppSpacing.s16,
              right: AppSpacing.s16,
              bottom: AppSpacing.s20,
              child: Center(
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
                    '${widget.subtitle} · Page $_currentPage / $_totalPages',
                    style: AppTypography.footnote(context),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
