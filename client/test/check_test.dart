import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yijie/board.dart';
import 'package:yijie/chess.dart';

void main() {
  testWidgets('红黑被将军均高亮，解将后消失，将死不重复提示', (tester) async {
    Future<void> show(Board b) async {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: ChessBoard(b, null, null, (_) {}))),
      );
      await tester.pumpAndSettle();
    }

    final b = List.filled(90, 0)
      ..[4] = -5
      ..[85] = 5
      ..[49] = 7
      ..[13] = 1;
    await show(b);
    expect(find.byKey(const ValueKey('check-4')), findsOneWidget);
    await show(play(b, (4, 3)));
    expect(find.byKey(const ValueKey('check-4')), findsNothing);
    await show(b.reversed.map((p) => -p).toList());
    expect(find.byKey(const ValueKey('check-85')), findsOneWidget);
    b[12] = 1;
    b[14] = 1;
    expect(legal(b, -1), isEmpty);
    await show(b);
    expect(find.byKey(const ValueKey('check-4')), findsNothing);
  });
}
