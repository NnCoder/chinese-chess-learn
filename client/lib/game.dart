import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'chess.dart';
import 'deepseek.dart';
import 'pikafish.dart';

typedef Json = Map<String, dynamic>;
const names = ['本地陪练', '在线 AI', '电脑对弈', '同屏对局'];
const levels = ['轻松', '简单', '标准', '困难', '挑战'];
const stages = ['开局', '中局', '残局'];
const groups = [
  [7, 10, 11, 12, 13, 18, 19, 20, 21],
  [8, 16, 17],
  [22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 9, 14, 15],
];
const storeKey = 'yijie.flutter.v1';

Future<Json> coach([Json? payload]) async {
  if (DeepSeek.configured) {
    if (payload == null) {
      return {
        'enabled': true,
        'provider': 'api.deepseek.com',
        'model': DeepSeek.model,
      };
    }
    return DeepSeek.ask(payload);
  }
  final uri = serviceUri('/api/coach');
  final headers = {'X-Yijie': '1', 'Content-Type': 'application/json'};
  final res =
      await (payload == null
              ? http.get(uri, headers: headers)
              : http.post(uri, headers: headers, body: jsonEncode(payload)))
          .timeout(
            payload == null
                ? const Duration(milliseconds: 350)
                : Duration(seconds: payload['kind'] == 'review' ? 48 : 18),
          );
  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Json;
  if (res.statusCode != 200) throw Exception(body['error']);
  return body;
}

class Game extends ChangeNotifier {
  Game(this.prefs, this.courses) {
    final raw = prefs.getString(storeKey);
    if (raw != null) {
      final saved = jsonDecode(raw);
      score = saved['score'];
      mistakes.addAll(List<int>.from(saved["mistakes"] ?? []));
      done.addAll(List<int>.from(saved['done']));
      history.addAll(List<Json>.from(saved['history']));
      mode = saved['mode'];
      difficulty = saved['difficulty'];
      log.addAll(List<Json>.from(saved['log']));
      board = position(log, log.length);
    }
  }
  final SharedPreferences prefs;
  final List courses;
  final done = <int>{};
  final mistakes = <int>{};
  bool isPuzzle(int? id) =>
      id != null && (id >= 22 || groups.last.contains(id));
  String topic(int id) => switch (id) {
    9 || 24 => '双车错',
    14 => '重炮',
    15 => '挂角马',
    _ when id < 34 => '综合杀法',
    _ => courses[id][0].split(' · ').first,
  };
  late final puzzleIds =
      [
        for (int i = 0; i < courses.length; i++)
          if (isPuzzle(i)) i,
      ]..sort((a, b) {
        final order = courses[a].length.compareTo(courses[b].length);
        return order == 0 ? a.compareTo(b) : order;
      });
  List<int> puzzles(int steps, String name) => puzzleIds
      .where(
        (i) =>
            (steps == 0 || (courses[i].length - 3) ~/ 2 == steps) &&
            (name == '全部专题' ||
                (name == '错题重练' ? mistakes.contains(i) : topic(i) == name)),
      )
      .toList();

  final history = <Json>[], log = <Json>[];
  Board board = initial;
  Json? completed;
  Board? finalBoard;
  int score = 20, mode = 0, difficulty = 1, epoch = 0;
  bool busy = false, disposed = false;
  String notice = '';
  final pending = <Json>{};
  final failures = <Json>{};
  bool get localPair => mode == 3;
  int get turn => localPair && log.length.isOdd ? -1 : 1;
  int get matched {
    final recent = history
        .where((g) => g['mode'] != 2 && g['mode'] != 3 && g['result'] != '练习')
        .take(2);
    final reduce =
        recent.length == 2 && recent.every((g) => g['result'] == '黑胜');
    return (score ~/ 20 - (reduce ? 1 : 0)).clamp(0, 4);
  }

  int get coachingLevel {
    final losses = <int>[
      for (final r in history.where((r) => r['mode'] != 3).take(5))
        for (final m
            in (r['line'] as List).where((m) => m['loss'] is int).take(12))
          m['loss'] as int,
    ];
    if (losses.length < 6) return matched;
    if (losses.where((x) => x >= 100).length * 3 >= losses.length) {
      return (matched - 1).clamp(0, 4);
    }
    if (losses.every((x) => x < 100) &&
        losses.where((x) => x <= 30).length * 4 >= losses.length * 3) {
      return (matched + 1).clamp(0, 4);
    }
    return matched;
  }

