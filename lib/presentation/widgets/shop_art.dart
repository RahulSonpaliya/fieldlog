import 'package:flutter/material.dart';

import '../style.dart';

class ShopArt extends CustomPainter {
  const ShopArt();
  @override
  void paint(Canvas c, Size size) {
    final p = Paint();
    void box(double x, double y, double w, double h, double r, Color color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          p..color = color,
        );
    c.drawCircle(const Offset(84, 62), 56, p..color = const Color(0xffdcefe3));
    box(8, 106, 150, 4, 2, ink);
    box(32, 37, 102, 70, 4, ink);
    box(36, 42, 94, 64, 1, Colors.white);
    box(44, 64, 41, 32, 3, green);
    box(48, 68, 33, 24, 1, mint);
    box(93, 64, 28, 42, 2, green);
    box(97, 68, 20, 18, 1, mint);
    box(97, 91, 5, 3, 1, gold);
    for (int i = 0; i < 7; i++) {
      final x = 27.0 + 16 * i;
      c.drawPath(
        Path()
          ..moveTo(36 + 13.4 * i, 26)
          ..lineTo(36 + 13.4 * (i + 1), 26)
          ..lineTo(x + 16, 48)
          ..quadraticBezierTo(x + 8, 64, x, 48)
          ..close(),
        p..color = i.isEven ? gold : green,
      );
    }
    box(34, 22, 98, 6, 3, ink);
    c.drawCircle(const Offset(18, 88), 10, p..color = green);
    box(11, 93, 14, 13, 3, gold);
    c.drawCircle(const Offset(141, 20), 14, p..color = ink);
    c.drawPath(
      Path()
        ..moveTo(130, 28)
        ..lineTo(141, 43)
        ..lineTo(152, 28),
      p,
    );
    c.drawCircle(const Offset(141, 20), 6, p..color = gold);
  }

  @override
  bool shouldRepaint(ShopArt oldDelegate) => false;
}
