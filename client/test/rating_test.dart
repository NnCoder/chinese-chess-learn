import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yijie/game.dart';
import 'package:yijie/rating.dart';
import 'package:yijie/records.dart';

void main() {
  test('十八级连续覆盖所有水平分，正确跨越学9和业1', () {
    expect(ChessRating(20).name, '学1');
    expect(ChessRating(55).name, '学9');
    expect(ChessRating(55).next!.name, '业1');
    expect(ChessRating(56).name, '业1');
    expect(ChessRating(100).name, '业9');
    expect(ChessRating(100).next, isNull);
    for (final (index, floor) in ChessRating.thresholds.indexed) {
      expect(ChessRating(floor).index, index);
      if (floor > 0) expect(ChessRating(floor - 1).index, index - 1);
    }
  });

  final record = <String, dynamic>{
    'mode': 2,
    'before': 55,
    'after': 56,
    'line': [
      for (final loss in [0, 100, 40, 60]) ...[
        {'phase': 1, 'loss': loss},
        {'phase': 1, 'loss': 900},
      ],
    ],
  };

  test('最近十局只分析红方，跳过同屏、续弈和短局', () {
    final report = RatingReport([
      {...record, 'mode': 3, 'after': 0},
      {...record, 'continuation': true, 'after': 0},
      {...record, 'line': [], 'after': 0},
      ...List.filled(11, record),
    ]);
    expect(report.games, 10);
    expect(report.change, 10);
    expect(report.overall.moves, 40);
    expect(report.phases[1].average, 50);
    expect(report.phases[1].errors, 10);
    expect(report.advice, contains('中局'));
    expect(report.radar, [null, 67, null, 25, 75, 100]);
    expect(RatingReport([record]).radar.last, isNull);
  });

  testWidgets('小屏可查看棋力、下一等级及分数线', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = Game(await SharedPreferences.getInstance(), [])
      ..score = 55
      ..history.add(record);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: RatingButton(game))),
    );
    await tester.tap(find.text('学9'));
    await tester.pumpAndSettle();
    expect(find.text('距 业1 还差 1 分'), findsOneWidget);
    final details = find.text('查看等级分数线');
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('业9  96 分'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
