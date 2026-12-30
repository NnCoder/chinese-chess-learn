import 'dart:math';

typedef Board = List<int>;
typedef Move = (int, int);
typedef Option = ({Move move, int score});
Move decodeMove(List m) => (m[0] as int, m[1] as int);
List<int> encodeMove(Move m) => [m.$1, m.$2];
const back = [1, 2, 3, 4, 5, 4, 3, 2, 1];
final Board initial = List.generate(90, (i) {
  final y = i ~/ 9, x = i % 9;
  final p = switch (y) {
    0 || 9 => back[x],
    2 || 7 when x == 1 || x == 7 => 6,
    3 || 6 when x.isEven => 7,
    _ => 0,
  };
  return y < 5 ? -p : p;
});
Board play(Board b, Move m) => List<int>.of(b)
  ..[m.$2] = b[m.$1]
  ..[m.$1] = 0;
String glyph(int p) => (p > 0 ? ' 車馬相仕帥炮兵' : ' 車馬象士將砲卒')[p.abs()];

const _dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];
const _values = [0, 900, 410, 210, 210, 10000, 450, 100];

void _forEachTarget(Board b, int i, void Function(int to) visit) {
  final p = b[i], s = p.sign, t = p.abs(), x = i % 9, y = i ~/ 9;
  for (final (u, v) in _dirs) {
    final a = x + u, c = y + v;
    switch (t) {
      case 1:
      case 6:
        var screen = false;
        for (int h = a, k = c; h >= 0 && h < 9 && k >= 0 && k < 10; h += u, k += v) {
          final sq = k * 9 + h;
          if (b[sq] != 0) {
            if (t == 1 || screen) {
              if (s * b[sq] <= 0) visit(sq);
              break;
            }
            screen = true;
          } else if (!screen) {
            visit(sq);
          }
        }
      case 2:
        if (a >= 0 && a < 9 && c >= 0 && c < 10 && b[c * 9 + a] == 0) {
          final x1 = x + 2 * u + v, y1 = y + 2 * v + u;
          if (x1 >= 0 && x1 < 9 && y1 >= 0 && y1 < 10 && s * b[y1 * 9 + x1] <= 0) {
            visit(y1 * 9 + x1);
          }
          final x2 = x + 2 * u - v, y2 = y + 2 * v - u;
          if (x2 >= 0 && x2 < 9 && y2 >= 0 && y2 < 10 && s * b[y2 * 9 + x2] <= 0) {
            visit(y2 * 9 + x2);
          }
        }
      case 3:
        final h = a - v, k = c + u;
        if (h >= 0 &&
            h < 9 &&
            k >= 0 &&
            k < 10 &&
            b[k * 9 + h] == 0 &&
            (y + 2 * (v + u) - 4.5) * s > 0) {
          final nx = x + 2 * (u - v), ny = y + 2 * (v + u);
          if (nx >= 0 && nx < 9 && ny >= 0 && ny < 10 && s * b[ny * 9 + nx] <= 0) {
            visit(ny * 9 + nx);
          }
        }
      case 4:
      case 5:
        final h = t == 4 ? a - v : a, k = t == 4 ? c + u : c;
        if (h >= 3 &&
            h <= 5 &&
            k >= 0 &&
            k < 10 &&
            (k - 4.5) * s >= 2.5 &&
            s * b[k * 9 + h] <= 0) {
          visit(k * 9 + h);
        }
        if (t == 5 && v == -s) {
          for (int j = i + 9 * v; j >= 0 && j < 90; j += 9 * v) {
            if (b[j] == 0) continue;
            if (b[j] == -p) visit(j);
            break;
          }
        }
      case 7:
        if (v == -s || v == 0 && (y - 4.5) * s < 0) {
          if (a >= 0 && a < 9 && c >= 0 && c < 10 && s * b[c * 9 + a] <= 0) {
            visit(c * 9 + a);
          }
        }
    }
  }
}

