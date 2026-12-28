import 'package:flutter/foundation.dart' show listEquals;
import 'plum.dart';
import 'continuation.dart';
import 'move_analysis.dart';
import 'theatre.dart' show GameHeader, Scene, ScrollPaper, WoodButton, brush, walnut;
export 'continuation.dart' show ContinuationPage;
export 'move_analysis.dart' show MoveAnalysis, analyzeStudyMove;
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'board.dart';
import 'chess.dart';
import 'game.dart';

String ply(int i) => '第${i ~/ 2 + 1}回合 · ${i.isEven ? "红" : "黑"}方 · 第${i + 1}手';
String norm(String text) {
  const src = '車馬砲將帥進後一二三四五六七八九１２３４５６７８９';
  const dst = '车马炮将帅进后123456789123456789';
  return text
      .split('')
      .map((c) => src.contains(c) ? dst[src.indexOf(c)] : c)
      .join();
}

List<Move> parseScore(String raw, {Board? from, int offset = 0}) {
  var board = from ?? initial;
  final text = norm(
    raw
        .replaceAll(RegExp(r'(?<![一二三四五六七八九进進平退])\d+\s*[.．]'), '')
        .replaceAll(RegExp(r'[\s，,。;；]+'), ''),
  );
  if (text.isEmpty || text.length > 960) {
    throw const FormatException('请输入 1 至 240 手中文棋谱');
  }
  final result = <Move>[];
  for (int k = 0; k < text.length; k += 4) {
    final token = text.substring(k, math.min(k + 4, text.length));
    final i = offset + result.length;
    final options = legal(
      board,
      i.isEven ? 1 : -1,
    ).where((m) => norm(notation(board, m)) == token).toList();
    if (options.length != 1) {
      throw FormatException('${ply(i)}「$token」不合法或无法唯一确定');
    }
    result.add(options.single);
    board = play(board, options.single);
  }
  return result;
}

Move? reviewReply(Board b) {
  Move? best;
  int score = -100000;
  for (final m in legal(b, -1)) {
    final capture = b[m.$2] != 0;
    final v = -search(play(b, m), 1, 0, -60000, 60000, capture ? m.$2 : -1);
    if (v > score || v == score && capture) {
      score = v;
      best = m;
    }
  }
  return best;
}

typedef StudyLine = ({int start, List<Move> moves, String reason});
List<StudyLine> aiLines(String report, List line) {
  final out = <StudyLine>[];
  for (final match in RegExp(
    r'演示第(\d+)手[：:]([^｜|\n]+)[｜|]([^\n]+)',
  ).allMatches(report)) {
    final i = (int.tryParse(match[1]!) ?? 0) - 1;
    if (i < 0 || i >= line.length) continue;
    try {
      final moves = parseScore(
        match[2]!,
        from: Game.position(line, i),
        offset: i,
      );
      if (moves.length <= 8) {
        out.add((start: i, moves: moves, reason: match[3]!.trim()));
      }
    } on FormatException {
      continue;
    }
    if (out.length == 5) break;
  }
  return out;
}


class StudyPage extends StatefulWidget {
  const StudyPage({
    super.key,
    required this.start,
    required this.offset,
    required this.moves,
    required this.title,
    this.lesson,
    this.alt,
    this.initialReference = false,
    this.reason = '',
    this.onSaveReview,
  });
  final Board start;
  final int offset;
  final List<Move> moves;
  final PlumLesson? lesson;
  final Move? alt;
  final bool initialReference;
  final String title, reason;
  final ValueChanged<Json>? onSaveReview;
  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  Timer? timer;
  int pos = 0;
  bool reference = false;
  bool showAnalysis = false;
  late List<Move> moves;
  late List<Board> boards;
  @override
  void initState() {
    super.initState();
    reset(widget.initialReference);
  }

  void reset(bool alt) {
    timer?.cancel();
    reference = alt;
    pos = 0;
    showAnalysis = false;
    moves = List.of(widget.moves);
    if (widget.alt != null && moves.isNotEmpty) {
      if (alt) moves[0] = widget.alt!;
      final reply = reviewReply(play(widget.start, moves.first));
      if (reply != null) moves.add(reply);
    }
    boards = [widget.start];
    for (final m in moves) {
      boards.add(play(boards.last, m));
    }
    if (widget.lesson == null && moves.isNotEmpty) run();
  }

  bool forkAt(int index) {
    var node = widget.lesson?.root;
    if (node == null || index > moves.length) return false;
    for (final m in moves.take(index)) {
      node = node!.children[m];
      if (node == null) return false;
    }
    return node!.children.length > 1;
  }

