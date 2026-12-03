import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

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
          federalState:
              _selectedCurriculum == "somalia_federal" ? _selectedState : null,
        );
    context.push(AppRoutes.onboardingGrade);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Text("Xaggee wax ka barataa?",
                            style: AppTypography.title1(context)),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          "Dooro nidaamkaaga waxbarasho si buugaagta iyo imtixaanaadka saxda ah laguugu habeeyo.",
                          style: AppTypography.subhead(context),
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        _CurriculumCard(
                          title: "Manhajka Somaliland",
                          description:
                              "Buugaagta iyo imtixaanaadka shahaadiga ah ee Wasaaradda Waxbarashada Somaliland.",
                          isSelected: _selectedCurriculum == "somaliland",
                          onTap: () => setState(
                              () => _selectedCurriculum = "somaliland"),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        _CurriculumCard(
                          title: "Manhajka Dawladda Federaalka",
                          description:
                              "Manhajka midaysan ee Soomaaliya iyo maamul goboleedyada dalka.",
                          isSelected: _selectedCurriculum == "somalia_federal",
                          onTap: () => setState(
                              () => _selectedCurriculum = "somalia_federal"),
                        ),
                        if (_selectedCurriculum == "somalia_federal") ...[
                          const SizedBox(height: AppSpacing.s24),
                          IosGroupedSection(
                            header: 'DOORO MAAMUL GOBOLEEDKA',
                            children: federalStates.map((state) {
                              final isCurrent = _selectedState == state["id"];
                              return CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.s16,
                                  vertical: AppSpacing.s12,
                                ),
                                onPressed: () => setState(
                                    () => _selectedState = state["id"]!),
                                child: Row(
                                  children: [
                                    Text(
                                      state["name"]!,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: isCurrent
                                            ? AppColors.primary(context)
                                            : AppColors.label(context),
                                        fontWeight: isCurrent
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (isCurrent)
                                      Icon(
                                        CupertinoIcons.checkmark_alt,
                                        color: AppColors.primary(context),
                                        size: 18,
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  IosPrimaryButton(
                    label: "Sii wad",
                    onPressed: _handleContinue,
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
              leading: context.canPop()
                  ? IosGlassCircleButton(
                      icon: CupertinoIcons.back,
                      semanticLabel: 'Dib u noqo',
                      onPressed: () => context.pop(),
                    )
                  : null,
              title: 'Dooro Manhajkaaga',
            ),
          ),
        ],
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
    return IosCard(
      onTap: onTap,
      borderSide: BorderSide(
        color: isSelected
            ? AppColors.primary(context)
            : AppColors.separator(context),
        width: isSelected ? 2.0 : 0.6,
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
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? AppColors.primary(context)
                  : CupertinoColors.transparent,
              border: Border.all(
                color: isSelected
                    ? AppColors.primary(context)
                    : AppColors.secondaryLabel(context),
                width: 1.5,
              ),
            ),
            child: isSelected
                ? const Center(
                    child: Icon(
                      CupertinoIcons.checkmark,
                      size: 14,
                      color: CupertinoColors.white,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