  int get lessonLevel {
    var level = coachingLevel;
    final reds = log.where((m) => m['loss'] is int).toList();
    for (int i = 4; i <= reds.length; i += 4) {
      final block = reds.sublist(i - 4, i);
      if (block.where((m) => m['loss'] >= 100).length >= 2) {
        level = (level - 1).clamp(0, 4);
      } else if (block.every((m) => m['loss'] <= 30)) {
        level = (level + 1).clamp(0, 4);
      }
    }
    return level;
  }

  String get thinkingTip {
    if (checked(board, 1)) return '先解将。看看能否吃掉将军的子，或让帅避开。';
    if (log.isEmpty) return '看看马和炮的出路，选一枚子占住要道。';
    final last = decodeMove(log.last['m']);
    final threats = legal(
      board,
      -1,
    ).where((m) => m.$1 == last.$2 && board[m.$2] > 0);
    if (threats.isNotEmpty) {
      return '我刚走的${glyph(board[last.$2])}正瞄着你的${glyph(board[threats.first.$2])}，看看有没有保护。';
    }
    if (board.where((p) => p != 0).length <= 12) return '看看对方将的退路，能不能先封住一路？';
    if (legal(board, 1).any((m) => board[m.$2] < 0)) {
      return '有子可吃。先算一算，吃完我能怎么回吃？';
    }
    return '我刚走了${log.last["text"]}。换位想想，我下一手想做什么？';
  }

  int get recommendation {
    final losses = [0, 0, 0], counts = [3, 3, 3];
    for (final g in history.where((r) => r['mode'] != 3).take(5)) {
      for (final l in g['line']) {
        if (l['phase'] == null) continue;
        final i = l['phase'] as int;
        losses[i] += l['loss'] as int;
        counts[i]++;
      }
    }
    var phase = 0;
    for (int i = 1; i < 3; i++) {
      if (losses[i] / counts[i] > losses[phase] / counts[phase]) phase = i;
    }
    if (losses[phase] >= 100) return exercise(phase);
    for (int i = history.isEmpty ? 0 : 7; i < courses.length; i++) {
      if (!done.contains(i)) return i;
    }
    return exercise(phase);
  }

  int exercise(int phase) =>
      (phase == 2 ? puzzleIds : groups[phase]).firstWhere(
        (i) => !done.contains(i),
        orElse: () => groups[phase][history.length % groups[phase].length],
      );

  /// 复盘时推荐最相关的残局练习及简要理由。
  ({int id, String reason}) recommendEndgame(Json record) {
    final line = (record['line'] as List?) ?? const [];
    final endgameMistake = line.any(
      (m) => m['phase'] == 2 && (m['loss'] is int) && (m['loss'] as int) >= 100,
    );
    if (mistakes.isNotEmpty) {
      final id = puzzleIds.firstWhere(
        mistakes.contains,
        orElse: () => mistakes.first,
      );
      return (id: id, reason: '你在残局错题中有待重练题目，建议先巩固杀法');
    }
    final (minSteps, maxSteps) = score < 25
        ? (1, 2)
        : score < 55
        ? (2, 3)
        : (3, 4);
    final preferred = puzzleIds.where((i) {
      final steps = (courses[i].length - 3) ~/ 2;
      return !done.contains(i) && steps >= minSteps && steps <= maxSteps;
    });
    final id = preferred.isNotEmpty
        ? preferred.first
        : puzzleIds.firstWhere(
            (i) => !done.contains(i),
            orElse: () => puzzleIds[history.length % puzzleIds.length],
          );
    final steps = (courses[id].length - 3) ~/ 2;
    final reason = endgameMistake
        ? '本局残局阶段有失误，建议加练$steps步杀法'
        : record['result'] == '黑胜'
        ? '本局失利，可练$steps步连将提升攻杀嗅觉'
        : '复盘后可练一道$steps步残局巩固收官';
    return (id: id, reason: reason);
  }
  void update() {
    if (!disposed) notifyListeners();
  }

