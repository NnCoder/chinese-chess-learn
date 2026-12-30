import 'puzzles.dart';
import 'records.dart';
import 'strength_report.dart';
import 'rating.dart';
import 'pikafish.dart';
import 'sounds.dart';
import 'dart:async';
import 'theatre.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'board.dart';
import 'chess.dart';
import 'game.dart';
import 'deepseek.dart';
import 'settings.dart';
import 'narration.dart';
import 'study.dart';
import 'plum.dart';
import 'tangerine_data.dart';
import 'scenery.dart';
import 'lobby.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeepSeek.restore();
  final prefs = await SharedPreferences.getInstance();
  menuMusicEnabled.value = prefs.getBool('menuMusic') ?? true;
  musicEnabled = prefs.getBool('matchMusic') ?? true;
  final game = Game(
    prefs,
    jsonDecode(await rootBundle.loadString('courses.json')),
  );
  runApp(Yijie(game));
}

class Yijie extends StatelessWidget {
  const Yijie(this.game, {super.key});
  final Game game;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '弈阶 · 中国象棋',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        secondary: red,
        surface: const Color(0xfffffaf0),
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: walnut,
        displayColor: walnut,
        fontFamilyFallback: kChessFontFallback,
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: walnut,
          borderRadius: BorderRadius.all(Radius.circular(6)),
          border: Border.fromBorderSide(BorderSide(color: gold)),
        ),
        textStyle: TextStyle(color: ivory, fontSize: 13),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xfff6eed8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xffb79362)),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(const Color(0x88754b25)),
        radius: const Radius.circular(6),
        thickness: WidgetStateProperty.all(6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xddfff7e6),
        selectedColor: const Color(0xffffe2a8),
        side: const BorderSide(color: Color(0x889c794c)),
        labelStyle: const TextStyle(color: walnut),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: walnut,
        contentTextStyle: TextStyle(color: ivory, fontSize: 16),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: gold),
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      fontFamilyFallback: kChessFontFallback,
    ),
    home: Desk(game),
  );
}

class Desk extends StatefulWidget {
  const Desk(this.g, {super.key});
  final Game g;
  @override
  State<Desk> createState() => _DeskState();
}

enum Screen { home, local, play, courses, endings, manuals, history }

