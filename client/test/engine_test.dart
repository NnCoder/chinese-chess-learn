import 'package:flutter_test/flutter_test.dart';
import 'package:yijie/chess.dart';

void main() {
  test('搜索边界识别困毙，双方视角一致', () {
    final board = List.filled(90, 0)
      ..[4] = -5
      ..[84] = 5
      ..[12] = 1
      ..[23] = 1;
    final trapped = play(board, (23, 14));
    expect(checked(trapped, -1), isFalse);
    expect(hasLegalMove(trapped, -1), isFalse);
    expect(search(trapped, -1, 0, -60000, 60000, -1), -50000);
    expect(rank(board, 1, 1), contains((move: (23, 14), score: 50000)));
  });

  test('根节点剪枝保留完整搜索范围内的所有着法、同分和精确评分', () {
    for (final (board, side) in [(initial, 1), (play(initial, (70, 67)), -1)]) {
      final original = List.of(board);
      final shallow = rank(board, side);
      final deep = rank(board, side, 3);
      const margins = [700, 310, 110, 35, 0];
      for (var level = 0; level < margins.length; level++) {
        final all = level >= 3 ? deep : shallow;
        final expected = all.where((o) => o.score >= all.first.score - margins[level]);
        final actual = candidateMoves(board, side, level);
        expect(actual, unorderedEquals(expected));
        expect(actual.first.score, all.first.score);
      }
      expect(board, original);
    }
  });
}
