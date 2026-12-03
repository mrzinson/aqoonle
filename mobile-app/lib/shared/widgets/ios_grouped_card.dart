import 'package:flutter/cupertino.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Standard Apple-style squircle card with hairline border and zero clutter.
class IosCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final BorderSide? borderSide;
  final double radius;
  final VoidCallback? onTap;

  const IosCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.backgroundColor,
    this.borderSide,
    this.radius = AppSpacing.radiusCard,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final surface = Container(
      padding: padding,
      decoration: ShapeDecoration(
        color: backgroundColor ?? AppColors.cardBackground(context),
        shape: AppSpacing.continuousShape(
          radius,
          side: borderSide ??
              BorderSide(
                color: AppColors.separator(context),
                width: 0.6,
              ),
        ),
      ),
      child: child,
    );

    if (onTap == null) return surface;
    return GestureDetector(onTap: onTap, child: surface);
  }
}

/// Apple Inset Grouped Section with optional header label and separated rows.
class IosGroupedSection extends StatelessWidget {
  final String? header;
  final List<Widget> children;

  const IosGroupedSection({
    super.key,
    this.header,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) ...[
          Padding(
            padding: const EdgeInsets.only(
                left: AppSpacing.s12, bottom: AppSpacing.s8),
            child: Text(
              header!,
              style: AppTypography.footnote(context).copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
        IosCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Container(
                    height: 0.5,
                    color: AppColors.separator(context),
                    margin: const EdgeInsets.only(left: AppSpacing.s16),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
