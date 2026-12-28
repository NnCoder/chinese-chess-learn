import 'package:yijie/study.dart';
import 'package:yijie/theatre.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yijie/game.dart';
import 'package:yijie/chess.dart';
import 'package:yijie/main.dart';
import 'package:yijie/board.dart';
import 'package:yijie/narration.dart';

void main() {
  late Game game;
  testWidgets('棋谱走完红方第一手后执黑续弈，返回不改原谱', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: StudyPage(
          start: initial,
          offset: 0,
          title: '试谱',
          moves: const [(64, 67)],
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    final button = find.text('从此处接着下');
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.text('你执黑 · 请行棋'), findsOneWidget);
    ChessBoard view() => t.widget<ChessBoard>(find.byType(ChessBoard));
    view().onTap(1);
    view().onTap(20);
    await t.pump();
    expect(view().board[20], -2);
    await t.tap(find.text('返回棋谱'));
    await t.pumpAndSettle();
    expect(view().board, play(initial, (64, 67)));
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    game = Game(
      await SharedPreferences.getInstance(),
      jsonDecode(File('courses.json').readAsStringSync()),
    );
  });
  test('同屏双方轮流走、奇数手续局、单步悔棋与独立评分', () async {
    game.start(3, 0);
    await game.move((70, 67));
    expect(game.turn, -1);
    expect(game.log, hasLength(1));
    final restored = Game(game.prefs, game.courses);
    await restored.reply();
    expect(restored.turn, -1);
    await restored.move((88, 69));
    expect(restored.log, hasLength(1));
    await restored.move((7, 24));
    expect(restored.turn, 1);
    restored.undo();
    expect(restored.turn, -1);
    expect(restored.board, game.board);
    for (final m in <Move>[
      (7, 24),
      (88, 69),
      (1, 20),
      (89, 88),
      (8, 7),
      (82, 65),
      (29, 38),
    ]) {
      await restored.move(m);
    }
    expect(restored.log, hasLength(8));
    final rating = restored.score;
    restored.finish('红胜');
    expect(restored.history.first['mode'], 3);
    expect(restored.score, rating);
  });
  testWidgets('同屏首页开局并交给黑方', (t) async {
    await t.pumpWidget(Yijie(game));
    await t.pumpAndSettle();
    await t.tap(find.text('同屏对局'));
    await t.pumpAndSettle();
    expect(find.text('红方行棋'), findsOneWidget);
    game.add(
      (70, 67),
      {
        'phase': 0,
        'loss': 0,
        'better': '炮二平五',
        'alt': [70, 67],
      },
    );
    game.save();
    await t.pumpAndSettle();
    expect(find.text('黑方行棋'), findsOneWidget);
    final rect = t.getRect(find.byType(ChessBoard));
    for (final i in [7, 24]) {
      await t.tapAt(
        rect.topLeft +
            Offset(
              rect.width * (i % 9 + .5) / 9,
              rect.height * (i ~/ 9 + .5) / 10,
            ),
      );
      await t.pumpAndSettle();
    }
    expect(game.log, hasLength(2));
    expect(find.text('红方行棋'), findsOneWidget);
  });
  test('开局课程逐回合讲解和推荐', () {
    expect(groups.first.length, 9);
    for (final id in groups.first) {
      final course = game.courses[id] as List;
      expect(game.exercise(0), id);
      expect(course[2], isA<List>());
      expect(course[2].length, (course.length - 3) ~/ 2);
      game.done.add(id);
    }
  });

  test('长段落分段保留完整棋谱', () {
    final prefix = List.filled(99, '棋').join();
    final parts = speechSegments('$prefix車二平五，馬8進7。').toList();
    expect(parts.first, '$prefix車二平五');
    expect(parts.last, '，馬8進7。');
  });

  test('关键步讲解区分失子风险和参考着法', () {
    final move = <String, dynamic>{
      'text': '车一进一',
      'better': '炮二平五',
      'loss': 120,
      'phase': 0,
    };
    final record = <String, dynamic>{
      'key': 0,
      'line': [move],
    };
    expect(reviewSummary(record), contains('失子风险'));
    expect(reviewSummary(record), contains('炮二平五'));
    expect(spokenChess(reviewSummary(record)), contains('居一进一'));
    move['better'] = move['text'];
    move['loss'] = 0;
    expect(reviewSummary(record), contains('与参考走法一致'));
  });

  test('实战应招、续局与复盘', () async {
    await game.move((70, 67));
    expect(game.log.length, 2);
    final resumed = Game(game.prefs, game.courses);
    expect(resumed.board, game.board);
    resumed.undo();
    expect(resumed.board, initial);
    game.finish('黑胜');
    expect(game.history.single['key'], 0);
    expect(game.log, isEmpty);
    await game.move((88, 69));
    game.finish('黑胜');
    expect(game.matched, 0);
  });
  test('指导棋参考自选难度练习，排除同屏并按四回合调级', () {
    game.score = 40;
    game.history.add({
      'mode': 2,
      'result': '红胜',
      'line': List.generate(8, (_) => {'loss': 10}),
    });
    game.history.insert(0, {
      'mode': 3,
      'result': '黑胜',
      'line': List.generate(12, (_) => {'loss': 200}),
    });
    game.start(1, 0);
    expect(game.difficulty, 3);
    game.log.addAll(List.generate(3, (_) => {'loss': 200}));
    expect(game.lessonLevel, 3);
    game.log.add({'loss': 150});
    expect(game.lessonLevel, 2);
    game.log.addAll(List.generate(4, (_) => {'loss': 10}));
    expect(game.lessonLevel, 3);
  });
  testWidgets('AI 长考与点评使用正确回合，悔棋后清除', (t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await game.prefs.setBool('coachVoice', false);
    game.start(1, 0);
    Widget view() => MaterialApp(
      home: Scaffold(
        body: MatchTable(
          game,
          const SizedBox.square(dimension: 200),
          const SizedBox(),
          '',
          () {},
        ),
      ),
    );
    await t.pumpWidget(view());
    for (int i = 0; i < 34; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.textContaining('长考提示'), findsNothing);
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('第1回合 · 长考提示'), findsOneWidget);
    game.add((70, 67), {'loss': 0});
    game.add((7, 24), {'comment': '注意中路。'});
    await t.pumpWidget(view());
    expect(find.textContaining('第1回合 · 棋师点评'), findsOneWidget);
    for (int i = 0; i < 35; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.textContaining('第2回合 · 长考提示'), findsOneWidget);
    game.undo();
    await t.pumpWidget(view());
    expect(find.textContaining('长考提示'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('快速应招与黑方吃子各触发一次落子声，悔棋不响', (t) async {
    final hits = <(int, bool)>[];
    Board b = initial;
    Future<void> draw(Move? m) async {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: ChessBoard(
              b,
              null,
              m,
              (_) {},
              onImpact: (side, take) => hits.add((side, take)),
            ),
          ),
        ),
      );
    }

    await draw(null);
    for (final m in <Move>[(70, 67), (7, 24), (54, 45), (19, 82)]) {
      b = play(b, m);
      await draw(m);
      await t.pump(const Duration(milliseconds: 110));
    }
    await t.pumpAndSettle();
    expect(hits, [(1, false), (-1, false), (1, false), (-1, true)]);
    b = initial;
    await draw(null);
    await t.pumpAndSettle();
    expect(hits.length, 4);
  });
  test('评估前先更新棋盘，撤销后忽略旧结果', () async {
    game.start(3, 0);
    final task = game.move((70, 67));
    expect(game.board, play(initial, (70, 67)));
    game.undo();
    await task;
    expect(game.board, initial);
    expect(game.log, isEmpty);
  });
  test('五档电脑应招合法', () {
    final b = play(initial, (70, 67));
    for (int i = 0; i < 5; i++) {
      expect(legal(b, -1), contains(opponent((b, i))));
    }
  });
  testWidgets('本地练习内容保持在卷轴内侧', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Yijie(game));
    await t.tap(find.text('本地练习'));
    for (final size in const [
      Size(390, 844),
      Size(800, 600),
      Size(1280, 720),
      Size(1920, 1080),
    ]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      final paper = t.getRect(find.byType(ScrollPaper));
      final safe = paper.width * 17 / 319 + 10;
      for (final item
          in find
              .descendant(
                of: find.byType(ScrollPaper),
                matching: find.byType(InkWell),
              )
              .evaluate()) {
        final r = t.getRect(find.byWidget(item.widget));
        expect(r.left, greaterThanOrEqualTo(paper.left + safe));
        expect(r.right, lessThanOrEqualTo(paper.right - safe));
        expect(r.top, greaterThanOrEqualTo(paper.top + 34));
        expect(r.bottom, lessThanOrEqualTo(paper.bottom - 34));
      }
    }
  });
  testWidgets('历史对局翻页、收藏、筛选及返回', (t) async {
    t.view.physicalSize = const Size(1280, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    for (int i = 0; i < 6; i++) {
      game.start(2, 2);
      game.add(
        (70, 67),
        {
          'phase': 0,
          'loss': 120,
          'better': '馬二进三',
          'alt': [88, 69],
        },
      );
      game.finish('红胜');
    }
    await t.pumpWidget(Yijie(game));
    Future<void> hit(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await hit(find.text('对局复盘'));
    expect(find.text('开始复盘'), findsNWidgets(5));
    await hit(find.text('下一页'));
    await hit(find.byTooltip('收藏'));
    expect(Game(game.prefs, game.courses).history.last['favorite'], true);
    await hit(find.text('开始复盘'));
    await hit(find.text('返回'));
    expect(find.text('开始复盘'), findsOneWidget);
    await hit(find.text('收藏棋谱'));
    await hit(find.byTooltip('取消收藏'));
    expect(find.text('暂无符合条件的对局'), findsOneWidget);
  });
  testWidgets('残局列表滚动到底时卷轴固定且最后一题位于纸面内', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Yijie(game));
    await t.tap(find.text('残局练习'));
    for (final size in const [
      Size(1280, 720),
      Size(800, 600),
      Size(390, 844),
    ]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      final paper = find.byType(ScrollPaper).last;
      final bounds = t.getRect(paper);
      expect(bounds.bottom, lessThanOrEqualTo(size.height));
      await t.scrollUntilVisible(
        find.text(game.courses[game.puzzleIds.last][0]),
        900,
        maxScrolls: 60,
        scrollable: find
            .descendant(of: paper, matching: find.byType(Scrollable))
            .first,
      );
      await t.pumpAndSettle();
      expect(t.getRect(paper), bounds);
      final last = t.getRect(
        find
            .ancestor(
              of: find.text(game.courses[game.puzzleIds.last][0]),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(last.bottom, lessThanOrEqualTo(bounds.bottom - 34));
      expect(last.left, greaterThan(bounds.left + bounds.width * 17 / 319));
      expect(last.right, lessThan(bounds.right - bounds.width * 17 / 319));
    }
  });
  testWidgets('残局允许偏离棋谱，步数用完失败，重试后按实际将死过关', (t) async {
    await t.pumpWidget(Yijie(game));
    Future<void> press(String label) async {
      await t.ensureVisible(find.text(label));
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    await press('残局练习');
    await press('二步杀');
    await press('二步连将杀 · 车马回锋');
    Board board() => t.widget<ChessBoard>(find.byType(ChessBoard)).board;
    Future<void> make(Move m) async {
      for (final i in [m.$1, m.$2]) {
        t.widget<ChessBoard>(find.byType(ChessBoard)).onTap(i);
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
    }

    final start = board();
    expect(find.text('提示'), findsNothing);
    await make((30, 29));
    expect(board()[29], 1);
    expect(find.text('已走 1 / 2 步'), findsOneWidget);
    await make(
      legal(
        board(),
        1,
      ).firstWhere((m) => legal(play(board(), m), -1).isNotEmpty),
    );
    expect(find.textContaining('挑战失败'), findsWidgets);
    expect(game.done.contains(22), false);
    expect(game.puzzles(2, "错题重练"), contains(22));
    await press('重新挑战');
    expect(board(), start);
    await make((30, 3));
    await make((10, 21));
    expect(game.done.contains(22), true);
    expect(game.mistakes, isNot(contains(22)));
    expect(find.text('下一题'), findsOneWidget);
  });
  testWidgets('课程先走红棋再应招，退出后取消待执行的黑棋', (t) async {
    t.view.physicalSize = const Size(390, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Yijie(game));
    Future<void> beginLesson() async {
      await t.tap(find.text('本地练习'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('学棋'));
      await t.tap(find.text('学棋'));
      await t.pumpAndSettle();
      final lesson = find.text('中炮对屏风马');
      await t.ensureVisible(lesson);
      await t.tap(lesson);
      await t.pumpAndSettle();
      final rect = t.getRect(find.byType(ChessBoard));
      for (final x in [7, 4]) {
        await t.tapAt(
          rect.topLeft + Offset(rect.width * (x + .5) / 9, rect.height * .75),
        );
        await t.pump();
      }
      expect(t.widget<ChessBoard>(find.byType(ChessBoard)).last, (70, 67));
    }

    await beginLesson();
    await t.pump(const Duration(milliseconds: 370));
    expect(t.widget<ChessBoard>(find.byType(ChessBoard)).last, (7, 24));
    expect(find.text('第 2 回合'), findsOneWidget);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('主界面'));
    await t.pumpAndSettle();
    await beginLesson();
    await t.tap(find.byTooltip('主界面'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(find.byType(ChessBoard), findsNothing);
    expect(game.board, initial);
    expect(t.takeException(), isNull);
  });
  testWidgets('四个模式、独立棋盘与结束复盘', (t) async {
    await t.pumpWidget(Yijie(game));
    Future<void> press(String label) async {
      await t.ensureVisible(find.text(label));
      await t.ensureVisible(find.text(label));
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    for (final label in ['本地练习', 'AI 对练', '对局复盘', '残局练习', '棋谱练习']) {
      expect(find.text(label), findsOneWidget);
    }
    await press('棋谱练习');
    expect(find.text('梅花谱 · 屏风马八局'), findsOneWidget);
    expect(find.text('橘中秘 · 得先二十局'), findsOneWidget);
    expect(find.text('实战棋谱 · WXF 精选'), findsOneWidget);
    expect(find.text('重炮杀'), findsNothing);
    await t.tap(find.byTooltip('主界面'));
    await t.pumpAndSettle();
    await press('残局练习');
    expect(find.text('重炮杀'), findsOneWidget);
    expect(find.text('梅花谱 · 屏风马八局'), findsNothing);
    expect(find.text('中炮对屏风马'), findsNothing);
    await t.tap(find.byTooltip('主界面'));
    await t.pumpAndSettle();
    await press('本地练习');
    await press('开始对弈');
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    for (final label in ['棋谱', '本局棋谱', '学棋', '在线复盘', '朗读关键步']) {
      expect(find.text(label), findsNothing);
    }
    game.add(
      (70, 67),
      {
        'phase': 0,
        'loss': 0,
        'better': '炮二平五',
        'alt': [70, 67],
      },
    );
    game.add((7, 24), {});
    game.save();
    await t.pumpAndSettle();
    await press('结束对弈');
    await press('继续下棋');
    expect(game.history, isEmpty);
    await press('结束对弈');
    await press('结束并复盘');
    expect(game.history, hasLength(1));
    expect(find.text('朗读关键步'), findsOneWidget);
    expect(find.text('棋谱'), findsOneWidget);
    final original = jsonEncode(game.history.single);
    Board current() => t.widget<ChessBoard>(find.byType(ChessBoard)).board;
    await t.ensureVisible(find.byTooltip('跳到终局'));
    await t.tap(find.byTooltip('跳到终局'));
    await t.pumpAndSettle();
    final afterTwo = current();
    await press('原局重试');
    expect(current(), afterTwo);
    expect(find.textContaining('你执红'), findsOneWidget);
    await press('返回复盘');
    await t.ensureVisible(find.byTooltip('上一步'));
    await t.tap(find.byTooltip('上一步'));
    await t.pumpAndSettle();
    final afterOne = current();
    await press('原局重试');
    expect(find.textContaining('你执黑'), findsOneWidget);
    for (final square in [1, 20]) {
      await t.ensureVisible(find.byKey(ValueKey(square)));
      await t.tap(find.byKey(ValueKey(square)));
      await t.pump();
    }
    expect(current(), play(afterOne, (1, 20)));
    await t.pump(const Duration(milliseconds: 380));
    final blackMove = play(afterOne, (1, 20));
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
    expect(
      legal(blackMove, 1).map((m) => play(blackMove, m)),
      contains(equals(current())),
    );
    await press('悔棋');
    expect(current(), afterOne);
    await press('返回复盘');
    expect(current(), afterOne);
    expect(jsonEncode(game.history.single), original);
  });
  for (final action in ['下一盘', '开始复盘']) {
    testWidgets('将死停留后选择 $action', (t) async {
      await t.pumpWidget(Yijie(game));
      for (final label in ['本地练习', '开始对弈']) {
        await t.ensureVisible(find.text(label));
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      final course = game.courses[9];
      game.board = List<int>.from(course[3]);
      final move = decodeMove(course[4]);
      game.add(move, {'phase': 2, 'loss': 0, 'better': '车进', 'alt': course[4]});
      final last = game.board;
      final ended = game.terminal(-1, Duration.zero);
      await t.pump(const Duration(milliseconds: 5));
      expect(await ended, isTrue);
      await t.pumpAndSettle();
      expect(t.widget<ChessBoard>(find.byType(ChessBoard)).board, last);
      expect(find.text('将死 · 红胜'), findsOneWidget);
      expect(find.text('在线复盘'), findsNothing);
      await t.tap(find.text(action));
      await t.pumpAndSettle();
      expect(game.history, hasLength(1));
      expect(game.completed, isNull);
      if (action == '下一盘') {
        expect(game.board, initial);
        expect(find.text('结束对弈'), findsOneWidget);
      } else {
        expect(find.text('在线复盘'), findsOneWidget);
      }
    });
  }
  for (final size in [const Size(360, 760), const Size(1280, 860)]) {
    testWidgets('布局与练习 $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Yijie(game));
      expect(find.byType(ChessBoard), findsNothing);
      await t.tap(find.text('本地练习'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('学棋'));
      await t.tap(find.text('学棋'));
      await t.pumpAndSettle();
      await t.tap(find.text('兵卒过河'));
      await t.pumpAndSettle();
      final rect = t.getRect(find.byType(ChessBoard));
      for (final y in [6, 5]) {
        await t.tapAt(
          rect.topLeft + Offset(rect.width / 2, rect.height * (y + .5) / 10),
        );
        await t.pumpAndSettle();
      }
      expect(game.done, contains(0));
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('对弈与复盘棋盘尺寸统一且无溢出', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    for (final size in [
      const Size(769, 806),
      const Size(800, 800),
      const Size(810, 600),
      const Size(1280, 720),
      const Size(1440, 900),
    ]) {
      t.view.physicalSize = size;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MatchTable(
              game,
              ChessBoard(initial, null, null, (_) {}),
              const SizedBox(height: 48),
              '',
              () {},
            ),
          ),
        ),
      );
      final playWidth = t.getRect(find.byType(ChessBoard)).width;
      expect(t.takeException(), isNull, reason: 'MatchTable $size');

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewRoom(
              Timber(ChessBoard(initial, null, null, (_) {})),
              const Text('复盘正文'),
              () {},
              () {},
              () {},
              controls: const SizedBox(height: 84),
            ),
          ),
        ),
      );
      final reviewWidth = t.getRect(find.byType(ChessBoard)).width;
      expect(t.takeException(), isNull, reason: 'ReviewRoom $size');
      expect(
        reviewWidth,
        closeTo(playWidth, 1.0),
        reason: 'Viewport $size: play=$playWidth review=$reviewWidth',
      );
    }
    // 移动端与窄横屏也确保无溢出且不骤然放大
    for (final size in [const Size(390, 844), const Size(1024, 768)]) {
      t.view.physicalSize = size;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MatchTable(
              game,
              ChessBoard(initial, null, null, (_) {}),
              const SizedBox(height: 48),
              '',
              () {},
            ),
          ),
        ),
      );
      final playWidth = t.getRect(find.byType(ChessBoard)).width;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewRoom(
              Timber(ChessBoard(initial, null, null, (_) {})),
              const Text('复盘正文'),
              () {},
              () {},
              () {},
              controls: const SizedBox(height: 84),
            ),
          ),
        ),
      );
      final reviewWidth = t.getRect(find.byType(ChessBoard)).width;
      expect(t.takeException(), isNull, reason: 'ReviewRoom $size');
      expect(reviewWidth, lessThanOrEqualTo(playWidth + 1.0));
    }
  });
}
