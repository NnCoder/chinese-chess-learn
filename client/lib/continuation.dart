import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'board.dart';
import 'chess.dart';
import 'game.dart';
import 'pikafish.dart';
import 'study.dart' show MoveTrace, ply;
import 'theatre.dart' show GameHeader, Scene, WoodButton, brush, walnut;

Move _replyToStudy((Board, int, int) input) {
  final (b, side, level) = input;
  final pool = candidateMoves(b, side, level);
  if (level >= 4 || pool.length <= 1) return pool.first.move;
  final random = math.Random();
  if (level < 2 && random.nextDouble() < (level == 0 ? 0.65 : 0.28)) {
    final moves = legal(b, side);
    return moves[random.nextInt(moves.length)];
  }
  return pool[(math.pow(random.nextDouble(), level + 1) * pool.length).floor()]
      .move;
}

Move? _hintToStudy((Board, int) input) {
  final list = rank(input.$1, input.$2, 2);
  return list.isEmpty ? null : list.first.move;
}

class ContinuationPage extends StatefulWidget {
  const ContinuationPage(
    this.start,
    this.count, {
    super.key,
    this.title = '',
    this.prefixMoves = const [],
    this.onSaveReview,
  });
  final Board start;
  final int count;
  final String title;
  final List<Move> prefixMoves;
  final ValueChanged<Json>? onSaveReview;
  @override
  State<ContinuationPage> createState() => _ContinuationState();
}

class _ContinuationState extends State<ContinuationPage> {
  late final boards = [widget.start];
  final moves = <Move>[];
  int? selected;
  Move? hint;
  bool hinting = false;
  int level = 2;
  late bool flipped = player == -1;
  int generation = 0;
  Timer? _replyTimer;
  String feedback = '';
  int get player => widget.count.isEven ? 1 : -1;
  int get turn => moves.length.isEven ? player : -player;
  Board get board => boards.last;
  bool get isDraw => widget.count + moves.length >= 240;

  @override
  void dispose() {
    generation++;
    _replyTimer?.cancel();
    super.dispose();
  }

  void add(Move m) {
    boards.add(play(board, m));
    moves.add(m);
    selected = null;
    hint = null;
    hinting = false;
    feedback = '';
  }

  void rewind(int n) {
    generation++;
    _replyTimer?.cancel();
    setState(() {
      selected = null;
      hint = null;
      hinting = false;
      feedback = '';
      moves.length = n;
      boards.length = n + 1;
    });
  }

  Json buildReviewRecord() {
    final fullMoves = [...widget.prefixMoves, ...moves];
    final line = <Json>[];
    var cur = initial;
    for (int idx = 0; idx < fullMoves.length; idx++) {
      final m = fullMoves[idx];
      final text = notation(cur, m);
      final phase = cur.where((p) => p != 0).length <= 12
          ? 2
          : idx < 16
          ? 0
          : 1;
      line.add({
        'm': encodeMove(m),
        'text': text,
        'phase': phase,
        'loss': 0,
        'better': text,
        'alt': encodeMove(m),
      });
      cur = play(cur, m);
    }
    final mated = legal(board, turn).isEmpty;
    final result = mated ? (turn == 1 ? '黑胜' : '红胜') : '和棋';
    final keyIndex = widget.prefixMoves.length.clamp(0, line.length - 1);
    return {
      'result': result,
      'mode': 2,
      'level': level,
      'before': 0,
      'after': 0,
      'key': keyIndex,
      'line': line,
      'date': DateTime.now().toString().substring(0, 16),
      'continuation': true,
      if (widget.title.isNotEmpty) 'title': '续弈 · ${widget.title}',
    };
  }

  Future<void> askHint() async {
    if (turn != player || isDraw || legal(board, turn).isEmpty || hinting) {
      return;
    }
    final token = ++generation;
    setState(() {
      hinting = true;
      feedback = '';
    });
    final best = await compute(_hintToStudy, (board, player));
    if (!mounted || token != generation) return;
    setState(() {
      hinting = false;
      hint = best;
      if (best != null) {
        feedback = '参考走法：${notation(board, best)}';
      }
    });
  }

