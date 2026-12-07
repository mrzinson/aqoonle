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
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: isDark
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFAFAFD), Color(0xFFF2F2F7)],
                    ),
              color: isDark ? AppColors.chatWallpaper(context) : null,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: isDark ? 0.16 : 0.032,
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
