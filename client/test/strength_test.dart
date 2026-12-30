import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yijie/chess.dart';
import 'package:yijie/game.dart';
import 'package:yijie/pikafish.dart';
import 'package:yijie/strength_report.dart';

void main() {
  final line = [
    for (final m in [
      (70, 67),
      (7, 24),
      (82, 65),
      (1, 20),
      (56, 47),
      (33, 42),
      (88, 69),
    ])
      {
        'm': encodeMove(m),
        'phase': 0,
        'loss': 100,
        'text': '实战',
        'better': '推荐',
        'alt': encodeMove(m),
      },
  ];
  test('复核换算黑方视角，最佳着零损，取消不留半份报告', () async {
    Future<PikafishLine?> engine(
      Board board,
      List<Move> history,
      int level,
    ) async {
      final i = history.length;
      return PikafishLine(
        [i == 0 ? (82, 65) : decodeMove(line[i]['m'] as List)],
        10,
        '',
        i.isEven ? 150 : -40,
      );
    }

    final result = await verifyGame(line, (_) => true, analyze: engine);
    expect(result!.map((m) => m['loss']), [110, 0, 0, 0]);
    expect(await verifyGame(line, (n) => n < 1, analyze: engine), isNull);
    expect(
      await verifyGame(line, (_) => true, analyze: (a, b, c) async => null),
      isNull,
    );
  });
  test('点评只取复核失误，回合与原谱对应，兼容旧缓存', () {
    final payload = strengthRequest({
      'line': line,
      'verifiedTurns': [
        for (final n in [0, 110, 350, 70])
          {
            'loss': n,
            'alt': [70, 67],
          },
      ],
    });
    expect(payload['key'], 4);
    final points = payload['verified']['points'] as List;
    expect(points.map((p) => p['index']), [4, 2]);
    expect(points.first['pv'], [
      [70, 67],
    ]);
  });
  testWidgets('小屏切换两种报告并展开全部着法', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = Game(await SharedPreferences.getInstance(), []);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StrengthReport(game, {
            'line': line,
            'verifiedTurns': List.filled(4, {'loss': 0}),
          }),
        ),
      ),
    );
    expect(find.textContaining('失误及大漏共 0'), findsOneWidget);
    expect(find.text('六维棋力 · 满分 100'), findsOneWidget);
    expect(find.text('生成 DeepSeek 点评'), findsOneWidget);
    await tester.tap(find.text('查看本地分析'));
    await tester.pumpAndSettle();
    expect(find.textContaining('失误及大漏共 4'), findsOneWidget);
    final expand = find.text('查看全部着法');
    await tester.ensureVisible(expand);
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(find.textContaining('第4回合'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
