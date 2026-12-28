import 'dart:math';
import 'package:flutter/material.dart';
import 'game.dart';
import 'theatre.dart';
import 'sounds.dart';

class RecordFilter {
  int category = 0, result = 0, sort = 0, page = 0;
}

class Records extends StatefulWidget {
  const Records(
    this.game,
    this.filter,
    this.open,
    this.back,
    this.settings,
    this.loadScore,
    this.library,
    this.studies, {
    super.key,
  });
  final Game game;
  final RecordFilter filter;
  final ValueChanged<Json> open;
  final VoidCallback back, settings, library;
  final ValueChanged<String> loadScore;
  final List<String> studies;
  @override
  State<Records> createState() => _RecordsState();
}

class _RecordsState extends State<Records> {
  static const tabs = ['全部对局', 'AI对练', '本地练习', '同屏对局', '收藏棋谱'];
  static const results = ['全部结果', '红胜', '黑胜', '和棋'];
  static const sorts = ['最近对局', '最早对局', '回合最多'];
  static const paper = Color(0xfff4ead3), rust = Color(0xff903624);
  RecordFilter get f => widget.filter;
  Game get g => widget.game;
  void change(VoidCallback apply) => setState(() {
    apply();
    f.page = 0;
  });
  Widget label(String s, [double size = 18, Color color = walnut]) =>
      Text(s, style: brush(size, color));
  Widget pick(List<String> items, int index, ValueChanged<int> select) =>
      PopupMenuButton<int>(
        color: paper,
        onOpened: menuClick,
        onSelected: (i) {
          menuClick();
          change(() => select(i));
        },
        itemBuilder: (_) => [
          for (final (i, t) in items.indexed)
            PopupMenuItem(value: i, child: label(t, 16)),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: walnut,
            border: Border.all(color: gold),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              label(items[index], 16, ivory),
              const Icon(Icons.arrow_drop_down, size: 18, color: ivory),
            ],
          ),
        ),
      );
  Widget record(Json r, bool compact) {
    final line = r['line'] as List;
    final diff = r['after'] - r['before'];
    final mode = r['mode'] as int;
    final name = r['title'] is String
        ? r['title'] as String
        : switch (mode) {
            1 => 'AI对练 · ${levels[r["level"]]}',
            3 => '同屏对局',
            _ => '本地练习 · ${levels[r["level"]]}',
          };
    final result = r['result'];
    final color = result == '红胜'
        ? rust
        : result == '黑胜'
        ? Colors.black87
        : const Color(0xff43694b);
    final fav = r['favorite'] == true;
    final errors = line.where((m) => (m['loss'] ?? 0) >= 100).length;
    final turns = '共${(line.length + 1) ~/ 2}回合 · ${line.length}手';
    final score = '水平分 ${diff > 0 ? "+" : ""}$diff';
    final star = IconButton(
      tooltip: fav ? '取消收藏' : '收藏',
      onPressed: menuAction(() {
        r['favorite'] = !fav;
        g.save();
      }),
      icon: Icon(
        fav ? Icons.star : Icons.star_border,
        color: fav ? rust : walnut,
      ),
    );
    final start = WoodButton(
      '开始复盘',
      () => widget.open(r),
      width: 108,
      height: 40,
      accent: true,
    );
    final seal = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: label(
        result == '红胜'
            ? '胜'
            : result == '黑胜'
            ? '负'
            : '和',
        30,
        color,
      ),
    );
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [label(name, 18), label(r['date'], 15)],
    );
    return Material(
      color: const Color(0xfffff7e4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Color(0xffc3a475)),
      ),
      child: InkWell(
        onHover: menuFocus,
        onFocusChange: menuFocus,
        hoverColor: const Color(0x44ffc34d),
        onTap: menuAction(() => widget.open(r)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: compact
              ? Column(
                  children: [
                    Row(
                      children: [
                        seal,
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: info,
                          ),
                        ),
                        star,
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [label(turns, 14), label(score, 14)],
                          ),
                        ),
                        start,
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    seal,
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 158,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: info,
                      ),
                    ),
                    const VerticalDivider(indent: 5, endIndent: 5),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label(turns, 16),
                          label('红方失误 $errors 次', 16, rust),
                        ],
                      ),
                    ),
                    label(score, 16),
                    const SizedBox(width: 12),
                    start,
                    star,
                  ],
                ),
        ),
      ),
    );
  }

  Widget pager(int count) {
    final left = max(0, min(f.page - 2, count - 5));
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          WoodButton(
            '上一页',
            f.page == 0 ? null : () => setState(() => f.page--),
            width: 94,
            height: 38,
          ),
          for (int i = left; i < min(count, left + 5); i++)
            TextButton(
              onPressed: menuAction(() => setState(() => f.page = i)),
              style: TextButton.styleFrom(
                minimumSize: const Size(42, 38),
                backgroundColor: i == f.page ? rust : walnut,
              ),
              child: label('${i + 1}', 17, ivory),
            ),
          WoodButton(
            '下一页',
            f.page + 1 >= count ? null : () => setState(() => f.page++),
            width: 94,
            height: 38,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = g.history.length;
    int n(String result) =>
        g.history.where((r) => r['result'] == result).length;
    final wins = n('红胜');
    final rate = total == 0
        ? '—'
        : '${(100 * wins / total).toStringAsFixed(1)}%';
    final rows = g.history
        .where(
          (r) =>
              (f.result == 0 || r['result'] == results[f.result]) &&
              switch (f.category) {
                1 => r['mode'] == 1,
                2 => r['mode'] == 0 || r['mode'] == 2,
                3 => r['mode'] == 3,
                4 => r['favorite'] == true,
                _ => true,
              },
        )
        .toList();
    if (f.sort == 1) rows.setAll(0, rows.reversed.toList());
    if (f.sort == 2) {
      rows.sort(
        (a, b) => (b['line'] as List).length.compareTo(b['line'].length),
      );
    }
    final count = max(1, (rows.length + 4) ~/ 5);
    f.page = min(f.page, count - 1);
    final visible = rows.skip(f.page * 5).take(5);
    final filters = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        pick(results, f.result, (i) => f.result = i),
        const SizedBox(width: 8),
        pick(sorts, f.sort, (i) => f.sort = i),
      ],
    );
    final empty = Center(
      child: label(total == 0 ? '完成对弈后，在这里回看棋局' : '暂无符合条件的对局', 17),
    );
    final stats = '胜 $wins   负 ${n("黑胜")}   和 ${n("和棋")}';
    Widget tab(int i, bool small) => WoodButton(
      tabs[i],
      () => change(() => f.category = i),
      accent: f.category == i,
      width: small ? 110 : 184,
      height: small ? 42 : 62,
    );
    final library = WoodButton('实战棋谱', widget.library, width: 115, height: 39);
    final load = WoodButton(
      '导入棋谱',
      () => widget.loadScore(''),
      width: 142,
      height: 46,
    );
    final saved = PopupMenuButton<String>(
      onSelected: widget.loadScore,
      itemBuilder: (_) => [
        for (final s in widget.studies)
          PopupMenuItem(
            value: s,
            child: Text(s, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
      ],
      child: label('已导入', 16),
    );
    return Material(
      color: walnut,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 850 || box.maxHeight < 470) {
              return Stack(
                children: [
                  const Positioned.fill(child: Scene()),
                  Padding(
                    padding: const EdgeInsets.only(top: 68),
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: box.maxWidth < 460 ? 6 : 10,
                        vertical: 8,
                      ),
                      children: [
                        ScrollPaper(
                          Column(
                            children: [
                              label('棋力 Lv.${g.score} · $total 局', 20),
                              label('红方胜率 $rate · $stats', 15),
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  load,
                                  library,
                                  if (widget.studies.isNotEmpty) saved,
                                ],
                              ),
                              const Divider(),
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  for (int i = 0; i < 5; i++) tab(i, true),
                                ],
                              ),
                              const SizedBox(height: 10),
                              FittedBox(child: filters),
                              const SizedBox(height: 10),
                              if (rows.isEmpty) empty,
                              for (final r in visible)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 9),
                                  child: record(r, true),
                                ),
                              pager(count),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: GameHeader(
                      "棋局复盘",
                      back: widget.back,
                      settings: widget.settings,
                    ),
                  ),
                ],
              );
            }
            Widget at(double x, double y, double w, double h, Widget child) =>
                Positioned(
                  left: x,
                  top: y - 132,
                  width: w,
                  height: h,
                  child: child,
                );
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: walnut),
                Padding(
                  padding: const EdgeInsets.only(top: 68),
                  child: FittedBox(
                    fit:
                        (box.maxWidth / (box.maxHeight - 68) - 2.15).abs() < .35
                        ? BoxFit.fill
                        : BoxFit.contain,
                    child: SizedBox(
                      width: 1344,
                      height: 624,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: Art('records', 0, 132, 1344, 624),
                          ),
                          at(
                            66,
                            327,
                            214,
                            322,
                            ColoredBox(
                              color: paper,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  label('棋力水平', 21),
                                  label(
                                    'Lv.${g.score}',
                                    35,
                                    const Color(0xff99672a),
                                  ),
                                  const Divider(indent: 18, endIndent: 18),
                                  label('历史对局 $total 局', 20),
                                  label(stats, 18),
                                  label('红方胜率 $rate', 18),
                                  load,
                                ],
                              ),
                            ),
                          ),
                          at(
                            307,
                            213,
                            199,
                            364,
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: walnut,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: gold),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  for (int i = 0; i < 5; i++) tab(i, false),
                                ],
                              ),
                            ),
                          ),
                          at(
                            557,
                            180,
                            700,
                            485,
                            ColoredBox(
                              color: paper,
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      label('历史对局', 26),
                                      const SizedBox(width: 18),
                                      library,
                                      if (widget.studies.isNotEmpty) saved,
                                      const Spacer(),
                                      filters,
                                    ],
                                  ),
                                  if (rows.isEmpty) Expanded(child: empty),
                                  for (final r in visible)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: SizedBox(
                                        height: 76,
                                        child: record(r, false),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          at(
                            710,
                            693,
                            390,
                            50,
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: walnut,
                                border: Border.all(color: gold),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Center(child: pager(count)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: GameHeader(
                    "棋局复盘",
                    back: widget.back,
                    settings: widget.settings,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
