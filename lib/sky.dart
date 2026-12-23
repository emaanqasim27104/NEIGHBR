import 'dart:math' as math;
import 'package:flutter/material.dart';

// A landscape drawn in layers, clipped by its parent.
class Skyline extends CustomPainter {
  const Skyline(this.t);
  final double t;
  @override
  bool shouldRepaint(Skyline old) => t != old.t;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint()..isAntiAlias = true;
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffdae9e8), Color(0xffffebcd)],
        ).createShader(rect),
    );
    p.shader = null;
    final sun = Offset(w * .74, h * (.38 + .23 * (1 - t)));
    c.drawCircle(sun, h * .19, p..color = const Color(0xfffff7db));
    void hill(
      int color,
      double start,
      double a,
      double b,
      double end,
      double lag,
    ) {
      final dy = (1 - t) * h * lag;
      c.drawPath(
        Path()
          ..moveTo(0, h * start + dy)
          ..cubicTo(w * .34, h * a + dy, w * .62, h * b + dy, w, h * end + dy)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        p..color = Color(color),
      );
    }

    hill(0xffb6cbb1, .41, .25, .95, .28, .1);
    hill(0xff94b2a0, .78, .63, .36, .59, .16);
    hill(0xff759785, .53, .43, 1, .55, .21);
    c.save();
    c.translate(w * .69, h * (.69 + .22 * (1 - t)));
    final u = math.min(h / 180, w / 365);
    c.scale(u);
    void house(double x, double y, double scale) {
      c.save();
      c.translate(x, y);
      c.scale(scale);
      c.drawRect(
        const Rect.fromLTWH(0, -19, 42, 23),
        p..color = const Color(0xfffcf3d9),
      );
      c.drawPath(
        Path()
          ..moveTo(0, -19)
          ..lineTo(10, -31)
          ..lineTo(20, -19)
          ..close(),
        p,
      );
      c.drawRect(
        const Rect.fromLTWH(20, -19, 22, 23),
        p..color = const Color(0xffe0ceb2),
      );
      c.drawPath(
        Path()
          ..moveTo(9, -31)
          ..lineTo(34, -31)
          ..lineTo(45, -18)
          ..lineTo(19, -18)
          ..close(),
        p..color = const Color(0xffb66142),
      );
      for (final x in [8.0, 24.0, 34.0]) {
        c.drawRect(
          Rect.fromLTWH(x, -12, 4, x == 8 ? 13 : 6),
          p..color = const Color(0xff344f46),
        );
      }
      c.restore();
    }

    house(-44, 3, .66);
    house(-10, 1, 1);
    for (final (x, y) in [
      (-55.0, 37.0),
      (-48.0, 25.0),
      (42.0, 48.0),
      (52.0, 34.0),
      (78.0, 28.0),
    ]) {
      c.drawOval(
        Rect.fromLTWH(x, -y, 9, y + 4),
        p..color = const Color(0xff31594e),
      );
    }
    c.restore();
    hill(0xff507b68, .82, .64, .75, .62, .23);
    hill(0xff284f46, .69, .56, 1.16, .74, .3);
    c.translate(w * .44 + 12 * t, h * .23);
    for (final o in [Offset.zero, const Offset(19, -8), const Offset(33, 2)]) {
      c.save();
      c.translate(o.dx, o.dy);
      c.drawPath(
        Path()
          ..moveTo(-5, -2)
          ..quadraticBezierTo(-2, -3, 0, 1)
          ..quadraticBezierTo(2, -3, 5, -2),
        p
          ..color = const Color(0xff34544c)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      c.restore();
    }
  }
}