List<int> targets(Board b, int i) {
  final out = <int>[];
  _forEachTarget(b, i, out.add);
  return out;
}

/// 零分配判断 [attackerSide] 是否攻击目标格 [target]。
/// 当 [kingTarget] 为 true 时跳过不可能将死对方将帅的仕/相/将常规步。
bool attacksSquare(
  Board b,
  int attackerSide,
  int target, {
  bool kingTarget = false,
}) {
  final tx = target % 9, ty = target ~/ 9;
  final enemyRook = attackerSide;
  final enemyCannon = 6 * attackerSide;
  final enemyKing = 5 * attackerSide;
  final enemyKnight = 2 * attackerSide;
  final enemyPawn = 7 * attackerSide;
  // 1. 车、炮、将帅照面（四个正交方向）
  for (final (u, v) in _dirs) {
    var jumped = false;
    for (
      int x = tx + u, y = ty + v;
      x >= 0 && x < 9 && y >= 0 && y < 10;
      x += u, y += v
    ) {
      final p = b[y * 9 + x];
      if (p == 0) continue;
      if (!jumped) {
        if (p == enemyRook) return true;
        if (p == enemyKing && u == 0) return true;
        jumped = true;
      } else {
        if (p == enemyCannon) return true;
        break;
      }
    }
  }
  // 2. 马（反向查马位及对应马腿）
  for (final (u, v) in _dirs) {
    // 若敌马位于 (tx + 2u ± v, ty + 2v ± u)，则敌马的马腿在 (tx + u ± v, ty + v ± u)
    final mx1 = tx + 2 * u + v, my1 = ty + 2 * v + u;
    if (mx1 >= 0 && mx1 < 9 && my1 >= 0 && my1 < 10 && b[my1 * 9 + mx1] == enemyKnight) {
      if (b[(ty + v + u) * 9 + (tx + u + v)] == 0) return true;
    }
    final mx2 = tx + 2 * u - v, my2 = ty + 2 * v - u;
    if (mx2 >= 0 && mx2 < 9 && my2 >= 0 && my2 < 10 && b[my2 * 9 + mx2] == enemyKnight) {
      if (b[(ty + v - u) * 9 + (tx + u - v)] == 0) return true;
    }
  }
  // 3. 兵卒（敌兵从身后一格前进，或过河后从左右一格平移）
  final py = ty + attackerSide;
  if (py >= 0 && py < 10 && b[py * 9 + tx] == enemyPawn) return true;
  if ((ty - 4.5) * attackerSide < 0) {
    if (tx > 0 && b[ty * 9 + tx - 1] == enemyPawn) return true;
    if (tx < 8 && b[ty * 9 + tx + 1] == enemyPawn) return true;
  }
  if (kingTarget) return false;
  // 4. 仕 / 相 / 敌将正常步（用于通用保护判断）
  final enemyBishop = 3 * attackerSide;
  final enemyAdvisor = 4 * attackerSide;
  for (final (u, v) in _dirs) {
    final ax = tx + u - v, ay = ty + v + u;
    if (ax >= 3 &&
        ax <= 5 &&
        ay >= 0 &&
        ay < 10 &&
        (ay - 4.5) * attackerSide >= 2.5 &&
        b[ay * 9 + ax] == enemyAdvisor) {
      if (tx >= 3 && tx <= 5 && (ty - 4.5) * attackerSide >= 2.5) return true;
    }
    final ex = tx + 2 * (u - v), ey = ty + 2 * (v + u);
    if (ex >= 0 &&
        ex < 9 &&
        ey >= 0 &&
        ey < 10 &&
        b[ey * 9 + ex] == enemyBishop) {
      if ((ty - 4.5) * attackerSide > 0 &&
          b[(ty + v + u) * 9 + (tx + u - v)] == 0) {
        return true;
      }
    }
    final kx = tx + u, ky = ty + v;
    if (kx >= 3 &&
        kx <= 5 &&
        ky >= 0 &&
        ky < 10 &&
        (ky - 4.5) * attackerSide >= 2.5 &&
        b[ky * 9 + kx] == enemyKing) {
      if (tx >= 3 && tx <= 5 && (ty - 4.5) * attackerSide >= 2.5) return true;
    }
  }
  return false;
}

