import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yijie/chess.dart';
import 'package:yijie/board.dart';

Widget scene(Board b, {int? select, Move? last, bool reduce = false}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 360,
            child: ChessBoard(b, select, last, (_) {}),
          ),
        ),
      ),
    );

void main() {
  testWidgets('选子抬起，提示不触发移动，吃子落定后移除动画层', (t) async {
    const m = (70, 7);
    await t.pumpWidget(scene(initial));
    await t.pumpWidget(scene(initial, select: 70, last: m));
    await t.pumpAndSettle();
    final lifted = t.widget<Transform>(find.byKey(const ValueKey('lift-70')));
    expect(lifted.transform.getTranslation().y, isNegative);
    final moving = find.byKey(const ValueKey('moving'));
    expect(moving, findsNothing);
    await t.pumpWidget(scene(play(initial, m), last: m));
    final start = t.getCenter(moving);
    expect(find.byKey(const ValueKey('capture')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 115));
    expect(t.getCenter(moving).dy, lessThan(start.dy));
    await t.pump(const Duration(milliseconds: 130));
    expect(find.byKey(const ValueKey('landing')), findsOneWidget);
    expect(find.byKey(const ValueKey('capture')), findsNothing);
    await t.pumpAndSettle();
    expect(moving, findsNothing);
    expect(find.byKey(const ValueKey('lift-7')), findsOneWidget);
  });
  testWidgets('中途撤回与减少动态效果', (t) async {
    const m = (88, 69);
    await t.pumpWidget(scene(initial));
    await t.pumpWidget(scene(play(initial, m), last: m));
    await t.pump(const Duration(milliseconds: 75));
    await t.pumpWidget(scene(initial));
    expect(find.byKey(const ValueKey('moving')), findsNothing);
    await t.pumpWidget(scene(play(initial, m), last: m, reduce: true));
    expect(find.byKey(const ValueKey('moving')), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('连续多步走棋与吃子每一步均触发飞行动画', (t) async {
    Board b = initial;
    final moves = <Move>[(70, 67), (7, 24), (88, 69), (19, 82)];
    await t.pumpWidget(scene(b));
    for (final m in moves) {
      final isCapture = b[m.$2] != 0;
      b = play(b, m);
      await t.pumpWidget(scene(b, last: m));
      final moving = find.byKey(const ValueKey('moving'));
      expect(moving, findsOneWidget, reason: 'move $m should animate');
      if (isCapture) {
        expect(find.byKey(const ValueKey('capture')), findsOneWidget);
      }
      final start = t.getCenter(moving);
      await t.pump(const Duration(milliseconds: 110));
      expect(moving, findsOneWidget, reason: 'move $m mid-flight');
      expect(t.getCenter(moving), isNot(equals(start)));
      await t.pumpAndSettle();
      expect(moving, findsNothing);
    }
  });
}