  void run() {
    timer?.cancel();
    if (moves.isEmpty || pos >= moves.length) return;
    timer = Timer.periodic(
      Duration(milliseconds: widget.lesson == null ? 1450 : 3300),
      (t) {
        if (!mounted || pos >= moves.length) {
          t.cancel();
          return;
        }
        setState(() {
          pos++;
          if (pos == moves.length || forkAt(pos)) t.cancel();
        });
      },
    );
  }

  void seek(int i) {
    timer?.cancel();
    setState(() => pos = i.clamp(0, moves.length));
  }

  void selectVariation(PlumLesson lesson, Move move) {
    timer?.cancel();
    // 已在当前分支上时直接推进一步，避免静默重置后续嵌套分支选择。
    if (pos < moves.length && moves[pos] == move) {
      setState(() => pos++);
      return;
    }
    setState(() {
      moves = lesson.line([...moves.take(pos), move]);
      boards = boards.take(pos + 1).toList();
      for (final m in moves.skip(pos)) {
        boards.add(play(boards.last, m));
      }
      pos++;
    });
  }

  List<Widget> buildMoveRows({bool compact = false}) {
    if (moves.isEmpty) return const [];
    final firstRound = widget.offset ~/ 2;
    final lastRound = (widget.offset + moves.length - 1) ~/ 2;
    final moveMap = {for (int j = 0; j < moves.length; j++) widget.offset + j: j};
    Widget cell(int? j) {
      if (j == null) return const SizedBox.shrink();
      final active = j + 1 == pos;
      final sideColor = (widget.offset + j).isEven ? red : green;
      return Tooltip(
        message: ply(widget.offset + j),
        child: TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 3 : 6,
              vertical: 4,
            ),
            minimumSize: const Size(0, 30),
            backgroundColor: active
                ? const Color(0x28a83522)
                : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onPressed: () => seek(j + 1),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              notation(boards[j], moves[j]),
              style: TextStyle(
                color: active ? red : sideColor,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                fontSize: compact ? 13 : 14,
              ),
            ),
          ),
        ),
      );
    }

    return [
      for (int r = firstRound; r <= lastRound; r++)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 2 : 4,
            vertical: 1,
          ),
          decoration: BoxDecoration(
            color: r.isEven ? const Color(0x16633419) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: compact ? 24 : 28,
                child: Text(
                  '${r + 1}.',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xff6b5640),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: compact ? 64 : 74, child: cell(moveMap[r * 2])),
              SizedBox(
                width: compact ? 64 : 74,
                child: cell(moveMap[r * 2 + 1]),
              ),
            ],
          ),
        ),
    ];
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = boards[pos];
    final m = pos == 0 ? null : moves[pos - 1];
    final before = boards[math.max(0, pos - 1)];
    final i = widget.offset + math.max<int>(0, pos - 1);
    final side = i.isEven ? 1 : -1;
    final note = <String>[];
    int? target;
    if (m != null) {
      if (before[m.$2] != 0) note.add('吃掉${glyph(before[m.$2])}');
      if (checked(b, -side)) {
        note.add('将军');
        target = b.indexOf(-5 * side);
      }
      if (target == null) {
        final work = List<int>.of(b);
        for (final to in targets(b, m.$2)) {
          if (b[to] == 0) continue;
          final victim = work[to];
          work[to] = work[m.$2];
          work[m.$2] = 0;
          final ok = !checked(work, side);
          work[m.$2] = work[to];
          work[to] = victim;
          if (ok) {
            target = to;
            note.add('可攻击${glyph(b[to])}');
            break;
          }
        }
      }
      if (target == null) {
        final work = List<int>.of(b);
        for (int j = 0; j < 90; j++) {
          final p = work[j];
          if (j != m.$2 && p * side > 0 && p.abs() != 5) {
            work[j] = -side * 7;
            final guards = attacksSquare(work, side, j) &&
                targets(work, m.$2).contains(j);
            work[j] = p;
            if (guards) {
              target = j;
              note.add('保护${glyph(b[j])}');
              break;
            }
          }
        }
      }
      if (widget.alt != null && pos == 2 && before[m.$2] == 0) {
        note.add('本手没有直接吃子');
      }
    }
    final lesson = widget.lesson;
    final explanation = lesson?.explain(moves, pos) ?? '';
    final inVariation =
        lesson != null && lesson.divergenceIndex(moves, pos) != null;
    final forks = <int>[];
    var node = lesson?.root;
    var choices = <Move>[];
    if (lesson != null) {
      for (int j = 0; j < moves.length && node != null; j++) {
        if (node.children.length > 1) {
          forks.add(j);
          if (j == pos) choices = node.children.keys.toList();
        }
        node = node.children[moves[j]];
      }
    }
    final playing = timer?.isActive ?? false;
    final screen = MediaQuery.sizeOf(context);
    final compact = screen.width < 460;
    final boardMaxWidth = ((screen.height - 315) * .9).clamp(300.0, 560.0);
    final canSaveReview =
        widget.onSaveReview != null &&
        widget.offset == 0 &&
        listEquals(widget.start, initial);
    return Scaffold(
      backgroundColor: const Color(0xfff5ebd6),
      appBar: GameHeader(widget.title),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Scene(),
          const ColoredBox(color: Color(0x28f5ebd6)),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 6 : 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.max(boardMaxWidth, 560.0),
                  ),
                  child: Column(
                    spacing: 10,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: boardMaxWidth),
                        child: Column(
                          spacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xd8fff6e2),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xffc3a475),
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: m == null
                                    ? null
                                    : () => setState(
                                        () => showAnalysis = !showAnalysis,
                                      ),
                                child: Text(
                                  m == null
                                      ? '${ply(i)} · 落子前'
                                      : '${ply(i)}　${notation(before, m)}',
                                  style: brush(18, walnut),
                                ),
                              ),
                            ),
                            if (inVariation)
                              const Chip(
                                avatar: Icon(
                                  Icons.alt_route,
                                  size: 16,
                                  color: red,
                                ),
                                label: Text('变着研读中'),
                                backgroundColor: Color(0x28a83522),
                                visualDensity: VisualDensity.compact,
                                side: BorderSide(color: Color(0x44a83522)),
                              ),
                            Stack(
                              children: [
                                ChessBoard(b, null, m, (sq) {
                                  if (m != null && sq == m.$2) {
                                    setState(
                                      () => showAnalysis = !showAnalysis,
                                    );
                                  }
                                }),
                                if (m != null)
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: TweenAnimationBuilder<double>(
                                        key: ValueKey((reference, pos)),
                                        tween: Tween(begin: 0, end: 1),
                                        duration:
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? Duration.zero
                                            : const Duration(milliseconds: 650),
                                        builder: (_, t, child) => CustomPaint(
                                          painter: MoveTrace(m, target, t),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              note.isEmpty ? '绿色箭头标出行棋方向' : note.join(' · '),
                              style: const TextStyle(
                                color: green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                WoodButton(
                                  '前一步',
                                  pos > 0 ? () => seek(pos - 1) : null,
                                  width: 82,
                                  height: 38,
                                ),
                                WoodButton(
                                  playing
                                      ? '暂停'
                                      : pos == moves.length
                                      ? '重播'
                                      : '播放',
                                  moves.isEmpty
                                      ? null
                                      : () => setState(() {
                                          if (playing) {
                                            timer?.cancel();
                                          } else {
                                            if (pos == moves.length) pos = 0;
                                            run();
                                          }
                                        }),
                                  accent: true,
                                  width: 92,
                                  height: 40,
                                ),
                                WoodButton(
                                  '后一步',
                                  pos < moves.length
                                      ? () => seek(pos + 1)
                                      : null,
                                  width: 82,
                                  height: 38,
                                ),
                                WoodButton(
                                  showAnalysis ? '收起讲解' : '讲解此步',
                                  m == null
                                      ? null
                                      : () {
                                          timer?.cancel();
                                          setState(
                                            () => showAnalysis = !showAnalysis,
                                          );
                                        },
                                  width: 96,
                                  height: 38,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (showAnalysis && m != null)
                        Builder(
                          builder: (_) {
                            final analysis = analyzeStudyMove(
                              before: before,
                              after: b,
                              move: m,
                              globalPly: i,
                              nextMoves: moves.skip(pos).toList(),
                              branchChoices: choices,
                              lessonNote: explanation,
                            );
                            return ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: math.max(boardMaxWidth, 560.0),
                              ),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xebfff9ea),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xff9c794c),
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 6,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '本手解析 · ${analysis.headline}',
                                            style: brush(16, red),
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: '收起',
                                          onPressed: () => setState(
                                            () => showAnalysis = false,
                                          ),
                                          icon: const Icon(
                                            Icons.close,
                                            size: 18,
                                            color: walnut,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text('这一步的作用', style: brush(15, walnut)),
                                    for (final r in analysis.roles)
                                      Text(
                                        '• $r',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.45,
                                          color: walnut,
                                        ),
                                      ),
                                    Text(
                                      '对后续布局的影响',
                                      style: brush(15, walnut),
                                    ),
                                    for (final imp in analysis.layoutImpacts)
                                      Text(
                                        '• $imp',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.45,
                                          color: walnut,
                                        ),
                                      ),
                                    for (final f in analysis.followUps)
                                      Text(
                                        '• $f',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.45,
                                          color: green,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ScrollPaper(
                        Column(
                          spacing: 10,
                          children: [
                            if (lesson != null) ...[
                              if (explanation.isNotEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xbbfffaf0),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0x558b673c),
                                    ),
                                  ),
                                  child: Text(
                                    explanation,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                      color: walnut,
                                    ),
                                  ),
                                ),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 4,
                                children: [
                                  TextButton(
                                    onPressed: () => seek(0),
                                    child: Text('开局', style: brush(15, walnut)),
                                  ),
                                  for (final j in forks)
                                    TextButton(
                                      onPressed: () => seek(j),
                                      child: Text(
                                        '第${j + 1}手分支',
                                        style: brush(15, j == pos ? red : green),
                                      ),
                                    ),
                                  TextButton(
                                    onPressed: () => seek(moves.length),
                                    child: Text('终局', style: brush(15, walnut)),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => reset(false)),
                                    child: Text(
                                      '恢复主线',
                                      style: brush(15, walnut),
                                    ),
                                  ),
                                ],
                              ),
                              if (choices.isNotEmpty) ...[
                                Text(
                                  '此步有 ${choices.length} 种走法：',
                                  style: brush(15, walnut),
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    for (final (n, move) in choices.indexed)
                                      ChoiceChip(
                                        label: Text(
                                          '${n == 0 ? "原着" : "变着$n"} · ${notation(b, move)}',
                                        ),
                                        selected:
                                            pos < moves.length &&
                                            moves[pos] == move,
                                        selectedColor: const Color(0xffffe2a8),
                                        backgroundColor: const Color(
                                          0xccfff7e6,
                                        ),
                                        onSelected: (_) =>
                                            selectVariation(lesson, move),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                            if (widget.alt != null) ...[
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(
                                    value: false,
                                    label: Text('实战走法'),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    label: Text('参考走法'),
                                  ),
                                ],
                                selected: {reference},
                                onSelectionChanged: (v) =>
                                    setState(() => reset(v.first)),
                              ),
                              const Text(
                                '第二步是引擎推演，可能与原谱不同。吃子后仍可能被回吃。',
                                style: TextStyle(color: walnut),
                              ),
                            ],
                            WoodButton(
                              '从此处接着下',
                              () {
                                seek(pos);
                                final count = widget.offset + pos;
                                if (legal(b, count.isEven ? 1 : -1).isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('此局面已结束，请退一步再试'),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ContinuationPage(
                                      b,
                                      count,
                                      title: widget.title,
                                      prefixMoves: canSaveReview
                                          ? List.of(moves.take(pos))
                                          : const [],
                                      onSaveReview: canSaveReview
                                          ? widget.onSaveReview
                                          : null,
                                    ),
                                  ),
                                );
                              },
                              accent: true,
                              width: 158,
                              height: 42,
                            ),
                            if (widget.reason.isNotEmpty)
                              Text(
                                'AI 讲解 · ${widget.reason}',
                                style: const TextStyle(color: walnut),
                              ),
                            if (moves.isNotEmpty) ...[
                              const Divider(color: Color(0x669c794c)),
                              Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                alignment: WrapAlignment.center,
                                children: buildMoveRows(compact: compact),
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
        ],
      ),
    );
  }
}

