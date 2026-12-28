import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'chess.dart';

const green = Color(0xff195342),
    red = Color(0xffa42c1c),
    ink = Color(0xff1f2d27),
    kChessFont = 'YijieKai',
    kBrushFont = 'YijieBrush',
    kChessFontFallback = <String>[
      'KaiTi',
      'STKaiti',
      'Kaiti SC',
      'BiauKai',
      'DFKai-SB',
      'AR PL UKai CN',
      'Noto Serif CJK SC',
      'Songti SC',
      'SimSun',
      'serif',
    ],
    kBrushFontFallback = <String>[kChessFont, ...kChessFontFallback];

class ChessBoard extends StatefulWidget {
  const ChessBoard(
    this.board,
    this.select,
    this.last,
    this.onTap, {
    super.key,
    this.onImpact,
    this.flip = false,
  });
  final void Function(int side, bool capture)? onImpact;
  final Board board;
  final int? select;
  final Move? last;
  final ValueChanged<int> onTap;
  final bool flip;
  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard>
    with SingleTickerProviderStateMixin {
  late final motion = AnimationController(vsync: this);
  late final Animation<double> _victimOpacity = Tween<double>(
    begin: 1,
    end: 0,
  ).animate(
    CurvedAnimation(
      parent: motion,
      curve: const Interval(.48, .75, curve: Curves.easeIn),
    ),
  );
  final effects = <(int, bool), AudioPlayer>{};
  final _prepared = <(int, bool)>{};
  Timer? landing;
  (int, bool)? pending;
  void land() {
    landing?.cancel();
    final hit = pending;
    pending = null;
    if (hit == null) return;
    if (widget.onImpact != null) {
      widget.onImpact!(hit.$1, hit.$2);
    } else {
      impact(hit);
    }
  }

  Future<AudioPlayer?> _ensureEffect((int, bool) hit) async {
    try {
      final audio = effects.putIfAbsent(hit, () => AudioPlayer());
      if (!_prepared.contains(hit)) {
        await audio.setReleaseMode(ReleaseMode.stop);
        await audio.setVolume(hit.$2 ? 1.0 : 0.83);
        await audio.setSource(AssetSource(hit.$2 ? 'strike.wav' : 'move.wav'));
        _prepared.add(hit);
      }
      return audio;
    } catch (e) {
      debugPrint('落子音效不可用: $e');
      return null;
    }
  }

  void _prewarmEffects() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return;
    for (final cap in [false, true]) {
      _ensureEffect((1, cap));
    }
  }

  Future<void> impact((int, bool) hit) async {
    try {
      final audio = await _ensureEffect(hit);
      if (audio == null || !mounted) return;
      await audio.seek(Duration.zero);
      if (mounted) await audio.resume();
    } catch (e) {
      debugPrint('落子音效不可用: $e');
    }
  }

  Board get board => widget.board;
  int? get select => widget.select;
  Move? get last => widget.last;
  bool get reduced => MediaQuery.disableAnimationsOf(context);
  int? threatenedKing() {
    for (final side in [1, -1]) {
      final king = board.indexOf(5 * side);
      if (king >= 0 && checked(board, side) && hasLegalMove(board, side)) {
        return king;
      }
    }
    return null;
  }

  late int? danger = threatenedKing();
  Board? before;
  Move? flight;
  bool isMoving = false;
  Widget? _moverLayer;
  Widget? _victimLayer;
  int _moverCode = 0;
  int _victimCode = 0;

  void _syncMovingState() {
    final nowMoving = motion.isAnimating && flight != null;
    if (nowMoving != isMoving) {
      if (mounted) {
        setState(() => isMoving = nowMoving);
      } else {
        isMoving = nowMoving;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    motion.addStatusListener((status) {
      // 仅在 completed 时收起飞行层：forward(from: 0) 会先将 status 从 completed
      // 切到 dismissed（此时 ticker 尚未启动，isAnimating 仍为 false），监听 dismissed
      // 会导致第 2 步起每一步的飞行动画在启动瞬间就被取消。
      if (status == AnimationStatus.completed) {
        _syncMovingState();
      }
    });
    if (widget.onImpact == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prewarmEffects();
      });
    }
  }

