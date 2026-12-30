import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'chess.dart';

Uri serviceUri(String path) {
  const host = String.fromEnvironment(
    'COACH_URL',
    defaultValue: 'http://127.0.0.1:4180',
  );
  return kIsWeb ? Uri.base.resolve(path) : Uri.parse('$host$path');
}

class PikafishLine {
  const PikafishLine(this.moves, this.depth, this.score, [this.centipawns]);
  final int? centipawns;
  final List<Move> moves;
  final int depth;
  final String score;
  Move get best => moves.first;

  static Future<PikafishLine?> analyze(
    Board board,
    List<Move> history,
    int level,
  ) async {
    if (level < 3 || history.length >= 240) return null;
    // Never analyze a different position when a study starts from a custom board.
    if (!listEquals(history.fold<Board>(initial, play), board)) return null;
    try {
      final response = await http
          .post(
            serviceUri('/api/pikafish'),
            headers: {'X-Yijie': '1', 'Content-Type': 'application/json'},
            body: jsonEncode({
              'level': level,
              'line': history.map(encodeMove).toList(),
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final result = jsonDecode(response.body) as Map;
      final pv = <Move>[];
      var side = history.length.isEven ? 1 : -1;
      var position = board;
      for (final item in (result['pv'] as List).take(6)) {
        final move = decodeMove(item);
        if (move.$1 < 0 || move.$1 >= 90 || !legalMove(position, side, move)) {
          return null;
        }
        pv.add(move);
        position = play(position, move);
        side = -side;
      }
      if (pv.isEmpty || pv.first != decodeMove(result['move'])) return null;
      final evaluation = result['evaluation'];
      var score = '';
      if (evaluation != null) {
        final value = evaluation['value'] as int;
        score = evaluation['unit'] == 'mate'
            ? (value > 0 ? '可杀' : '将被杀')
            : '${value >= 0 ? "+" : ""}${(value / 100).toStringAsFixed(2)}';
      }
      return PikafishLine(
        pv,
        result['depth'] as int,
        score,
        evaluation == null
            ? null
            : evaluation['unit'] == 'mate'
            ? (evaluation['value'] as int).sign * 100000
            : evaluation['value'] as int,
      );
    } catch (_) {
      // The optional local service may be absent or running an older version.
      return null;
    }
  }
}
