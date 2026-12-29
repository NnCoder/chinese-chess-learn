import 'package:flutter_tts/flutter_tts.dart';
import 'narration.dart' show spokenChess;
import 'sounds.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'game.dart';
import 'chess.dart';
import 'board.dart'
    show kBrushFont, kBrushFontFallback, kChessFont, kChessFontFallback;

const walnut = Color(0xff472b18),
    gold = Color(0xffffdda0),
    ivory = Color(0xfffff1d0);
TextStyle brush(double size, [Color color = walnut]) => TextStyle(
  fontFamily: kChessFont,
  fontFamilyFallback: kChessFontFallback,
  color: color,
  fontSize: size,
  fontWeight: FontWeight.bold,
  height: 1.14,
);

// Use the original sprite sheets at their native coordinates. Only the
// specified artwork is visible; all labels, focus and actions are live.
class Art extends StatelessWidget {
  const Art(this.name, this.x, this.y, this.w, this.h, {super.key});
  final String name;
  final double x, y, w, h;
  @override
  Widget build(BuildContext context) {
    final size = switch (name) {
      'atlas' => const Size(1728, 2304),
      'records' || 'archive' || 'mountain' => const Size(1344, 756),
      'ink-landscape' => const Size.square(1254),
      'players' => const Size(2172, 724),
      _ => const Size(756, 1344),
    };
    return ExcludeSemantics(
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -x,
                  top: -y,
                  width: size.width,
                  height: size.height,
                  child: Image.asset(
                    'assets/$name.png',
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PaperScene extends StatelessWidget {
  const PaperScene({super.key, this.muted = false});
  final bool muted;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xfffaf0df),
    child: Align(
      alignment: Alignment.bottomCenter,
      child: AspectRatio(
        aspectRatio: 2,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xfffaf0df),
                muted ? const Color(0xf2faf0df) : const Color(0x99faf0df),
                muted ? const Color(0xbffaf0df) : const Color(0x11faf0df),
              ],
              stops: const [0, .58, 1],
            ),
          ),
          child: const Art('ink-landscape', 0, 629, 1254, 625),
        ),
      ),
    ),
  );
}

Widget _portrait(int index) =>
    ClipOval(child: Art('players', 434.0 * index + 7, 91, 420, 420));

Widget _paperHeader(
  String title,
  VoidCallback back, {
  VoidCallback? settings,
}) => Row(
  children: [
    IconButton(
      tooltip: '返回',
      onPressed: menuAction(back),
      icon: const Icon(Icons.arrow_back, color: walnut),
    ),
    Expanded(
      child: Center(child: Text(title, style: brush(24))),
    ),
    if (settings != null)
      IconButton(
        tooltip: '设置',
        onPressed: menuAction(settings),
        icon: const Icon(Icons.settings_outlined, color: walnut),
      )
    else
      const SizedBox(width: 48),
  ],
);

class WoodButton extends StatelessWidget {
  const WoodButton(
    this.text,
    this.action, {
    this.accent = false,
    this.width = 118,
    this.height = 44,
    super.key,
  });
  final String text;
  final VoidCallback? action;
  final bool accent;
  final double width, height;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (action == null)
            const Art('atlas', 1315, 350, 334, 107)
          else if (accent)
            const Art('atlas', 797, 1246, 301, 58)
          else
            const Art('atlas', 729, 134, 520, 133),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onHover: action == null ? null : menuFocus,
              onFocusChange: action == null ? null : menuFocus,
              onTap: action == null ? null : menuAction(action!),
              hoverColor: const Color(0x44ffb940),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: width * .12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: brush(
                        18,
                        accent || action == null ? ivory : walnut,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class ScrollPaper extends StatelessWidget {
  const ScrollPaper(
    this.child, {
    super.key,
    this.roomy = false,
    this.framed = true,
  });
  final bool roomy;
  final bool framed;
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (framed)
        const Positioned.fill(
          child: Column(
            children: [
              SizedBox(
                height: 34,
                width: double.infinity,
                child: Art('atlas', 789, 603, 319, 56),
              ),
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: Art('atlas', 789, 659, 319, 418),
                ),
              ),
              SizedBox(
                height: 34,
                width: double.infinity,
                child: Art('atlas', 789, 1077, 319, 60),
              ),
            ],
          ),
        ),
      Padding(
        padding: framed
            ? EdgeInsets.symmetric(vertical: roomy ? 54 : 39)
            : const EdgeInsets.only(top: 10, bottom: 36),
        child: LayoutBuilder(
          builder: (_, bounds) {
            // The brocade is part of the scaled atlas image (17 of 319 pixels per side).
            final inset = bounds.maxWidth.isFinite
                ? math.max(26.0, bounds.maxWidth * 17 / 319 + (roomy ? 14 : 6))
                : 26.0;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: child,
            );
          },
        ),
      ),
    ],
  );
}

