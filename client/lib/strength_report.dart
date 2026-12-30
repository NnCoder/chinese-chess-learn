import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'deepseek.dart';
import 'chess.dart';
import 'game.dart';
import 'pikafish.dart';
import 'rating.dart';
import 'theatre.dart';

Future<List<Json>?> verifyGame(
  List line,
  bool Function(int) progress, {
  Future<PikafishLine?> Function(Board, List<Move>, int) analyze =
      PikafishLine.analyze,
}) async {
  final checked = <Json>[], history = <Move>[];
  var board = initial;
  for (final turn in line) {
    final move = decodeMove(turn['m']);
    if (history.length.isOdd) {
      board = play(board, move);
      history.add(move);
      continue;
    }
    if (!progress(checked.length)) return null;
    final before = await analyze(board, List.of(history), 3);
    if (before == null || !progress(checked.length)) return null;
    final next = play(board, move);
    history.add(move);
    var loss = 0;
    List<Move> response = [];
    if (move != before.best && legal(next, -1).isNotEmpty) {
      final reply = await analyze(next, List.of(history), 3);
      if (before.centipawns == null || reply?.centipawns == null) return null;
      // The reply score is from Black's perspective.
      loss = (before.centipawns! + reply!.centipawns!).clamp(0, 900);
      response = reply.moves;
    }
    checked.add({
      'loss': loss,
      'pv': before.moves.take(4).map(encodeMove).toList(),
      'reply': response.take(3).map(encodeMove).toList(),
      'alt': encodeMove(before.best),
      'better': notation(board, before.best),
    });
    board = next;
  }
  return checked;
}

class _Radar extends CustomPainter {
  _Radar(this.values);
  final List<int?> values;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * .31;
    Offset point(int i, double fraction) =>
        center +
        Offset.fromDirection(-math.pi / 2 + i * math.pi / 3, radius * fraction);
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x887d5937);
    for (var n = 1; n <= 4; n++) {
      canvas.drawPath(
        Path()..addPolygon([for (int i = 0; i < 6; i++) point(i, n / 4)], true),
        grid,
      );
    }
    final ink = Paint()
      ..color = const Color(0xff21594b)
      ..strokeWidth = 2;
    for (int i = 0; i < 6; i++) {
      canvas.drawLine(center, point(i, 1), grid);
      final v = values[i], next = values[(i + 1) % 6];
      final label = TextPainter(
        text: TextSpan(
          text: '${RatingReport.axes[i]}\n${v ?? "—"}',
          style: brush(15, v == null ? Colors.brown : walnut),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        point(i, 1.32) - Offset(label.width / 2, label.height / 2),
      );
      if (v == null) continue;
      final a = point(i, v / 100);
      if (next != null) {
        final b = point(i + 1, next / 100);
        canvas.drawPath(
          Path()..addPolygon([center, a, b], true),
          Paint()..color = const Color(0x4421594b),
        );
        canvas.drawLine(a, b, ink);
      } else {
        canvas.drawLine(center, a, ink);
      }
      canvas.drawCircle(a, 3.5, ink);
    }
  }

  @override
  bool shouldRepaint(_Radar old) => true;
}

