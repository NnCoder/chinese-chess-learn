# 弈阶 UI 交接 · 本地练习

## 接手先看

项目位于 D:/AIWorkSpace/chinese-chess-learn。Flutter 命令在 client 目录运行。用户要求保留功能和已做好的木质棋子，按之前的设计稿实装主界面和本地练习。当前优先任务是让本地练习选择页贴近原稿，使用独立素材。用户已授权生图，最后要求留下交接给下一位 agent。所有改动都还在工作区，包含未跟踪文件，接手时请先看 git status，避免覆盖。

- 原稿为 [practice-art.png](docs/practice-art.png) 左侧第一屏，1672×941 图中 x=22..546。原始文件在 C:/Users/cxt13/.codex/generated_images/01a2c0a6-7271-7ef0-88c0-463384504353/exec-923391d4-36a7-46a8-a156-8376bc344467.png。Windows 路径开头去掉多余的斜线。
- 最近渲染 [标准难度](client/build/practice-standard.png)、[默认状态](client/build/practice-mobile.png)、[桌面](client/build/practice-wide.png)、[手机横屏](client/build/practice-short.png)。build 下图片可能被清理，可用下文临时测试重建。
- 参考图还包括右边的对局记录和设置，这两页不属于本轮范围。

## 当前代码

- client/lib/lobby.dart 已重做大厅，使用 plum-table.png、ink-landscape.png。主入口随对局切换同屏与续局，兼容四或五个菜单回调。
- client/lib/theatre.dart 的 _PracticeState 是本轮重点。模式 0 智能陪练，2 指定电脑难度，3 同屏。保留默认智能陪练，截图里的标准是点击后状态。保留学棋、实战棋谱、返回与设置。竖屏单列，宽屏双栏。_localTable 负责实际对弈，_onlineTable 负责在线 AI。玩家头像已有独立的 client/assets/players.png 和 _portrait(i)。
- ScrollPaper 多处共用。本地练习传 framed: false，保留其他页面原有卷轴和内边距。game_test.dart 校验所有 InkWell 距卷轴上下至少 34，并检查残局滚到底的位置。
- client/lib/board.dart 与新增 stone.dart 已完成木色棋子、阴刻、双环、选中抬高格宽 17%、放大 7.5%、原位加深阴影、落子回弹。用户已明确回归木质，勿改回象牙白。
- client/pubspec.yaml 登记素材。未提交、未打包。

## 已生成的独立素材

以下四份已复制到工作区，尚未登记到 client/pubspec.yaml 或接入界面。下一位 agent 先查看图片，按用途接入并截图，尤其核对双人画和湖景裁切。五档头像复用已有 players.png。

- [双人对弈](client/assets/practice-pair.png)
- [智能陪练](client/assets/practice-coach.png)
- [湖景底图](client/assets/practice-lake.png)
- [宣纸纹理](client/assets/practice-paper.png)

## 仍需完成

1. 当前练习页仍用 Art 从整张 practice-art.png 临时截取插图、头像、云纹、按钮和湖景。曾误截出相邻页面文字，已改为纯色底。接手后请改用独立无字素材，勿将整张 UI 截图用作上线资源。
2. choice 的 Art picture 改为 Widget，双卡片用独立插图，保持约 1.39 宽高比，检查脸和棋盘。头像可用已有 _portrait(i)。用 Flutter 绘制云纹分隔、细金边和朱砂按钮，保留真实 Text、InkWell、Semantics。底图保持比例、上沿渐隐。检查小屏滚动时背景不干扰文字。
3. 全部替换后检索 practice-art，移除 Art 尺寸分支和 pubspec 中的临时引用，将原稿移至 docs 下作为参考，更新文档链接。保留原始设计文件。
4. 截图对照，确认原稿的插画占比、五行头像选择、朱砂勾选、按钮与山水间距。手机竖屏优先，也检查横屏、桌面和旋转后选择状态。

## 验证

在 client 下执行以下命令。Flutter SDK 在 D:/ProgramData/flutter/bin，依赖已恢复。若本地缓存权限受限，使用有权限的 Flutter 环境。

```powershell
flutter test --no-pub test/ui_temp_test.dart -r expanded
dart analyze lib/theatre.dart lib/lobby.dart
flutter test --no-pub -r expanded
```

交接前最后一次全套 46 项通过，含 45 项原有测试和 1 项临时截图测试。theatre.dart 静态分析通过。截图测试从 Yijie 进入本地练习，加载内置字体，检查 390×844、844×390、1280×800，桌面导出倍率 0.7。新增图片记得加到临时测试的 precacheImage 列表。测试环境无原生音频插件，日志里会出现 MissingPluginException，未验证真机音效。验收完成后移除 client/test/ui_temp_test.dart，再跑原有测试。
