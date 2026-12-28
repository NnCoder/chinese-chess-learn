import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'board.dart'
    show kBrushFont, kBrushFontFallback, kChessFont, kChessFontFallback;
import 'sounds.dart';

/// Home lobby styled after the walnut-and-brass guofeng reference design.
class Lobby extends StatelessWidget {
  const Lobby({
    super.key,
    required this.hasGame,
    required this.primary,
    required this.settings,
    required this.actions,
  });
  final bool hasGame;
  final VoidCallback primary, settings;
  final List<VoidCallback> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= box.maxHeight;
      final art = wide ? 'assets/lobby-wide.png' : 'assets/lobby-tall.png';
      final w = wide ? 1344.0 : 756.0, h = wide ? 756.0 : 1344.0;
      final labels = ['本地练习', 'AI 对练', '对局复盘', '残局练习', '棋谱练习'];
      final descriptions = [
        '同屏对局 · 离线学棋',
        '在线对弈 · 智能讲解',
        '棋谱推演 · 语音讲解',
        '连将挑战 · 杀法练习',
        '梅花橘中 · 实战推演',
      ];
      final kinds = [
        _EmblemKind.local,
        _EmblemKind.ai,
        _EmblemKind.review,
        _EmblemKind.endgame,
        _EmblemKind.manual,
      ];
      final ratio = (box.maxWidth / box.maxHeight).clamp(
        w / h * .87,
        w / h * 1.13,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: wide
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.45, 1.0],
                        colors: [
                          Color(0xffb8b4a6),
                          Color(0xff8e8774),
                          Color(0xff3e352e),
                        ],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.36, 0.56, 1.0],
                        colors: [
                          Color(0xffe1dac8),
                          Color(0xffc9c3b0),
                          Color(0xff5a4332),
                          Color(0xff3c2c22),
                        ],
                      ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x482a1a0f),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.asset(
                              art,
                              fit: BoxFit.fill,
                              semanticLabel: '弈阶 · 中国象棋',
                            ),
                          ),
                          // Subtle warm petals & golden dust motes matching the reference mood.
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _AmbientPetalsPainter(wide: wide),
                                ),
                              ),
                            ),
                          ),
                          // Recessed dark-walnut backplate neatly covering the 4 original cream plaques.
                          if (wide)
                            Positioned(
                              left: 886,
                              top: 158,
                              width: 424,
                              height: 524,
                              child: _MenuBackplate(wide: true),
                            )
                          else
                            Positioned(
                              left: 158,
                              top: 878,
                              width: 440,
                              height: 424,
                              child: _MenuBackplate(wide: false),
                            ),
                          for (int i = 0; i < actions.length && i < 5; i++)
                            Positioned(
                              left: wide ? 900 : 170,
                              top: wide ? 170.0 + 102 * i : 888.0 + 82 * i,
                              width: wide ? 396 : 416,
                              height: wide ? 90 : 74,
                              child: _WoodPlaque(
                                label: labels[i],
                                detail: wide ? descriptions[i] : null,
                                kind: kinds[i],
                                action: actions[i],
                                wide: wide,
                                letterSpacing: 3.5,
                              ),
                            ),
                          Positioned(
                            left: wide ? 36 : 104,
                            top: wide ? 642 : 718,
                            width: wide ? 342 : 548,
                            height: wide ? 90 : 150,
                            child: _HeroBanner(
                              label: hasGame ? '继续对弈' : '同屏对局',
                              detail: hasGame ? '恢复未完对局' : '两人共用棋盘',
                              action: primary,
                              wide: wide,
                            ),
                          ),
                          Positioned(
                            top: wide ? 12 : 22,
                            right: wide ? 10 : 14,
                            width: wide ? 95 : 117,
                            height: wide ? 109 : 130,
                            child: Tooltip(
                              message: '设置',
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  mouseCursor: SystemMouseCursors.click,
                                  onHover: menuFocus,
                                  onFocusChange: menuFocus,
                                  onTap: menuAction(settings),
                                  borderRadius: BorderRadius.circular(42),
                                  hoverColor: const Color(0x35ffeab1),
                                  child: const SemanticsLabel(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class SemanticsLabel extends StatelessWidget {
  const SemanticsLabel({super.key});
  @override
  Widget build(BuildContext context) =>
      Semantics(button: true, label: '设置', child: const SizedBox.expand());
}

class _MenuBackplate extends StatelessWidget {
  const _MenuBackplate({required this.wide});
  final bool wide;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(wide ? 18 : 16),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(wide ? 0xd9352014 : 0xec331f14),
          Color(wide ? 0xe629180f : 0xf228170e),
        ],
      ),
      border: Border.all(color: const Color(0x99a6814a), width: 1.8),
      boxShadow: const [
        BoxShadow(
          color: Color(0x661a0e07),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
  );
}

enum _EmblemKind { local, ai, review, endgame, manual }

class _WoodPlaque extends StatefulWidget {
  const _WoodPlaque({
    required this.label,
    required this.kind,
    required this.action,
    required this.wide,
    this.detail,
    this.letterSpacing = 3.0,
  });
  final String label;
  final String? detail;
  final _EmblemKind kind;
  final VoidCallback action;
  final bool wide;
  final double letterSpacing;
  @override
  State<_WoodPlaque> createState() => _WoodPlaqueState();
}

class _WoodPlaqueState extends State<_WoodPlaque> {
  bool hover = false, down = false;
  @override
  Widget build(BuildContext context) {
    final titleColor = hover
        ? const Color(0xfffff2cd)
        : const Color(0xfff1dfb8);
    final subColor = hover ? const Color(0xffe8cfa0) : const Color(0xffcbb185);
    final titleSize = widget.wide ? 36.0 : 42.0;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: menuAction(widget.action),
          onHover: (v) {
            menuFocus(v);
            setState(() => hover = v);
          },
          onFocusChange: menuFocus,
          onHighlightChanged: (v) => setState(() => down = v),
          borderRadius: BorderRadius.circular(10),
          hoverColor: Colors.transparent,
          splashColor: const Color(0x30f1c66f),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            scale: down
                ? 0.965
                : hover
                ? 1.02
                : 1.0,
            child: CustomPaint(
              painter: _WalnutPlaquePainter(hovered: hover),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.wide ? 28 : 42,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: widget.wide ? 66 : 74,
                      height: widget.wide ? 54 : 52,
                      child: CustomPaint(painter: _EmblemPainter(widget.kind)),
                    ),
                    SizedBox(width: widget.wide ? 18 : 24),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Transform.translate(
                            offset: Offset(0, -titleSize * .02),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  for (final ch in widget.label.runes)
                                    TextSpan(
                                      text: String.fromCharCode(ch),
                                      style: ch < 128
                                          ? TextStyle(
                                              fontFamily: kChessFont,
                                              fontFamilyFallback:
                                                  kChessFontFallback,
                                              fontWeight: FontWeight.w700,
                                              fontSize: titleSize * 0.84,
                                              letterSpacing: 1.5,
                                            )
                                          : null,
                                    ),
                                ],
                              ),
                              maxLines: 1,
                              textHeightBehavior: const TextHeightBehavior(
                                applyHeightToFirstAscent: false,
                                applyHeightToLastDescent: false,
                                leadingDistribution:
                                    TextLeadingDistribution.even,
                              ),
                              style: TextStyle(
                                fontFamily: kBrushFont,
                                fontFamilyFallback: kBrushFontFallback,
                                fontWeight: FontWeight.w400,
                                fontSize: titleSize,
                                letterSpacing: widget.letterSpacing,
                                height: 1.06,
                                color: titleColor,
                                shadows: const [
                                  Shadow(
                                    color: Color(0xc8180c06),
                                    offset: Offset(0, 2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.detail != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.detail!,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: kChessFont,
                                fontFamilyFallback: kChessFontFallback,
                                fontSize: 15.5,
                                letterSpacing: 1.1,
                                height: 1.15,
                                color: subColor,
                                shadows: const [
                                  Shadow(
                                    color: Color(0x99180c06),
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroBanner extends StatefulWidget {
  const _HeroBanner({
    required this.label,
    required this.detail,
    required this.action,
    required this.wide,
  });
  final String label, detail;
  final VoidCallback action;
  final bool wide;
  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> {
  bool hover = false, down = false;
  @override
  Widget build(BuildContext context) {
    final titleSize = widget.wide ? 31.0 : 48.0;
    final subSize = widget.wide ? 13.0 : 20.0;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: menuAction(widget.action),
          onHover: (v) {
            menuFocus(v);
            setState(() => hover = v);
          },
          onFocusChange: menuFocus,
          onHighlightChanged: (v) => setState(() => down = v),
          borderRadius: BorderRadius.circular(12),
          hoverColor: Colors.transparent,
          splashColor: const Color(0x30f0c66c),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            scale: down
                ? 0.965
                : hover
                ? 1.025
                : 1.0,
            child: LayoutBuilder(
              builder: (_, bounds) {
                final bw = bounds.maxWidth;
                final bh = bounds.maxHeight;
                final pieceSize = bh * 0.368;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: hover
                                ? const Color(0x88d4a24a)
                                : const Color(0x88150904),
                            blurRadius: hover ? 16 : 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/hero-banner.png',
                        fit: BoxFit.fill,
                      ),
                    ),
                    // Recessed circular bronze sockets measured directly from hero-banner.png.
                    Positioned(
                      left: bw * 0.1510 - pieceSize / 2,
                      top: bh * 0.5060 - pieceSize / 2,
                      child: _MiniPiece(glyph: '帥', red: true, size: pieceSize),
                    ),
                    Positioned(
                      left: bw * 0.8475 - pieceSize / 2,
                      top: bh * 0.5060 - pieceSize / 2,
                      child: _MiniPiece(
                        glyph: '將',
                        red: false,
                        size: pieceSize,
                      ),
                    ),
                    Positioned(
                      left: bw * 0.22,
                      right: bw * 0.22,
                      top: 0,
                      bottom: 0,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Transform.translate(
                            offset: Offset(0, -titleSize * .02),
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              textHeightBehavior: const TextHeightBehavior(
                                applyHeightToFirstAscent: false,
                                applyHeightToLastDescent: false,
                                leadingDistribution:
                                    TextLeadingDistribution.even,
                              ),
                              style: TextStyle(
                                fontFamily: kBrushFont,
                                fontFamilyFallback: kBrushFontFallback,
                                fontWeight: FontWeight.w400,
                                fontSize: titleSize,
                                letterSpacing: widget.wide ? 2.5 : 4.5,
                                height: 1.06,
                                color: hover
                                    ? const Color(0xff8f2514)
                                    : const Color(0xff352113),
                              ),
                            ),
                          ),
                          SizedBox(height: widget.wide ? 2 : 4),
                          Text(
                            widget.detail,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: kChessFont,
                              fontFamilyFallback: kChessFontFallback,
                              fontSize: subSize,
                              letterSpacing: widget.wide ? 1.0 : 2.0,
                              color: const Color(0xff5b422a),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hover)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: const Color(0x16ffe6a3),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPiece extends StatelessWidget {
  const _MiniPiece({
    required this.glyph,
    required this.red,
    required this.size,
  });
  final String glyph;
  final bool red;
  final double size;
  @override
  Widget build(BuildContext context) {
    final ink = red ? const Color(0xff9c2415) : const Color(0xff231e19);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.28, -0.32),
          radius: 0.9,
          colors: [Color(0xfffaf0d6), Color(0xffe0c48e), Color(0xffb58e57)],
        ),
        border: Border.all(color: const Color(0xff6b4423), width: 2.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66221208),
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Container(
        margin: EdgeInsets.all(size * 0.08),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ink.withValues(alpha: 0.8), width: 1.4),
        ),
        child: Transform.translate(
          offset: Offset(0, -size * .02),
          child: Text(
            glyph,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
              leadingDistribution: TextLeadingDistribution.even,
            ),
            style: TextStyle(
              fontFamily: kChessFont,
              fontFamilyFallback: kChessFontFallback,
              fontWeight: FontWeight.w600,
              fontSize: size * 0.56,
              color: ink,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _WalnutPlaquePainter extends CustomPainter {
  const _WalnutPlaquePainter({required this.hovered});
  final bool hovered;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(9));

    // Drop shadow.
    canvas.drawRRect(
      rrect.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x88150904)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // Rich rosewood/walnut gradient body.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: hovered
              ? const [Color(0xff8c5131), Color(0xff6b3a22), Color(0xff4c2716)]
              : const [
                  Color(0xff794429),
                  Color(0xff5b311d),
                  Color(0xff3e2012),
                ],
        ).createShader(rect),
    );

    // Subtle wood-grain streaks clipped inside.
    canvas.save();
    canvas.clipRRect(rrect);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x22230e06);
    for (int i = 0; i < 6; i++) {
      final y = size.height * (0.14 + i * 0.14);
      final path = Path()
        ..moveTo(0, y)
        ..cubicTo(
          size.width * 0.3,
          y + (i.isEven ? 4 : -4),
          size.width * 0.7,
          y + (i.isEven ? -3 : 5),
          size.width,
          y + 1,
        );
      canvas.drawPath(path, grain);
    }
    // Top warm specular sheen.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.22),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x2effdca3), Color(0x00ffdca3)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.22)),
    );
    canvas.restore();

    // Outer brass edge & inner gold hairline.
    canvas.drawRRect(
      rrect.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hovered ? 2.6 : 2.1
        ..color = hovered ? const Color(0xffe6bd70) : const Color(0xffb89158),
    );
    canvas.drawRRect(
      rrect.deflate(5.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0x66e3c284),
    );

    // Four antique carved brass corner brackets.
    _drawBrassCorners(canvas, size, hovered);
  }

  void _drawBrassCorners(Canvas canvas, Size size, bool hovered) {
    final len = math.min(26.0, size.height * 0.34);
    final fill = hovered ? const Color(0xffedd08d) : const Color(0xffcaa364);
    final edge = const Color(0xff5a3a18);
    final pFill = Paint()..color = fill;
    final pEdge = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final (sx, sy) in [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      canvas.save();
      canvas.translate(sx > 0 ? 0 : size.width, sy > 0 ? 0 : size.height);
      canvas.scale(sx, sy);
      final path = Path()
        ..moveTo(2, 12)
        ..quadraticBezierTo(2, 2, 12, 2)
        ..lineTo(len, 2)
        ..quadraticBezierTo(len - 2, 9, len - 8, 9)
        ..lineTo(14, 9)
        ..quadraticBezierTo(9, 9, 9, 14)
        ..lineTo(9, len - 8)
        ..quadraticBezierTo(9, len - 2, 2, len)
        ..close();
      canvas.drawPath(path, pFill);
      canvas.drawPath(path, pEdge);
      // Corner rivet dot.
      canvas.drawCircle(const Offset(7.5, 7.5), 2.1, Paint()..color = edge);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_WalnutPlaquePainter old) => old.hovered != hovered;
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.kind);
  final _EmblemKind kind;

  void _miniStone(Canvas c, Offset center, double r, String glyph, bool red) {
    c.drawCircle(
      center.translate(0, 2),
      r,
      Paint()..color = const Color(0x66150904),
    );
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xfffaf0d6), Color(0xffdfc28a), Color(0xffb48a52)],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    final ink = red ? const Color(0xff9a2516) : const Color(0xff231e19);
    c.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xff6b4423)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    c.drawCircle(
      center,
      r * 0.80,
      Paint()
        ..color = ink.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          fontFamily: kChessFont,
          fontFamilyFallback: kChessFontFallback,
          fontWeight: FontWeight.w600,
          fontSize: r * 1.12,
          color: ink,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2 + r * 0.04));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    switch (kind) {
      case _EmblemKind.local:
        _miniStone(canvas, Offset(cx - 13, cy - 2), 18, '帥', true);
        _miniStone(canvas, Offset(cx + 14, cy + 4), 17, '將', false);
      case _EmblemKind.ai:
        // Antique gold gear behind stone.
        final gc = Offset(cx + 15, cy);
        final gear = Paint()..color = const Color(0xffd7b068);
        final edge = Paint()
          ..color = const Color(0xff4a2d12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        for (int i = 0; i < 8; i++) {
          canvas.save();
          canvas.translate(gc.dx, gc.dy);
          canvas.rotate(i * math.pi / 4);
          final tooth = Rect.fromCenter(center: const Offset(0, -17), width: 7, height: 8);
          canvas.drawRect(tooth, gear);
          canvas.drawRect(tooth, edge);
          canvas.restore();
        }
        canvas.drawCircle(gc, 14, gear);
        canvas.drawCircle(gc, 14, edge);
        canvas.drawCircle(gc, 6.5, Paint()..color = const Color(0xff522c18));
        canvas.drawCircle(gc, 6.5, edge);
        _miniStone(canvas, Offset(cx - 11, cy + 1), 18, '帥', true);
      case _EmblemKind.review:
        // Open ancient manual book + diagonal calligraphy brush.
        canvas.save();
        canvas.translate(cx - 2, cy + 2);
        canvas.rotate(-0.14);
        final leftPage = Path()
          ..moveTo(0, -16)
          ..quadraticBezierTo(-13, -19, -24, -13)
          ..lineTo(-22, 16)
          ..quadraticBezierTo(-11, 11, 0, 15)
          ..close();
        final rightPage = Path()
          ..moveTo(0, -16)
          ..quadraticBezierTo(13, -19, 24, -13)
          ..lineTo(22, 16)
          ..quadraticBezierTo(11, 11, 0, 15)
          ..close();
        final paper = Paint()..color = const Color(0xfff5e9ce);
        final border = Paint()
          ..color = const Color(0xff6b4726)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawPath(leftPage, paper);
        canvas.drawPath(leftPage, border);
        canvas.drawPath(rightPage, paper);
        canvas.drawPath(rightPage, border);
        final lines = Paint()
          ..color = const Color(0x885b4024)
          ..strokeWidth = 1.2;
        for (int i = -2; i <= 2; i++) {
          canvas.drawLine(Offset(-17, i * 4.5), Offset(-5, i * 4.5 - 1), lines);
          canvas.drawLine(Offset(5, i * 4.5 - 1), Offset(17, i * 4.5), lines);
        }
        // Brush.
        canvas.drawLine(
          const Offset(4, 13),
          const Offset(26, -12),
          Paint()
            ..color = const Color(0xff3e2412)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
      case _EmblemKind.endgame:
        // Miniature tilted Xiangqi board icon.
        final path = Path()
          ..moveTo(cx - 18, cy - 18)
          ..lineTo(cx + 18, cy - 18)
          ..lineTo(cx + 25, cy + 18)
          ..lineTo(cx - 25, cy + 18)
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xffe5c38b), Color(0xffbc8e51)],
            ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: 52, height: 38)),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xff4a2a12)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final grid = Paint()
          ..color = const Color(0xff5a3519)
          ..strokeWidth = 1.0;
        for (int i = 1; i <= 3; i++) {
          final t = i / 4;
          final y = (cy - 18) + 36 * t;
          final lx = (cx - 18) - 7 * t;
          final rx = (cx + 18) + 7 * t;
          canvas.drawLine(Offset(lx, y), Offset(rx, y), grid);
          canvas.drawLine(
            Offset((cx - 18) + 36 * t, cy - 18),
            Offset((cx - 25) + 50 * t, cy + 18),
            grid,
          );
        }
        canvas.drawCircle(
          Offset(cx - 2, cy - 1),
          6.5,
          Paint()..color = const Color(0xfff7ebd0),
        );
        canvas.drawCircle(
          Offset(cx - 2, cy - 1),
          6.5,
          Paint()
            ..color = const Color(0xff8e2616)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          Offset(cx - 2, cy - 1),
          2.2,
          Paint()..color = const Color(0xff8e2616),
        );
      case _EmblemKind.manual:
        // Lacquered crimson round seal with '谱'.
        final center = Offset(cx, cy);
        canvas.drawCircle(
          center.translate(0, 2),
          19,
          Paint()..color = const Color(0x66150904),
        );
        canvas.drawCircle(
          center,
          19,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.35),
              colors: [Color(0xffbd462d), Color(0xff8d2c19), Color(0xff5f1a0d)],
            ).createShader(Rect.fromCircle(center: center, radius: 19)),
        );
        canvas.drawCircle(
          center,
          19,
          Paint()
            ..color = const Color(0xffdfc084)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        canvas.drawCircle(
          center,
          15.2,
          Paint()
            ..color = const Color(0x99f2d89f)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '谱',
            style: TextStyle(
              fontFamily: kBrushFont,
              fontFamilyFallback: kBrushFontFallback,
              fontWeight: FontWeight.w400,
              fontSize: 25,
              color: const Color(0xfffbe7be),
              height: 1.0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2 + 1));
    }
  }

  @override
  bool shouldRepaint(_EmblemPainter old) => old.kind != kind;
}

