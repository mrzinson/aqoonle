import 'package:flutter/cupertino.dart';

class AppColors {
  // Brand Accent (Decided: Light #E8541E, Dark #FF7A45)
  static const Color primaryLight = Color(0xFFE8541E);
  static const Color primaryDark = Color(0xFFFF7A45);

  // System Semantic Colors (Light)
  static const Color backgroundLight = Color(0xFFF2F2F7);
  static const Color secondaryBackgroundLight = Color(0xFFFFFFFF);
  static const Color groupedBackgroundLight = Color(0xFFF2F2F7);
  static const Color labelLight = Color(0xFF000000);
  static const Color secondaryLabelLight = Color(0xFF6C6C70);
  static const Color tertiaryLabelLight = Color(0xFF8E8E93);
  static const Color separatorLight = Color(0x33000000);

  // System Semantic Colors (Dark)
  static const Color backgroundDark = Color(0xFF000000);
  static const Color secondaryBackgroundDark = Color(0xFF1C1C1E);
  static const Color groupedBackgroundDark = Color(0xFF141416);
  static const Color labelDark = Color(0xFFFFFFFF);
  static const Color secondaryLabelDark = Color(0xFF8E8E93);
  static const Color tertiaryLabelDark = Color(0xFF636366);
  static const Color separatorDark = Color(0x38FFFFFF);

  // Status Colors
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9500);
  static const Color destructive = Color(0xFFFF3B30);

  // Context-aware helpers
  static Color primary(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? primaryDark
        : primaryLight;
  }

  static Color background(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? backgroundDark
        : backgroundLight;
  }

  static Color cardBackground(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? secondaryBackgroundDark
        : secondaryBackgroundLight;
  }

  static Color label(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? labelDark
        : labelLight;
  }

  static Color secondaryLabel(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? secondaryLabelDark
        : secondaryLabelLight;
  }

  static Color separator(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark
        ? separatorDark
        : separatorLight;
  }
}