bool checked(Board b, int s) {
  final target = 5 * s;
  for (int i = 0; i < 90; i++) {
    if (b[i] == target) return attacksSquare(b, -s, i, kingTarget: true);
  }
  return true;
}

bool _isLegalInPlace(Board b, int side, int from, int to) {
  final mover = b[from], victim = b[to];
  b[to] = mover;
  b[from] = 0;
  final ok = !checked(b, side);
  b[from] = mover;
  b[to] = victim;
  return ok;
}

bool legalMove(Board b, int side, Move m) =>
    b[m.$1] * side > 0 &&
    targets(b, m.$1).contains(m.$2) &&
    !checked(play(b, m), side);

bool hasLegalMove(Board b, int s) => _hasLegalMove(List<int>.of(b), s);

bool _hasLegalMove(Board work, int s) {
  for (int i = 0; i < 90; i++) {
    if (work[i] * s <= 0) continue;
    var found = false;
    _forEachTarget(work, i, (j) {
      if (!found && _isLegalInPlace(work, s, i, j)) found = true;
    });
    if (found) return true;
  }
  return false;
}

List<Move> legal(Board b, int s) {
  final work = List<int>.of(b);
  final out = <Move>[];
  for (int i = 0; i < 90; i++) {
    if (work[i] * s <= 0) continue;
    _forEachTarget(work, i, (j) {
      if (_isLegalInPlace(work, s, i, j)) out.add((i, j));
    });
  }
  return out;
}

int value(Board b) {
  var total = 0;
  for (int i = 0; i < 90; i++) {
    final p = b[i];
    if (p == 0) continue;
    final t = p.abs(), r = p > 0 ? 9 - i ~/ 9 : i ~/ 9;
    final base = _values[t];
    final bonus = t == 7
        ? r * 7 + (r >= 5 ? 80 : 0)
        : (t == 1 || t == 2 || t == 6)
        ? min(r, 4) * 5 - (i % 9 - 4).abs() * 4
        : 0;
    total += p > 0 ? base + bonus : -(base + bonus);
  }
  return total;
}

int _exchangeInPlace(Board b, int side, int square, int depth) {
  var best = side * value(b);
  if (depth <= 0) return best;
  final victim = b[square];
  for (int i = 0; i < 90; i++) {
    final mover = b[i];
    if (mover * side <= 0) continue;
    var hits = false;
    _forEachTarget(b, i, (to) {
      if (to == square) hits = true;
    });
    if (!hits) continue;
    b[square] = mover;
    b[i] = 0;
    if (!checked(b, side)) {
      final score = -_exchangeInPlace(b, -side, square, depth - 1);
      if (score > best) best = score;
    }
    b[i] = mover;
    b[square] = victim;
  }
  return best;
}

int exchange(Board b, int side, int square, int depth) =>
    _exchangeInPlace(List<int>.of(b), side, square, depth);

// Prefer valuable captures by cheaper attackers, then developing moves.
int _priority(Board b, Move m) {
  final victim = b[m.$2].abs();
  final mover = b[m.$1];
  if (victim != 0) return 128 * _values[victim] - _values[mover.abs()];
  final advance = (m.$1 ~/ 9 - m.$2 ~/ 9) * mover.sign;
  return advance.clamp(-1, 1) * 5 - (m.$2 % 9 - 4).abs();
}

