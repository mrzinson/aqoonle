import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const List<Map<String, dynamic>> dummyBooks = [
    {"subject": "Bayooloji", "pages": 240, "icon": CupertinoIcons.leaf_arrow_circlepath},
    {"subject": "Kiimiko", "pages": 210, "icon": CupertinoIcons.lab_flask},
    {"subject": "Fiisigis", "pages": 260, "icon": CupertinoIcons.bolt},
    {"subject": "Xisaab", "pages": 310, "icon": CupertinoIcons.function},
    {"subject": "Af-Soomaali", "pages": 180, "icon": CupertinoIcons.text_quote},
    {"subject": "English Language", "pages": 195, "icon": CupertinoIcons.textformat_abc},
    {"subject": "Taariikh", "pages": 160, "icon": CupertinoIcons.compass},
    {"subject": "Juqraafi", "pages": 175, "icon": CupertinoIcons.globe},
    {"subject": "Tarbiyada Islaamka", "pages": 190, "icon": CupertinoIcons.book},
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: "Chat",
        middle: Text("Maktabadda Buugaagta", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: AppSpacing.screenPadding,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.s16),
                    CupertinoSearchTextField(
                      placeholder: "Ka raadi buug ama mawduuc...",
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
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.s12,
                  mainAxisSpacing: AppSpacing.s12,
                  childAspectRatio: 0.85,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final book = dummyBooks[index];
                    return Container(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                        border: Border.all(color: AppColors.separator(context), width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary(context).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                            ),
                            child: Icon(book["icon"] as IconData, color: AppColors.primary(context), size: 24),
                          ),
                          const Spacer(),
                          Text(book["subject"] as String, style: AppTypography.headline(context)),
                          const SizedBox(height: 2),
                          Text(
                            "${book["pages"]} bog · Fasal ${student.grade}",
                            style: AppTypography.caption(context),
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                            color: AppColors.background(context),
                            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                            minSize: 26,
                            onPressed: () {
                              // Open in-app reader
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(CupertinoIcons.book_fill, size: 12, color: AppColors.primary(context)),
                                const SizedBox(width: 4),
                                Text(
                                  "Akhri",
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary(context)),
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
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s40)),
          ],
        ),
      ),
    );
  }
}
