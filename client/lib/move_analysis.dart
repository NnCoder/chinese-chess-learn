import 'dart:math' as math;
import 'chess.dart';
import 'study.dart' show ply;

typedef MoveAnalysis = ({
  String headline,
  List<String> roles,
  List<String> layoutImpacts,
  List<String> followUps,
});

/// 即时分析棋谱演练中某一步的作用与对后续布局的影响（纯本地规则分析，零网络依赖）。
MoveAnalysis analyzeStudyMove({
  required Board before,
  required Board after,
  required Move move,
  required int globalPly,
  List<Move> nextMoves = const [],
  List<Move> branchChoices = const [],
  String lessonNote = '',
}) {
  final side = globalPly.isEven ? 1 : -1;
  final opp = -side;
  final moved = before[move.$1];
  final captured = before[move.$2];
  final type = moved.abs();
  final moveText = notation(before, move);
  final sideName = side == 1 ? '红方' : '黑方';
  final roles = <String>[];
  final impacts = <String>[];
  final followUps = <String>[];

  if (lessonNote.isNotEmpty) roles.add(lessonNote);

  // 1. 直接得失与将军
  if (captured != 0) {
    final capVal = const [0, 900, 410, 210, 210, 10000, 450, 100][captured.abs()];
    roles.add('吃掉对方「${glyph(captured)}」（约 $capVal 分），直接改变子力对比。');
  }
  if (checked(after, opp)) {
    roles.add('直接将军，迫使对方必须应将，牢牢掌握当前先手。');
  }

  // 2. 开局子力职能
  if (globalPly < 16) {
    final destX = move.$2 % 9;
    final destY = move.$2 ~/ 9;
    final rankFromOwn = side == 1 ? 9 - destY : destY;
    final roleHint = switch (type) {
      6 when destX == 4 => '炮占中路，借中兵/中卒作架牵制对方中路，是常见主攻架势。',
      6 when rankFromOwn == 4 => '炮移巡河位置，兼具横移调动与封锁对方肋道/马路的作用。',
      2 => '跃出机动马，兼顾控中与护卒，为后续车炮协同做准备。',
      1 when rankFromOwn >= 5 => '车过河深入敌境，直接压制对方卒林与肋道。',
      1 when rankFromOwn == 4 => '车停巡河要线，可随时横移扫兵或调往弱翼。',
      1 when move.$1 ~/ 9 != move.$2 ~/ 9 && destX != move.$1 % 9 =>
        '起横车准备经肋道转向攻守。',
      1 => '出动主力车占据纵线要道，放大直线控制力。',
      3 || 4 => '补强仕相巩固将门防线，防备对方中炮或车马偷袭。',
      7 => '挺进兵卒疏通己方马路，同时创造兑兵争先的契机。',
      _ => null,
    };
    if (roleHint != null && lessonNote.isEmpty) roles.add(roleHint);
  }

  // 3. 避开受攻 / 制造威胁 / 己方防护
  final wasAttacked = attacksSquare(before, opp, move.$1);
  final nowAttacked = attacksSquare(after, opp, move.$2);
  if (wasAttacked && !nowAttacked) {
    roles.add('移开此前受威胁的「${glyph(moved)}」，化解对方潜在吃子目标。');
  }
  final threatened = <String>[];
  for (final to in targets(after, move.$2)) {
    final p = after[to];
    if (p * opp > 0 && p.abs() != 5) {
      final guarded = attacksSquare(after, opp, to);
      threatened.add(guarded ? glyph(p) : '${glyph(p)}(无根)');
    }
  }
  if (threatened.isNotEmpty) {
    roles.add('落子后瞄准对方：${threatened.take(3).join("、")}。');
  }
  if (nowAttacked) {
    final guarded = attacksSquare(after, side, move.$2);
    roles.add(
      guarded
          ? '留意：此格也受对方攻击，但己方有保护，后续需衡量交换得失。'
          : '留意：此格受对方攻击且暂无保护，需关注是否为弃子抢攻或战术诱招。',
    );
  }
  if (roles.isEmpty) {
    roles.add('调整「${glyph(moved)}」的位置，维持阵型弹性并等待后续配合。');
  }

  // 4. 后续布局影响：是否腾挪打开线路
  final ownRooks = [
    for (int i = 0; i < 90; i++)
      if (before[i] == side) i,
  ];
  var openedRook = false;
  for (final r in ownRooks) {
    if (r == move.$1) continue;
    final bCount = targets(before, r).length;
    final aCount = targets(after, r).length;
    if (aCount > bCount + 1) {
      openedRook = true;
      break;
    }
  }
  if (openedRook) {
    impacts.add('腾空原位后，己方大车活动范围明显扩大，便于快速出车抢线。');
  }
  final sideDelta = side * (value(after) - value(before));
  if (sideDelta >= 90) {
    impacts.add('局面估值倾向$sideName（子力/位置约 +$sideDelta），可借势扩大控制。');
  } else if (sideDelta <= -90) {
    impacts.add('本手后账面估值略亏（约 $sideDelta），重点关注是否换得先手或攻势。');
  } else {
    impacts.add('账面子力基本均衡，更关键的是出子速度、要道争夺与子力呼应。');
  }

  // 5. 统计该步后仍可攻击己方新阵型的反制方向
  final work = List<int>.of(after);
  final protected = <String>[];
  for (int j = 0; j < 90; j++) {
    final p = work[j];
    if (j != move.$2 && p * side > 0 && p.abs() != 5) {
      work[j] = opp * 7;
      final hit =
          attacksSquare(work, side, j) && targets(work, move.$2).contains(j);
      work[j] = p;
      if (hit) protected.add(glyph(p));
    }
  }
  if (protected.isNotEmpty) {
    impacts.add('同时照应己方「${protected.take(3).join("、")}」，减少中局悬子隐患。');
  }
  final centerBefore =
      before.where((p) => p == side * 2 || p == side * 6).length;
  if (centerBefore > 0 && globalPly < 20 && (move.$2 % 9 >= 3 && move.$2 % 9 <= 5)) {
    impacts.add('落点进入中路咽喉区域（四至六路），往往牵动双方攻守重心。');
  }

  // 6. 预览棋谱后续 1–2 手 / 分支走向
  if (branchChoices.length > 1) {
    final opts = [for (final c in branchChoices.take(4)) notation(after, c)];
    followUps.add(
      '接下来进入关键分叉（共 ${branchChoices.length} 种走法）：${opts.join(" / ")}，不同选择会导向不同布局。',
    );
  }
  if (nextMoves.isNotEmpty) {
    var cur = after;
    final preview = <String>[];
    for (int k = 0; k < math.min(2, nextMoves.length); k++) {
      final nm = nextMoves[k];
      if (cur[nm.$1] == 0) break;
      final who = (globalPly + 1 + k).isEven ? '红' : '黑';
      preview.add('$who「${notation(cur, nm)}」');
      cur = play(cur, nm);
    }
    if (preview.isNotEmpty) {
      followUps.add('本谱随后走向：${preview.join(" → ")}。');
    }
  } else {
    followUps.add('已到本谱末尾，可点「从此处接着下」实际推演后续变化。');
  }

  return (
    headline: '${ply(globalPly)} · $moveText',
    roles: roles,
    layoutImpacts: impacts,
    followUps: followUps,
  );
}

