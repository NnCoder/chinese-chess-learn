import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'board.dart' show kBrushFont, kBrushFontFallback, red;
import 'sounds.dart';
import 'theatre.dart' show Art, brush, walnut, PaperScene;

class Lobby extends StatelessWidget {
  const Lobby({
    super.key,
    required this.hasGame,
    required this.primary,
    required this.settings,
    required this.actions,
    this.rating,
  });
  final Widget? rating;
  final bool hasGame;
  final VoidCallback primary, settings;
  final List<VoidCallback> actions;

  static const labels = ['本地练习', 'AI 对练', '对局复盘', '残局练习', '棋谱练习'];
  static const details = ['棋谱推演 · 语音讲解', '连将挑战 · 杀法练习', '梅花橘中 · 实战推演'];
  static const icons = [
    Icons.menu_book_outlined,
    Icons.grid_4x4,
    Icons.auto_stories_outlined,
  ];

  Widget entry(VoidCallback action, Widget child) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: menuAction(action),
      onHover: menuFocus,
      onFocusChange: menuFocus,
      hoverColor: const Color(0x16ac5227),
      child: child,
    ),
  );

  Widget header(double height) => SizedBox(
    height: height,
    child: Row(
      children: [
        SizedBox(width: height * .32),
        DecoratedBox(
          decoration: BoxDecoration(
            color: red,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Text('弈', style: brush(height * .32, Colors.white)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '弈阶',
          style: TextStyle(
            fontFamily: kBrushFont,
            fontFamilyFallback: kBrushFontFallback,
            fontSize: height * .56,
            color: walnut,
          ),
        ),
        VerticalDivider(
          width: height * .54,
          indent: height * .3,
          endIndent: height * .3,
          color: walnut,
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('中国象棋', style: brush(height * .27)),
            ),
          ),
        ),
        ?rating,
        IconButton(
          tooltip: '设置',
          onPressed: menuAction(settings),
          icon: Icon(Icons.settings_outlined, color: walnut, size: height * .4),
        ),
        SizedBox(width: height * .18),
      ],
    ),
  );

  Widget banner(double height, bool wide) => SizedBox(
    height: height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/plum-table.png',
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          excludeFromSemantics: true,
        ),
        if (!wide)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xffffefd5),
                  Color(0xf6ffefd5),
                  Color(0x00ffefd5),
                ],
                stops: [0, .44, .68],
              ),
            ),
          ),
        entry(
          primary,
          Align(
            alignment: const Alignment(-.88, .12),
            child: FractionallySizedBox(
              widthFactor: wide ? .38 : .48,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    child: Text(
                      hasGame ? '继续对弈' : '同屏对局',
                      style: brush(height * .25, const Color(0xff351f17)),
                    ),
                  ),
                  SizedBox(height: height * .10),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: height * .13,
                      vertical: height * .032,
                    ),
                    decoration: BoxDecoration(
                      color: red,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xffffdba0),
                        width: 1.5,
                      ),
                      boxShadow: const [BoxShadow(color: red, spreadRadius: 1)],
                    ),
                    child: FittedBox(
                      child: Text(
                        hasGame ? '返回棋局' : '开始对弈',
                        style: brush(height * .115, const Color(0xfffff4de)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget card(int i, double font) => Expanded(
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffae774e)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            alignment: const Alignment(0, .35),
            child: SizedBox.square(
              dimension: 624,
              child: Art('ink-landscape', i == 0 ? 1 : 629, 1, 624, 624),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xfffff1db), Color(0x00fff1db)],
                stops: [.06, .5],
              ),
            ),
          ),
          entry(
            actions[i],
            Align(
              alignment: const Alignment(0, -.84),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text(labels[i], style: brush(font)),
                      SizedBox(width: font * .45),
                      Icon(Icons.chevron_right, color: red, size: font),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget directory(double font, bool wide) => Column(
    children: [
      for (int i = 0; i < details.length && i + 2 < actions.length; i++)
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x709f653a))),
            ),
            child: entry(
              actions[i + 2],
              Row(
                children: [
                  SizedBox(width: font * .55),
                  Icon(
                    icons[i],
                    color: const Color(0xff80502f),
                    size: font * 1.45,
                  ),
                  SizedBox(width: font * .85),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(labels[i + 2], style: brush(font)),
                            if (!wide)
                              Text(
                                details[i],
                                style: brush(
                                  font * .64,
                                  const Color(0xff805434),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: red, size: font * 1.1),
                  SizedBox(width: font * .35),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const PaperScene(muted: true),
      SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 680 && box.maxWidth > box.maxHeight;
            final width = math.min(
              box.maxWidth,
              wide ? box.maxHeight * 2.15 : 660.0,
            );
            final height = math.max(box.maxHeight, wide ? 356.0 : 610.0);
            final top = (height * .085).clamp(52.0, 90.0);
            final gap = (width * .023).clamp(10.0, 28.0);
            final available = height - top - gap * 2;
            final hero = math.min(
              available - 144,
              math.min(height * (wide ? .49 : .28), width * (wide ? .37 : .62)),
            );
            final menuHeight = available - hero;
            final font = (math.min(
              width / (wide ? 29 : 16),
              menuHeight / (wide ? 5 : 14),
            )).clamp(18.0, 48.0);
            final cards = Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                card(0, font),
                SizedBox(width: gap),
                card(1, font),
              ],
            );
            return Center(
              child: SingleChildScrollView(
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      header(top),
                      banner(hero, wide),
                      Padding(
                        padding: EdgeInsets.all(gap),
                        child: SizedBox(
                          height: menuHeight,
                          child: wide
                              ? Row(
                                  children: [
                                    Expanded(flex: 2, child: cards),
                                    SizedBox(width: gap),
                                    Expanded(
                                      child: directory(font * .78, true),
                                    ),
                                  ],
                                )
                              : Column(
                                  children: [
                                    SizedBox(
                                      height: math.min(
                                        width * .45,
                                        menuHeight * .42,
                                      ),
                                      child: cards,
                                    ),
                                    SizedBox(height: gap),
                                    Expanded(child: directory(font, false)),
                                    SizedBox(height: menuHeight * .1),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