class MoveTrace extends CustomPainter {
  MoveTrace(this.move, this.target, this.t, {this.flip = false});
  final Move move;
  final int? target;
  final double t;
  final bool flip;
  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width / 9;
    Offset at(int i) => Offset(
      ((flip ? 8 - i % 9 : i % 9) + .5) * d,
      ((flip ? 9 - i ~/ 9 : i ~/ 9) + .5) * d,
    );
    final a = at(move.$1), b = at(move.$2), u = (b - a) / (b - a).distance;
    final v = Offset(-u.dy, u.dx);
    final tip = Offset.lerp(a, b - u * d * .44, Curves.easeOut.transform(t))!;
    final p = Paint()
      ..color = green.withValues(alpha: .88)
      ..strokeWidth = d * .075
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, tip, p);
    for (final k in [-1, 1]) {
      canvas.drawLine(tip, tip - u * d * .16 + v * d * .12 * k.toDouble(), p);
    }
    if (target != null && target! >= 0) {
      final point = at(target!);
      p
        ..color = const Color(0xffbc6516).withValues(alpha: t)
        ..style = PaintingStyle.stroke
        ..strokeWidth = d * .05;
      canvas.drawCircle(point, d * (.62 - .16 * t), p);
      final dir = (point - b) / (point - b).distance;
      for (double i = d * .5; i < (point - b).distance - d * .46; i += d * .2) {
        canvas.drawLine(b + dir * i, b + dir * (i + d * .08), p);
      }
    }
  }

  @override
  bool shouldRepaint(MoveTrace old) =>
      old.t != t || old.move != move || old.target != target || old.flip != flip;
}

