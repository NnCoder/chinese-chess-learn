import 'package:flutter/material.dart';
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
    if (move != before.best && legal(next, -1).isNotEmpty) {
      final reply = await analyze(next, List.of(history), 3);
      if (before.centipawns == null || reply?.centipawns == null) return null;
      // The reply score is from Black's perspective.
      loss = (before.centipawns! + reply!.centipawns!).clamp(0, 900);
    }
    checked.add({
      'loss': loss,
      'alt': encodeMove(before.best),
      'better': notation(board, before.best),
    });
    board = next;
  }
  return checked;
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