  Future<void> tap(int i) async {
    if (turn != player || isDraw) return;
    final options = legal(board, turn);
    if (options.isEmpty) return;
    if (board[i] * player > 0) {
      setState(() {
        selected = selected == i ? null : i;
        feedback = '';
      });
      return;
    }
    if (selected == null) return;
    final m = (selected!, i);
    if (!options.contains(m)) {
      setState(() {
        feedback = checked(board, turn) ? '当前被将军，请先应将' : '此处不能这样走';
      });
      return;
    }
    setState(() => add(m));
    if (isDraw || legal(board, turn).isEmpty) return;
    final token = ++generation;
    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted || token != generation) return;
      final analysis = await PikafishLine.analyze(
        board, [...widget.prefixMoves, ...moves], level,
      );
      if (!mounted || token != generation) return;
      final reply = analysis?.best ??
          await compute<(Board, int, int), Move>(_replyToStudy, (board, turn, level));
      if (mounted && token == generation) setState(() => add(reply));
    });
  }

  @override
  Widget build(BuildContext context) {
    final mated = legal(board, turn).isEmpty;
    final inCheck = !mated && checked(board, turn);
    final status = mated
        ? '${turn == player ? "电脑" : "你"}胜 · ${checked(board, turn) ? "将死" : "困毙"}'
        : isDraw
        ? '和棋 · 已达 240 手'
        : turn == player
        ? (inCheck ? '将军 · 请应将' : '请行棋')
        : '电脑思考中';
    final lastNotation = moves.isEmpty
        ? ''
        : notation(boards[moves.length - 1], moves.last);
    final canSave = widget.onSaveReview != null && moves.isNotEmpty;
    final compact = MediaQuery.sizeOf(context).width < 460;
    return Scaffold(
      backgroundColor: const Color(0xfff5ebd6),
      appBar: GameHeader('棋谱续弈'),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Scene(),
          const ColoredBox(color: Color(0x28f5ebd6)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 6 : 12,
                    vertical: compact ? 4 : 6,
                  ),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 14,
                      vertical: compact ? 5 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xddfff7e6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xffc3a475)),
                    ),
                    child: Column(
                      spacing: 4,
                      children: [
                        Text(
                          '你执${player == 1 ? "红" : "黑"} · $status',
                          style: brush(19, inCheck || mated ? red : green),
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!mated && !isDraw)
                              Text(
                                ply(widget.count + moves.length),
                                style: const TextStyle(color: walnut),
                              ),
                            if (lastNotation.isNotEmpty)
                              Text(
                                '上一手：$lastNotation',
                                style: const TextStyle(
                                  color: walnut,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '难度：',
                                  style: TextStyle(fontSize: 13, color: walnut),
                                ),
                                DropdownButton<int>(
                                  value: level,
                                  isDense: true,
                                  underline: const SizedBox.shrink(),
                                  items: [
                                    for (int k = 0; k < levels.length; k++)
                                      DropdownMenuItem(
                                        value: k,
                                        child: Text(
                                          levels[k],
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => level = v);
                                  },
                                ),
                              ],
                            ),
                            InkWell(
                              onTap: () => setState(() => flipped = !flipped),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.swap_vert,
                                      size: 16,
                                      color: walnut,
                                    ),
                                    Text(
                                      flipped ? '黑方在下' : '红方在下',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: walnut,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (feedback.isNotEmpty)
                          Text(
                            feedback,
                            style: TextStyle(
                              fontSize: 14,
                              color: feedback.startsWith('参考走法') ? green : red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: AspectRatio(
                        aspectRatio: 0.9,
                        child: Stack(
                          children: [
                            ChessBoard(
                              board,
                              selected,
                              moves.lastOrNull,
                              tap,
                              flip: flipped,
                            ),
                            if (hint != null)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: MoveTrace(
                                      hint!,
                                      null,
                                      1,
                                      flip: flipped,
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
                if (moves.isNotEmpty)
                  Container(
                    height: 30,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xccfff7e6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0x66c3a475)),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: moves.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final sideColor = (widget.count + idx).isEven
                            ? red
                            : green;
                        return Center(
                          child: Text(
                            '${idx + 1}.${notation(boards[idx], moves[idx])}',
                            style: TextStyle(
                              fontSize: 13,
                              color: idx == moves.length - 1 ? sideColor : ink,
                              fontWeight: idx == moves.length - 1
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      WoodButton(
                        hinting ? '思考中…' : '提示',
                        mated || isDraw || turn != player || hinting
                            ? null
                            : askHint,
                        width: 78,
                        height: 38,
                      ),
                      WoodButton(
                        '悔棋',
                        moves.isEmpty
                            ? null
                            : () => rewind((moves.length - 1) ~/ 2 * 2),
                        width: 72,
                        height: 38,
                      ),
                      WoodButton(
                        '重新尝试',
                        moves.isEmpty ? null : () => rewind(0),
                        width: 96,
                        height: 38,
                      ),
                      if (widget.onSaveReview != null)
                        WoodButton(
                          '保存并复盘',
                          canSave
                              ? () {
                                  generation++;
                                  _replyTimer?.cancel();
                                  widget.onSaveReview!(buildReviewRecord());
                                }
                              : null,
                          accent: true,
                          width: 112,
                          height: 38,
                        ),
                      WoodButton(
                        '返回棋谱',
                        () => Navigator.pop(context),
                        accent: widget.onSaveReview == null,
                        width: 96,
                        height: 38,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

