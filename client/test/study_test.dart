import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yijie/game.dart';
import 'package:yijie/plum.dart';
import 'package:yijie/plum_data.dart';
import 'package:yijie/lobby.dart';
import 'package:yijie/theatre.dart';
import 'package:yijie/study.dart';
import 'package:yijie/chess.dart';
import 'package:yijie/board.dart';

void main() {
  test('梅花谱八局分类、讲解与变着识别', () {
    final names = plumData.keys.toList();
    for (int i = 0; i < names.length; i++) {
      final lesson = PlumLesson(names[i]);
      expect(lesson.isRiverPatrol, i < 5, reason: names[i]);
      final main = lesson.line();
      expect(lesson.explain(main, 0), isNotEmpty);
      expect(lesson.explain(main, 7), contains(i < 5 ? '巡河车' : '过河车'));
      expect(lesson.explain(main, main.length), contains('本局读完'));
      // 校验每个主线分叉点均有提示且偏离后能识别原着与变着
      var node = lesson.root;
      for (int p = 0; p < main.length; p++) {
        if (node.children.length > 1) {
          expect(lesson.explain(main, p), isNotEmpty, reason: '${names[i]}@$p');
          final alt = node.children.keys.firstWhere((m) => m != main[p]);
          final altLine = lesson.line([...main.take(p), alt]);
          expect(lesson.divergenceIndex(altLine, p + 1), p);
          expect(lesson.explain(altLine, p + 1), contains('变着起点'));
          break;
        }
        node = node.children[main[p]]!;
      }
    }
  });
  test('回合、全局手数和中文导入', () {
    final moves = parseScore('1. 炮二平五 马8进7\n2. 馬二進三 車９平８');
    expect(moves, [(70, 67), (7, 24), (88, 69), (8, 7)]);
    expect(ply(1), '第1回合 · 黑方 · 第2手');
    expect(ply(2), '第2回合 · 红方 · 第3手');
    expect(() => parseScore('炮二平五 炮五平二'), throwsFormatException);
    final line = [
      for (final m in moves) {'m': encodeMove(m)},
    ];
    final v = aiLines('演示第2手：马8进7 馬二進三｜保护中卒\n演示第1手：車五进九｜错误', line);
    expect(v.single.moves, moves.sublist(1, 3));
    expect(v.single.reason, '保护中卒');
  });
  testWidgets('走法演示、吃子与参考对比', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          moves: const [(70, 7)],
          alt: (70, 67),
          title: '失子分析',
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 1500));
    expect(t.widget<ChessBoard>(find.byType(ChessBoard)).board[7], 6);
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.textContaining('吃掉炮'), findsOneWidget);
    await t.ensureVisible(find.text('参考走法'));
    await t.tap(find.text('参考走法'));
    await t.pump(const Duration(milliseconds: 1500));
    expect(t.widget<ChessBoard>(find.byType(ChessBoard)).board[67], 6);
    await t.pumpWidget(const SizedBox());
    expect(initial[70], 6);
  });
  testWidgets('梅花谱分支切换、嵌套分支保留与恢复主线', (t) async {
    final lesson = PlumLesson(plumData.keys.first);
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          moves: lesson.line(),
          lesson: lesson,
          title: lesson.name,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('巡河车局'), findsOneWidget);
    final forkBtn = find.text('第17手分支');
    await t.ensureVisible(forkBtn);
    await t.tap(forkBtn);
    await t.pumpAndSettle();
    expect(find.text('此步有 2 种走法：'), findsOneWidget);
    final altChip = find.widgetWithText(ChoiceChip, '变着1 · 炮三进七');
    await t.ensureVisible(altChip);
    await t.tap(altChip);
    await t.pumpAndSettle();
    expect(find.text('变着研读中'), findsOneWidget);
    // 在嵌套的第21手分支选择变着1（g10g2）
    final nestedBtn = find.text('第21手分支');
    await t.ensureVisible(nestedBtn);
    await t.tap(nestedBtn);
    await t.pumpAndSettle();
    final nestedAlt = find.widgetWithText(ChoiceChip, '变着1 · 炮三退八');
    await t.ensureVisible(nestedAlt);
    await t.tap(nestedAlt);
    await t.pumpAndSettle();
    // 回到第17手点击已选中的变着1，后续嵌套选择不应被重置
    await t.ensureVisible(forkBtn);
    await t.tap(forkBtn);
    await t.pumpAndSettle();
    await t.ensureVisible(altChip);
    await t.tap(altChip);
    await t.pumpAndSettle();
    await t.ensureVisible(nestedBtn);
    await t.tap(nestedBtn);
    await t.pumpAndSettle();
    final chip = t.widget<ChoiceChip>(nestedAlt);
    expect(chip.selected, isTrue);
    // 恢复主线后回到开局且不再显示变着标签
    final resetBtn = find.text('恢复主线');
    await t.ensureVisible(resetBtn);
    await t.tap(resetBtn);
    await t.pumpAndSettle();
    expect(find.text('变着研读中'), findsNothing);
    expect(t.widget<ChessBoard>(find.byType(ChessBoard)).board, initial);
  });
  testWidgets('续弈支持提示、异步应招、非法走法反馈、悔棋与和棋判定', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          title: '续弈测试',
          moves: const [(64, 67)],
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    final enter = find.text('从此处接着下');
    await t.ensureVisible(enter);
    await t.tap(enter);
    await t.pumpAndSettle();
    expect(find.text('你执黑 · 请行棋'), findsOneWidget);
    // 提示按钮给出参考走法
    await t.tap(find.text('提示'));
    await t.pump();
    for (var i = 0; i < 100 && find.text('思考中…').evaluate().isNotEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpAndSettle();
    expect(find.textContaining('参考走法：'), findsOneWidget);
    // 非法走法提示
    ChessBoard view() => t.widget<ChessBoard>(find.byType(ChessBoard));
    view().onTap(1);
    view().onTap(10);
    await t.pump();
    expect(find.text('此处不能这样走'), findsOneWidget);
    // 合法走黑马并等待电脑异步应招
    view().onTap(20);
    await t.pump();
    final afterBlack = play(play(initial, (64, 67)), (1, 20));
    expect(view().board, afterBlack);
    await t.pump(const Duration(milliseconds: 420));
    for (
      var i = 0;
      i < 100 && find.textContaining('电脑思考中').evaluate().isNotEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpAndSettle();
    expect(find.textContaining('电脑思考中'), findsNothing);
    expect(find.textContaining('上一手：'), findsOneWidget);
    // 悔棋回到黑方初始续弈局面
    await t.tap(find.text('悔棋'));
    await t.pumpAndSettle();
    expect(view().board, play(initial, (64, 67)));
    // 240 手判和边界
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 238,
          title: '和棋边界',
          moves: const [(64, 67)],
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    await t.ensureVisible(enter);
    await t.tap(enter);
    await t.pumpAndSettle();
    view().onTap(1);
    view().onTap(20);
    await t.pumpAndSettle();
    expect(find.textContaining('和棋 · 已达 240 手'), findsOneWidget);
  });
  testWidgets('执黑续弈自动翻转视角、手动切换与保存并复盘', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.view.physicalSize = const Size(360, 760);
    Map<String, dynamic>? saved;
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          title: '翻转与保存',
          moves: const [(64, 67)],
          onSaveReview: (r) => saved = r,
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    final enter = find.text('从此处接着下');
    await t.ensureVisible(enter);
    await t.tap(enter);
    await t.pumpAndSettle();
    // 执黑默认翻转：黑马(1)在下方，红马(88)在上方
    expect(find.text('黑方在下'), findsOneWidget);
    expect(
      t.getTopLeft(find.byKey(const ValueKey(1))).dy,
      greaterThan(t.getTopLeft(find.byKey(const ValueKey(88))).dy),
    );
    // 手动切换回红方在下
    await t.tap(find.text('黑方在下'));
    await t.pumpAndSettle();
    expect(find.text('红方在下'), findsOneWidget);
    expect(
      t.getTopLeft(find.byKey(const ValueKey(1))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey(88))).dy),
    );
    // 未落子前点击保存并复盘不会触发保存
    await t.tap(find.text('保存并复盘'));
    await t.pump();
    expect(saved, isNull);
    // 落一手黑马后可保存并生成完整复盘记录
    final board = t.widget<ChessBoard>(find.byType(ChessBoard));
    board.onTap(1);
    board.onTap(20);
    await t.pump();
    await t.tap(find.text('保存并复盘'));
    await t.pump();
    expect(saved, isNotNull);
    expect(saved!['continuation'], isTrue);
    expect(saved!['title'], '续弈 · 翻转与保存');
    expect(saved!['key'], 1);
    final line = saved!['line'] as List;
    expect(line, hasLength(2));
    expect(line[0]['m'], [64, 67]);
    expect(line[1]['m'], [1, 20]);
    for (final entry in line) {
      expect(entry['phase'], isA<int>());
      expect(entry['loss'], isA<int>());
      expect(entry['better'], isA<String>());
      expect(entry['alt'], isA<List>());
    }
    expect(t.takeException(), isNull);
  });
  testWidgets('竖屏与横屏自动切换山水背景且大厅无模糊黑边', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpWidget(const MaterialApp(home: Scene()));
    await t.pumpAndSettle();
    final portraitAsset =
        t.widget<Image>(find.byType(Image)).image as AssetImage;
    expect(portraitAsset.assetName, 'assets/mountain-tall.png');
    t.view.physicalSize = const Size(1280, 720);
    await t.pumpWidget(const MaterialApp(home: Scene()));
    await t.pumpAndSettle();
    final landscapeAsset =
        t.widget<Image>(find.byType(Image)).image as AssetImage;
    expect(landscapeAsset.assetName, 'assets/mountain.png');
    t.view.physicalSize = const Size(390, 844);
    await t.pumpWidget(
      MaterialApp(
        home: Lobby(
          hasGame: false,
          primary: () {},
          settings: () {},
          actions: [() {}, () {}, () {}, () {}],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsNothing);
    expect(t.takeException(), isNull);
  });
  test('复盘开局匹配（含左右镜像）与残局练习推荐', () async {
    // 镜像匹配：炮二平五(70,67) + 马8进7(7,24) 应匹配《梅花谱》
    final plumHit = matchPlumOpening(const [(70, 67), (7, 24)]);
    expect(plumHit, isNotNull);
    expect(plumHit!.matchedPlies, 2);
    expect(plumHit.mirrored, isTrue);
    // 顺炮开局（炮二平五 + 炮8平5）应匹配《橘中秘》
    final tanHit = matchManualOpening(const [(70, 67), (25, 22)]);
    expect(tanHit, isNotNull);
    expect(tanHit!.book, '橘中秘');
    expect(tanHit.matchedPlies, 2);
    // 非梅花谱开局（仙人指路）应匹配到对应开局课
    final courses = jsonDecode(File('courses.json').readAsStringSync()) as List;
    final openingHit = matchOpeningCourse(
      const [(56, 47), (19, 20)],
      courses,
      groups.first,
    );
    expect(openingHit, isNotNull);
    expect(courses[openingHit!.id][0], '仙人指路对卒底炮');
    // 残局推荐：优先错题，无错题时提示残局失误或按水平分选步数
    SharedPreferences.setMockInitialValues({});
    final game = Game(await SharedPreferences.getInstance(), courses);
    final rec1 = game.recommendEndgame({
      'result': '红胜',
      'line': [
        {'phase': 2, 'loss': 150},
      ],
    });
    expect(rec1.reason, contains('残局阶段有失误'));
    game.mistakes.add(22);
    final rec2 = game.recommendEndgame({'result': '黑胜', 'line': const []});
    expect(rec2.id, 22);
    expect(rec2.reason, contains('错题'));
  });
  test('本手解析涵盖作用、布局影响与后续走向', () {
    const first = (64, 67); // 炮八平五
    final afterFirst = play(initial, first);
    final a1 = analyzeStudyMove(
      before: initial,
      after: afterFirst,
      move: first,
      globalPly: 0,
      nextMoves: const [(1, 20), (82, 65)],
    );
    expect(a1.headline, contains('炮八平五'));
    expect(a1.roles.join(' '), contains('中路'));
    expect(a1.layoutImpacts.join(' '), contains('中路咽喉'));
    expect(a1.followUps.single, contains('黑「馬2进3」'));
    expect(a1.followUps.single, contains('红「馬八进七」'));
    // 吃子分析
    const cap = (70, 7); // 炮二进七吃马
    final a2 = analyzeStudyMove(
      before: initial,
      after: play(initial, cap),
      move: cap,
      globalPly: 0,
    );
    expect(a2.roles.join(' '), contains('吃掉对方「馬」'));
    expect(a2.followUps.single, contains('已到本谱末尾'));
  });
  testWidgets('棋谱演练点击按钮或落子可展开与收起本手解析', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          title: '讲解测试',
          moves: const [(64, 67), (1, 20)],
        ),
      ),
    );
    await t.pumpAndSettle();
    // 落子前讲解按钮不可用
    await t.tap(find.text('后一步'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('讲解此步'));
    await t.tap(find.text('讲解此步'));
    await t.pumpAndSettle();
    expect(find.textContaining('本手解析'), findsOneWidget);
    expect(find.text('这一步的作用'), findsOneWidget);
    expect(find.text('对后续布局的影响'), findsOneWidget);
    expect(find.textContaining('本谱随后走向：黑「馬2进3」'), findsOneWidget);
    // 直接点击棋盘上刚落定的红炮(67)可收起讲解
    t.widget<ChessBoard>(find.byType(ChessBoard)).onTap(67);
    await t.pumpAndSettle();
    expect(find.text('这一步的作用'), findsNothing);
    // 再点一次红炮(67)可重新展开讲解
    t.widget<ChessBoard>(find.byType(ChessBoard)).onTap(67);
    await t.pumpAndSettle();
    expect(find.text('这一步的作用'), findsOneWidget);
  });
}
