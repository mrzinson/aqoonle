import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/theme/app_colors.dart';

/// Calm Telegram-inspired subtle educational wallpaper pattern.
class TelegramWallpaper extends StatelessWidget {
  final Widget child;

  const TelegramWallpaper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: AppColors.chatWallpaper(context),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _AcademicDoodlePainter(
                strokeColor: AppColors.chatPattern(context),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AcademicDoodlePainter extends CustomPainter {
  final Color strokeColor;

  const _AcademicDoodlePainter({required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const tileSize = 116.0;
    final cols = (size.width / tileSize).ceil() + 1;
    final rows = (size.height / tileSize).ceil() + 1;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final offsetX = col * tileSize + (row.isOdd ? tileSize * 0.45 : 0);
        final offsetY = row * tileSize;
        final kind = (row * 3 + col) % 4;

        canvas.save();
        canvas.translate(offsetX + 26, offsetY + 26);

        switch (kind) {
          case 0:
            // Open book
            final book = Path()
              ..moveTo(-12, -8)
              ..quadraticBezierTo(-6, -11, 0, -7)
              ..quadraticBezierTo(6, -11, 12, -8)
              ..lineTo(12, 8)
              ..quadraticBezierTo(6, 5, 0, 9)
              ..quadraticBezierTo(-6, 5, -12, 8)
              ..close();
            canvas.drawPath(book, paint);
            canvas.drawLine(const Offset(0, -7), const Offset(0, 9), paint);
          case 1:
            // Atom / science orbits
            canvas.drawCircle(Offset.zero, 2.2, paint);
            for (final angle in [0.4, -0.4, 1.57]) {
              canvas.save();
              canvas.rotate(angle);
              canvas.drawOval(const Rect.fromLTWH(-13, -5, 26, 10), paint);
              canvas.restore();
            }
          case 2:
            // Compass / star
            const rOuter = 11.0;
            const rInner = 4.0;
            final star = Path();
            for (int i = 0; i < 8; i++) {
              final r = i.isEven ? rOuter : rInner;
              final a = i * math.pi / 4;
              final pt = Offset(math.cos(a) * r, math.sin(a) * r);
              if (i == 0) {
                star.moveTo(pt.dx, pt.dy);
              } else {
                star.lineTo(pt.dx, pt.dy);
              }
            }
            star.close();
            canvas.drawPath(star, paint);
          default:
            // Triangle / ruler geometry
            final tri = Path()
              ..moveTo(-10, 9)
              ..lineTo(10, 9)
              ..lineTo(-10, -10)
              ..close();
            canvas.drawPath(tri, paint);
            canvas.drawCircle(const Offset(7, -6), 4, paint);
        }

        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AcademicDoodlePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}