class PracticeMenu extends StatefulWidget {
  const PracticeMenu(
    this.start,
    this.back,
    this.settings,
    this.learn,
    this.library, {
    super.key,
  });
  final void Function(int, int) start;
  final VoidCallback back, settings, learn, library;
  @override
  State<PracticeMenu> createState() => _PracticeState();
}

class _PracticeState extends State<PracticeMenu> {
  int mode = 0, level = 2;
  static const _ink = Color(0xff29190f);
  static const _rust = Color(0xffa63824);
  static const _line = Color(0xffaa8055);

  Widget section(String title) => SizedBox(
    height: 42,
    child: Row(
      children: [
        const Expanded(
          child: SizedBox(
            height: 20,
            child: CustomPaint(painter: _CloudDividerPainter(_line)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(title, style: brush(19, _ink)),
        ),
        const Expanded(
          child: SizedBox(
            height: 20,
            child: CustomPaint(
              painter: _CloudDividerPainter(_line, flip: true),
            ),
          ),
        ),
      ],
    ),
  );

  Widget choice(String label, int value, Widget picture) {
    final selected = mode == value;
    final edge = selected ? const Color(0xff405638) : _line;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            border: Border.all(color: edge, width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AspectRatio(aspectRatio: 1.39, child: picture),
                    SizedBox(
                      height: 36,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 11,
                            child: CustomPaint(
                              painter: _CornerMotifPainter(_line),
                            ),
                          ),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label, style: brush(21, _ink)),
                            ),
                          ),
                          const SizedBox(
                            width: 14,
                            height: 11,
                            child: CustomPaint(
                              painter: _CornerMotifPainter(_line, flip: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: menuAction(() => setState(() => mode = value)),
                      onHover: menuFocus,
                      onFocusChange: menuFocus,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget difficulty(int i, bool compact) {
    final selected = mode == 2 && level == i;
    final height = compact ? 38.0 : 46.0;
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Material(
          color: selected ? const Color(0x23db6836) : Colors.transparent,
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(5),
            side: BorderSide(
              color: selected ? _rust : _line,
              width: selected ? 1.3 : .8,
            ),
          ),
          child: InkWell(
            onHover: menuFocus,
            onFocusChange: menuFocus,
            onTap: menuAction(
              () => setState(() {
                mode = 2;
                level = i;
              }),
            ),
            child: SizedBox(
              height: height,
              child: Row(
                children: [
                  const SizedBox(width: 18),
                  SizedBox.square(
                    dimension: height - 4,
                    child: _portrait(i),
                  ),
                  const SizedBox(width: 24),
                  Text(levels[i], style: brush(20, _ink)),
                  const Spacer(),
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    color: selected ? _rust : walnut,
                    size: 23,
                  ),
                  const SizedBox(width: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget startButton() => SizedBox(
    width: 230,
    height: 48,
    child: CustomPaint(
      painter: const _LacquerButtonPainter(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: menuAction(() => widget.start(mode, level)),
          onHover: menuFocus,
          onFocusChange: menuFocus,
          child: Center(
            child: Text('开始对弈', style: brush(24, const Color(0xfffff8eb))),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 720 && box.maxWidth > box.maxHeight;
      final compact = wide && box.maxHeight < 540;
      final modes = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          section('选择对弈方式'),
          Row(
            children: [
              choice(
                '同屏对局',
                3,
                Image.asset(
                  'assets/practice-pair.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(width: 12),
              choice(
                '智能陪练',
                0,
                Image.asset(
                  'assets/practice-coach.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ],
          ),
        ],
      );
      final levelsPanel = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          section('选择电脑难度'),
          for (int i = 0; i < levels.length; i++) difficulty(i, compact),
        ],
      );
      final lessons = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed: menuAction(widget.learn),
            child: Text('学棋', style: brush(16)),
          ),
          const SizedBox(
            height: 16,
            child: VerticalDivider(color: _line, width: 24),
          ),
          TextButton(
            onPressed: menuAction(widget.library),
            child: Text('实战棋谱', style: brush(16)),
          ),
        ],
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xfffaf0e2)),
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/practice-paper.png',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: math.min(box.maxWidth / 3, box.maxHeight * .26),
                    width: double.infinity,
                    child: Opacity(
                      opacity: box.maxHeight < 620 ? .18 : 1,
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xfffaf0e2), Color(0x00faf0e2)],
                            stops: [0.0, 0.36],
                          ),
                        ),
                        child: Image.asset(
                          'assets/practice-lake.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.bottomCenter,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: _line, width: .7)),
                  ),
                  child: _paperHeader(
                    '本地练习',
                    widget.back,
                    settings: widget.settings,
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: wide
                        ? const Alignment(0, -.42)
                        : Alignment.topCenter,
                    child: SingleChildScrollView(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: wide ? 1020 : 520,
                          ),
                          child: ScrollPaper(
                            roomy: true,
                            framed: false,
                            wide
                                ? Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [modes, lessons],
                                        ),
                                      ),
                                      const SizedBox(width: 32),
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            levelsPanel,
                                            SizedBox(height: compact ? 6 : 18),
                                            startButton(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      modes,
                                      const SizedBox(height: 8),
                                      levelsPanel,
                                      const SizedBox(height: 16),
                                      startButton(),
                                      lessons,
                                      const SizedBox(height: 28),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _CloudDividerPainter extends CustomPainter {
  const _CloudDividerPainter(this.color, {this.flip = false});
  final Color color;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (flip) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cy = size.height * .5;
    final lineEnd = math.max(12.0, size.width - 34);
    paint.strokeWidth = .9;
    canvas.drawLine(Offset(10, cy), Offset(lineEnd, cy), paint);

    // Auspicious cloud scroll near the section title.
    paint.strokeWidth = 1.25;
    final x = lineEnd + 2;
    final cloud = Path()
      ..moveTo(x - 2, cy)
      ..cubicTo(x + 2, cy - 6, x + 10, cy - 6, x + 12, cy - 1)
      ..cubicTo(x + 15, cy - 5, x + 22, cy - 3, x + 22, cy + 1)
      ..cubicTo(x + 22, cy + 5, x + 14, cy + 6, x + 11, cy + 3)
      ..cubicTo(x + 8, cy + 6, x + 2, cy + 4, x + 4, cy);
    canvas.drawPath(cloud, paint);
    paint.strokeWidth = 1.0;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(x + 15, cy + 1), width: 6, height: 5),
      0.2,
      math.pi * 1.3,
      false,
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CloudDividerPainter old) =>
      old.color != color || old.flip != flip;
}

class _CornerMotifPainter extends CustomPainter {
  const _CornerMotifPainter(this.color, {this.flip = false});
  final Color color;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (flip) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final paint = Paint()
      ..color = color.withValues(alpha: .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final p = Path()
      ..moveTo(w, h * .25)
      ..lineTo(w * .45, h * .25)
      ..lineTo(w * .45, h * .75)
      ..lineTo(w * .15, h * .75)
      ..lineTo(w * .15, h * .45)
      ..lineTo(w * .30, h * .45);
    canvas.drawPath(p, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CornerMotifPainter old) =>
      old.color != color || old.flip != flip;
}

class _LacquerButtonPainter extends CustomPainter {
  const _LacquerButtonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xffb83e27), Color(0xff922818)],
      ).createShader(rect);
    canvas.drawRRect(outer, fill);

    canvas.drawRRect(
      outer.deflate(.5),
      Paint()
        ..color = const Color(0xff6b1c10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Fine gold inner frame with notched traditional corners.
    const inset = 4.0;
    const notch = 5.5;
    final l = inset, r = size.width - inset, t = inset, b = size.height - inset;
    final frame = Path()
      ..moveTo(l + notch, t)
      ..lineTo(r - notch, t)
      ..lineTo(r - notch, t + notch)
      ..lineTo(r, t + notch)
      ..lineTo(r, b - notch)
      ..lineTo(r - notch, b - notch)
      ..lineTo(r - notch, b)
      ..lineTo(l + notch, b)
      ..lineTo(l + notch, b - notch)
      ..lineTo(l, b - notch)
      ..lineTo(l, t + notch)
      ..lineTo(l + notch, t + notch)
      ..close();
    canvas.drawPath(
      frame,
      Paint()
        ..color = const Color(0xffe6c47e)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(_LacquerButtonPainter old) => false;
}

class Scene extends StatelessWidget {
  const Scene({super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, box) {
        final portrait = box.maxHeight > box.maxWidth;
        return Image.asset(
          portrait ? 'assets/mountain-tall.png' : 'assets/mountain.png',
          fit: BoxFit.cover,
          alignment: portrait ? Alignment.topCenter : Alignment.center,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        );
      },
    ),
  );
}

class Timber extends StatelessWidget {
  const Timber(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: walnut,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: const Color(0xff44200f), width: 2),
      boxShadow: const [
        BoxShadow(color: Colors.black45, blurRadius: 13, offset: Offset(0, 7)),
      ],
    ),
    child: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xff5c3320))),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final i in [0, 1]) ...[
              if (i == 1) child,
              Row(
                children: [
                  for (final n in (i == 0 ? '123456789' : '九八七六五四三二一').split(
                    '',
                  ))
                    Expanded(
                      child: Text(
                        n,
                        textAlign: TextAlign.center,
                        style: brush(12, gold),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

double tableBoardWidth(BoxConstraints box) {
  final wide = box.maxWidth > box.maxHeight && box.maxWidth >= 730;
  if (!wide && box.maxHeight > box.maxWidth * 1.46) {
    final ratio = (box.maxWidth / box.maxHeight).clamp(.50, .59);
    final w = math.min(box.maxWidth, box.maxHeight * ratio);
    final h = w / ratio;
    return math.min(658 * w / 756, (730 * h / 1344 - 42) * .90 + 21);
  }
  return math.min(
    box.maxWidth - (wide ? 300 : 16),
    math.max(255.0, (box.maxHeight - (wide ? 64 : 296)) * .9 + 18),
  );
}

class MatchTable extends StatefulWidget {
  const MatchTable(
    this.game,
    this.board,
    this.controls,
    this.note,
    this.back, {
    super.key,
  });
  final Game game;
  final Widget board, controls;
  final String note;
  final VoidCallback back;
  @override
  State<MatchTable> createState() => _TableState();
}

class _TableState extends State<MatchTable> {
  final clocks = [Stopwatch(), Stopwatch()];
  Timer? timer;
  final clockTick = ValueNotifier(0);
  FlutterTts? voice;
  int seconds = 0, previous = 0, generation = 0;
  String line = '';
  int round = 1;
  bool get coaching => g.mode == 1 && g.completed == null;
  bool get audible => g.prefs.getBool('coachVoice') ?? true;
  bool get listening => coaching && !g.busy && g.log.length.isEven;
  void silence() {
    generation++;
    voice?.stop().catchError((Object _) => null);
  }

  Future<void> say(String text) async {
    if (!audible) return;
    final token = ++generation;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 360));
      if (!mounted ||
          token != generation ||
          !listening ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final tts = voice ??= FlutterTts();
      final language = await tts.setLanguage('zh-CN');
      if (!mounted ||
          token != generation ||
          !listening ||
          language == false ||
          language == 0) {
        return;
      }
      await tts.speak(spokenChess(text));
    } catch (e) {
      debugPrint('指导棋语音不可用 $e');
    }
  }

  void syncLesson() {
    final count = g.log.length;
    if (!listening || count != previous) {
      seconds = 0;
      line = '';
      silence();
      if (listening && count > previous && count > 0) {
        round = count ~/ 2;
        line = g.log.last['comment'] ?? '';
        if (line.isNotEmpty) say(line);
      }
    }
    previous = count;
  }

  void advance() {
    tick();
    if (!listening ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    seconds++;
    if (seconds == 35) {
      round = g.log.length ~/ 2 + 1;
      line = g.thinkingTip;
      say(line);
    }
  }

  Widget get advice => Container(
    width: 244,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xfff9edcf),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: walnut, width: 2),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '第$round回合 · ${seconds >= 35 ? "长考提示" : "棋师点评"}',
          style: brush(15, const Color(0xff8d311c)),
        ),
        const SizedBox(height: 3),
        Text(
          line,
          style: const TextStyle(
            fontFamily: kChessFont,
            fontFamilyFallback: kChessFontFallback,
            color: walnut,
            fontSize: 15,
            height: 1.25,
          ),
        ),
      ],
    ),
  );

  Game get g => widget.game;
  int get active => g.log.length % 2;
  void tick() {
    for (int i = 0; i < 2; i++) {
      if (g.completed == null && active == i) {
        clocks[i].start();
      } else {
        clocks[i].stop();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    previous = g.log.length;
    tick();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (g.completed != null) return;
      final oldLine = line;
      advance();
      clockTick.value++;
      if (oldLine != line) setState(() {});
    });
  }

  @override
  void didUpdateWidget(MatchTable old) {
    super.didUpdateWidget(old);
    syncLesson();
    tick();
  }

  @override
  void dispose() {
    silence();
    timer?.cancel();
    clockTick.dispose();
    super.dispose();
  }

  Widget player(int side) {
    final black = side == 1;
    final current = active == side && g.completed == null;

    final name = black
        ? (g.localPair
              ? '玩家二'
              : g.mode == 1
              ? 'AI 棋师 · ${levels[g.difficulty]}'
              : '电脑 · ${levels[g.difficulty]}')
        : (g.localPair ? '玩家一' : '玩家');
    final status = g.completed != null
        ? (black ? '本局结束' : widget.note)
        : current
        ? (widget.note.isNotEmpty ? widget.note : '${black ? "黑" : "红"}方行棋')
        : '等待';
    final paper = g.mode != 1;
    final textColor = paper
        ? (black ? walnut : const Color(0xff942e1c))
        : ivory;
    return Container(
      width: 244,
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: paper
            ? const Color(0xfafff5e3)
            : black
            ? const Color(0xff302923)
            : const Color(0xff843629),
        border: Border.all(
          color: paper
              ? (current ? textColor : const Color(0xffc7a880))
              : current
              ? gold
              : const Color(0xff937955),
          width: current || !paper ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0x28241105), blurRadius: 5)],
      ),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox.square(
              dimension: 36,
              child: paper && black
                  ? _portrait(g.localPair ? 3 : g.difficulty)
                  : black
                  ? const Art('pavilion', 236, 216, 49, 49)
                  : const Art('pavilion', 236, 1085, 49, 49),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${black ? "执黑" : "执红"} · $name',
                    style: brush(16, textColor),
                  ),
                ),
                Row(
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: clockTick,
                      builder: (_, tick, child) {
                        final time = clocks[side].elapsed.inSeconds;
                        return Text(
                          '${(time ~/ 60).toString().padLeft(2, "0")}:${(time % 60).toString().padLeft(2, "0")}  ',
                          style: brush(14, textColor),
                        );
                      },
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          status,
                          style: brush(14, paper ? walnut : gold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _localTable() => Stack(
    fit: StackFit.expand,
    children: [
      const PaperScene(),
      SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight && box.maxWidth >= 730;
            final width = tableBoardWidth(box);
            final board = SizedBox(width: width, child: Timber(widget.board));
            final title = g.localPair ? '同屏对局' : '本地练习';
            final header = _paperHeader(title, widget.back);
            final tools = Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: widget.controls,
            );
            if (wide) {
              final panel = math.min(370.0, box.maxWidth - width - 16);
              return Center(
                child: SingleChildScrollView(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      board,
                      const SizedBox(width: 16),
                      SizedBox(
                        width: panel,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: [
                            header,
                            player(1),
                            if (box.maxHeight > 500)
                              SizedBox(
                                height: math.min(200.0, box.maxHeight * .25),
                                width: math.min(200.0, box.maxHeight * .25),
                                child: ClipOval(
                                  child: const Art(
                                    'ink-landscape',
                                    1,
                                    1,
                                    624,
                                    624,
                                  ),
                                ),
                              ),
                            player(0),
                            tools,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return Column(
              children: [
                header,
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: (box.maxHeight * .022).clamp(8.0, 22.0),
                        children: [player(1), board, player(0), tools],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) =>
      g.mode == 1 ? _onlineTable() : _localTable();

  Widget _onlineTable() => Stack(
    fit: StackFit.expand,
    children: [
      if (MediaQuery.sizeOf(context).aspectRatio < .685)
        const ColoredBox(color: walnut)
      else
        const Scene(),
      SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight && box.maxWidth >= 730;
            final width = tableBoardWidth(box);
            final board = SizedBox(width: width, child: Timber(widget.board));
            final back = WoodButton('返回', widget.back, width: 88);
            if (!wide && box.maxHeight > box.maxWidth * 1.46) {
              return Center(
                child: AspectRatio(
                  aspectRatio: (box.maxWidth / box.maxHeight).clamp(.50, .59),
                  child: LayoutBuilder(
                    builder: (context, b) {
                      final dx = b.maxWidth / 756, dy = b.maxHeight / 1344;
                      Widget place(
                        double x,
                        double y,
                        double w,
                        double h,
                        Widget child,
                      ) => Positioned(
                        left: x * dx,
                        top: y * dy,
                        width: w * dx,
                        height: h * dy,
                        child: child,
                      );
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          const Art('pavilion', 0, 0, 756, 1344),
                          if (line.isNotEmpty)
                            place(
                              193,
                              8,
                              548,
                              174,
                              FittedBox(fit: BoxFit.scaleDown, child: advice),
                            ),
                          place(
                            25,
                            28,
                            155,
                            76,
                            Tooltip(
                              message: '返回',
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(onTap: widget.back),
                              ),
                            ),
                          ),
                          for (final i in [0, 1])
                            place(
                              195,
                              i == 1 ? 187 : 1058,
                              366,
                              108,
                              FittedBox(fit: BoxFit.fill, child: player(i)),
                            ),
                          place(
                            49,
                            309,
                            658,
                            730,
                            ColoredBox(
                              color: walnut,
                              child: Center(
                                child: SizedBox(
                                  width: math.min(
                                    658 * dx,
                                    (730 * dy - 42) * .90 + 21,
                                  ),
                                  child: Timber(widget.board),
                                ),
                              ),
                            ),
                          ),
                          place(
                            68,
                            1232,
                            620,
                            93,
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: walnut,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: FittedBox(child: widget.controls),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                child: wide
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          board,
                          const SizedBox(width: 26),
                          SizedBox(
                            width: 244,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 18,
                              children: [
                                back,
                                player(1),
                                if (line.isNotEmpty) advice,
                                player(0),
                                widget.controls,
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 9,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: back,
                            ),
                          ),
                          player(1),
                          if (line.isNotEmpty) advice,
                          board,
                          player(0),
                          widget.controls,
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    ],
  );
}

class ReviewRoom extends StatelessWidget {
  const ReviewRoom(
    this.board,
    this.report,
    this.back,
    this.home,
    this.again, {
    this.controls,
    super.key,
  });
  final Widget board, report;
  final Widget? controls;
  final VoidCallback home, back, again;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 820 && box.maxHeight > 480;
      final panelWidth = math.min(520.0, math.max(360.0, box.maxWidth * .42));
      final matchWidth = tableBoardWidth(box);
      final size = wide
          ? math.min(matchWidth, box.maxWidth - panelWidth - 40)
          : math.min(box.maxWidth - 20, matchWidth);
      final actions = Wrap(
        spacing: 8,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        children: [
          WoodButton('再来一局', again, accent: true),
          WoodButton('返回主界面', home),
        ],
      );
      final header = GameHeader('棋局复盘', back: back, home: home);
      final tray = controls == null
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(width: double.infinity, child: controls),
            );
      return Stack(
        fit: StackFit.expand,
        children: [
          if (wide) ...[
            const ColoredBox(color: walnut),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(flex: 12, child: Art('archive', 0, 0, 115, 756)),
                const Expanded(
                  flex: 52,
                  child: ColoredBox(color: Color(0xff4e3626)),
                ),
                const Expanded(
                  flex: 11,
                  child: Art('archive', 675, 0, 89, 756),
                ),
                const Expanded(flex: 45, child: Art('archive', 0, 0, 115, 756)),
              ],
            ),
            const ColoredBox(color: Colors.black38),
          ] else
            const Scene(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: wide
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: size,
                          child: SingleChildScrollView(child: board),
                        ),
                        SizedBox(
                          width: panelWidth,
                          height: double.infinity,
                          child: ScrollPaper(
                            Column(
                              children: [
                                header,
                                Expanded(
                                  child: SingleChildScrollView(child: report),
                                ),
                                if (tray != null)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: tray,
                                  ),
                                actions,
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          ColoredBox(color: ivory, child: header),
                          const SizedBox(height: 8),
                          SizedBox(width: size, child: board),
                          if (tray != null) ...[
                            const SizedBox(height: 6),
                            SizedBox(width: size, child: tray),
                          ],
                          const SizedBox(height: 10),
                          ScrollPaper(Column(children: [report, actions])),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      );
    },
  );
}

class Comparison extends CustomPainter {
  const Comparison(this.actual, this.better);
  final Move actual, better;
  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width / 9;
    Offset at(int i) => Offset((i % 9 + .5) * d, (i ~/ 9 + .5) * d);
    for (final m in [actual, better]) {
      if (m == actual && actual == better) break;
      final a = at(m.$1), b = at(m.$2), u = (b - a) / (b - a).distance;
      final v = Offset(-u.dy, u.dx);
      final p = Paint()
        ..color = m == actual
            ? const Color(0xdaa42d19)
            : const Color(0xe21b7040)
        ..strokeWidth = d * .075
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(b, d * .44, p);
      final tip = b - u * d * .39;
      canvas.drawLine(a + u * d * .22, tip, p);
      canvas.drawLine(tip, tip - u * d * .17 + v * d * .13, p);
      canvas.drawLine(tip, tip - u * d * .17 - v * d * .13, p);
    }
  }

  @override
  bool shouldRepaint(Comparison old) =>
      old.actual != actual || old.better != better;
}

class GameHeader extends StatelessWidget implements PreferredSizeWidget {
  const GameHeader(
    this.title, {
    this.back,
    this.settings,
    this.home,
    super.key,
  });
  final String title;
  final VoidCallback? back, settings, home;
  @override
  Size get preferredSize => const Size.fromHeight(68);
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff392218), Color(0xff63412b), Color(0xff382014)],
      ),
      border: Border(bottom: BorderSide(color: Color(0xffbf9056), width: 2)),
    ),
    child: SafeArea(
      bottom: false,
      child: SizedBox(
        height: 68,
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < 470;
            final side = narrow ? 86.0 : 124.0;
            return Row(
              children: [
                SizedBox(
                  width: side,
                  child: Center(
                    child: WoodButton(
                      '返回',
                      back ?? () => Navigator.maybePop(context),
                      width: side - 8,
                      height: 44,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!narrow)
                            const Text('─  ◆  ', style: TextStyle(color: gold)),
                          Text(
                            title,
                            style: TextStyle(
                              fontFamily: kBrushFont,
                              fontFamilyFallback: kBrushFontFallback,
                              fontSize: narrow ? 30 : 38,
                              color: ivory,
                              letterSpacing: 2.0,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xff922e21),
                              border: Border.all(color: gold),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              '弈\n阶',
                              style: TextStyle(
                                fontFamily: kBrushFont,
                                fontFamilyFallback: kBrushFontFallback,
                                fontSize: 13,
                                color: ivory,
                                height: 1.05,
                              ),
                            ),
                          ),
                          if (!narrow)
                            const Text('  ◆  ─', style: TextStyle(color: gold)),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: side,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (home != null)
                        IconButton(
                          tooltip: '主界面',
                          onPressed: menuAction(home!),
                          icon: const Icon(Icons.home_outlined, color: gold),
                          constraints: const BoxConstraints.tightFor(
                            width: 42,
                            height: 48,
                          ),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      if (settings != null)
                        Tooltip(
                          message: '设置',
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onFocusChange: menuFocus,
                              onHover: menuFocus,
                              onTap: menuAction(settings!),
                              child: SizedBox(
                                width: 42,
                                height: 54,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.settings,
                                      color: gold,
                                      size: 26,
                                    ),
                                    Text('设置', style: brush(13, gold)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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

class ScrollDialog extends StatelessWidget {
  const ScrollDialog({
    required this.title,
    required this.content,
    required this.actions,
    this.icon,
    super.key,
  });
  final Widget title, content;
  final Widget? icon;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 484),
        child: SingleChildScrollView(
          child: ScrollPaper(
            Theme(
              data: theme.copyWith(
                textButtonTheme: TextButtonThemeData(
                  style: TextButton.styleFrom(
                    foregroundColor: walnut,
                    backgroundColor: ivory,
                    side: const BorderSide(color: Color(0xffb38b55)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                filledButtonTheme: FilledButtonThemeData(
                  style: FilledButton.styleFrom(
                    foregroundColor: ivory,
                    backgroundColor: const Color(0xff92351d),
                    side: const BorderSide(color: Color(0xffd2a454)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                inputDecorationTheme: const InputDecorationTheme(
                  filled: true,
                  fillColor: Color(0xfffff9ec),
                  border: OutlineInputBorder(),
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ?icon,
                      DefaultTextStyle(
                        style: brush(25),
                        textAlign: TextAlign.center,
                        child: title,
                      ),
                      const Divider(height: 24, color: Color(0xffbd985d)),
                      DefaultTextStyle(
                        style: const TextStyle(
                          color: walnut,
                          fontSize: 16,
                          height: 1.55,
                          fontFamily: kChessFont,
                          fontFamilyFallback: kChessFontFallback,
                        ),
                        child: content,
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: actions,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