  @override
  void dispose() {
    landing?.cancel();
    for (final audio in effects.values) {
      audio.dispose().catchError((Object e) {
        debugPrint('音效释放失败: $e');
      });
    }
    motion.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ChessBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.board, board)) return;
    danger = threatenedKing();
    motion.stop();
    flight = null;
    before = null;
    _moverLayer = null;
    _victimLayer = null;
    _moverCode = 0;
    _victimCode = 0;
    isMoving = false;
    // A hint also has a destination. Only animate an actual one-move board change.
    final m = last;
    if (m == null ||
        oldWidget.board[m.$1] == 0 ||
        !listEquals(play(oldWidget.board, m), board)) {
      landing?.cancel();
      pending = null;
      return;
    }
    land();
    pending = (oldWidget.board[m.$1].sign, oldWidget.board[m.$2] != 0);
    if (reduced) {
      land();
      return;
    }
    before = oldWidget.board;
    flight = m;
    isMoving = true;
    motion.duration = const Duration(milliseconds: 320);
    motion.forward(from: 0);
    // The piece reaches its destination near the end of the 320 ms glide.
    landing = Timer(const Duration(milliseconds: 280), land);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduced && motion.isAnimating) motion.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final dots = select == null
        ? <int>{}
        : targets(board, select!)
              .where(
                (to) =>
                    !checked(play(board, (select!, to)), board[select!].sign),
              )
              .toSet();
    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 0.9,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xffdfa96e),
              Color(0xfff5d7a3),
              Color(0xffedd099),
              Color(0xffd79e63),
            ],
            stops: [0.0, 0.34, 0.68, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: const Color(0xff6b401e), width: 3),
          borderRadius: BorderRadius.circular(4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x453b1f0d),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final d = box.maxWidth / 9;
            int vx(int i) => widget.flip ? 8 - i % 9 : i % 9;
            int vy(int i) => widget.flip ? 9 - i ~/ 9 : i ~/ 9;
            final moving = isMoving ? flight : null;
            if (moving != null && before != null) {
              final mover = before![moving.$1];
              final victim = before![moving.$2];
              if (_moverLayer == null || _moverCode != mover) {
                _moverCode = mover;
                _moverLayer = RepaintBoundary(child: stone(mover, d, true, 0));
              }
              if (victim == 0) {
                _victimCode = 0;
                _victimLayer = null;
              } else if (_victimLayer == null || _victimCode != victim) {
                _victimCode = victim;
                _victimLayer = RepaintBoundary(
                  child: stone(victim, d, false, 0),
                );
              }
            }
            Widget square(int i) {
              final hidden = moving?.$2 == i;
              return Positioned(
                key: ValueKey(i),
                left: d * vx(i),
                top: d * vy(i),
                width: d,
                height: d,
                child: Semantics(
                  button: true,
                  label:
                      '第${i ~/ 9 + 1}行第${i % 9 + 1}列 ${board[i] == 0 ? "空位" : glyph(board[i])}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onTap(i),
                    child: Center(
                      child: hidden
                          ? null
                          : board[i] == 0
                          ? cell(i, d, dots.contains(i))
                          : RepaintBoundary(
                              child: cell(i, d, dots.contains(i)),
                            ),
                    ),
                  ),
                ),
              );
            }

            final order = [
              for (int k = 0; k < 90; k++)
                if (k != select) k,
              ?select,
            ];
            return Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                RepaintBoundary(child: CustomPaint(painter: GridPainter())),
                for (final i in order) square(i),
                if (moving != null && before != null)
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: motion,
                      builder: (context, child) => Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: travel(moving, d),
                      ),
                    ),
                  ),
                if (moving == null && danger != null)
                  Positioned.fill(
                    key: ValueKey('check-$danger'),
                    child: IgnorePointer(
                      child: Semantics(
                        label: danger == board.indexOf(5) ? '红方被将军' : '黑方被将军',
                        child: TweenAnimationBuilder<double>(
                          duration: reduced
                              ? Duration.zero
                              : const Duration(milliseconds: 1150),
                          tween: Tween(begin: 0, end: 1),
                          builder: (_, t, _) => CustomPaint(
                            painter: _CheckFlash(
                              danger!,
                              reduced ? 1 : t,
                              flip: widget.flip,
                            ),
                          ),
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
    );
  }

  Widget cell(int i, double d, bool dot) {
    final p = board[i];
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 150);
    if (p == 0) {
      final isOrigin = last?.$1 == i;
      return AnimatedScale(
        duration: duration,
        curve: Curves.easeOutBack,
        scale: dot || isOrigin ? 1 : 0,
        child: Container(
          width: d * (dot ? .34 : .28),
          height: d * (dot ? .34 : .28),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dot ? green.withValues(alpha: .88) : const Color(0x22195342),
            border: Border.all(
              color: dot ? const Color(0xeefff3d6) : green,
              width: dot ? 1.8 : 2,
            ),
            boxShadow: dot
                ? const [
                    BoxShadow(
                      color: Color(0x55195342),
                      blurRadius: 5,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
        ),
      );
    }
    final active = dot || last?.$2 == i || select == i;
    return TweenAnimationBuilder<double>(
      duration: duration,
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: select == i ? 1 : 0),
      child: stone(p, d, active, select == i ? 0.35 : 0),
      builder: (context, t, child) => Transform.translate(
        key: ValueKey('lift-$i'),
        offset: Offset(0, -d * .085 * t),
        child: Transform.scale(scale: 1 + .105 * t, child: child),
      ),
    );
  }

  List<Widget> travel(Move m, double d) {
    final t = motion.value;
    final mover = before![m.$1];
    final progress = const Interval(
      0,
      .85,
      curve: Curves.easeOutCubic,
    ).transform(t);
    final impact = const Interval(.66, 1, curve: Curves.easeOut).transform(t);
    final fade = const Interval(.48, .75, curve: Curves.easeIn).transform(t);
    final arc = math.sin(progress * math.pi);
    final height =
        arc * (mover.abs() == 2 ? 0.27 : 0.11) +
        (1 - progress) * (mover > 0 ? 0.08 : 0.0);
    Offset at(int i) => Offset(
      d * (widget.flip ? 8 - i % 9 : i % 9),
      d * (widget.flip ? 9 - i ~/ 9 : i ~/ 9),
    );
    final start = at(m.$1);
    final end = at(m.$2);
    final groundPos = Offset.lerp(start, end, progress)!;
    final piecePos = groundPos - Offset(0, height * d);
    // 使用固定 Positioned(0,0) + Transform.translate，飞行全程跳过 Layout 阶段，纯 GPU 合成。
    Widget gpuLayer(String name, Offset offset, Widget child) => Positioned(
      left: 0,
      top: 0,
      width: d,
      height: d,
      child: Transform.translate(
        offset: offset,
        child: IgnorePointer(
          key: ValueKey(name),
          child: ExcludeSemantics(child: Center(child: child)),
        ),
      ),
    );
    return [
      if (_victimLayer != null && fade < 1)
        gpuLayer(
          'capture',
          end,
          Transform.scale(
            scale: 1 - .5 * fade,
            child: FadeTransition(
              opacity: _victimOpacity,
              child: _victimLayer!,
            ),
          ),
        ),
      if (impact > 0)
        gpuLayer(
          'landing',
          end,
          Transform.scale(
            scale: .8 + .72 * impact,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: green.withValues(alpha: (.78 * (1 - impact)).clamp(0.0, 1.0)),
                  width: 2.2,
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      if (height > 0.01)
        gpuLayer(
          'shadow',
          groundPos + Offset(0, d * .08 + height * d * .16),
          Transform.scale(
            scale: 1 - height * 0.42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xff3b1f0d).withValues(
                  alpha: (0.34 - height * 0.45).clamp(0.10, 0.34),
                ),
              ),
              child: SizedBox.square(dimension: d * .88),
            ),
          ),
        ),
      if (_moverLayer != null)
        gpuLayer(
          'moving',
          piecePos,
          Transform.scale(
            scale: 1 + height * .46 - .05 * math.sin(impact * math.pi),
            child: _moverLayer!,
          ),
        ),
    ];
  }

  Widget stone(int p, double d, bool active, double lift) {
    final isRed = p > 0;
    final color = isRed ? red : ink;
    final rimColor = active
        ? green
        : isRed
        ? const Color(0xff7f4a21)
        : const Color(0xff5e3b20);
    final edgeShadow = isRed
        ? const Color(0xff6f3c1c)
        : const Color(0xff4a2d18);
    final faceOuter = isRed ? const Color(0xffdfb072) : const Color(0xffcca068);
    return Container(
      width: d * .93,
      height: d * .93,
      padding: EdgeInsets.all(d * .05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: rimColor,
          width: active ? math.max(2.2, d * .056) : math.max(1.0, d * .024),
        ),
        gradient: RadialGradient(
          center: const Alignment(-0.28, -0.34),
          colors: [
            isRed ? const Color(0xfffff6e2) : const Color(0xfff7ebd2),
            faceOuter,
          ],
          radius: .86,
        ),
        boxShadow: [
          BoxShadow(color: edgeShadow, offset: Offset(0, d * .058)),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: .9),
            width: math.max(1.0, d * .026),
          ),
        ),
        child: Center(
          child: Transform.translate(
            // 霞鹜文楷（YijieKai）光学居中微调，消除不同平台基线偏移。
            offset: Offset(0, -d * .018),
            child: Text(
              glyph(p),
              textScaler: TextScaler.noScaling,
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
                leadingDistribution: TextLeadingDistribution.even,
              ),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontFamily: kChessFont,
                fontFamilyFallback: kChessFontFallback,
                fontSize: d * .57,
                height: 1.0,
                leadingDistribution: TextLeadingDistribution.even,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width / 9;
    final grain = Paint()..style = PaintingStyle.stroke;
    final noise = math.Random(45);
    // 细腻年轮木纹
    for (int j = 0; j < 240; j++) {
      final x = noise.nextDouble() * size.width;
      final warm = j.isEven ? const Color(0xff7a461e) : const Color(0xffa46932);
      grain
        ..color = warm.withValues(alpha: noise.nextDouble() * .072)
        ..strokeWidth = 0.4 + noise.nextDouble() * 1.4;
      final sway = (noise.nextDouble() - .3) * d * .22;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..cubicTo(
            x + sway,
            size.height * .33,
            x - sway * .6,
            size.height * .66,
            x + sway * .2,
            size.height,
          ),
        grain,
      );
    }
    final pen = Paint()
      ..color = const Color(0xff6b4324)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final outerPen = Paint()
      ..color = const Color(0xff59351a)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    Offset at(num x, num y) => Offset((x + .5) * d, (y + .5) * d);
    void line(num x, num y, num a, num b) =>
        canvas.drawLine(at(x, y), at(a, b), pen);
    for (int y = 0; y < 10; y++) {
      line(0, y, 8, y);
    }
    for (int x = 0; x < 9; x++) {
      line(x, 0, x, 4);
      line(x, 5, x, 9);
    }
    line(0, 4, 0, 5);
    line(8, 4, 8, 5);
    for (final y in [0, 7]) {
      line(3, y, 5, y + 2);
      line(5, y, 3, y + 2);
    }
    // 传统双线边框与四角回纹角饰
    canvas.drawRect(Rect.fromPoints(at(0, 0), at(8, 9)), pen);
    final outerRect = Rect.fromPoints(at(-.13, -.13), at(8.13, 9.13));
    canvas.drawRect(outerRect, outerPen);
    final cornerLen = d * .26;
    for (final (cx, cy, sx, sy) in [
      (outerRect.left, outerRect.top, 1.0, 1.0),
      (outerRect.right, outerRect.top, -1.0, 1.0),
      (outerRect.left, outerRect.bottom, 1.0, -1.0),
      (outerRect.right, outerRect.bottom, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(cx + sx * cornerLen, cy + sy * d * .06)
          ..lineTo(cx + sx * d * .06, cy + sy * d * .06)
          ..lineTo(cx + sx * d * .06, cy + sy * cornerLen),
        Paint()
          ..color = const Color(0xff7f4f22)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }
    for (final i in [19, 25, 27, 29, 31, 33, 35, 54, 56, 58, 60, 62, 64, 70]) {
      final x = i % 9, y = i ~/ 9;
      for (final a in [-1, 1]) {
        if (x + a < 0 || x + a > 8) continue;
        for (final b in [-1, 1]) {
          line(x + .09 * a, y + .09 * b, x + .23 * a, y + .09 * b);
          line(x + .09 * a, y + .09 * b, x + .09 * a, y + .23 * b);
        }
      }
    }
    for (final (x, t) in [(2, '楚  河'), (6, '汉  界')]) {
      final label = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: kChessFont,
            fontFamilyFallback: kChessFontFallback,
            fontWeight: FontWeight.w600,
            fontSize: d * .52,
            letterSpacing: d * .04,
            color: const Color(0xff674021),
            shadows: const [
              Shadow(offset: Offset(0, 1), color: Color(0x70fff5dc)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        at(x, 4.5) - Offset(label.width / 2, label.height / 2),
      );
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(GridPainter oldDelegate) => false;
}

class _CheckFlash extends CustomPainter {
  const _CheckFlash(this.king, this.t, {this.flip = false});
  final int king;
  final double t;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width / 9;
    final x = flip ? 8 - king % 9 : king % 9;
    final y = flip ? 9 - king ~/ 9 : king ~/ 9;
    final center = Offset((x + .5) * d, (y + .5) * d);
    final stroke = Paint()..style = PaintingStyle.stroke;
    const cinnabar = Color(0xffbf2311);
    if (t < 1) {
      final phase = (t * 2) % 1;
      canvas.drawCircle(
        center,
        d * (.46 + .48 * phase),
        stroke
          ..color = cinnabar.withValues(alpha: .85 * (1 - phase))
          ..strokeWidth = d * .065 * (1 - phase),
      );
      final opacity = math.min(1.0, (1 - t) * 5);
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.scale(
        .75 + .25 * Curves.easeOutBack.transform(math.min(1.0, t * 5)),
      );
      canvas.rotate(-.055);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: d * 1.85, height: d * .86),
        Radius.circular(d * .1),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = const Color(0xff951f13).withValues(alpha: opacity),
      );
      canvas.drawRRect(
        rect.deflate(d * .055),
        stroke
          ..color = const Color(0xffffda89).withValues(alpha: opacity)
          ..strokeWidth = d * .023,
      );
      final text = TextPainter(
        text: TextSpan(
          text: '将军',
          style: TextStyle(
            fontFamily: kChessFont,
            fontFamilyFallback: kChessFontFallback,
            height: 1,
            fontSize: d * .63,
            fontWeight: FontWeight.bold,
            color: const Color(0xffffedbe).withValues(alpha: opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      text.dispose();
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      d * .46,
      stroke
        ..color = cinnabar
        ..strokeWidth = d * .062,
    );
    canvas.drawCircle(
      center,
      d * .46,
      stroke
        ..color = const Color(0xffffcc68)
        ..strokeWidth = d * .017,
    );
  }

  @override
  bool shouldRepaint(_CheckFlash old) =>
      old.king != king || old.t != t || old.flip != flip;
}
