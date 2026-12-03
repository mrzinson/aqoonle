import 'package:flutter/cupertino.dart';

import '../../core/theme/app_colors.dart';

/// Telegram-inspired chat background using Aqoonle's science/math doodle wallpaper
/// rendered at subtle opacity so plain AI text and bubbles remain crisp and readable.
class TelegramWallpaper extends StatelessWidget {
  final Widget child;

  const TelegramWallpaper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: AppColors.chatWallpaper(context),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: isDark ? 0.16 : 0.07,
              child: Image.asset(
                'assets/images/chat_wallpaper.jpg',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