int _searchInPlace(
  Board b,
  int side,
  int depth,
  int alpha,
  int beta,
  int capture,
) {
  if (depth == 0 && !checked(b, side)) {
    // Stalemate is a loss in Xiangqi, even on the search horizon.
    if (!_hasLegalMove(b, side)) return -50000;
    return capture < 0 ? side * value(b) : _exchangeInPlace(b, side, capture, 2);
  }
  final moves = <Move>[];
  for (int i = 0; i < 90; i++) {
    if (b[i] * side <= 0) continue;
    _forEachTarget(b, i, (j) {
      moves.add((i, j));
    });
  }
  moves.sort((a, c) => _priority(b, c).compareTo(_priority(b, a)));
  var best = -50000 - depth;
  for (final m in moves) {
    final from = m.$1, to = m.$2;
    final mover = b[from], victim = b[to];
    b[to] = mover;
    b[from] = 0;
    if (checked(b, side)) {
      b[from] = mover;
      b[to] = victim;
      continue;
    }
    final score = depth == 0
        ? side * value(b)
        : -_searchInPlace(
            b,
            -side,
            depth - 1,
            -beta,
            -alpha,
            victim == 0 ? -1 : to,
          );
    b[from] = mover;
    b[to] = victim;
    if (score > best) best = score;
    if (best > alpha) alpha = best;
    if (alpha >= beta) break;
  }
  return best;
}

int search(Board b, int side, int depth, int alpha, int beta, int capture) =>
    _searchInPlace(List<int>.of(b), side, depth, alpha, beta, capture);

List<Option> rank(Board b, int side, [int depth = 2]) =>
    _rank(b, side, depth, null);

const _tolerance = [700, 310, 110, 35, 0];

List<Option> candidateMoves(Board b, int side, int level) =>
    _rank(b, side, level >= 3 ? 3 : 2, _tolerance[level]);

List<Option> _rank(Board b, int side, int depth, int? tolerance) {
  final work = List<int>.of(b);
  final out = <Option>[];
  final moves = legal(work, side);
  if (tolerance != null) {
    moves.sort((a, c) => _priority(b, c).compareTo(_priority(b, a)));
  }
  var cutoff = -60000;
  for (final m in moves) {
    final from = m.$1, to = m.$2;
    final mover = work[from], victim = work[to];
    work[to] = mover;
    work[from] = 0;
    final score = -_searchInPlace(work, -side, depth - 1, -60000, -cutoff,
        victim == 0 ? -1 : to);
    work[from] = mover;
    work[to] = victim;
    // A fail-low is only an upper bound. Keep the inclusive threshold exact.
    if (score <= cutoff) continue;
    out.add((move: m, score: score));
    if (tolerance != null) cutoff = max(cutoff, score - tolerance - 1);
  }
  if (tolerance != null) out.removeWhere((a) => a.score <= cutoff);
  out.sort((a, c) => c.score.compareTo(a.score));
  return out;
}

List<Option> evaluate(Board board) => rank(board, 1);
Move opponent((Board, int) input) {
  final (b, l) = input;
  final random = Random();
  if (l < 2 && random.nextDouble() < (l == 0 ? 0.65 : 0.28)) {
    final moves = legal(b, -1);
    return moves[random.nextInt(moves.length)];
  }
  final pool = candidateMoves(b, -1, l);
  return pool[(pow(random.nextDouble(), l + 1) * pool.length).floor()].move;
}

String notation(Board b, Move m) {
  final (i, j) = m;
  final p = b[i];
  String num(int n) => p > 0 ? '零一二三四五六七八九'[n] : n.toString();
  String file(int k) => num(p > 0 ? 9 - k % 9 : k % 9 + 1);
  final peers = [
    for (int k = i % 9; k < 90; k += 9)
      if (b[k] == p) k,
  ];
  final pos = (p > 0 ? peers : peers.reversed.toList()).indexOf(i);
  final prefix = peers.length == 1
      ? glyph(p) + file(i)
      : (pos == 0
                ? '前'
                : pos == peers.length - 1
                ? '后'
                : peers.length == 3
                ? '中'
                : num(pos + 1)) +
            glyph(p);
  final dy = (i ~/ 9 - j ~/ 9) * p.sign;
  return prefix +
      (dy > 0
          ? '进'
          : dy < 0
          ? '退'
          : '平') +
      (i % 9 == j % 9 ? num(dy.abs()) : file(j));
}
