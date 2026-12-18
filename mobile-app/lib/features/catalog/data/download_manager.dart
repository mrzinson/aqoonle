import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'catalog_api_service.dart';

class DownloadItemState {
  final bool isDownloading;
  final double progress;
  final bool isDownloaded;
  final String? error;

  const DownloadItemState({
    this.isDownloading = false,
    this.progress = 0.0,
    this.isDownloaded = false,
    this.error,
  });

  DownloadItemState copyWith({
    bool? isDownloading,
    double? progress,
    bool? isDownloaded,
    String? error,
    bool clearError = false,
  }) {
    return DownloadItemState(
      isDownloading: isDownloading ?? this.isDownloading,
      progress: progress ?? this.progress,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DownloadManagerNotifier
    extends StateNotifier<Map<String, DownloadItemState>> {
  DownloadManagerNotifier() : super(const {}) {
    refreshCached();
  }

  Future<void> refreshCached() async {
    final keys = await CatalogApiService.instance.listCachedKeys();
    if (!mounted) return;
    final updated = Map<String, DownloadItemState>.from(state);
    for (final k in keys) {
      final cur = updated[k] ?? const DownloadItemState();
      updated[k] = cur.copyWith(isDownloaded: true, progress: 1.0);
    }
    state = updated;
  }

  Future<bool> toggleDownload({
    required String cacheKey,
    required String url,
  }) async {
    final cur = state[cacheKey] ?? const DownloadItemState();
    if (cur.isDownloading) return false;

    if (cur.isDownloaded) {
      await CatalogApiService.instance.removeCachedPdf(cacheKey);
      if (!mounted) return false;
      state = {
        ...state,
        cacheKey: const DownloadItemState(isDownloaded: false),
      };
      return false;
    }

    state = {
      ...state,
      cacheKey: const DownloadItemState(
        isDownloading: true,
        progress: 0.02,
      ),
    };

    try {
      await CatalogApiService.instance.downloadPdfToCache(
        url: url,
        cacheKey: cacheKey,
        onProgress: (p) {
          if (!mounted) return;
          state = {
            ...state,
            cacheKey: DownloadItemState(
              isDownloading: true,
              progress: p,
              isDownloaded: false,
            ),
          };
        },
      );
      if (!mounted) return false;
      state = {
        ...state,
        cacheKey: const DownloadItemState(
          isDownloading: false,
          progress: 1.0,
          isDownloaded: true,
        ),
      };
      return true;
    } catch (_) {
      if (!mounted) return false;
      state = {
        ...state,
        cacheKey: const DownloadItemState(
          isDownloading: false,
          progress: 0.0,
          isDownloaded: false,
          error: 'Download failed',
        ),
      };
      return false;
    }
  }
}

final downloadManagerProvider = StateNotifierProvider<DownloadManagerNotifier,
    Map<String, DownloadItemState>>(
  (ref) => DownloadManagerNotifier(),
);
