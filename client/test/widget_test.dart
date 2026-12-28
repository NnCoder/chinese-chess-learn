import 'package:yijie/plum.dart';
import 'package:yijie/plum_data.dart';
import 'package:yijie/tangerine_data.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:yijie/chess.dart';

void main() {
  test('梅花谱首局第17手切换变着并恢复主线', () {
    final l = PlumLesson(plumData.keys.first);
    final main = l.line();
    var node = l.root;
    for (final m in main.take(16)) {
      node = node.children[m]!;
    }
    expect(node.children.keys, containsAll([(42, 38), (69, 6)]));
    final other = l.line([...main.take(16), (69, 6)]);
    expect(other[16], (69, 6));
    expect(l.line()[16], (42, 38));
  });
  test('梅花谱八局主线和全部变着逐手合法', () {
    expect(plumData.length, 8);
    expect(PlumLesson(plumData.keys.first).line().length, 38);
    int leaves = 0;
    void visit(PlumNode node, Board b, int side) {
      if (node.children.isEmpty) leaves++;
      for (final e in node.children.entries) {
        expect(legal(b, side), contains(e.key));
        visit(e.value, play(b, e.key), -side);
      }
    }

    for (final name in plumData.keys) {
      visit(PlumLesson(name).root, initial, 1);
    }
    expect(leaves, 142);
  });
  test('橘中秘得先二十局主线和全部变着逐手合法', () {
    expect(tangerineData.length, 20);
    int leaves = 0;
    void visit(PlumNode node, Board b, int side) {
      if (node.children.isEmpty) leaves++;
      for (final e in node.children.entries) {
        expect(legal(b, side), contains(e.key));
        visit(e.value, play(b, e.key), -side);
      }
    }

    for (final name in tangerineData.keys) {
      final lesson = PlumLesson(name, book: '橘中秘', data: tangerineData);
      expect(lesson.explain(lesson.mainLine, 0), contains('橘中秘'));
      visit(lesson.root, initial, 1);
    }
    expect(leaves, 222);
  });
  test('60 局实战每手合法', () {
    final games = jsonDecode(File('games.json').readAsStringSync()) as List;
    expect(games, hasLength(60));
    for (final game in games) {
      var b = initial;
      int side = 1;
      for (final item in game['line']) {
        final move = decodeMove(item);
        expect(legal(b, side), contains(move));
        b = play(b, move);
        side = -side;
      }
    }
  });

  test('开局合法着法与将帅照面', () {
    final first = legal(initial, 1);
    expect(first.length, 44);
    expect(
      first.fold<int>(0, (n, m) => n + legal(play(initial, m), -1).length),
      1920,
    );
    expect(
      checked(
        List.filled(90, 0)
          ..[4] = -5
          ..[85] = 5,
        1,
      ),
      true,
    );
    expect(notation(initial, (70, 67)), '炮二平五');
  });
  test('全部课程可走通', () {
    final courses = jsonDecode(File('courses.json').readAsStringSync()) as List;
    expect(courses.length, 321);
    for (final c in courses) {
      if (c[2] is List) {
        expect(c[2].length * 2, c.length - 3, reason: c[0]);
      }
      var b = List<int>.from(c[3]);
      for (int i = 4; i < c.length; i++) {
        if (courses.indexOf(c) >= 34 && i.isOdd) {
          expect(checked(b, -1), isTrue);
          expect(legal(b, -1).length, 1);
        }
        final m = decodeMove(c[i]);
        expect(legal(b, i.isEven ? 1 : -1), contains(m), reason: c[0]);
        b = play(b, m);
      }
      if (courses.indexOf(c) >= 34 || c[0].contains('连将杀')) {
        expect(checked(b, -1), isTrue);
        expect(legal(b, -1), isEmpty);
      }
      if (c[0].endsWith('杀') || c[0] == '双车错杀法') expect(legal(b, -1), isEmpty);
    }
  });
}