  void save() {
    prefs
        .setString(
          storeKey,
          jsonEncode({
            'score': score,
            'done': done.toList(),
            'mistakes': mistakes.toList(),
            'history': history,
            'mode': mode,
            'difficulty': difficulty,
            'log': log,
          }),
        )
        .then((ok) {
          if (!ok) {
            notice = '设备存储失败';
            update();
          }
        });
    update();
  }

  @override
  void dispose() {
    disposed = true;
    epoch++;
    super.dispose();
  }

  static Board position(List line, int count) => line
      .take(count)
      .fold<Board>(initial, (b, l) => play(b, decodeMove(l['m'])));
  void start(int type, int level) {
    epoch++;
    completed = null;
    finalBoard = null;
    mode = type;
    difficulty = type == 2
        ? level
        : type == 1
        ? coachingLevel
        : matched;
    log.clear();
    board = initial;
    busy = false;
    notice = '';
    save();
  }

  void undo() {
    epoch++;
    if (log.isNotEmpty) {
      log.removeRange(
        log.length - (localPair || log.length.isOdd ? 1 : 2),
        log.length,
      );
    }
    busy = false;
    board = position(log, log.length);
    if (mode == 1) difficulty = lessonLevel;
    notice = '';
    save();
  }

  void add(Move m, Json info) {
    log.add({'m': encodeMove(m), 'text': notation(board, m), ...info});
    board = play(board, m);
  }

  Future<bool> terminal(int s, Duration settle) async {
    String? result;
    if (legal(board, s).isEmpty) {
      result = s == 1 ? '黑胜' : '红胜';
    }
    final n = log.length;
    if (n >= 240 ||
        n >= 8 &&
            List.generate(
              4,
              (i) =>
                  decodeMove(log[n - 4 + i]['m']) ==
                  decodeMove(log[n - 8 + i]['m']),
            ).every((e) => e)) {
      result ??= '和棋';
    }
    if (result == null) return false;
    final id = epoch;
    busy = true;
    notice = result;
    update();
    await Future<void>.delayed(settle);
    if (epoch == id) finish(result, automatic: true);
    return true;
  }

  Future<void> move(Move m, {Duration settle = Duration.zero}) async {
    if (busy ||
        completed != null ||
        (!localPair && log.length.isOdd) ||
        !legalMove(board, turn, m)) {
      return;
    }
    if (turn == -1) {
      final id = ++epoch;
      add(m, {'source': '同屏对局'});
      if (!await terminal(1, settle) && id == epoch) {
        if (settle > Duration.zero) {
          await Future<void>.delayed(settle);
          if (id != epoch) return;
        }
        save();
      }
      return;
    }
    final id = ++epoch;
    busy = true;
    notice = '正在评估';
    final previous = board;
    // Show the move immediately. Wait for the piece flight animation before
    // running evaluation so isolate startup or Web JS search cannot stutter the
    // transition frames.
    add(m, {
      'phase': previous.where((p) => p != 0).length <= 12
          ? 2
          : log.length < 16
          ? 0
          : 1,
    });
    update();
    if (settle > Duration.zero) {
      await Future<void>.delayed(settle);
      if (id != epoch) return;
    }
    final choices = await compute(evaluate, previous);
    if (id != epoch) return;
    final best = choices.first;
    final loss = best.score - choices.firstWhere((c) => c.move == m).score;
    log.last.addAll({
      'loss': loss.clamp(0, 900),
      'better': notation(previous, best.move),
      'alt': encodeMove(best.move),
    });
    if (await terminal(-1, Duration.zero) || id != epoch) return;
    if (localPair) {
      busy = false;
      notice = '';
      save();
      return;
    }
    await reply(settle: settle, wait: Duration.zero);
  }

