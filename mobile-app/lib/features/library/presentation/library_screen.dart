import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../../../shared/widgets/pdf_reader_screen.dart';
import '../../catalog/data/catalog_api_service.dart';
import '../../catalog/data/download_manager.dart';

class _BookItem {
  final String id;
  final int? backendId;
  final String title;
  final String subject;
  final int grade; // 1..12
  final String classLabel; // "Grade 1".."Grade 8", "Form 1".."Form 4"
  final int pages;
  final Color coverTop;
  final Color coverBottom;
  final String code;
  final String? coverUrl;
  final String? pdfUrl;
  final String pagesMode;

  const _BookItem({
    required this.id,
    this.backendId,
    required this.title,
    required this.subject,
    required this.grade,
    required this.classLabel,
    required this.pages,
    required this.coverTop,
    required this.coverBottom,
    required this.code,
    this.coverUrl,
    this.pdfUrl,
    this.pagesMode = 'pdf',
  });

  bool get isPrimary => grade <= 8;
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedClass = 'All';
  String _selectedSubject = 'All';
  List<_BookItem> _remoteBooks = const [];
  bool _isLoadingBooks = false;
  String? _booksError;
  String? _loadedCurriculum;

  static const List<String> _classFilters = [
    'All',
    '7',
    '8',
    'Form 1',
    'Form 2',
    'Form 3',
    'Form 4',
  ];

  static const List<String> _primarySubjects = [
    'All',
    'Science',
    'Mathematics',
    'Somali',
    'English',
    'Social Studies',
    'Islamic Studies',
    'Arabic',
  ];

  static const List<String> _secondarySubjects = [
    'All',
    'Biology',
    'Chemistry',
    'Physics',
    'Mathematics',
    'History',
    'Geography',
    'Somali',
    'English',
    'Islamic Studies',
  ];

