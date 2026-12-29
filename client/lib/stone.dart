part of 'board.dart';

// Keep the footprint on the board as the face rises.
class _StoneShadow extends CustomPainter {
  const _StoneShadow(this.lift);
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    void shade(double offset, double blur, double opacity) {
      final center =
          size.center(Offset.zero) + Offset(offset, offset + .045) * d;
      final radius = (.48 + blur * 1.4) * d;
      final color = const Color(0xff462409).withValues(alpha: opacity);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color, color.withValues(alpha: 0)],
            stops: const [0.0, 0.62, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    shade(.042 + .047 * lift, .046 + .04 * lift, .31 + .13 * lift);
    shade(.009, .016 + .032 * lift, .48 / (1 + .65 * lift));
  }

  @override
  bool shouldRepaint(_StoneShadow old) => lift != old.lift;
}

class _WoodStone extends CustomPainter {
  const _WoodStone(this.code, this.active, this.selected, this.seed);
  final int seed;
  final int code;
  final bool active;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final center = size.center(Offset.zero);
    final bounds = Offset.zero & size;
    final paint = Paint();
    final lacquer = code > 0 ? red : ink;
    void disc(double down, double radius, Gradient gradient) {
      final origin = center + Offset(0, down * d);
      paint.shader = gradient.createShader(
        Rect.fromCircle(center: origin, radius: radius * d),
      );
      canvas.drawCircle(origin, radius * d, paint);
    }

    // Rolled foot, shaded side wall and the rounded upper bevel.
    disc(
      .061,
      .496,
      const LinearGradient(
        colors: [Color(0xffad8151), Color(0xff76502f), Color(0xff533821)],
      ),
    );
    disc(
      .048,
      .5,
      const LinearGradient(
        colors: [
          Color(0xffc19865),
          Color(0xffe6ae69),
          Color(0xffb97940),
          Color(0xff925326),
          Color(0xff673917),
        ],
        stops: [0, .12, .42, .84, 1],
      ),
    );
    disc(
      0,
      .5,
      const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xffffe8b7),
          Color(0xffedbe81),
          Color(0xffab6933),
          Color(0xff6a371a),
        ],
      ),
    );
    disc(
      0,
      .489,
      RadialGradient(
        center: const Alignment(-.28, -.34),
        radius: .86,
        colors: code > 0
            ? const [Color(0xfffff6e2), Color(0xffdfb072)]
            : const [Color(0xfff7ebd2), Color(0xffcca068)],
      ),
    );
    // Slice the grain at the bevel. Each piece keeps its cut while moving.
    final random = math.Random(seed);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(random.nextDouble() * .65 - .325);
    canvas.scale(d);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .48)),
    );
    paint.shader = null;
    paint.style = PaintingStyle.stroke;
    for (double y = -.54; y < .54; y += .014 + random.nextDouble() * .026) {
      final bow = .08 * y + random.nextDouble() * .012;
      final fiber = Path()
        ..moveTo(-.5, y)
        ..cubicTo(-.22, y + bow, .18, y - .022, .5, y + bow);
      paint.color = const Color(0x19773b0c);
      paint.strokeWidth = .002 + random.nextDouble() * .006;
      canvas.drawPath(fiber, paint);
      paint.color = const Color(0x26fff2c8);
      canvas.drawPath(fiber.shift(const Offset(0, .007)), paint);
    }
    canvas.restore();
    void ring(double radius, double width, Color color, [double offset = 0]) {
      paint.color = color;
      paint.strokeWidth = width * d;
      canvas.drawCircle(center + Offset(offset, offset) * d, radius * d, paint);
    }

    for (final radius in [.434, .401]) {
      ring(radius, .017, const Color(0xffffdfa5), .007);
      ring(radius, .016, const Color(0xff905729));
      ring(radius, .009, lacquer.withValues(alpha: .78), .002);
    }
    if (selected) {
      ring(.512, .039, const Color(0xff99631c));
      ring(.512, .024, const Color(0xffffdc7c));
    } else if (active) {
      ring(.49, .042, green);
    }

    // A dark upper cut and a light lower lip around the recessed lacquer.
    final font = d * .61;
    final text = TextPainter(textDirection: TextDirection.ltr);
    void engrave(Paint pigment, double offset) {
      text.text = TextSpan(
        text: glyph(code),
        style: TextStyle(
          fontFamily: kChessFont,
          fontFamilyFallback: kChessFontFallback,
          height: 1,
          fontWeight: FontWeight.w600,
          fontSize: font,
          foreground: pigment,
        ),
      );
      text.layout();
      final origin =
          center - text.size.center(Offset.zero) + Offset(0, .055 * d);
      text.paint(canvas, origin + Offset(offset, offset) * d);
    }

    // Stroke both lips explicitly so the cut survives subpixel text snapping.
    Paint lip(Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .014 * d
      ..color = color;
    engrave(lip(const Color(0xffffe7bb)), .008);
    engrave(lip(const Color(0xff80573c)), -.004);
    engrave(
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: code > 0
              ? const [Color(0xff79140e), red, Color(0xffb63823)]
              : const [Color(0xff111d18), ink, Color(0xff304137)],
        ).createShader(bounds),
      .003,
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_WoodStone old) =>
      code != old.code ||
      seed != old.seed ||
      active != old.active ||
      selected != old.selected;
}