class _DeskState extends State<Desk> {
  Game get g => widget.g;
  Screen page = Screen.home;
  final music = BackgroundMusic();
  void updateMusic() {
    final menu = page == Screen.home || page == Screen.local;
    final playing = page == Screen.play && g.completed == null;
    music.setLevel(
      menu && menuMusicEnabled.value
          ? 0.22
          : playing && musicEnabled
          ? 0.14
          : 0,
    );
  }

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    for (final path in const [
      'assets/atlas.png',
      'assets/mountain.png',
      'assets/mountain-tall.png',
      'assets/practice-paper.png',
      'assets/practice-lake.png',
      'assets/practice-pair.png',
      'assets/practice-coach.png',
      'assets/players.png',
      'assets/ink-landscape.png',
      'assets/plum-table.png',
    ]) {
      precacheImage(AssetImage(path), context).ignore();
    }
  }

  @override
  void initState() {
    super.initState();
    g.addListener(updateMusic);
    menuMusicEnabled.addListener(updateMusic);
    updateMusic();
  }

  int step = 0;
  int? lesson, selected;
  bool get puzzle => g.isPuzzle(lesson);
  bool? puzzleWon;
  bool onLine = true;

  void puzzleMove(Board board, Move move, List c) {
    onLine = onLine && move == decodeMove(c[step]);
    mark = move;
    final after = play(board, move);
    practice = after;
    step++;
    final replies = legal(after, -1);
    if (replies.isEmpty || step >= c.length) {
      puzzleWon = replies.isEmpty && checked(after, -1);
      if (puzzleWon!) {
        message = '将死 · 挑战完成';
        g.done.add(lesson!);
        g.mistakes.remove(lesson!);
        g.save();
      } else {
        g.mistakes.add(lesson!);
        g.save();
        message = replies.isEmpty ? '挑战失败 · 困毙未将死' : '挑战失败 · 步数已用完';
      }
      return;
    }
    final token = ++request;
    final reply = onLine ? decodeMove(c[step]) : rank(after, -1).first.move;
    Future<void>.delayed(const Duration(milliseconds: 360), () {
      if (!mounted || request != token) return;
      setState(() {
        mark = reply;
        practice = play(after, reply);
        step++;
        if (legal(practice!, 1).isEmpty) {
          puzzleWon = false;
          message = '挑战失败 · 红方无棋可走';
          g.mistakes.add(lesson!);
          g.save();
        }
      });
    });
  }

  Json? review;
  Json? _cachedReviewKey;
  OpeningMatch? _cachedPlum;
  ({int id, int matchedPlies, bool mirrored})? _cachedOpening;
  ({int id, String reason})? _cachedEndgame;

  void _ensureReviewAdvice(Json r, List line) {
    if (identical(_cachedReviewKey, r)) return;
    _cachedReviewKey = r;
    final moves = [for (final item in line) decodeMove(item['m'])];
    _cachedPlum = matchManualOpening(moves);
    _cachedOpening = matchOpeningCourse(moves, g.courses, groups.first);
    _cachedEndgame = g.recommendEndgame(r);
  }
  Board? practice;
  Move? mark;
  bool retry = false;
  final branch = <Move>[];
  int get retrySide => step.isEven ? 1 : -1;
  bool get waiting => branch.length.isOdd;
  String outcome = '';
  int get nextSide => waiting ? -retrySide : retrySide;
  String message = '';
  final scroll = ScrollController();
  int request = 0;
  int session = 0;
  Timer? replay;
  void stopReplay() {
    replay?.cancel();
    replay = null;
  }

  void toggleReplay() {
    if (replay != null) {
      setState(stopReplay);
      return;
    }
    final length = (review!['line'] as List).length;
    if (step == length) seek(0);
    setState(() {
      replay = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        seek(step + 1, auto: true);
        if (step == length) setState(stopReplay);
      });
    });
  }

  @override
  void dispose() {
    stopReplay();
    g.removeListener(updateMusic);
    menuMusicEnabled.removeListener(updateMusic);
    music.setLevel(0);
    scroll.dispose();
    super.dispose();
  }

  void go(Screen tab, {int? course, Json? game}) {
    stopReplay();
    request++;
    setState(() {
      page = tab;
      selected = null;
      lesson = course;
      puzzleWon = null;
      onLine = true;
      review = game;
      mark = null;
      branch.clear();
      retry = false;
      message = '';
      step = game == null ? 4 : (game['key'] as int) + 1;
      practice = course == null ? null : List<int>.from(g.courses[course][3]);
    });
    updateMusic();
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Widget card(List<Widget> children, {bool dark = false}) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: EdgeInsets.all(review == null ? 18 : 10),
    decoration: BoxDecoration(
      color: dark
          ? green
          : review != null
          ? const Color(0x36fff7e3)
          : const Color(0xfffff5dd),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: const Color(0x66754b25)),
    ),
    child: DefaultTextStyle(
      style: TextStyle(
        fontFamily: kChessFont,
        fontFamilyFallback: kChessFontFallback,
        fontSize: 15,
        height: 1.6,
        color: dark ? Colors.white : ink,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: children,
      ),
    ),
  );
  Widget title(String t) => Text(
    t,
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
  );
  Widget button(String t, VoidCallback? action) =>
      FilledButton(onPressed: action, child: Text(t));
  Widget actions(List<Widget> items) =>
      Wrap(spacing: 6, runSpacing: 6, children: items);
  Future<bool> confirm(String heading, String note) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => ScrollDialog(
          title: Text(heading),
          content: Text(note),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            button('确认', () => Navigator.pop(ctx, true)),
          ],
        ),
      ) ??
      false;
  Future<bool> settings() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CoachSettings()),
    );
    if (!mounted || saved == null) return false;
    if (!saved && g.mode == 1) {
      g.mode = 0;
      g.save();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(saved ? '已配置 DeepSeek 密钥' : '已清除个人密钥')),
    );
    return saved;
  }

  Future<bool> online(bool single) async {
    try {
      final status = await coach();
      if (!mounted) return false;
      if (status['enabled'] == true) {
        return confirm(
          '在线 AI · ${status["model"]}',
          '将向 ${status["provider"]} 发送棋谱、难度和局面。${single ? "本次生成一份复盘。" : "AI 会参考最近练习调整难度，按回合点评。每次黑方选招和局后复盘都会调用模型。"}可能产生费用。',
        );
      }
    } catch (_) {}
    if (!mounted) return false;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => ScrollDialog(
        icon: const Icon(Icons.vpn_key_outlined, color: green),
        title: Text(single ? '想听听 AI 的讲解？' : '开启在线 AI 陪练'),
        content: Text(
          single
              ? '在设置里填入 DeepSeek API Key，就能请 AI 讲解这局棋。你也可以继续查看本地复盘。'
              : '还没有连接在线教练。填入 DeepSeek API Key，就能和 AI 对弈并获得赛后讲解。没有密钥也没关系，本地陪练可以免费使用。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(single ? '继续看复盘' : '稍后再说'),
          ),
          if (!single)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'local'),
              child: const Text('先用本地陪练'),
            ),
          button('去设置', () => Navigator.pop(ctx, 'settings')),
        ],
      ),
    );
    if (!mounted) return false;
    if (choice == 'local') await start(0, 0);
    if (choice == 'settings' && await settings() && mounted) {
      return online(single);
    }
    return false;
  }

  Future<void> start(int type, int level) async {
    if (type == 1 && !await online(false)) return;
    if (!mounted) return;
    if (g.log.isNotEmpty && !await confirm('开始新局？', '当前棋局将按练习结算并保存复盘。')) return;
    if (!mounted) return;
    if (g.log.isNotEmpty) g.finish('练习');
    ScaffoldMessenger.of(context).clearSnackBars();
    session++;
    g.start(type, level);
    go(Screen.play);
  }

  Future<void> move(Move m) async {
    await g.move(
      m,
      settle: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 340),
    );
  }

  void tap(Board board, int i) {
    if (page == Screen.play && (g.busy || g.completed != null) ||
        review != null && (!retry || waiting || outcome.isNotEmpty)) {
      return;
    }
    final side = page == Screen.play
        ? g.turn
        : retry
        ? retrySide
        : 1;
    if (board[i] * side > 0) {
      setState(() {
        selected = selected == i ? null : i;
        if (selected != null) liftPiece();
        mark = null;
        message = '';
      });
      return;
    }
    final m = (selected ?? -1, i);
    if (selected == null || !legalMove(board, side, m)) return;
    setState(() {
      selected = null;
      mark = null;
      message = '';
      if (page == Screen.play) {
        move(m);
        return;
      }
      if (retry) {
        applyBranch(m);
        if (outcome.isEmpty) replyBranch();
        return;
      }
      final c = g.courses[lesson!];
      if (puzzle) {
        puzzleMove(board, m, c);
        return;
      }
      if (m != decodeMove(c[step])) {
        message = '走法合法，请再试试本课目标。';
        return;
      }
      practice = play(board, m);
      mark = m;
      step++;
      if (step < c.length) {
        final token = ++request;
        final delay = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 360);
        Future.delayed(delay, () {
          if (!mounted || request != token) return;
          setState(() {
            mark = decodeMove(c[step++]);
            practice = play(practice!, mark!);
          });
        });
      } else {
        g.done.add(lesson!);
        g.save();
        message = '完成练习，做得好！';
      }
    });
  }

  Future<void> hint() async {
    final token = ++request;
    final board = g.board;
    final options = await compute(_hintChoices, (board, g.turn));
    if (!mounted ||
        request != token ||
        board != g.board ||
        g.busy ||
        options.isEmpty) {
      return;
    }
    showHint(board, options.first.move);
  }

  void showHint(Board board, Move m) => setState(() {
    selected = m.$1;
    mark = m;
    message = '建议 ${notation(board, m)}';
  });
  Widget controls(Board board) {
    final result = g.completed;
    if (page == Screen.play && result != null) {
      return actions([
        WoodButton('开始复盘', () {
          go(Screen.history, game: result);
          g.completed = null;
          g.finalBoard = null;
          if (result['mode'] == 1) g.report(result);
        }),
        WoodButton('下一盘', () => start(result['mode'], result['level'])),
      ]);
    }
    if (page == Screen.play) {
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          WoodButton('结束对弈', g.busy ? null : endGame, width: 104, accent: true),
          WoodButton(
            '悔棋',
            g.log.isEmpty || g.busy
                ? null
                : () {
                    g.undo();
                    go(Screen.play);
                  },
            width: 84,
          ),
          WoodButton('提示', g.busy ? null : hint, width: 84),
        ],
      );
    }
    if (lesson != null) {
      final c = g.courses[lesson!];
      return actions([
        TextButton(onPressed: () => go(page), child: const Text('课程目录')),
        if (step < c.length)
          button(
            step.isOdd ? '黑方应招' : '提示',
            step.isOdd ? null : () => showHint(board, decodeMove(c[step])),
          )
        else ...[
          OutlinedButton(
            onPressed: () => go(page, course: lesson),
            child: const Text('重练'),
          ),
          button('下一课', () => go(page, course: nextCourse(lesson!))),
        ],
      ]);
    }
    final line = review!['line'] as List;
    if (retry) {
      return actions([
        WoodButton('悔棋', branch.isEmpty ? null : undoBranch, width: 80),
        WoodButton(
          '提示',
          waiting || outcome.isNotEmpty ? null : branchHint,
          width: 80,
        ),
        WoodButton('返回复盘', () => seek(step), width: 110),
      ]);
    }
    return ColoredBox(
      color: walnut,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    step == 0 ? '初始局面' : ply(step - 1),
                    style: brush(16, ivory),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              WoodButton('原局重试', () => retryFrom(step), width: 110, height: 36),
            ],
          ),
          IconTheme(
            data: const IconThemeData(color: gold),
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                IconButton(
                  tooltip: '回到开局',
                  onPressed: () => seek(0),
                  icon: const Icon(Icons.first_page),
                ),
                IconButton(
                  tooltip: '上一步',
                  onPressed: step == 0 ? null : () => seek(step - 1),
                  icon: const Icon(Icons.skip_previous),
                ),
                IconButton(
                  tooltip: replay == null ? '播放' : '暂停',
                  onPressed: toggleReplay,
                  icon: Icon(replay == null ? Icons.play_arrow : Icons.pause),
                ),
                IconButton(
                  tooltip: '下一步',
                  onPressed: step == line.length ? null : () => seek(step + 1),
                  icon: const Icon(Icons.skip_next),
                ),
                IconButton(
                  tooltip: '跳到终局',
                  onPressed: () => seek(line.length),
                  icon: const Icon(Icons.last_page),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  void retryFrom(int index) {
    final board = Game.position(review!['line'], index);
    seek(index);
    if (legal(board, retrySide).isEmpty) {
      setState(() => message = '此局面已结束，请退一步再重试');
      return;
    }
    setState(() {
      retry = true;
      practice = board;
    });
  }

  void applyBranch(Move move) {
    branch.add(move);
    practice = play(practice!, move);
    mark = move;
    selected = null;
    message = '';
    if (legal(practice!, nextSide).isEmpty) {
      outcome = nextSide == 1 ? '黑胜' : '红胜';
    } else if (step + branch.length >= 240) {
      outcome = '和棋';
    }
  }

  Future<void> replyBranch() async {
    final token = ++request;
    final board = practice!;
    await Future<void>.delayed(const Duration(milliseconds: 360));
    if (!mounted || token != request) return;
    final moves = await compute(_hintChoices, (board, nextSide));
    if (!mounted || token != request || moves.isEmpty) return;
    setState(() => applyBranch(moves.first.move));
  }

  Future<void> branchHint() async {
    final token = ++request;
    final board = practice!;
    final moves = await compute(_hintChoices, (board, retrySide));
    if (mounted && token == request && moves.isNotEmpty) {
      showHint(board, moves.first.move);
    }
  }

  void undoBranch() {
    final keep = branch.take(branch.length - (waiting ? 1 : 2)).toList();
    retryFrom(step);
    setState(() {
      for (final move in keep) {
        applyBranch(move);
      }
    });
  }

  int nextCourse(int i) {
    final order = page == Screen.endings
        ? g.puzzles(puzzleFilter, puzzleTopic)
        : [0, 1, 2, 3, 4, 5, 6, ...groups.expand((g) => g)];
    if (order.isEmpty) return i;
    if (page == Screen.endings) {
      final j = order.indexOf(i);
      final rest = [...order.skip(j + 1), ...order.take(j < 0 ? 0 : j + 1)];
      return rest.firstWhere(
        (id) => !g.done.contains(id) || g.mistakes.contains(id),
        orElse: () => rest.first,
      );
    }
    return order[(order.indexOf(i) + 1) % order.length];
  }

  void seek(int i, {bool auto = false}) => setState(() {
    if (!auto) stopReplay();
    request++;
    branch.clear();
    outcome = '';
    step = i;
    practice = null;
    mark = null;
    message = '';
    selected = null;
    retry = false;
  });
  String endLabel(Board board, String result) {
    if (result == '和棋') return result;
    return checked(board, result == '红胜' ? -1 : 1) ? '将死' : '困毙';
  }

  Board get activeBoard {
    final line = review?['line'] as List?;
    return practice ??
        (line == null ? g.finalBoard ?? g.board : Game.position(line, step));
  }

  Widget boardView({bool showControls = true}) {
    final line = review?['line'] as List?;
    final end = page == Screen.play ? g.completed : null;
    final b = activeBoard;
    final last = end != null
        ? decodeMove(end['line'].last['m'])
        : mark ??
              (lesson != null
                  ? null
                  : line == null
                  ? g.log.isEmpty
                        ? null
                        : decodeMove(g.log.last['m'])
                  : step == 0
                  ? null
                  : decodeMove(line[step - 1]['m']));
    final status = page == Screen.play
        ? end == null
              ? g.notice
              : '${endLabel(b, end['result'])} · ${end['result']}'
        : lesson != null
        ? g.courses[lesson!][0]
        : retry
        ? outcome.isNotEmpty
              ? outcome
              : '${ply(step + branch.length)} · ${waiting ? '电脑思考中' : '请行棋'}'
        : step == 0
        ? '初始局面'
        : line![step - 1]['text'] as String;
    final surface = Stack(
      alignment: Alignment.center,
      children: [
        ChessBoard(b, selected, last, (i) {
          if (lesson != null &&
              (puzzleWon != null ||
                  step.isOdd ||
                  step >= g.courses[lesson!].length)) {
            return;
          }
          tap(b, i);
        }),
        if (line != null &&
            !retry &&
            practice == null &&
            step == review!['key'] + 1)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: Comparison(
                  decodeMove(line[step - 1]['m']),
                  decodeMove(line[step - 1]['alt']),
                ),
              ),
            ),
          ),
        if (end != null)
          Positioned.fill(
            child: MateSeal(
              endLabel(b, end['result']),
              end['result'] == '和棋'
                  ? -1
                  : b.indexOf(end['result'] == '红胜' ? -5 : 5),
              key: ObjectKey(end),
            ),
          ),
        if (puzzle && puzzleWon == true)
          Positioned.fill(
            child: MateSeal('将死', b.indexOf(-5), key: ValueKey(lesson)),
          ),
      ],
    );
    if (puzzle) return Timber(surface);
    if (page == Screen.play) {
      final side = g.log.length.isOdd ? -1 : 1;
      final note = message.isNotEmpty
          ? message
          : status.isNotEmpty
          ? status
          : checked(b, side)
          ? '被将军，请应将'
          : '';
      return MatchTable(
        g,
        surface,
        controls(b),
        note,
        end == null ? endGame : () => go(Screen.home),
        key: ValueKey(session),
      );
    }
    return Column(
      spacing: 6,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (review == null || message.isNotEmpty || retry)
          ColoredBox(
            color: ivory,
            child: Text(
              message.isNotEmpty ? message : status,
              style: brush(16),
            ),
          ),
        Stack(
          alignment: Alignment.center,
          children: [
            Timber(surface),
            if (retry && outcome.isNotEmpty)
              Positioned.fill(
                child: MateSeal(
                  endLabel(b, outcome),
                  outcome == '和棋' ? -1 : b.indexOf(5 * nextSide),
                ),
              ),
          ],
        ),
        if (showControls) controls(b),
      ],
    );
  }

  Future<void> resume() async {
    go(Screen.play);
    if (!g.localPair && g.log.length.isOdd) await g.reply();
  }

  Future<void> endGame() async {
    if (g.busy) return;
    if (g.log.isEmpty) {
      go(Screen.home);
      return;
    }
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => ScrollDialog(
        title: const Text('结束对弈？'),
        content: const Text('本局将保存到复盘记录。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('继续下棋'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, g.turn == 1 ? '黑胜' : '红胜'),
            child: Text(g.localPair ? (g.turn == 1 ? '红方认输' : '黑方认输') : '认输'),
          ),
          button('结束并复盘', () => Navigator.pop(ctx, '练习')),
        ],
      ),
    );
    if (!mounted || result == null) return;
    g.finish(result);
    go(Screen.history, game: g.history.first);
  }

  void back() {
    if (retry) {
      seek(step);
      return;
    }
    if (page == Screen.play && g.completed != null) {
      go(Screen.home);
      return;
    }
    if (page == Screen.play) {
      endGame();
    } else if (lesson != null || review != null) {
      go(page);
    } else if (page == Screen.courses) {
      go(Screen.local);
    } else {
      go(Screen.home);
    }
  }

  Widget homePanel() => Lobby(
    rating: RatingButton(g),
    hasGame: g.log.isNotEmpty,
    primary: g.log.isNotEmpty ? resume : () => start(3, 0),
    settings: settings,
    actions: [
      () => go(Screen.local),
      () => start(1, 0),
      () => go(Screen.history),
      () => go(Screen.endings),
      () => go(Screen.manuals),
    ],
  );

  void saveContinuation(Json record) {
    record['before'] = g.score;
    record['after'] = g.score;
    g.history.insert(0, record);
    if (g.history.length > 100) {
      final old = g.history.lastIndexWhere((r) => r['favorite'] != true);
      if (old > 0) g.history.removeAt(old);
    }
    g.save();
    Navigator.of(context).popUntil((route) => route.isFirst);
    go(Screen.history, game: record);
  }

  Widget localPanel() => PracticeMenu(
    start,
    back,
    settings,
    () => go(Screen.courses),
    () => showManuals(context, onSaveReview: saveContinuation),
  );

  Widget lessonPanel() {
    final c = g.courses[lesson!];
    if (puzzle) {
      return PuzzlePanel(
        c,
        (step - 3) ~/ 2,
        puzzleWon,
        puzzleWon != null
            ? message
            : step.isOdd
            ? '黑方应招'
            : '请行棋',
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            WoodButton('选题', () => go(page), width: 78),
            WoodButton(
              '重新挑战',
              () => go(page, course: lesson),
              accent: puzzleWon != true,
              width: 114,
            ),
            if (puzzleWon == true &&
                (page != Screen.endings ||
                    g.puzzles(puzzleFilter, puzzleTopic).isNotEmpty))
              WoodButton(
                '下一题',
                () => go(page, course: nextCourse(lesson!)),
                accent: true,
                width: 94,
              ),
          ],
        ),
      );
    }
    return card([
      title(c[0]),
      ...[
        Text(c[1]),
        if (c[2] is List) ...[
          if (step >= c.length)
            const Text('本课完成。重练时，试着在看提示前说出每一步的目的。')
          else if (step.isOdd)
            const Text('观察黑方应招…')
          else ...[
            title('第 ${(step - 4) ~/ 2 + 1} 回合'),
            Text(c[2][(step - 4) ~/ 2]),
          ],
        ] else
          Text(c[2], style: const TextStyle(fontWeight: FontWeight.bold)),
        if (lesson! < 22 && step.isEven && step < c.length && c.length > 5)
          Text('下一步　${notation(practice!, decodeMove(c[step]))}'),
      ],
    ]);
  }

  void study(StudyPage view) {
    setState(stopReplay);
    Navigator.push(context, MaterialPageRoute(builder: (_) => view));
  }

  void demonstrate(List line, int i) {
    study(
      StudyPage(
        title: '失子分析',
        start: Game.position(line, i),
        offset: i,
        moves: [decodeMove(line[i]['m'])],
        alt: decodeMove(line[i]['alt']),
      ),
    );
  }

  List<String> get studies => g.prefs.getStringList('study.v1') ?? [];
  Future<void> importScore([String source = '']) async {
    String input = source;
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => ScrollDialog(
          title: const Text('导入棋谱学习'),
          content: SingleChildScrollView(
            child: TextFormField(
              initialValue: source,
              minLines: 3,
              maxLines: 8,
              maxLength: 2400,
              decoration: InputDecoration(
                hintText: '从初始局面红先，例如\n1. 炮二平五 马8进7\n2. 马二进三 车9平8',
                errorText: error,
                errorMaxLines: 3,
              ),
              onChanged: (v) => input = v,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            button('保存并演示', () {
              try {
                parseScore(input);
                Navigator.pop(ctx, input.trim());
              } on FormatException catch (e) {
                refresh(() => error = e.message);
              }
            }),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    final saved = await g.prefs.setStringList('study.v1', [
      result,
      ...studies.where((e) => e != result),
    ]);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('保存失败，仅本次学习')));
    }
    setState(() {});
    study(
      StudyPage(
        title: '棋谱学习',
        start: initial,
        offset: 0,
        moves: parseScore(result),
      ),
    );
  }

  bool analyzing = false;

  Future<void> analyzePosition(int index) async {
    final record = review!;
    final line = record['line'] as List;
    final board = Game.position(line, index);
    final history = [for (final entry in line.take(index)) decodeMove(entry['m'])];
    setState(() => analyzing = true);
    final analysis = await PikafishLine.analyze(board, history, 4);
    if (!mounted) return;
    setState(() => analyzing = false);
    if (record != review || retry || page != Screen.history) return;
    if (analysis == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pikafish 暂不可用，请检查引擎服务。仍可查看本地推荐。')),
      );
      return;
    }
    final side = index.isEven ? '红方' : '黑方';
    final actual = index < line.length ? line[index]['text'] : null;
    final replay = await showDialog<bool>(
      context: context,
      builder: (ctx) => ScrollDialog(
        title: const Text('Pikafish 分析'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('第 ${index + 1} 手 · $side · 深度 ${analysis.depth}'),
            if (actual != null) Text('实战　$actual'),
            Text('最佳　${notation(board, analysis.best)}', style: brush(21, green)),
            if (analysis.score.isNotEmpty) Text('$side视角评估　${analysis.score}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('演示最佳变化')),
        ],
      ),
    );
    if (mounted && replay == true && record == review) {
      study(StudyPage(title: 'Pikafish 最佳变化', start: board, offset: index, moves: analysis.moves));
    }
  }

  Widget reviewPanel() {
    final r = review!, line = r['line'] as List;
    if (retry) {
      final position = Game.position(line, step);
      final labels = <Widget>[];
      var board = position;
      for (final move in branch) {
        labels.add(
          Text('${ply(step + labels.length)} · ${notation(board, move)}'),
        );
        board = play(board, move);
      }
      return card([
        title('原局重试'),
        Text(step == 0 ? '从开局开始' : '从第$step手 · ${line[step - 1]["text"]} 后继续'),
        Text('你执${retrySide == 1 ? "红" : "黑"} · 电脑应招，原棋谱保留'),
        WoodButton('重新尝试', () => retryFrom(step)),
        ...labels,
      ]);
    }
    final variations = aiLines(r['report'] ?? '', line);
    final key = line[r['key']],
        phase = key['phase'],
        course = g.exercise(phase);
    _ensureReviewAdvice(r, line);
    final plumMatch = _cachedPlum;
    final openingMatch = _cachedOpening;
    final endgameMatch = _cachedEndgame!;
    return Column(
      children: [
        card([
          title(r['title'] is String ? r['title'] : '${r["result"]} · ${names[r["mode"]]}'),
          Text(
            '水平分 ${r["before"]} → ${r["after"]}　共 ${(line.length + 1) ~/ 2} 回合',
          ),
          if (RatingReport.counts(r))
            Text(
              '棋力 ${ChessRating(r["before"]).name} → ${ChessRating(r["after"]).name}',
              style: brush(18, green),
            )
          else
            Text('本局不计入棋力', style: brush(15)),
          if (RatingReport.counts(r))
            WoodButton('本局棋力报告', () async {
              final turn = await showDialog<Json>(
                context: context,
                builder: (_) => StrengthReport(g, r),
              );
              if (!mounted || turn == null || review != r) return;
              final index = turn['index'] as int;
              study(StudyPage(
                title: '棋力报告 · 第${index ~/ 2 + 1}回合',
                start: Game.position(line, index),
                offset: index,
                moves: [decodeMove(line[index]['m'])],
                alt: decodeMove(turn['alt']),
              ));
            }),
          if (!retry) ...[
            title('关键步分析'),
            Text('${ply(r["key"])} · ${stages[phase]}'),
            Text('实战　${key["text"]}', style: brush(17, red)),
            Text('推荐　${key["better"]}', style: brush(17, green)),
            actions([
              WoodButton('演示实战', () => demonstrate(line, r['key']), width: 105),
              WoodButton(
                '演示推荐',
                () => study(
                  StudyPage(
                    title: '推荐走法',
                    start: Game.position(line, r['key']),
                    offset: r['key'],
                    moves: [decodeMove(key['m'])],
                    alt: decodeMove(key['alt']),
                    initialReference: true,
                  ),
                ),
                width: 105,
              ),
              WoodButton('重试关键步', () => retryFrom(r['key']), width: 112),
              WoodButton(
                analyzing ? '分析中…' : 'Pikafish 分析关键步',
                analyzing ? null : () => analyzePosition(r['key']),
                width: 192,
              ),
              if (step < line.length && step != r['key'])
                WoodButton('分析当前局面', analyzing ? null : () => analyzePosition(step), width: 146),
            ]),
          ],
          if (!retry) ...[
            ReviewNarration(r, key: ObjectKey(r)),
            for (int i = 0; i < 3; i++)
              if (line.any((l) => l['phase'] == i)) ...[
                Text(
                  '${stages[i]}可能失子　${line.where((l) => l["phase"] == i && l["loss"] >= 100).length} / ${line.where((l) => l["phase"] == i).length} 步',
                ),
                if (line.any((l) => l['phase'] == i && l['loss'] >= 100))
                  actions([
                    for (int j = 0; j < line.length; j++)
                      if (line[j]['phase'] == i && line[j]['loss'] >= 100)
                        ActionChip(
                          avatar: const Icon(Icons.play_arrow, size: 18),
                          label: Text('${ply(j)} · ${line[j]["text"]}'),
                          onPressed: () => demonstrate(line, j),
                        ),
                  ]),
              ],
            button(
              '练习 · ${g.courses[course][0]}',
              () => go(Screen.courses, course: course),
            ),
          ] else
            const Text('请从实战局面中找出参考走法，不改变原谱和水平分。'),
        ]),
        card([
          title('参考棋谱与残局练习'),
          if (plumMatch != null) ...[
            Text(
              '开局谱例：与《${plumMatch.book} · ${plumMatch.name}》前 ${plumMatch.matchedPlies} 手${plumMatch.mirrored ? "（左右镜像）" : ""}吻合',
            ),
            actions([
              WoodButton(
                '学习${plumMatch.book}',
                () {
                  final lesson = PlumLesson(
                    plumMatch.name,
                    book: plumMatch.book,
                    data: plumMatch.book == '橘中秘' ? tangerineData : null,
                  );
                  study(
                    StudyPage(
                      title: lesson.name,
                      start: initial,
                      offset: 0,
                      moves: lesson.mainLine,
                      lesson: lesson,
                      onSaveReview: saveContinuation,
                    ),
                  );
                },
                accent: true,
                width: 118,
                height: 38,
              ),
              WoodButton(
                '实战棋谱',
                () => showManuals(context, onSaveReview: saveContinuation),
                width: 102,
                height: 38,
              ),
            ]),
          ] else if (openingMatch != null) ...[
            Text(
              '开局参考：可复习「${g.courses[openingMatch.id][0]}」（前 ${openingMatch.matchedPlies} 手${openingMatch.mirrored ? "镜像" : ""}对应）',
            ),
            actions([
              WoodButton(
                '复习开局课',
                () => go(Screen.courses, course: openingMatch.id),
                accent: true,
                width: 118,
                height: 38,
              ),
              WoodButton(
                '实战棋谱',
                () => showManuals(context, onSaveReview: saveContinuation),
                width: 102,
                height: 38,
              ),
            ]),
          ] else ...[
            const Text('开局参考：可结合实战棋谱与《梅花谱》对比开局出子次序'),
            WoodButton(
              '查看棋谱教学',
              () => showManuals(context, onSaveReview: saveContinuation),
              width: 132,
              height: 38,
            ),
          ],
          const Divider(color: Color(0x559c794c)),
          Text('残局提醒：${endgameMatch.reason}'),
          actions([
            WoodButton(
              '去练残局',
              () => go(Screen.courses, course: endgameMatch.id),
              accent: true,
              width: 106,
              height: 38,
            ),
            WoodButton(
              '全部残局',
              () => go(Screen.endings),
              width: 100,
              height: 38,
            ),
          ]),
          Text(
            '推荐题目：${g.courses[endgameMatch.id][0]}',
            style: const TextStyle(fontSize: 13, color: walnut),
          ),
        ]),
        card([
          title('在线复盘'),
          if (r['report'] != null) ...[
            SelectableText('${r["model"]}\n${r["report"]}'),
            button(
              '关键步对比 · ${ply(r["key"])}',
              () => demonstrate(line, r['key']),
            ),
            for (final v in variations)
              button(
                '演示 · ${ply(v.start)} · ${notation(Game.position(line, v.start), v.moves.first)}',
                () => study(
                  StudyPage(
                    title: '在线复盘演示',
                    start: Game.position(line, v.start),
                    offset: v.start,
                    moves: v.moves,
                    reason: v.reason,
                  ),
                ),
              ),
            for (final score in RegExp(
              r'学谱[：:]([^\n]+)',
            ).allMatches(r['report']))
              OutlinedButton(
                onPressed: () => importScore(score[1]!),
                child: const Text('导入推荐棋谱'),
              ),
          ] else if (g.pending.contains(r))
            const LinearProgressIndicator()
          else
            button(g.failures.contains(r) ? '请求失败，重试' : '请 AI 讲解本局', () async {
              if (await online(true)) g.report(r);
            }),
        ]),
        card([
          title('棋谱'),
          const Text('红黑各走一手为一回合。点击走法查看落子后的局面。'),
          button(
            '导入本局学习',
            () => importScore(line.map((e) => e['text']).join(' ')),
          ),
          for (int turn = 0; turn < line.length; turn += 2)
            Wrap(
              children: [
                for (int i = turn; i < min(turn + 2, line.length); i++)
                  TextButton(
                    onPressed: () => seek(i + 1),
                    child: Text(
                      '${ply(i)} · ${line[i]["text"]}',
                      style: TextStyle(color: i + 1 == step ? red : green),
                    ),
                  ),
              ],
            ),
        ]),
      ],
    );
  }

  late int puzzleFilter = g.prefs.getInt('puzzle.steps') ?? 0;
  late String puzzleTopic = g.prefs.getString('puzzle.topic') ?? '全部专题';
  final recordFilter = RecordFilter();
  Widget catalog() => card([
    if (page == Screen.endings)
      title('残局练习 · 限步挑战')
    else
      title(
        '学棋 · ${groups.expand((x) => x).where(g.done.contains).length} / ${groups.expand((x) => x).length}',
      ),
    for (final (k, ids) in [
      [0, 1, 2, 3, 4, 5, 6],
      ...groups,
    ].indexed)
      if (page != Screen.endings || k == 3) ...[
        Text(
          ['基本规则', '开局棋谱', '中局战术', '残局杀法'][k],
          style: const TextStyle(color: red, fontWeight: FontWeight.bold),
        ),
        for (final i in ids)
          ListTile(
            title: Text(g.courses[i][0]),
            subtitle: groups.last.contains(i)
                ? Text(
                    i >= 22
                        ? '红先 · ${(g.courses[i].length - 3) ~/ 2} 步连将'
                        : '基础 · 一步杀',
                  )
                : null,
            trailing: Icon(
              g.done.contains(i) ? Icons.check_circle : Icons.chevron_right,
              color: green,
            ),
            onTap: menuAction(() => go(page, course: i)),
          ),
      ],
  ]);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: g,
    builder: (context, _) {
      final playing = page == Screen.play;
      final home = page == Screen.home;
      final Widget screen;
      if (home) {
        screen = Listener(
          onPointerDown: (_) => updateMusic(),
          child: Scaffold(body: homePanel()),
        );
      } else if (page == Screen.manuals) {
        screen = ManualsPage(
          back: back,
          home: () => go(Screen.home),
          settings: settings,
          onSaveReview: saveContinuation,
        );
      } else if (page == Screen.history && review == null) {
        screen = Scaffold(
          body: Records(
            g,
            recordFilter,
            (r) => go(Screen.history, game: r),
            back,
            settings,
            importScore,
            () => showManuals(context, onSaveReview: saveContinuation),
            studies,
          ),
        );
      } else if (playing || page == Screen.local || review != null) {
        final inner = playing
            ? boardView()
            : page == Screen.local
            ? localPanel()
            : ReviewRoom(
                boardView(showControls: false),
                reviewPanel(),
                back,
                () => go(Screen.home),
                () => start(review!['mode'], review!['level']),
                controls: controls(activeBoard),
              );
        screen = Scaffold(
          body: page == Screen.local
              ? inner
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    const RepaintBoundary(child: Scene()),
                    inner,
                  ],
                ),
        );
      } else {
        screen = Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(child: Scene()),
            Scaffold(
          appBar: GameHeader(
            page == Screen.endings ? '残局练习' : '学棋',
            back: back,
            home: () => go(Screen.home),
            settings: settings,
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                if (page == Screen.endings && lesson == null) {
                  return PuzzleBook(
                    g,
                    (id) => go(page, course: id),
                    puzzleFilter,
                    (value) {
                      g.prefs.setInt('puzzle.steps', value);
                      setState(() => puzzleFilter = value);
                    },
                    puzzleTopic,
                    (name) {
                      g.prefs.setString('puzzle.topic', name);
                      g.prefs.setInt('puzzle.steps', 0);
                      setState(() {
                        puzzleFilter = 0;
                        puzzleTopic = name;
                      });
                    },
                  );
                }
                final split = lesson != null || review != null;
                final wide = split && box.maxWidth >= 820;
                final width = ((box.maxHeight - 140) * .9)
                    .clamp(300.0, 730.0)
                    .toDouble();
                final panel = switch (page) {
                  Screen.home => homePanel(),
                  Screen.local => localPanel(),
                  Screen.play => boardView(),
                  _ when lesson != null => lessonPanel(),
                  _ when review != null => reviewPanel(),
                  _ => catalog(),
                };
                return Center(
                  child: SingleChildScrollView(
                    controller: lesson == null ? scroll : null,
                    padding: const EdgeInsets.all(14),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: playing
                            ? width
                            : wide
                            ? 1080
                            : split
                            ? 540
                            : 620,
                      ),
                      child: !split
                          ? panel
                          : wide
                          ? Row(
                              crossAxisAlignment: puzzle
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: min(
                                    box.maxWidth * .52,
                                    min(width, 570.0),
                                  ),
                                  child: boardView(),
                                ),
                                const SizedBox(width: 28),
                                Expanded(child: panel),
                              ],
                            )
                          : Column(
                              children: [
                                boardView(),
                                const SizedBox(height: 14),
                                panel,
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
          ],
        );
      }

      final reduced = MediaQuery.disableAnimationsOf(context);
      final screenKey = ValueKey((page, lesson != null, review != null));
      return PopScope(
        canPop: home,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !home) back();
        },
        child: ClipRect(
          child: AnimatedSwitcher(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 240),
            reverseDuration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutQuart,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.expand,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
            child: RepaintBoundary(key: screenKey, child: screen),
          ),
        ),
      );
    },
  );
}

List<Option> _hintChoices((Board, int) input) => rank(input.$1, input.$2);