  static const List<_BookItem> _catalog = [
    // Secondary (Form 1 - Form 4)
    _BookItem(
      id: 'b_f4_bio',
      title: 'Biology',
      subject: 'Biology',
      grade: 12,
      classLabel: 'Form 4',
      pages: 240,
      coverTop: Color(0xFF1B4332),
      coverBottom: Color(0xFF2D6A4F),
      code: 'BIO · F4',
    ),
    _BookItem(
      id: 'b_f4_chem',
      title: 'Chemistry',
      subject: 'Chemistry',
      grade: 12,
      classLabel: 'Form 4',
      pages: 210,
      coverTop: Color(0xFF1D3557),
      coverBottom: Color(0xFF457B9D),
      code: 'CHM · F4',
    ),
    _BookItem(
      id: 'b_f4_phys',
      title: 'Physics',
      subject: 'Physics',
      grade: 12,
      classLabel: 'Form 4',
      pages: 260,
      coverTop: Color(0xFF3C096C),
      coverBottom: Color(0xFF5A189A),
      code: 'PHY · F4',
    ),
    _BookItem(
      id: 'b_f4_math',
      title: 'Mathematics',
      subject: 'Mathematics',
      grade: 12,
      classLabel: 'Form 4',
      pages: 310,
      coverTop: Color(0xFF7F4F24),
      coverBottom: Color(0xFF936639),
      code: 'MTH · F4',
    ),
    _BookItem(
      id: 'b_f3_hist',
      title: 'History',
      subject: 'History',
      grade: 11,
      classLabel: 'Form 3',
      pages: 175,
      coverTop: Color(0xFF6A040F),
      coverBottom: Color(0xFF9D0208),
      code: 'HIS · F3',
    ),
    _BookItem(
      id: 'b_f2_geo',
      title: 'Geography',
      subject: 'Geography',
      grade: 10,
      classLabel: 'Form 2',
      pages: 185,
      coverTop: Color(0xFF005F73),
      coverBottom: Color(0xFF0A9396),
      code: 'GEO · F2',
    ),
    _BookItem(
      id: 'b_f1_eng',
      title: 'English Language',
      subject: 'English',
      grade: 9,
      classLabel: 'Form 1',
      pages: 195,
      coverTop: Color(0xFF2B2D42),
      coverBottom: Color(0xFF4A4E69),
      code: 'ENG · F1',
    ),
    _BookItem(
      id: 'b_f1_som',
      title: 'Af-Soomaali',
      subject: 'Somali',
      grade: 9,
      classLabel: 'Form 1',
      pages: 180,
      coverTop: Color(0xFF9A031E),
      coverBottom: Color(0xFFC9184A),
      code: 'SOM · F1',
    ),
    // Primary / Intermediate (Grades 1 - 8)
    _BookItem(
      id: 'b_g8_sci',
      title: 'General Science',
      subject: 'Science',
      grade: 8,
      classLabel: 'Grade 8',
      pages: 168,
      coverTop: Color(0xFF184E77),
      coverBottom: Color(0xFF1E6091),
      code: 'SCI · G8',
    ),
    _BookItem(
      id: 'b_g8_math',
      title: 'Mathematics',
      subject: 'Mathematics',
      grade: 8,
      classLabel: 'Grade 8',
      pages: 204,
      coverTop: Color(0xFF7B2CBF),
      coverBottom: Color(0xFF9D4EDD),
      code: 'MTH · G8',
    ),
    _BookItem(
      id: 'b_g7_soc',
      title: 'Social Studies',
      subject: 'Social Studies',
      grade: 7,
      classLabel: 'Grade 7',
      pages: 150,
      coverTop: Color(0xFF2D6A4F),
      coverBottom: Color(0xFF40916C),
      code: 'SOC · G7',
    ),
    _BookItem(
      id: 'b_g6_isl',
      title: 'Islamic Studies',
      subject: 'Islamic Studies',
      grade: 6,
      classLabel: 'Grade 6',
      pages: 142,
      coverTop: Color(0xFF006D77),
      coverBottom: Color(0xFF83C5BE),
      code: 'ISL · G6',
    ),
    _BookItem(
      id: 'b_g5_arb',
      title: 'Arabic Language',
      subject: 'Arabic',
      grade: 5,
      classLabel: 'Grade 5',
      pages: 136,
      coverTop: Color(0xFF3D405B),
      coverBottom: Color(0xFF5C677D),
      code: 'ARB · G5',
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (AuthApiService.isConfigured) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadRemoteBooks());
    }
  }

  static (Color, Color) _paletteForSubject(String subject) {
    switch (subject.toLowerCase()) {
      case 'biology':
        return (const Color(0xFF1B4332), const Color(0xFF2D6A4F));
      case 'chemistry':
        return (const Color(0xFF1D3557), const Color(0xFF457B9D));
      case 'physics':
        return (const Color(0xFF3C096C), const Color(0xFF5A189A));
      case 'mathematics':
        return (const Color(0xFF7F4F24), const Color(0xFF936639));
      case 'history':
        return (const Color(0xFF6A040F), const Color(0xFF9D0208));
      case 'geography':
        return (const Color(0xFF005F73), const Color(0xFF0A9396));
      case 'somali':
        return (const Color(0xFF9A031E), const Color(0xFFC9184A));
      case 'arabic':
        return (const Color(0xFF3D405B), const Color(0xFF5C677D));
      case 'islamic studies':
        return (const Color(0xFF1B4332), const Color(0xFF40916C));
      case 'technology':
        return (const Color(0xFF264653), const Color(0xFF2A9D8F));
      default:
        return (const Color(0xFF2B2D42), const Color(0xFF4A4E69));
    }
  }

  Future<void> _loadRemoteBooks() async {
    if (!AuthApiService.isConfigured) return;
    final curriculum = ref.read(studentProvider).curriculum;
    setState(() {
      _isLoadingBooks = true;
      _booksError = null;
      _loadedCurriculum = curriculum;
    });
    try {
      final list = await CatalogApiService.instance.fetchBooks(
        curriculum: curriculum,
      );
      if (!mounted) return;
      final items = list.map((b) {
        final (top, bottom) = _paletteForSubject(b.subject);
        return _BookItem(
          id: 'book_${b.id}',
          backendId: b.id,
          title: b.title,
          subject: b.subject,
          grade: b.grade,
          classLabel: b.gradeLabel,
          pages: b.pageCount,
          coverTop: top,
          coverBottom: bottom,
          code:
              '${b.subject.substring(0, b.subject.length >= 3 ? 3 : b.subject.length).toUpperCase()} · ${b.gradeLabel}',
          coverUrl:
              b.hasCover ? CatalogApiService.instance.bookCoverUrl(b.id) : null,
          pdfUrl: b.hasPdf ? CatalogApiService.instance.bookPdfUrl(b.id) : null,
          pagesMode: b.pagesMode,
        );
      }).toList();
      setState(() {
        _remoteBooks = items;
        _isLoadingBooks = false;
      });
      if (mounted) {
        CatalogApiService.instance.prewarmFirstPages(
          items.where((b) => b.pagesMode == 'webp').map((b) => b.id),
          context: context,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingBooks = false;
        _booksError = 'Could not load books. Check your connection.';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isPrimaryClassSelected {
    final g = int.tryParse(_selectedClass);
    return g != null && g >= 1 && g <= 8;
  }

  List<String> get _activeSubjectList =>
      _isPrimaryClassSelected ? _primarySubjects : _secondarySubjects;

  void _onClassSelected(String cls) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedClass = cls;
      if (!_activeSubjectList.contains(_selectedSubject)) {
        _selectedSubject = 'All';
      }
    });
  }

  void _openBook(_BookItem book) {
    HapticFeedback.lightImpact();
    if (book.pdfUrl != null) {
      Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => PdfReaderScreen(
            title: book.title,
            subtitle: '${book.subject} · ${book.classLabel}',
            pdfUrl: book.pdfUrl!,
            cacheKey: book.id,
            initialPagesMode: book.pagesMode,
            initialTotalPages: book.pages,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _BookReaderScreen(book: book),
      ),
    );
  }

  void _openDownloaded() {
    HapticFeedback.selectionClick();
    final sourceList = AuthApiService.isConfigured ? _remoteBooks : _catalog;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _DownloadedBooksScreen(
          catalog: sourceList,
          onOpenBook: _openBook,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final downloads = ref.watch(downloadManagerProvider);
    final accent = AppColors.primary(context);
    if (AuthApiService.isConfigured &&
        _loadedCurriculum != null &&
        _loadedCurriculum != student.curriculum &&
        !_isLoadingBooks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadRemoteBooks());
    }

    final activeCatalog = AuthApiService.isConfigured ? _remoteBooks : _catalog;

    final filteredBooks = activeCatalog.where((book) {
      if (_selectedClass != 'All') {
        final primaryNum = int.tryParse(_selectedClass);
        if (primaryNum != null) {
          if (book.grade != primaryNum) return false;
        } else {
          if (book.classLabel != _selectedClass) return false;
        }
      }
      if (_selectedSubject != 'All' && book.subject != _selectedSubject) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return book.title.toLowerCase().contains(q) ||
            book.subject.toLowerCase().contains(q) ||
            book.classLabel.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    72,
                    AppSpacing.s16,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CupertinoSearchTextField(
                          controller: _searchController,
                          placeholder: "Search books...",
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          backgroundColor: AppColors.cardBackground(context),
                          style: TextStyle(color: AppColors.label(context)),
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                      ],
                    ),
                  ),
                ),

                // Line 1: Class Filter (All, 1..8, Form 1..Form 4)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenPadding,
                      itemCount: _classFilters.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: AppSpacing.s8),
                      itemBuilder: (context, index) {
                        final cls = _classFilters[index];
                        final label = int.tryParse(cls) != null ? 'G$cls' : cls;
                        final isSelected = _selectedClass == cls;
                        return _FilterPill(
                          label: label,
                          isSelected: isSelected,
                          accent: accent,
                          onTap: () => _onClassSelected(cls),
                        );
                      },
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.s8),
                ),

                // Line 2: Dynamic Subject Filter (All + Primary or Secondary subjects)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenPadding,
                      itemCount: _activeSubjectList.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: AppSpacing.s8),
                      itemBuilder: (context, index) {
                        final subject = _activeSubjectList[index];
                        final isSelected = _selectedSubject == subject;
                        return _FilterPill(
                          label: subject,
                          isSelected: isSelected,
                          accent: accent,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedSubject = subject);
                          },
                        );
                      },
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.s16),
                ),

                // Book Grid or Loading / Error / Empty State
                if (_isLoadingBooks && activeCatalog.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child:
                        Center(child: CupertinoActivityIndicator(radius: 14)),
                  )
                else if (_booksError != null && activeCatalog.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _booksError!,
                              textAlign: TextAlign.center,
                              style: AppTypography.subhead(context),
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            CupertinoButton(
                              onPressed: _loadRemoteBooks,
                              child: Text(
                                'Try Again',
                                style: TextStyle(color: accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (filteredBooks.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s24),
                        child: Text(
                          'No books match your filter.',
                          style: AppTypography.subhead(context),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSpacing.s12,
                        mainAxisSpacing: AppSpacing.s12,
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final book = filteredBooks[index];
                          final dlState = downloads[book.id];
                          final isDownloaded = dlState?.isDownloaded ??
                              student.downloadedBookIds.contains(book.id);
                          return _AnimatedBookCard(
                            book: book,
                            isDownloaded: isDownloaded,
                            isDownloading: dlState?.isDownloading ?? false,
                            downloadProgress: dlState?.progress ?? 0.0,
                            onTap: () => _openBook(book),
                            onToggleDownload: () async {
                              HapticFeedback.lightImpact();
                              if (book.pdfUrl == null) {
                                ref
                                    .read(studentProvider.notifier)
                                    .toggleBookDownload(book.id);
                                return;
                              }
                              final saved = await ref
                                  .read(downloadManagerProvider.notifier)
                                  .toggleDownload(
                                    cacheKey: book.id,
                                    url: book.pdfUrl!,
                                  );
                              if (!mounted) return;
                              final notifier =
                                  ref.read(studentProvider.notifier);
                              final hasId = ref
                                  .read(studentProvider)
                                  .downloadedBookIds
                                  .contains(book.id);
                              if (saved && !hasId) {
                                notifier.toggleBookDownload(book.id);
                              } else if (!saved && hasId) {
                                notifier.toggleBookDownload(book.id);
                              }
                            },
                          );
                        },
                        childCount: filteredBooks.length,
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.s40)),
              ],
            ),
          ),

          // Header: Back on left, "Books" in center, Downloaded button on right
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
              title: 'Books',
              trailing: IosGlassCircleButton(
                icon: CupertinoIcons.arrow_down_circle,
                iconColor: accent,
                semanticLabel: 'Downloaded books',
                onPressed: _openDownloaded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatefulWidget {
  final String label;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_FilterPill> createState() => _FilterPillState();
}

class _FilterPillState extends State<_FilterPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? widget.accent
                : AppColors.cardBackground(context),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: widget.isSelected
                  ? widget.accent
                  : AppColors.separator(context),
              width: 0.6,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
              color: widget.isSelected
                  ? CupertinoColors.white
                  : AppColors.label(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedBookCard extends StatefulWidget {
  final _BookItem book;
  final bool isDownloaded;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onTap;
  final VoidCallback onToggleDownload;

  const _AnimatedBookCard({
    required this.book,
    required this.isDownloaded,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    required this.onTap,
    required this.onToggleDownload,
  });

  @override
  State<_AnimatedBookCard> createState() => _AnimatedBookCardState();
}

class _AnimatedBookCardState extends State<_AnimatedBookCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: ShapeDecoration(
            color: AppColors.cardBackground(context),
            shape: AppSpacing.continuousShape(
              AppSpacing.radiusCard,
              side: BorderSide(color: AppColors.separator(context), width: 0.6),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Full-card Book Cover Artwork (R2 cover image with gradient fallback)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [widget.book.coverTop, widget.book.coverBottom],
                    ),
                  ),
                  child: widget.book.coverUrl != null
                      ? Image.network(
                          widget.book.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        )
                      : null,
                ),
              ),

              // Subtle top-to-bottom cover sheen + spine shadow
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: CupertinoColors.black.withValues(alpha: 0.20),
                  ),
                ),
              ),

              // Seamless frosted-glass bottom overlay (title + class + download pills)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            CupertinoColors.black.withValues(alpha: 0.16),
                            CupertinoColors.black.withValues(alpha: 0.34),
                          ],
                        ),
                        border: Border(
                          top: BorderSide(
                            color:
                                CupertinoColors.white.withValues(alpha: 0.14),
                            width: 0.5,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headline(context).copyWith(
                              fontSize: 15,
                              color: CupertinoColors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.white
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill),
                                  ),
                                  child: Text(
                                    widget.book.classLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white
                                          .withValues(alpha: 0.92),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: widget.onToggleDownload,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.isDownloaded
                                        ? accent.withValues(alpha: 0.28)
                                        : CupertinoColors.white
                                            .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.isDownloading) ...[
                                        const CupertinoActivityIndicator(
                                          radius: 5.5,
                                          color: CupertinoColors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${(widget.downloadProgress * 100).round()}%',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: CupertinoColors.white,
                                          ),
                                        ),
                                      ] else ...[
                                        Icon(
                                          widget.isDownloaded
                                              ? CupertinoIcons.checkmark_alt
                                              : CupertinoIcons
                                                  .arrow_down_to_line,
                                          size: 11,
                                          color: widget.isDownloaded
                                              ? accent
                                              : CupertinoColors.white,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          widget.isDownloaded
                                              ? 'Saved'
                                              : 'Save',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: widget.isDownloaded
                                                ? accent
                                                : CupertinoColors.white,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dedicated Downloaded Books Page opened from the top-right header icon.
class _DownloadedBooksScreen extends ConsumerWidget {
  final List<_BookItem> catalog;
  final Function(_BookItem book) onOpenBook;

  const _DownloadedBooksScreen({
    required this.catalog,
    required this.onOpenBook,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloadedIds = ref.watch(
      studentProvider.select((s) => s.downloadedBookIds),
    );
    final downloadedBooks =
        catalog.where((b) => downloadedIds.contains(b.id)).toList();

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: downloadedBooks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.arrow_down_circle,
                            size: 44,
                            color: AppColors.secondaryLabel(context),
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Text(
                            'No downloaded books yet',
                            style: AppTypography.headline(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap Save on any book to read it offline.',
                            style: AppTypography.subhead(context),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      72,
                      AppSpacing.s16,
                      AppSpacing.s40,
                    ),
                    children: [
                      IosGroupedSection(
                        header: 'OFFLINE BOOKS (${downloadedBooks.length})',
                        children: downloadedBooks.map((book) {
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onOpenBook(book),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s16,
                                vertical: AppSpacing.s12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          book.coverTop,
                                          book.coverBottom,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          book.title,
                                          style:
                                              AppTypography.headline(context),
                                        ),
                                        Text(
                                          '${book.classLabel} · ${book.pages} pages',
                                          style: AppTypography.caption(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      ref
                                          .read(studentProvider.notifier)
                                          .toggleBookDownload(book.id);
                                    },
                                    child: const Icon(
                                      CupertinoIcons.trash,
                                      size: 18,
                                      color: AppColors.destructive,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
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
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: 'Downloaded',
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean in-app Book Reader screen opened directly when tapping any book card.
class _BookReaderScreen extends StatefulWidget {
  final _BookItem book;

  const _BookReaderScreen({required this.book});

  @override
  State<_BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<_BookReaderScreen> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s20,
                76,
                AppSpacing.s20,
                84,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chapter 1 · ${widget.book.title}',
                      style: AppTypography.title2(context),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      'Page $_page of ${widget.book.pages} · ${widget.book.classLabel}',
                      style: AppTypography.footnote(context),
                    ),
                    const SizedBox(height: AppSpacing.s20),
                    Text(
                      'This official curriculum textbook is rendered directly inside Aqoonle for distraction-free study. Students can read page by page, jump to specific chapters from AI citations, and save books for offline access.',
                      style: AppTypography.body(context),
                    ),
                  ],
                ),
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
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: widget.book.title,
            ),
          ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IosGlassCircleButton(
                    icon: CupertinoIcons.chevron_back,
                    onPressed: () {
                      if (_page > 1) setState(() => _page--);
                    },
                  ),
                  Text('Page $_page / ${widget.book.pages}',
                      style: AppTypography.footnote(context)),
                  IosGlassCircleButton(
                    icon: CupertinoIcons.chevron_forward,
                    onPressed: () {
                      if (_page < widget.book.pages) setState(() => _page++);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
