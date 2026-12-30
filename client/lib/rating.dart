import 'game.dart' show Json, stages;

class ChessRating {
  ChessRating(int points) : score = points.clamp(0, 100);

  // Keep the original 20-point starting score in 学1.
  static const thresholds = [
    0,
    24,
    28,
    32,
    36,
    40,
    44,
    48,
    52,
    56,
    61,
    66,
    71,
    76,
    81,
    86,
    91,
    96,
  ];
  final int score;
  int get index => thresholds.lastIndexWhere((floor) => score >= floor);
  String get name => index < 9 ? '学${index + 1}' : '业${index - 8}';
  ChessRating? get next => index == thresholds.length - 1
      ? null
      : ChessRating(thresholds[index + 1]);
  double get progress {
    final target = next;
    if (target == null) return 1;
    final floor = thresholds[index];
    return (score - floor) / (target.score - floor);
  }
}

class PhaseStats {
  int moves = 0, errors = 0, totalLoss = 0;
  double get average => moves == 0 ? 0 : totalLoss / moves;

  void add(int loss) {
    moves++;
    totalLoss += loss;
    if (loss >= 100) errors++;
  }
}

class RatingReport {
  int recoverySamples = 0, recovered = 0;
  static const axes = ['开局', '中局', '残局', '精准', '稳定', '回稳'];
  List<int?> get radar {
    int? ratio(int n, int total) =>
        total == 0 ? null : (100 * n / total).round();
    return [
      for (final p in phases)
        p.moves < 4 ? null : (10000 / (100 + p.average)).round(),
      ratio(distribution[0] + distribution[1], overall.moves),
      ratio(overall.moves - overall.errors, overall.moves),
      recoverySamples < 2 ? null : ratio(recovered, recoverySamples),
    ];
  }

  static const grades = ['最佳或接近', '优秀', '良好', '欠佳', '失误', '大漏'];
  static const limits = [10, 30, 60, 99, 250, 900];
  final distribution = List.filled(grades.length, 0);
  final scores = <int>[];
  final turns = <({int index, int loss, int grade})>[];
  final phases = List.generate(stages.length, (_) => PhaseStats());
  final overall = PhaseStats();
  int games = 0, change = 0;

  static bool counts(Json record) {
    final line = record['line'];
    return record['mode'] != 3 &&
        record['continuation'] != true &&
        line is List &&
        line.length >= 7;
  }

  RatingReport(Iterable<Json> history) {
    for (final record in history.where(counts).take(10)) {
      games++;
      final before = record['before'], after = record['after'];
      if (before is int && after is int) {
        change += after - before;
        scores.insert(0, after);
      }
      final line = record['line'] as List;
      bool previousError = false;
      for (var i = 0; i < line.length; i += 2) {
        final move = line[i];
        if (move is! Map || move['loss'] is! int) continue;
        final loss = move['loss'] as int;
        if (previousError) {
          recoverySamples++;
          if (loss < 100) recovered++;
        }
        previousError = loss >= 100;
        final phase = move['phase'];
        overall.add(loss);
        final grade = limits.indexWhere((limit) => loss.clamp(0, 900) <= limit);
        distribution[grade]++;
        if (games == 1) turns.add((index: i, loss: loss, grade: grade));
        if (phase is int && phase >= 0 && phase < phases.length) {
          phases[phase].add(loss);
        }
      }
    }
  }

  String get advice {
    int? weakest;
    for (final (i, stats) in phases.indexed) {
      if (stats.moves < 4) continue;
      if (weakest == null || stats.average > phases[weakest].average) {
        weakest = i;
      }
    }
    if (weakest == null) return '某个阶段累计满 4 手后显示练习建议。';
    if (phases[weakest].average <= 30 && phases[weakest].errors == 0) {
      return '已统计的阶段表现稳定，可以尝试高一档的电脑难度。';
    }
    return const [
      '建议先练开局。尽早出动车马，吃子前先检查对方能否回吃。',
      '建议先练中局。落子前检查对方的将军、捉子和串打。',
      '建议先练残局。用限步杀题练习封锁将门和连续将军。',
    ][weakest];
  }
}