class _AmbientPetalsPainter extends CustomPainter {
  const _AmbientPetalsPainter({required this.wide});
  final bool wide;

  @override
  void paint(Canvas canvas, Size size) {
    final motes = wide
        ? const [
            (0.22, 0.14, 3.2),
            (0.36, 0.28, 2.5),
            (0.54, 0.16, 3.8),
            (0.61, 0.34, 2.4),
            (0.45, 0.44, 2.8),
            (0.14, 0.42, 2.2),
            (0.70, 0.12, 3.0),
          ]
        : const [
            (0.14, 0.22, 3.2),
            (0.84, 0.18, 3.0),
            (0.24, 0.38, 2.4),
            (0.78, 0.34, 3.4),
            (0.12, 0.56, 2.6),
            (0.88, 0.58, 2.8),
            (0.10, 0.84, 2.8),
            (0.90, 0.82, 2.4),
          ];
    for (final (fx, fy, r) in motes) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        r * 2.2,
        Paint()..color = const Color(0x28ffe8a6),
      );
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        r * 0.8,
        Paint()..color = const Color(0x88fff6d2),
      );
    }

    final petals = wide
        ? const [
            (0.08, 0.24, 14.0, -0.5),
            (0.48, 0.12, 11.0, 0.4),
            (0.62, 0.26, 13.0, -0.3),
            (0.82, 0.14, 12.0, 0.6),
            (0.42, 0.86, 13.0, -0.2),
          ]
        : const [
            (0.07, 0.66, 14.0, -0.4),
            (0.92, 0.46, 13.0, 0.5),
            (0.14, 0.90, 15.0, -0.3),
            (0.88, 0.72, 12.0, 0.4),
            (0.82, 0.93, 14.0, -0.5),
            (0.05, 0.48, 11.0, 0.3),
          ];
    for (final (fx, fy, len, rot) in petals) {
      canvas.save();
      canvas.translate(size.width * fx, size.height * fy);
      canvas.rotate(rot);
      final p = Path()
        ..moveTo(-len * 0.5, 0)
        ..quadraticBezierTo(0, -len * 0.42, len * 0.5, 0)
        ..quadraticBezierTo(0, len * 0.36, -len * 0.5, 0);
      canvas.drawPath(
        p,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xcff7c9c2), Color(0xb5fce9e4)],
          ).createShader(Rect.fromCenter(center: Offset.zero, width: len, height: len * 0.6)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_AmbientPetalsPainter old) => old.wide != wide;
}