class QualityChart extends StatelessWidget {
  const QualityChart(this.report, {super.key});
  final RatingReport report;
  @override
  Widget build(BuildContext context) {
    final count = report.overall.moves;
    if (count == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Text('六维棋力 · 满分 100', style: brush(18)),
        Center(
          child: Semantics(
            label: [
              for (final (i, v) in report.radar.indexed)
                '${RatingReport.axes[i]} ${v ?? "样本不足"}',
            ].join('，'),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: AspectRatio(
                aspectRatio: 0.94,
                child: CustomPaint(painter: _Radar(report.radar)),
              ),
            ),
          ),
        ),
        Text(
          '阶段分按 10000 ÷（100 + 均损）计算。精准为分差 ≤30 的比例，稳定为分差 <100 的比例，回稳为失误后下一手未失误的比例。阶段少于 4 手或回稳机会少于 2 次显示 —。',
          style: brush(13),
        ),
        const Divider(),
        Text(
          '着法质量 · 均损 ${report.overall.average.toStringAsFixed(1)}',
          style: brush(18),
        ),
        for (final (i, n) in report.distribution.indexed)
          Row(
            children: [
              Expanded(
                flex: 4,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(RatingReport.grades[i], style: brush(15)),
                ),
              ),
              Expanded(
                flex: 6,
                child: LinearProgressIndicator(
                  value: n / count,
                  minHeight: 6,
                  backgroundColor: const Color(0xffe1cead),
                  color: i < 3
                      ? const Color(0xff33614e)
                      : i == 3
                      ? const Color(0xffb58742)
                      : const Color(0xff983929),
                ),
              ),
              SizedBox(
                width: 44,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text('$n 手', style: brush(15)),
                ),
              ),
            ],
          ),
        Text(
          '按单手分差分档，依次为 0–10、11–30、31–60、61–99、100–250、251 以上。',
          style: brush(13),
        ),
        const Divider(),
      ],
    );
  }
}

Json strengthRequest(Json record) {
  final verified = record['verifiedTurns'] as List;
  final line = record['line'] as List;
  final losses = [for (final m in verified) m['loss'] as int];
  final stats = RatingReport([
    {
      ...record,
      'line': [
        for (final (i, m) in line.indexed)
          if (i.isEven) {...m as Map, 'loss': losses[i ~/ 2]} else m,
      ],
    },
  ]);
  final order = List.generate(losses.length, (i) => i)
    ..sort(
      (a, b) => losses[b] == losses[a]
          ? a.compareTo(b)
          : losses[b].compareTo(losses[a]),
    );
  final key = order.first;
  return {
    'kind': 'review',
    'key': key * 2,
    'level': record['level'],
    'result': record['result'],
    'line': [for (final m in line) m['m']],
    'preferred': verified[key]['alt'],
    'verified': {
      'losses': losses,
      'radar': stats.radar,
      'points': [
        for (final i
            in order.where((i) => losses[i] >= 100 || i == key).take(3))
          {
            'index': i * 2,
            'pv': verified[i]['pv'] ?? [verified[i]['alt']],
            'reply': verified[i]['reply'] ?? [],
          },
      ],
    },
  };
}

class StrengthReport extends StatefulWidget {
  const StrengthReport(this.game, this.record, {super.key});
  final Game game;
  final Json record;
  @override
  State<StrengthReport> createState() => _StrengthReportState();
}

class _StrengthReportState extends State<StrengthReport> {
  List get line => widget.record['line'];
  late bool deep = widget.record['verifiedTurns'] is List;
  int? completed;
  int generation = 0;
  bool failed = false;
  bool all = false;
  bool asking = false;
  static final _pending = <Json, Future<Json>>{};
  @override
  void initState() {
    super.initState();
    if (_pending.containsKey(widget.record)) explain();
  }

  String? error;
  Future<void> explain() async {
    final record = widget.record;
    setState(() {
      asking = true;
      error = null;
    });
    try {
      final result = await _pending.putIfAbsent(
        record,
        () => coach(strengthRequest(record)),
      );
      if (record['strengthComment'] != null) return;
      final text = (result['text'] as String).trim();
      if (text.isEmpty) throw const DeepSeekError('模型未返回点评，请重试。');
      record['strengthComment'] = text;
      record['strengthModel'] = result['model'];
      if (widget.game.history.contains(record)) widget.game.save();
    } on DeepSeekError catch (e) {
      error = e.message;
    } catch (_) {
      error = '点评暂不可用，请检查网络及设置中的 DeepSeek 密钥或服务端配置。';
    } finally {
      _pending.remove(record);
      if (mounted) setState(() => asking = false);
    }
  }

