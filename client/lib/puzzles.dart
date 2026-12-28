import 'package:flutter/material.dart';
import 'game.dart';
import 'theatre.dart';
import 'sounds.dart';

const _red = Color(0xff8a301e),
    _jade = Color(0xff315e4e),
    _line = Color(0xffba975f);

class PuzzleBook extends StatefulWidget {
  const PuzzleBook(
    this.game,
    this.open,
    this.filter,
    this.select,
    this.topic,
    this.changeTopic, {
    super.key,
  });
  final Game game;
  final String topic;
  final ValueChanged<String> changeTopic;
  final int filter;
  final ValueChanged<int> select;
  final ValueChanged<int> open;
  @override
  State<PuzzleBook> createState() => _BookState();
}

class _BookState extends State<PuzzleBook> {
  int get filter => widget.filter;
  Game get g => widget.game;
  int limit(int i) => (g.courses[i].length - 3) ~/ 2;
  @override
  Widget build(BuildContext context) {
    final ids = g.puzzleIds;
    final visible = g.puzzles(filter, widget.topic);
    final done = visible
        .where((i) => g.done.contains(i) && !g.mistakes.contains(i))
        .length;
    final next =
        visible
            .where((i) => !g.done.contains(i) || g.mistakes.contains(i))
            .firstOrNull ??
        visible.firstOrNull;
    final topics = ['全部专题', '错题重练', ...ids.map(g.topic).toSet()];
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 850 && box.maxHeight >= 412;
        final summary = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wide)
              const ClipOval(
                child: SizedBox.square(
                  dimension: 104,
                  child: Art('records', 112, 198, 123, 124),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              widget.topic == '全部专题' ? '循序渐进' : widget.topic,
              style: brush(26, _red),
            ),
            const SizedBox(height: 8),
            Text('已通关  $done / ${visible.length}', style: brush(18)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: LinearProgressIndicator(
                value: visible.isEmpty ? 0 : done / visible.length,
                color: _jade,
                backgroundColor: const Color(0xffdfcca5),
                borderRadius: BorderRadius.circular(6),
                minHeight: 6,
              ),
            ),
            if (wide) Text('红方先行 · 限步将死', style: brush(16)),
            const SizedBox(height: 10),
            WoodButton(
              next == null
                  ? '暂无题目'
                  : widget.topic == '错题重练'
                  ? '重练错题'
                  : visible.every(g.done.contains)
                  ? '再练一次'
                  : '继续挑战',
              next == null ? null : () => widget.open(next),
              accent: true,
              width: 170,
              height: 48,
            ),
          ],
        );
        final header = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!wide) summary,
            if (!wide) const Divider(color: _line, height: 24),
            PopupMenuButton<String>(
              tooltip: '选择杀法专题',
              color: const Color(0xfffff4db),
              onSelected: widget.changeTopic,
              itemBuilder: (_) => [
                for (final t in topics)
                  PopupMenuItem(
                    value: t,
                    child: Text(
                      '$t  ·  ${g.puzzles(0, t).length} 题',
                      style: brush(17),
                    ),
                  ),
              ],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('专题  ·  ${widget.topic}', style: brush(18, _red)),
                  const Icon(Icons.arrow_drop_down, color: walnut),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 3,
              runSpacing: 4,
              children: [
                for (final (i, t) in ['全部', '一步杀', '二步杀', '三步杀', '四步杀'].indexed)
                  WoodButton(
                    t,
                    () => widget.select(i),
                    accent: filter == i,
                    width: wide ? 99 : 80,
                    height: 42,
                  ),
              ],
            ),
            const Divider(color: _line, height: 22),
          ],
        );
        final fixed =
            (wide ||
                (box.maxWidth >= 600 && box.maxHeight >= 510) ||
                (box.maxHeight >= 610 && box.maxWidth >= 340)) &&
            MediaQuery.textScalerOf(context).scale(16) <= 17;
        final book = ScrollPaper(
          roomy: box.maxHeight >= 400,
          Column(
            children: [
              if (fixed) header,
              Expanded(
                child: LayoutBuilder(
                  builder: (_, viewport) {
                    final available = viewport.maxHeight - 6;
                    final rows = ((available + 10) / 80).floor().clamp(1, 12);
                    final height = ((available + 10) / rows - 10).clamp(
                      70.0,
                      100.0,
                    );
                    final cols = viewport.maxWidth >= 551 ? 2 : 1;
                    return ListView.builder(
                      key: ValueKey((filter, widget.topic)),
                      padding: const EdgeInsets.fromLTRB(2, 2, 9, 4),
                      itemCount:
                          (fixed ? 0 : 1) +
                          (visible.isEmpty
                              ? 1
                              : (visible.length / cols).ceil()),
                      itemBuilder: (_, index) {
                        if (!fixed && index == 0) return header;
                        if (visible.isEmpty) {
                          return Text(
                            widget.topic == '错题重练' && g.mistakes.isEmpty
                                ? '目前没有错题'
                                : '该专题暂无此步数，试试其他步数',
                            style: brush(16),
                          );
                        }
                        final start = (index - (fixed ? 0 : 1)) * cols;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: start + cols < visible.length ? 10 : 0,
                          ),
                          child: SizedBox(
                            height: fixed ? height : null,
                            child: Row(
                              children: [
                                for (int j = 0; j < cols; j++) ...[
                                  if (j > 0) const SizedBox(width: 10),
                                  Expanded(
                                    child: start + j < visible.length
                                        ? tile(visible[start + j])
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            const Scene(),
            const ColoredBox(color: Colors.black26),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: wide
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 250,
                            child: ScrollPaper(
                              SingleChildScrollView(child: summary),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: book,
                            ),
                          ),
                        ],
                      )
                    : Padding(padding: const EdgeInsets.all(8), child: book),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget tile(int i) {
    final done = g.done.contains(i) && !g.mistakes.contains(i);
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: _line),
      ),
      color: const Color(0xfffff6e2),
      child: InkWell(
        onHover: menuFocus,
        onFocusChange: menuFocus,
        hoverColor: const Color(0x40ffbe59),
        onTap: menuAction(() => widget.open(i)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: done ? _jade : _red, width: 1.6),
                  color: const Color(0xfff2dfba),
                ),
                child: Text(
                  done ? '成' : '杀',
                  style: brush(22, done ? _jade : _red),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(g.courses[i][0], style: brush(19)),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '限 ${limit(i)} 步  ·  ${done ? "已通关" : "待挑战"}',
                      style: brush(14, done ? _jade : const Color(0xff885f39)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: walnut, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class PuzzlePanel extends StatelessWidget {
  const PuzzlePanel(
    this.course,
    this.used,
    this.won,
    this.status,
    this.controls, {
    super.key,
  });
  final List course;
  final int used;
  final bool? won;
  final String status;
  final Widget controls;
  @override
  Widget build(BuildContext context) {
    final limit = (course.length - 3) ~/ 2;
    return ScrollPaper(
      Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(course[0], style: brush(24)),
            ),
            const Divider(color: _line, height: 22),
            Text('红先 · $limit 步内将死黑将', style: brush(17)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int n = 0; n < limit; n++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 30,
                    height: 6,
                    decoration: BoxDecoration(
                      color: n < used ? _red : const Color(0xffd8bc8d),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('已走 $used / $limit 步', style: brush(16)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                status,
                style: brush(20, won == true ? _jade : _red),
                textAlign: TextAlign.center,
              ),
            ),
            controls,
            if (won != null)
              ExpansionTile(
                title: Text('杀法思路', style: brush(18)),
                children: [
                  Text(
                    course[2],
                    style: const TextStyle(color: walnut, fontSize: 16),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
