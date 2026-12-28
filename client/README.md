# 弈阶 Flutter 客户端

使用 Flutter 3.38.5、Dart 3.10.4。lib/chess.dart 提供规则、记谱、估值及搜索，lib/game.dart 管理存档、难度、复盘与在线请求。lib/board.dart 绘制棋盘，lib/main.dart 实现界面。courses.json 内含 22 节课程，其中 9 节开局课按红方回合提供提示。课程第三项可用单条说明或每回合一条的说明列表。新增课程应追加到末尾，保留已有存档中的课程编号。

复盘页可朗读本地关键步和已生成的 AI 报告。lib/narration.dart 使用 flutter_tts 调用系统或浏览器中文语音，朗读本身不会请求 DeepSeek。首次接入插件需执行 flutter pub get 并完整重建客户端。若设备没有中文语音，请安装普通话语音包或使用文字讲解。

首页提供本地练习、AI 对练、复盘和残局练习。进入本地练习可选自动匹配、固定难度或学棋课程。有未完棋局时，点击「继续对弈」恢复。对弈时可悔棋、查看提示或结束对弈。已有走子的棋局结束后直接进入本局复盘，空局退出不产生记录。

在 client 目录执行

```
flutter pub get
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
flutter build web --release --no-web-resources-cdn
flutter build apk --release
```

构建 Web 后从项目根目录运行 node server/server.cjs 或使用 server/start-ai.ps1。服务提供 client/build/web 中的文件。未构建 Web 时仅提供 AI 接口。仅本地使用，不要将未配置用户认证的模型代理暴露到公网。可单独部署 build/web 静态文件使用本地模式。

在右上角设置中配置个人密钥后，客户端通过 lib/deepseek.dart 直连 DeepSeek，原生端使用系统安全存储，Web 仅在页面内存中保留密钥。未配置时，原生端会检查 http://localhost:4180/api/coach，Web 检查同源接口。移动端的 localhost 指向设备本身。若已有受保护的兼容代理，可在构建时使用 --dart-define=COACH_URL=https://服务地址 指向它。在线对弈按每步选招和每局复盘计费，续局可能重新发出待处理请求。失败时回退到本地搜索。

棋盘动画包括选子抬起、落点提示、移动、吃子退场和落地反馈。系统启用减少动态效果时会跳过动画。

Android 需要安装 Android SDK 和 Gradle 依赖，当前生成的签名配置仅供本机测试。iOS 和 macOS 使用 macOS 与 Xcode 构建。Linux 桌面使用 Linux 工具链。每端单独存档，未接入账号同步。


## 残局练习

首页进入「残局练习」，按红方限步从一步到四步排序，分别为 70、94、86、52 题。可叠加杀法专题，继续挑战优先选当前范围内未完成或曾失败的题。失败加入错题，重新过关移出。允许自行变招，限步内实际将死即可。步数按参考连将路线计算，未证明全局最短。

在仓库根目录执行 `node scripts/generate-puzzles.cjs .build-tools/expanded.json` 可以复现本批题目。脚本保留前 34 条原课程，按固定种子生成 287 道练习。今后增量扩充时先比对旧数据前缀，保留已有索引以兼容存档。更新题量测试后在 client 运行 `flutter test`，逐题检查合法性、参考线上黑方唯一应将和最终将死。

## 字体授权

客户端内置 `assets/fonts/YijieKai.ttf`（约 470 KB），基于开源字体 [LXGW WenKai / 霞鹜文楷](https://github.com/lxgw/LxgwWenKai)（SIL Open Font License 1.1）按应用实际使用字集子集化生成，保证 Windows / Web / 移动端显示统一楷书字形且无首屏方框。

## 棋谱教学

本地练习 → 实战棋谱 → 棋谱教学，收录两部古谱：

- **《梅花谱》屏风马破当头炮八局**（第 1–5 局巡河车、第 6–8 局过河车，共 142 条路线）
- **《橘中秘》得先篇二十局**（顺炮横车、顺炮直车、右炮破单提马/象局、列手炮与屏风马，共 222 条路线）

着法据 [The World at Play 所载改编本](https://theworldatplay.com/zh-CN/puzzles/xiangqi/games#g=juzhongmi-dexian-001) 整理，仅使用古谱着法及局名，教学文字另写。`plum_data.dart` 与 `tangerine_data.dart` 保存坐标谱，`plum.dart` 将括号变着解析为分支树并提供讲解及复盘开局匹配（含左右镜像），`study.dart` 与 `scenery.dart` 采用山水底图、`ScrollPaper` 宣纸卷轴和 `WoodButton` 木牌风格，负责按回合记谱播放、选线（保留下游嵌套分支）和「从此处接着下」续弈（支持执黑自动翻转视角及手动切换、五档难度、提示箭头、240 手判和、悔棋、重来，以及从开局谱续弈时「保存并复盘」写入历史对局并直接进入复盘室）。原谱结束不一定代表将死。
