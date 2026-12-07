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
  static const Color separatorLight = Color(0x1F000000);

  // System Semantic Colors (Dark)
  static const Color backgroundDark = Color(0xFF000000);
  static const Color secondaryBackgroundDark = Color(0xFF1C1C1E);
  static const Color groupedBackgroundDark = Color(0xFF0E0E10);
  static const Color labelDark = Color(0xFFFFFFFF);
  static const Color secondaryLabelDark = Color(0xFF98989F);
  static const Color tertiaryLabelDark = Color(0xFF636366);
  static const Color separatorDark = Color(0x2EFFFFFF);

  // Liquid Glass / Floating Pill Tokens
  static const Color glassFillLight = Color(0xC7FFFFFF);
  static const Color glassFillDark = Color(0xBA242426);
  static const Color glassBorderLight = Color(0x33000000);
  static const Color glassBorderDark = Color(0x33FFFFFF);

  // Telegram-inspired Chat Surfaces
  static const Color chatWallpaperLight = Color(0xFFF7F7FA);
  static const Color chatWallpaperDark = Color(0xFF0B0B0D);
  static const Color chatPatternLight = Color(0x0D000000);
  static const Color chatPatternDark = Color(0x0DFFFFFF);
  static const Color aiBubbleLight = Color(0xFFFFFFFF);
  static const Color aiBubbleDark = Color(0xFF1E1E22);

  // Status Colors
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9500);
  static const Color destructive = Color(0xFFFF3B30);

  static bool isDark(BuildContext context) =>
      CupertinoTheme.of(context).brightness == Brightness.dark;

  static Color primary(BuildContext context) =>
      isDark(context) ? primaryDark : primaryLight;

  static Color background(BuildContext context) =>
      isDark(context) ? backgroundDark : backgroundLight;

  static Color cardBackground(BuildContext context) =>
      isDark(context) ? secondaryBackgroundDark : secondaryBackgroundLight;

  static Color label(BuildContext context) =>
      isDark(context) ? labelDark : labelLight;

  static Color secondaryLabel(BuildContext context) =>
      isDark(context) ? secondaryLabelDark : secondaryLabelLight;

  static Color tertiaryLabel(BuildContext context) =>
      isDark(context) ? tertiaryLabelDark : tertiaryLabelLight;

  static Color separator(BuildContext context) =>
      isDark(context) ? separatorDark : separatorLight;

  static Color glassFill(BuildContext context) =>
      isDark(context) ? glassFillDark : glassFillLight;

  static Color glassBorder(BuildContext context) =>
      isDark(context) ? glassBorderDark : glassBorderLight;

  static Color chatWallpaper(BuildContext context) =>
      isDark(context) ? chatWallpaperDark : chatWallpaperLight;

  static Color chatPattern(BuildContext context) =>
      isDark(context) ? chatPatternDark : chatPatternLight;

  static Color aiBubble(BuildContext context) =>
      isDark(context) ? aiBubbleDark : aiBubbleLight;
}