  Future<void> run() async {
    final id = ++generation;
    setState(() {
      completed = 0;
      failed = false;
    });
    bool active() =>
        mounted && generation == id && ModalRoute.of(context)?.isActive == true;
    final result = await verifyGame(line, (n) {
      if (!active()) return false;
      if (completed != n) setState(() => completed = n);
      return true;
    });
    if (!active()) return;
    setState(() {
      completed = null;
      failed = result == null;
      if (result != null) {
        widget.record['verifiedTurns'] = result;
        deep = true;
      }
    });
    if (result != null && widget.game.history.contains(widget.record)) {
      widget.game.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final cache = record['verifiedTurns'] as List?;
    final moves = deep
        ? [
            for (final (i, m) in line.indexed)
              if (i.isEven) {...m as Map, ...cache![i ~/ 2] as Map} else m,
          ]
        : line;
    final report = RatingReport([
      {...record, 'line': moves},
    ]);
    final turns = report.turns;
    if (!all) {
      turns.sort(
        (a, b) => b.loss != a.loss
            ? b.loss.compareTo(a.loss)
            : a.index.compareTo(b.index),
      );
    }
    return ScrollDialog(
      title: const Text('本局棋力报告'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${deep ? "Pikafish 复核" : "本地引擎"} · 红方 ${turns.length} 手',
            style: brush(19),
          ),
          Text('失误及大漏共 ${report.overall.errors} 手 · 复核不改变等级分'),
          if (cache != null)
            TextButton(
              onPressed: () => setState(() => deep = !deep),
              child: Text(deep ? '查看本地分析' : '查看 Pikafish 复核'),
            )
          else if (completed != null) ...[
            LinearProgressIndicator(value: completed! / turns.length),
            TextButton(
              onPressed: () => setState(() {
                generation++;
                completed = null;
              }),
              child: Text('取消复核 · $completed/${turns.length}'),
            ),
          ] else
            TextButton(onPressed: run, child: const Text('Pikafish 深度复核')),
          if (failed) const Text('未能完成复核，请检查引擎服务或棋谱长度。已保留本地分析。'),
          if (deep) Text('分差按落子前后局面估算，上限 900。两种引擎的分值仅供各自参考。', style: brush(14)),
          QualityChart(report),
          if (deep) ...[
            Text('AI 教练 · Pikafish 复核点评', style: brush(18)),
            if (record['strengthComment'] != null) ...[
              Text(record['strengthComment']),
              Text('模型 ${record["strengthModel"]} · 讲解仅供参考', style: brush(13)),
            ] else ...[
              Text(
                '将本局棋谱和复核数据发送给已配置的 DeepSeek 或兼容模型，可能产生 API 费用。',
                style: brush(14),
              ),
              if (asking) const LinearProgressIndicator(),
              TextButton(
                onPressed: asking ? null : explain,
                child: Text(asking ? '正在分析关键着法…' : '生成 DeepSeek 点评'),
              ),
              if (error != null) Text(error!),
            ],
            const Divider(),
          ] else
            Text('切换到 Pikafish 复核后，可生成 DeepSeek 点评。', style: brush(14)),
          for (final (i, p) in report.phases.indexed)
            if (p.moves > 0)
              Text(
                '${stages[i]}  ${p.moves} 手 · 均损 ${p.average.toStringAsFixed(1)} · 失误 ${p.errors}',
              ),
          const Divider(),
          Text('训练建议', style: brush(19)),
          Text(report.advice),
          const Divider(),
          Text(all ? '逐手分析' : '优先复盘 · 分差最大的三手', style: brush(18)),
          for (final t in turns.take(all ? turns.length : 3))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: TextButton(
                onPressed: moves[t.index]['alt'] == null
                    ? null
                    : () => Navigator.pop(context, <String, dynamic>{
                        'index': t.index,
                        'alt': moves[t.index]['alt'],
                      }),
                child: Text(
                  '第${t.index ~/ 2 + 1}回合 · ${RatingReport.grades[t.grade]} · 分差 ${t.loss}\n${moves[t.index]["text"]}　推荐 ${moves[t.index]["better"]}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          TextButton(
            onPressed: () => setState(() => all = !all),
            child: Text(all ? '仅看重点' : '查看全部着法'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
