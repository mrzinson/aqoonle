import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class CurriculumScreen extends ConsumerStatefulWidget {
  const CurriculumScreen({super.key});

  @override
  ConsumerState<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends ConsumerState<CurriculumScreen> {
  String _selectedCurriculum = "somaliland";
  String _selectedState = "banaadir";

  static const List<Map<String, String>> federalStates = [
    {"id": "banaadir", "name": "Gobolka Banaadir"},
    {"id": "puntland", "name": "Dawlad Goboleedka Puntland"},
    {"id": "galmudug", "name": "Dawlad Goboleedka Galmudug"},
    {"id": "hirshabelle", "name": "Dawlad Goboleedka Hirshabelle"},
    {"id": "south_west", "name": "Dawlad Goboleedka Koonfur Galbeed"},
    {"id": "jubaland", "name": "Dawlad Goboleedka Jubaland"},
  ];

  void _handleContinue() {
    ref.read(studentProvider.notifier).setCurriculum(
          _selectedCurriculum,
          state: _selectedCurriculum == "somalia_federal" ? _selectedState : null,
        );
    context.push(AppRoutes.onboardingGrade);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text("Dooro Manhajkaaga", style: AppTypography.headline(context)),
      ),
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.s24),
              Text("Xaggee wax ka barataa?", style: AppTypography.title1(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                "Dooro nidaamkaaga waxbarasho si buugaagta iyo imtixaanaadka saxda ah laguugu habeeyo.",
                style: AppTypography.subhead(context),
              ),
              const SizedBox(height: AppSpacing.s32),

              // Somaliland Option
              _CurriculumCard(
                title: "Manhajka Somaliland",
                description: "Buugaagta iyo imtixaanaadka shahaadiga ah ee Wasaaradda Waxbarashada Somaliland.",
                isSelected: _selectedCurriculum == "somaliland",
                onTap: () {
                  setState(() {
                    _selectedCurriculum = "somaliland";
                  });
                },
              ),
              const SizedBox(height: AppSpacing.s16),

              // Somalia Federal Option
              _CurriculumCard(
                title: "Manhajka Dawladda Federaalka",
                description: "Manhajka midaysan ee Soomaaliya iyo maamul goboleedyada dalka.",
                isSelected: _selectedCurriculum == "somalia_federal",
                onTap: () {
                  setState(() {
                    _selectedCurriculum = "somalia_federal";
                  });
                },
              ),

              // If Somalia Federal selected, show State picker
              if (_selectedCurriculum == "somalia_federal") ...[
                const SizedBox(height: AppSpacing.s20),
                Text("Dooro Maamul Goboleedka:", style: AppTypography.headline(context)),
                const SizedBox(height: AppSpacing.s8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground(context),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                  ),
                  child: Column(
                    children: federalStates.map((state) {
                      final isCurrent = _selectedState == state["id"];
                      return CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        onPressed: () {
                          setState(() {
                            _selectedState = state["id"]!;
                          });
                        },
                        child: Row(
                          children: [
                            Text(
                              state["name"]!,
                              style: TextStyle(
                                fontSize: 16,
                                color: isCurrent ? AppColors.primary(context) : AppColors.label(context),
                                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            const Spacer(),
                            if (isCurrent)
                              Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary(context), size: 18),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],

              const Spacer(),

              // Continue Button
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                color: AppColors.primary(context),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                onPressed: _handleContinue,
                child: const Text(
                  "Sii wad",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: CupertinoColors.white),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurriculumCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _CurriculumCard({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground(context),
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          border: Border.all(
            color: isSelected ? AppColors.primary(context) : AppColors.separator(context),
            width: isSelected ? 2.0 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.headline(context)),
                  const SizedBox(height: AppSpacing.s4),
                  Text(description, style: AppTypography.footnote(context)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primary(context) : CupertinoColors.transparent,
                border: Border.all(
                  color: isSelected ? AppColors.primary(context) : AppColors.secondaryLabel(context),
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Center(child: Icon(CupertinoIcons.checkmark, size: 14, color: CupertinoColors.white))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
