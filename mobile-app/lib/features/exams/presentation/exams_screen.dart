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
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../../../shared/widgets/pdf_reader_screen.dart';
import '../../catalog/data/catalog_api_service.dart';

class ExamsScreen extends ConsumerStatefulWidget {
  const ExamsScreen({super.key});

  @override
  ConsumerState<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends ConsumerState<ExamsScreen> {
  int _selectedYear = 2025;
  List<CatalogExam> _remoteExams = const [];
  bool _isLoading = false;
  String? _errorText;
  String? _loadedCurriculum;

  static const List<int> fallbackYears = [2024, 2023, 2022, 2021, 2020];

  @override
  void initState() {
    super.initState();
    if (AuthApiService.isConfigured) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExams());
    } else {
      _selectedYear = 2024;
    }
  }

  Future<void> _loadExams() async {
    if (!AuthApiService.isConfigured) return;
    final curriculum = ref.read(studentProvider).curriculum;
    setState(() {
      _isLoading = true;
      _errorText = null;
      _loadedCurriculum = curriculum;
    });
    try {
      final list = await CatalogApiService.instance.fetchExams(
        curriculum: curriculum,
      );
      if (!mounted) return;
      final availableYears = list.map((e) => e.year).toSet().toList()
        ..sort((a, b) => b.compareTo(a));
      setState(() {
        _remoteExams = list;
        _isLoading = false;
        if (availableYears.isNotEmpty &&
            !availableYears.contains(_selectedYear)) {
          _selectedYear = availableYears.first;
        }
      });
      if (mounted) {
        CatalogApiService.instance.prewarmFirstPages(
          list.where((e) => e.pagesMode == 'webp').map((e) => 'exam_${e.id}'),
          context: context,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = 'Could not load past exams. Check your connection.';
      });
    }
  }

  static const List<Map<String, String>> examSubjects = [
    {"examName": "Somaliland National Exam", "subject": "Biology"},
    {"examName": "Somaliland National Exam", "subject": "Physics"},
    {"examName": "Somaliland National Exam", "subject": "Chemistry"},
    {"examName": "Somaliland National Exam", "subject": "Mathematics"},
    {"examName": "Somaliland National Exam", "subject": "Somali"},
    {"examName": "Somaliland National Exam", "subject": "English"},
    {"examName": "Somaliland National Exam", "subject": "History"},
    {"examName": "Somaliland National Exam", "subject": "Geography"},
    {"examName": "Somaliland National Exam", "subject": "Islamic Studies"},
  ];

  void _openReportSheet() {
    HapticFeedback.selectionClick();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => const _ExamReportSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final accent = AppColors.primary(context);
    if (AuthApiService.isConfigured &&
        _loadedCurriculum != null &&
        _loadedCurriculum != student.curriculum &&
        !_isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExams());
    }

    final curriculumPrefix = student.curriculum == 'somaliland'
        ? 'Somaliland National Exam'
        : 'Somalia Federal Exam';

    final years = AuthApiService.isConfigured && _remoteExams.isNotEmpty
        ? (_remoteExams.map((e) => e.year).toSet().toList()
          ..sort((a, b) => b.compareTo(a)))
        : fallbackYears;

    final filteredExams = AuthApiService.isConfigured
        ? _remoteExams.where((e) => e.year == _selectedYear).toList()
        : const <CatalogExam>[];

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s40,
              ),
              children: [
                Text(
                  "${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'} National Exams",
                  style: AppTypography.title2(context),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  "Choose a year and subject to start practicing.",
                  style: AppTypography.subhead(context),
                ),
                const SizedBox(height: AppSpacing.s16),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: years.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.s8),
                    itemBuilder: (context, index) {
                      final year = years[index];
                      final isSelected = _selectedYear == year;
                      return _AnimatedYearPill(
                        year: year,
                        isSelected: isSelected,
                        accent: accent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedYear = year);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                if (AuthApiService.isConfigured &&
                    _isLoading &&
                    _remoteExams.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.s40),
                    child:
                        Center(child: CupertinoActivityIndicator(radius: 14)),
                  )
                else if (AuthApiService.isConfigured &&
                    _errorText != null &&
                    _remoteExams.isEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.s24),
                    child: Column(
                      children: [
                        Text(
                          _errorText!,
                          textAlign: TextAlign.center,
                          style: AppTypography.subhead(context),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        CupertinoButton(
                          onPressed: _loadExams,
                          child: Text(
                            'Try Again',
                            style: TextStyle(color: accent),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (AuthApiService.isConfigured)
                  filteredExams.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.s32),
                          child: Center(
                            child: Text(
                              'No exams available for $_selectedYear.',
                              style: AppTypography.subhead(context),
                            ),
                          ),
                        )
                      : IosGroupedSection(
                          children: filteredExams.map((exam) {
                            return _AnimatedExamRow(
                              examName: '${exam.title} · ${exam.gradeLabel}',
                              subject: exam.subject,
                              year: exam.year,
                              accent: accent,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                if (!exam.hasPdf) return;
                                Navigator.of(context).push(
                                  CupertinoPageRoute<void>(
                                    builder: (_) => PdfReaderScreen(
                                      title: exam.title,
                                      subtitle:
                                          '${exam.subject} · ${exam.year}',
                                      pdfUrl: CatalogApiService.instance
                                          .examPdfUrl(exam.id),
                                      cacheKey: 'exam_${exam.id}',
                                      initialPagesMode: exam.pagesMode,
                                      initialTotalPages: exam.pageCount,
                                    ),
                                  ),
                                );
                              },
                            );
                          }).toList(),
                        )
                else
                  IosGroupedSection(
                    children: examSubjects.map((exam) {
                      return _AnimatedExamRow(
                        examName: curriculumPrefix,
                        subject: exam["subject"]!,
                        year: _selectedYear,
                        accent: accent,
                        onTap: () {
                          HapticFeedback.lightImpact();
                        },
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
                onPressed: () => context.pop(),
              ),
              title: 'Past Exams',
              trailing: IosGlassCircleButton(
                icon: CupertinoIcons.exclamationmark_bubble,
                iconColor: accent,
                semanticLabel: 'Report',
                onPressed: _openReportSheet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedYearPill extends StatefulWidget {
  final int year;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  const _AnimatedYearPill({
    required this.year,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_AnimatedYearPill> createState() => _AnimatedYearPillState();
}

class _AnimatedYearPillState extends State<_AnimatedYearPill> {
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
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
            "${widget.year}",
            style: TextStyle(
              fontSize: 14,
              fontWeight:
                  widget.isSelected ? FontWeight.bold : FontWeight.normal,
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

class _AnimatedExamRow extends StatefulWidget {
  final String examName;
  final String subject;
  final int year;
  final Color accent;
  final VoidCallback onTap;

  const _AnimatedExamRow({
    required this.examName,
    required this.subject,
    required this.year,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_AnimatedExamRow> createState() => _AnimatedExamRowState();
}

class _AnimatedExamRowState extends State<_AnimatedExamRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.65 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s12,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: ShapeDecoration(
                    color: widget.accent.withValues(alpha: 0.12),
                    shape: AppSpacing.continuousShape(AppSpacing.radiusSmall),
                  ),
                  child: Icon(
                    CupertinoIcons.doc_text_fill,
                    color: widget.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.examName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.label(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.subject} · ${widget.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: AppColors.secondaryLabel(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExamReportSheet extends StatefulWidget {
  const _ExamReportSheet();

  @override
  State<_ExamReportSheet> createState() => _ExamReportSheetState();
}

class _ExamReportSheetState extends State<_ExamReportSheet> {
  final TextEditingController _controller = TextEditingController();
  double _dragOffset = 0.0;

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
      Navigator.of(context).pop();
    } else {
      setState(() => _dragOffset = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  color: AppColors.background(context).withValues(alpha: 0.95),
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
                                  'Report Exam Issue',
                                  style: AppTypography.title2(context),
                                ),
                              ),
                              IosGlassCircleButton(
                                icon: CupertinoIcons.xmark,
                                size: 36,
                                semanticLabel: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          IosCard(
                            child: CupertinoTextField(
                              controller: _controller,
                              placeholder:
                                  'Describe missing exam, wrong answer, or typo...',
                              maxLines: 4,
                              minLines: 3,
                              decoration: null,
                              style: TextStyle(
                                color: AppColors.label(context),
                                fontSize: 15,
                              ),
                              placeholderStyle: TextStyle(
                                color: AppColors.secondaryLabel(context),
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          IosPrimaryButton(
                            label: 'Submit Report',
                            onPressed: () => Navigator.of(context).pop(),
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
