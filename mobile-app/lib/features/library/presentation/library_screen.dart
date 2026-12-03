import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const List<Map<String, dynamic>> dummyBooks = [
    {
      "subject": "Bayooloji",
      "pages": 240,
      "icon": CupertinoIcons.leaf_arrow_circlepath
    },
    {"subject": "Kiimiko", "pages": 210, "icon": CupertinoIcons.lab_flask},
    {"subject": "Fiisigis", "pages": 260, "icon": CupertinoIcons.bolt},
    {"subject": "Xisaab", "pages": 310, "icon": CupertinoIcons.function},
    {"subject": "Af-Soomaali", "pages": 180, "icon": CupertinoIcons.text_quote},
    {
      "subject": "English Language",
      "pages": 195,
      "icon": CupertinoIcons.textformat_abc
    },
    {"subject": "Taariikh", "pages": 160, "icon": CupertinoIcons.compass},
    {"subject": "Juqraafi", "pages": 175, "icon": CupertinoIcons.globe},
    {
      "subject": "Tarbiyada Islaamka",
      "pages": 190,
      "icon": CupertinoIcons.book
    },
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);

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
                          placeholder: "Ka raadi buug ama mawduuc...",
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          backgroundColor: AppColors.cardBackground(context),
                          style: TextStyle(color: AppColors.label(context)),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        Text(
                          "Buugaagta Fasal ${student.grade} (${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal'})",
                          style: AppTypography.subhead(context),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: AppSpacing.s12,
                      mainAxisSpacing: AppSpacing.s12,
                      childAspectRatio: 0.85,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final book = dummyBooks[index];
                        return IosCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: ShapeDecoration(
                                  color: AppColors.primary(context)
                                      .withValues(alpha: 0.12),
                                  shape: AppSpacing.continuousShape(
                                      AppSpacing.radiusMedium),
                                ),
                                child: Icon(
                                  book["icon"] as IconData,
                                  color: AppColors.primary(context),
                                  size: 24,
                                ),
                              ),
                              const Spacer(),
                              Text(book["subject"] as String,
                                  style: AppTypography.headline(context)),
                              const SizedBox(height: 2),
                              Text(
                                "${book["pages"]} bog · Fasal ${student.grade}",
                                style: AppTypography.caption(context),
                              ),
                              const SizedBox(height: AppSpacing.s8),
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 6, horizontal: 12),
                                color: AppColors.background(context),
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill),
                                minimumSize: const Size(44, 30),
                                onPressed: () {},
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.book_fill,
                                      size: 12,
                                      color: AppColors.primary(context),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Akhri",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      childCount: dummyBooks.length,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.s40)),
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
                semanticLabel: 'Dib u noqo',
                onPressed: () => context.pop(),
              ),
              title: 'Maktabadda Buugaagta',
            ),
          ),
        ],
      ),
    );
  }
}
