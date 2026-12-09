import 'package:flutter/cupertino.dart';

import '../../core/theme/app_colors.dart';

/// Displays the official Aqoonle brand mark, automatically choosing the
/// dark or light background variant to match the active theme.
class AqoonleLogo extends StatelessWidget {
  final double size;
  final double radius;
  final bool isCircular;
  final bool forceDark;

  const AqoonleLogo({
    super.key,
    this.size = 48,
    this.radius = 14,
    this.isCircular = false,
    this.forceDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final useDark = forceDark || AppColors.isDark(context);
    final asset = useDark
        ? 'assets/images/aqoonle_logo_dark.png'
        : 'assets/images/aqoonle_logo_light.png';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: useDark ? const Color(0xFF000000) : CupertinoColors.white,
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(radius),
        border: Border.all(
          color: AppColors.separator(context),
          width: 0.6,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary(context).withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
