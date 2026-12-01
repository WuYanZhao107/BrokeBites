import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// BrokeBites 标志：陶土色圆角方块里，一张价签斜插两根筷子。
///
/// 和 web/icons 下的图标同一套几何（64×64 画布）。
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'BrokeBites',
        image: true,
        child: CustomPaint(size: Size.square(size), painter: const _LogoPainter()),
      );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _light = Color(0xFFD98E6A);
  static const _deep = Color(0xFFB8684A);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    canvas.scale(s);

    final bg = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 64, 64),
      const Radius.circular(15),
    );
    canvas.drawRRect(
      bg,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_light, _deep],
        ).createShader(const Rect.fromLTWH(0, 0, 64, 64)),
    );
    canvas.save();
    canvas.clipRRect(bg);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 32),
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(-14 * math.pi / 180);
    canvas.translate(-32, -32);

    final white = Paint()..color = Colors.white;
    final stick = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(16, 50), const Offset(50, 12), stick);
    canvas.drawLine(const Offset(21, 53), const Offset(54, 16), stick);

    final tag = Path()
      ..moveTo(11, 32)
      ..lineTo(21, 21)
      ..lineTo(46, 21)
      ..quadraticBezierTo(51, 21, 51, 26)
      ..lineTo(51, 38)
      ..quadraticBezierTo(51, 43, 46, 43)
      ..lineTo(21, 43)
      ..close();
    canvas.drawPath(tag, white);
    canvas.drawCircle(const Offset(20.5, 32), 2.5, Paint()..color = _deep);

    final dollar = TextPainter(
      text: const TextSpan(
        text: r'$',
        style: TextStyle(
          color: _deep,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dollar.paint(
      canvas,
      Offset(36 - dollar.width / 2, 32 - dollar.height / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
