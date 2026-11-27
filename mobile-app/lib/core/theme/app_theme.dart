import 'package:flutter/cupertino.dart';
import 'app_colors.dart';

class AppTheme {
  static CupertinoThemeData get lightTheme => const CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: AppColors.primaryLight,
        primaryContrastingColor: CupertinoColors.white,
        barBackgroundColor: Color(0xCCF2F2F7), // Translucent blur
        scaffoldBackgroundColor: AppColors.backgroundLight,
        textTheme: CupertinoTextThemeData(
          primaryColor: AppColors.primaryLight,
          textStyle: TextStyle(
            color: AppColors.labelLight,
            fontFamily: '.SF Pro Text',
          ),
        ),
      );

  static CupertinoThemeData get darkTheme => const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.primaryDark,
        primaryContrastingColor: CupertinoColors.black,
        barBackgroundColor: Color(0xCC000000), // Translucent blur
        scaffoldBackgroundColor: AppColors.backgroundDark,
        textTheme: CupertinoTextThemeData(
          primaryColor: AppColors.primaryDark,
          textStyle: TextStyle(
            color: AppColors.labelDark,
            fontFamily: '.SF Pro Text',
          ),
        ),
      );
}
