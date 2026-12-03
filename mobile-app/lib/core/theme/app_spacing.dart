import 'package:flutter/cupertino.dart';

class AppSpacing {
  // 4-pt Grid
  static const double s2 = 2.0;
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;
  static const double s40 = 40.0;
  static const double s48 = 48.0;

  // Screen horizontal padding
  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: 16.0);

  // Corner Radii (Apple iOS continuous rounded look)
  static const double radiusSmall = 10.0;
  static const double radiusMedium = 14.0;
  static const double radiusCard = 18.0;
  static const double radiusBubble = 18.0;
  static const double radiusBubbleTail = 5.0;
  static const double radiusSheet = 26.0;
  static const double radiusPill = 999.0;

  static BorderRadius squircle(double radius) => BorderRadius.circular(radius);

  static ShapeBorder continuousShape(double radius,
      {BorderSide side = BorderSide.none}) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.4),
      side: side,
    );
  }
}
