import 'board.dart' show kBrushFont, kBrushFontFallback;
import 'plum.dart';
import 'plum_data.dart';
import 'tangerine_data.dart';
import 'game.dart' show Json;
import 'theatre.dart' show GameHeader, Scene, ScrollPaper, WoodButton, brush, walnut;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'chess.dart';
import 'study.dart';

class Landscape extends CustomPainter {
  const Landscape();
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint();
    c.drawRect(
      Offset.zero & s,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xfffaf5e7), Color(0xfff3f2e7), Color(0xffc9d9ce)],
        ).createShader(Offset.zero & s),
    );
    p.shader = null;
    c.drawCircle(
      Offset(w * .84, h * .19),
      s.shortestSide * .061,
      p..color = const Color(0x46d66e4d),
    );
    final random = math.Random(91);
    for (int i = 0; i < 5; i++) {
      final path = Path()..moveTo(0, h);
      for (double x = 0; x < w + 4; x += 3) {
        final k = x / w;
        final edge = math.pow((k - .5).abs() * 2, 1.6);
        final ridge =
            .06 * math.sin(k * 16 + i * 3) +
            .023 * math.sin(k * 55 + i * 7) +
            .012 * math.cos(k * 103 + i) +
            random.nextDouble() * .006;
        path.lineTo(x, h * (.60 + .108 * i - edge * (.28 - .028 * i) + ridge));
      }
      path.lineTo(w, h);
      path.close();
      p.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xff285347).withValues(alpha: .13 + .06 * i),
          const Color(0x05598372),
        ],
      ).createShader(path.getBounds());
      c.drawPath(path, p);
    }
    p.shader = null;
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x65506555);
    for (int j = 0; j < 5; j++) {
      final x = w * .07 + 17 * j, y = h * .2 + math.sin(j * 1.5) * 10;
      c.drawPath(
        Path()
          ..moveTo(x - 8, y - 3)
          ..quadraticBezierTo(x - 2, y - 2, x, y + 2)
          ..quadraticBezierTo(x + 2, y - 3, x + 7, y - 4),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(Landscape old) => false;
}

class MateSeal extends StatelessWidget {
  const MateSeal(this.label, this.king, {super.key});
  final String label;
  final int king;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 2400),
        tween: Tween(begin: 0, end: 1),
        builder: (context, t, child) {
          if (t >= 1) return const SizedBox.shrink();
          final impact = Curves.easeOutBack.transform(
            ((t - .10) / .14).clamp(0.0, 1.0),
          );
          final opacity =
              ((t - .10) * 18).clamp(0.0, 1.0) * ((1 - t) * 4).clamp(0.0, 1.0);
          return CustomPaint(
            painter: _Pulse(king, t),
            child: Center(
              child: Opacity(
                opacity: opacity,
                child: Transform.rotate(
                  angle: -.08,
                  child: Transform.scale(
                    scale: 1.65 - .65 * impact,
                    child: child,
                  ),
                ),
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xf5a33020),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xffffdea0), width: 3),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xffffefd1),
                  fontWeight: FontWeight.w900,
                  fontSize: 42,
                  letterSpacing: 6,
                ),
              ),
              if (label == '将死')
                const Text(
                  '绝杀无解！',
                  style: TextStyle(
                    color: Color(0xffffdea0),
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    letterSpacing: 3,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pulse extends CustomPainter {
  _Pulse(this.king, this.t);
  final int king;
  final double t;
  @override
  void paint(Canvas c, Size s) {
    if (king < 0) return;
    final d = s.width / 9,
        center = Offset((king % 9 + .5) * d, (king ~/ 9 + .5) * d);
    for (int i = 0; i < 3; i++) {
      final v = ((t - .14 - i * .10) / .56).clamp(0.0, 1.0);
      if (v <= 0 || v >= 1) continue;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = d * .085 * (1 - v)
        ..color = const Color(0xffb63420).withValues(alpha: 1 - v);
      c.drawCircle(center, d * (.45 + v * 1.7), p);
    }
  }

  @override
  bool shouldRepaint(_Pulse old) => old.t != t || old.king != king;
}

Widget _paperCard({required Widget child}) => Container(
  margin: const EdgeInsets.symmetric(vertical: 4),
  decoration: BoxDecoration(
    color: const Color(0xfffff7e4),
    borderRadius: BorderRadius.circular(9),
    border: Border.all(color: const Color(0xffc3a475)),
  ),
  child: child,
);

void _openManualBook({
  required BuildContext context,
  required String book,
  required String headerTitle,
  required String heading,
  required String subtitle,
  required Map<String, String> data,
  ValueChanged<Json>? onSaveReview,
}) {
  final entries = [
    for (final title in data.keys)
      (
        title: title,
        lesson: PlumLesson(title, book: book, data: data),
        variations: data[title]!.split('(').length - 1,
      ),
  ];
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) {
        final narrow = MediaQuery.sizeOf(context).width < 460;
        return Scaffold(
          backgroundColor: const Color(0xfff5ebd6),
          appBar: GameHeader(headerTitle),
          body: Stack(
            fit: StackFit.expand,
            children: [
              const Scene(),
              const ColoredBox(color: Color(0x28f5ebd6)),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: narrow ? 4 : 10,
                        vertical: narrow ? 4 : 8,
                      ),
                      child: ScrollPaper(
                        Column(
                          spacing: 6,
                          children: [
                            Column(
                              children: [
                                Text(heading, style: brush(22, walnut)),
                                const SizedBox(height: 4),
                                Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: walnut,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                children: [
                                  for (final (i, item) in entries.indexed)
                                    _paperCard(
                                      child: ListTile(
                                        leading: Container(
                                          width: 36,
                                          height: 36,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: i.isEven
                                                ? const Color(0x22903624)
                                                : const Color(0x22195342),
                                            border: Border.all(
                                              color: i.isEven
                                                  ? const Color(0xff903624)
                                                  : const Color(0xff195342),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Text(
                                            '${i + 1}',
                                            style: brush(
                                              17,
                                              i.isEven
                                                  ? const Color(0xff903624)
                                                  : const Color(0xff195342),
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          item.title,
                                          style: brush(17, walnut),
                                        ),
                                        subtitle: Text(
                                          '${item.lesson.category} · 主线 ${item.lesson.mainLine.length} 手 · ${item.variations} 条变着',
                                          style: const TextStyle(
                                            color: Color(0xff6b5640),
                                            fontSize: 13,
                                          ),
                                        ),
                                        trailing: const Icon(
                                          Icons.chevron_right,
                                          color: walnut,
                                        ),
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => StudyPage(
                                              title: item.title,
                                              start: initial,
                                              offset: 0,
                                              moves: item.lesson.mainLine,
                                              lesson: item.lesson,
                                              onSaveReview: onSaveReview,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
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
            ],
          ),
        );
      },
    ),
  );
}

int _countVariations(Map<String, String> data) =>
    data.values.fold(0, (sum, s) => sum + s.split('(').length - 1);

/// 独立的「棋谱练习」国风入口页，分列《梅花谱》《橘中秘》与 WXF 实战棋谱。
class ManualsPage extends StatefulWidget {
  const ManualsPage({
    super.key,
    this.back,
    this.home,
    this.settings,
    this.onSaveReview,
  });
  final VoidCallback? back, home, settings;
  final ValueChanged<Json>? onSaveReview;
  @override
  State<ManualsPage> createState() => _ManualsPageState();
}

class _ManualsPageState extends State<ManualsPage> {
  int? _wxfCount;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('games.json').then((raw) {
      if (!mounted) return;
      final list = jsonDecode(raw) as List;
      setState(() => _wxfCount = list.length);
    });
  }

  Widget _shelfCard({
    required String seal,
    required Color accent,
    required String title,
    required String meta,
    required String desc,
    required VoidCallback onTap,
    required bool wide,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      hoverColor: const Color(0x28ffcf74),
      splashColor: const Color(0x30d99a2e),
      child: Ink(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? 18 : 16,
          vertical: wide ? 22 : 16,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xfffffaee), Color(0xfff4e7c9)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xffb8945e), width: 1.6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x243b2413),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: wide
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _sealBadge(seal, accent, 58, 30),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: brush(22, walnut),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    desc,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xff5f4a35),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  WoodButton(
                    '进入研习',
                    onTap,
                    accent: true,
                    width: 136,
                    height: 40,
                  ),
                ],
              )
            : Row(
                children: [
                  _sealBadge(seal, accent, 48, 25),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: brush(20, walnut)),
                        const SizedBox(height: 3),
                        Text(
                          meta,
                          style: TextStyle(
                            color: accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          desc,
                          style: const TextStyle(
                            color: Color(0xff5f4a35),
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: walnut, size: 22),
                ],
              ),
      ),
    ),
  );

  Widget _sealBadge(String ch, Color accent, double size, double fontSize) =>
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: accent.withValues(alpha: 0.12),
          border: Border.all(color: accent, width: 2),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.18),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          ch,
          style: TextStyle(
            fontFamily: kBrushFont,
            fontFamilyFallback: kBrushFontFallback,
            fontSize: fontSize + 5,
            color: accent,
            height: 1.0,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final plumVars = _countVariations(plumData);
    final tangVars = _countVariations(tangerineData);
    final wxfMeta = _wxfCount == null
        ? '大师对局 · 可按首着筛选'
        : '大师对局 · $_wxfCount 局';
    return Scaffold(
      backgroundColor: const Color(0xfff5ebd6),
      appBar: GameHeader(
        '棋谱练习',
        back: widget.back,
        home: widget.home,
        settings: widget.settings,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Scene(),
          const ColoredBox(color: Color(0x28f5ebd6)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= 820;
                final narrow = box.maxWidth < 460;
                final cards = [
                  _shelfCard(
                    seal: '梅',
                    accent: const Color(0xff903624),
                    title: '梅花谱 · 屏风马八局',
                    meta: '清 · 王再越 · ${plumData.length} 局 · $plumVars 条变着',
                    desc: '第 1–5 局巡河车，第 6–8 局过河车；支持逐手推演、讲解此步与变着续弈。',
                    onTap: () => _openManualBook(
                      context: context,
                      book: '梅花谱',
                      headerTitle: '棋谱练习 · 梅花谱',
                      heading: '屏风马破当头炮',
                      subtitle:
                          '清 · 王再越　第 1–5 局为巡河车，第 6–8 局为过河车；遇到分支可切换变着并续弈。',
                      data: plumData,
                      onSaveReview: widget.onSaveReview,
                    ),
                    wide: wide,
                  ),
                  _shelfCard(
                    seal: '橘',
                    accent: const Color(0xff195342),
                    title: '橘中秘 · 得先二十局',
                    meta:
                        '明 · 朱晋桢 · ${tangerineData.length} 局 · $tangVars 条变着',
                    desc: '收录顺炮、右炮破单提马、列手炮与屏风马共 20 局；遇到分支可切换变着并续弈。',
                    onTap: () => _openManualBook(
                      context: context,
                      book: '橘中秘',
                      headerTitle: '棋谱练习 · 橘中秘',
                      heading: '橘中秘 · 得先篇',
                      subtitle:
                          '明 · 朱晋桢　收录顺炮、右炮破单提马、列手炮与屏风马共 20 局；遇到分支可切换变着并续弈。',
                      data: tangerineData,
                      onSaveReview: widget.onSaveReview,
                    ),
                    wide: wide,
                  ),
                  _shelfCard(
                    seal: '谱',
                    accent: const Color(0xff7d5822),
                    title: '实战棋谱 · WXF 精选',
                    meta: wxfMeta,
                    desc: '按红方首着筛选历代与现代实战对局，可逐手推演、点击讲解并从任意一步续弈。',
                    onTap: () => showGames(
                      context,
                      onSaveReview: widget.onSaveReview,
                      showBooks: false,
                    ),
                    wide: wide,
                  ),
                ];
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: narrow ? 6 : 14,
                      vertical: narrow ? 8 : 14,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 980 : 620),
                      child: ScrollPaper(
                        roomy: box.maxHeight >= 520,
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '经典古谱 · 实战演练',
                              style: TextStyle(
                                fontFamily: kBrushFont,
                                fontFamilyFallback: kBrushFontFallback,
                                fontSize: 31,
                                color: walnut,
                                letterSpacing: 2.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '点击棋谱即可逐手推演，支持分支变着、讲解此步与从任意一步续弈复盘',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xff6b5640),
                                fontSize: 13.5,
                              ),
                            ),
                            const Divider(color: Color(0xffc9ae80), height: 26),
                            if (wide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (int i = 0; i < cards.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 14),
                                    Expanded(child: cards[i]),
                                  ],
                                ],
                              )
                            else
                              Column(
                                spacing: 12,
                                children: cards,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showManuals(
  BuildContext context, {
  ValueChanged<Json>? onSaveReview,
}) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => ManualsPage(onSaveReview: onSaveReview),
  ),
);

Future<void> showGames(
  BuildContext context, {
  ValueChanged<Json>? onSaveReview,
  bool showBooks = true,
}) async {
  final games = jsonDecode(await rootBundle.loadString('games.json')) as List;
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (ctx) {
        String selected = '全部';
        String opening(dynamic game) =>
            notation(initial, decodeMove(game['line'][0]));
        final choices = {'全部', ...games.map(opening)};
        return StatefulBuilder(
          builder: (ctx, refresh) {
            final items = games
                .where((g) => selected == '全部' || opening(g) == selected)
                .toList();
            final compact = MediaQuery.sizeOf(ctx).width < 460;
            return Scaffold(
              backgroundColor: const Color(0xfff5ebd6),
              appBar: GameHeader('实战棋谱 · ${items.length} 局'),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  const Scene(),
                  const ColoredBox(color: Color(0x28f5ebd6)),
                  SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 740),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 4 : 10,
                            vertical: compact ? 4 : 8,
                          ),
                          child: ScrollPaper(
                            Column(
                              spacing: 8,
                              children: [
                                if (showBooks)
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      WoodButton(
                                        '梅花谱 · 屏风马八局',
                                        () => _openManualBook(
                                          context: ctx,
                                          book: '梅花谱',
                                          headerTitle: '棋谱练习 · 梅花谱',
                                          heading: '屏风马破当头炮',
                                          subtitle:
                                              '清 · 王再越　第 1–5 局为巡河车，第 6–8 局为过河车；遇到分支可切换变着并续弈。',
                                          data: plumData,
                                          onSaveReview: onSaveReview,
                                        ),
                                        accent: true,
                                        width: compact ? 206 : 224,
                                        height: 42,
                                      ),
                                      WoodButton(
                                        '橘中秘 · 得先二十局',
                                        () => _openManualBook(
                                          context: ctx,
                                          book: '橘中秘',
                                          headerTitle: '棋谱练习 · 橘中秘',
                                          heading: '橘中秘 · 得先篇',
                                          subtitle:
                                              '明 · 朱晋桢　收录顺炮、右炮破单提马、列手炮与屏风马共 20 局；遇到分支可切换变着并续弈。',
                                          data: tangerineData,
                                          onSaveReview: onSaveReview,
                                        ),
                                        accent: true,
                                        width: compact ? 206 : 224,
                                        height: 42,
                                      ),
                                    ],
                                  ),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  children: [
                                    Text(
                                      'WXF 对局精选 · 按红方首着筛选',
                                      style: brush(15, walnut),
                                    ),
                                    DropdownButton<String>(
                                      value: selected,
                                      dropdownColor: const Color(0xfff4ead3),
                                      style: brush(15, walnut),
                                      items: [
                                        for (final o in choices)
                                          DropdownMenuItem(
                                            value: o,
                                            child: Text(o),
                                          ),
                                      ],
                                      onChanged: (v) =>
                                          refresh(() => selected = v!),
                                    ),
                                  ],
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: items.length,
                                    itemBuilder: (ctx, i) {
                                      final g = items[i],
                                          moves = (g['line'] as List)
                                              .map((m) => decodeMove(m))
                                              .toList();
                                      final name =
                                          '${g["red"]} 对 ${g["black"]}';
                                      return _paperCard(
                                        child: ListTile(
                                          title: Text(
                                            name,
                                            style: brush(17, walnut),
                                          ),
                                          subtitle: Text(
                                            '${opening(g)} · ${moves.length} 手 · ${g["result"] == "1-0"
                                                ? "红胜"
                                                : g["result"] == "0-1"
                                                ? "黑胜"
                                                : "和棋"}',
                                            style: const TextStyle(
                                              color: Color(0xff6b5640),
                                              fontSize: 13,
                                            ),
                                          ),
                                          trailing: const Icon(
                                            Icons.play_circle_outline,
                                            color: Color(0xff903624),
                                          ),
                                          onTap: () => Navigator.push(
                                            ctx,
                                            MaterialPageRoute(
                                              builder: (_) => StudyPage(
                                                title: name,
                                                start: initial,
                                                offset: 0,
                                                moves: moves,
                                                onSaveReview: onSaveReview,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}
