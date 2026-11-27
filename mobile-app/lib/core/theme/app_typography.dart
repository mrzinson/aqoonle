import 'package:flutter/cupertino.dart';
import 'app_colors.dart';

class AppTypography {
  // iOS Apple Typography Scale
  static TextStyle largeTitle(BuildContext context) => TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.37,
        color: AppColors.label(context),
      );

  static TextStyle title1(BuildContext context) => TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.36,
        color: AppColors.label(context),
      );

  static TextStyle title2(BuildContext context) => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.35,
        color: AppColors.label(context),
      );

  static TextStyle headline(BuildContext context) => TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.41,
        color: AppColors.label(context),
      );

  static TextStyle body(BuildContext context) => TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.normal,
        letterSpacing: -0.41,
        height: 1.48,
        color: AppColors.label(context),
      );

  static TextStyle callout(BuildContext context) => TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        letterSpacing: -0.32,
        color: AppColors.label(context),
      );

  static TextStyle subhead(BuildContext context) => TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.normal,
        letterSpacing: -0.24,
        color: AppColors.secondaryLabel(context),
      );

  static TextStyle footnote(BuildContext context) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.normal,
        letterSpacing: -0.08,
        color: AppColors.secondaryLabel(context),
      );

  static TextStyle caption(BuildContext context) => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        letterSpacing: 0.0,
        color: AppColors.secondaryLabel(context),
      );
}