  Future<void> reply({Duration settle = Duration.zero, Duration? wait}) async {
    if (localPair || log.length.isEven) return;
    final id = ++epoch;
    busy = true;
    notice = mode == 1 ? '在线模型选招中…' : '黑方思考中…';
    save();
    await Future<void>.delayed(wait ?? settle);
    if (id != epoch) return;
    Move? m;
    var source = '本地';
    String? comment;
    if (mode == 1) difficulty = lessonLevel;
    if (difficulty >= 3) {
      final analysis = await PikafishLine.analyze(
        board, [for (final entry in log) decodeMove(entry['m'])], difficulty,
      );
      if (epoch != id) return;
      if (analysis != null) {
        m = analysis.best;
        source = 'Pikafish';
      }
    }
    if (mode == 1) {
      try {
        final answer = await coach({
          'kind': 'move',
          if (m != null) 'preferred': encodeMove(m),
          'level': difficulty,
          'line': log.map((l) => l['m']).toList(),
        });
        if (epoch != id) return;
        final choice = decodeMove(answer['move']);
        if ((m == null || m == choice) && legal(board, -1).contains(choice)) {
          m = choice;
          if (source != 'Pikafish') source = answer['model'];
          final text = answer['comment'];
          if (text is String && text.trim().isNotEmpty && text.length <= 36) {
            comment = text.trim().replaceAll(RegExp(r'\s+'), ' ');
          }
        }
      } catch (_) {
        if (epoch != id) return;
      }
    }
    final chosen =
        m ?? await compute<(Board, int), Move>(opponent, (board, difficulty));
    if (epoch != id) return;
    final turnNo = (log.length + 1) ~/ 2;
    final red = log.last;
    final risk = (red['loss'] ?? 0) >= 100;
    final speak =
        mode == 1 &&
        (turnNo == 1 ||
            turnNo % 4 == 0 ||
            risk && (log.length < 2 || log[log.length - 2]['comment'] == null));
    if (speak) {
      final actual = red['text'];
      if (risk && red['better'] != null && actual != red['better']) {
        comment = '刚才$actual有风险，比较一下${red["better"]}。';
      } else {
        comment ??= checked(board, -1)
            ? '$actual形成将军，接着看看我的退路。'
            : board[chosen.$2] > 0
            ? '你走$actual后，我吃了你的${glyph(board[chosen.$2])}，看看能否回吃。'
            : '$actual之后，留意这枚棋子有没有其他棋子照应。';
      }
    }
    add(chosen, {'source': source, if (speak) 'comment': comment});
    busy = false;
    notice = mode != 1
        ? (difficulty >= 3 ? '$source 已走棋' : '')
        : source == '本地'
        ? '在线选招失败，本步由本地引擎接手'
        : '$source 已走棋';
    if (!await terminal(1, settle) && id == epoch) save();
  }

  void finish(String result, {bool automatic = false}) {
    if (log.isEmpty) return;
    epoch++;
    busy = false;
    int key = 0, total = 0;
    for (int i = 0; i < log.length; i += 2) {
      if (log[i]['loss'] > log[key]['loss']) key = i;
      total += log[i]['loss'] as int;
    }
    final count = (log.length + 1) ~/ 2, before = score;
    final outcome = result == '红胜'
        ? 6
        : result == '黑胜'
        ? -6
        : 0;
    if (!localPair && count >= 4) {
      score =
          (score +
                  (outcome +
                          (65 - total / count) / 25 +
                          (difficulty - (score ~/ 20).clamp(0, 4)) * 1.5)
                      .round()
                      .clamp(-9, 7))
              .clamp(0, 100);
    }
    final g = <String, dynamic>{
      'result': result,
      'mode': mode,
      'level': difficulty,
      'before': before,
      'after': score,
      'key': key,
      'line': log.toList(),
      'date': DateTime.now().toString().substring(0, 16),
    };
    history.insert(0, g);
    if (history.length > 100) {
      final old = history.lastIndexWhere((r) => r['favorite'] != true);
      if (old > 0) history.removeAt(old);
    }
    final lastPosition = board;
    start(mode, difficulty);
    if (automatic) {
      completed = g;
      finalBoard = lastPosition;
      update();
    } else if (mode == 1) {
      report(g);
    }
  }

  Future<void> report(Json g) async {
    if (!pending.add(g)) return;
    failures.remove(g);
    update();
    try {
      final index = g['key'] as int;
      final line = g['line'] as List;
      final analysis = await PikafishLine.analyze(
        Game.position(line, index),
        [for (final entry in line.take(index)) decodeMove(entry['m'])],
        4,
      );
      final answer = await coach({
        'kind': 'review',
        if (analysis != null) 'preferred': encodeMove(analysis.best),
        'level': g['level'],
        'key': g['key'],
        'result': g['result'],
        'line': [for (final l in g['line']) l['m']],
      });
      g['report'] = answer['text'];
      g['model'] = answer['model'];
    } catch (_) {
      failures.add(g);
    }
    pending.remove(g);
    save();
  }
}
