# 弈阶 · 中国象棋｜Gemini 交接

## 交接基线

本轮 Dart 静态分析无问题，31 项 Flutter 测试和 Node 模拟服务测试通过。Windows 与 Web Release 已构建并按目录发布。未测真实设备音频输出、实际掉帧率和在线付费接口。下次请先跑下方验收场景。

## 先读这里

项目根目录为 D:\project\chinese-chess-learn\chinese-chess-learn。面向中文玩家，优先维护 Flutter Windows 和 Web。请使用简体中文交流。用户希望直接修改、截图验证并提供可运行目录。除非另有要求，发布时不生成 ZIP，不关闭用户正在进行的棋局。

当前最值得验证的两件事是实机连续走棋时黑方是否每次有声音，以及 Windows 和 Web 在 AI 搜索、走棋、页面切换时是否掉帧。本轮改动与验收步骤见下文。后续先读相关实现和测试，再按最新需求修改。不要重做已确认的界面或覆盖用户的本地数据。

## 源码地图

| 位置 | 职责与约定 |
| --- | --- |
| client/lib/main.dart | 应用入口、Desk 页面切换、点击处理、提示、残局判定、复盘选步和原局重试 |
| client/lib/chess.dart | 规则、走法、记谱、搜索。Board 为 90 格，索引等于行乘 9 加列，红正黑负，Move 为起止索引对。legalMove 用于单步校验，legal 枚举所有合法着法 |
| client/lib/game.dart | Game、存档、模式、对弈生命周期、难度、在线选招和报告。mode 0 自动陪练、1 在线 AI、2 固定难度、3 同屏。epoch 使悔棋或新局前发出的异步结果失效 |
| client/lib/board.dart | ChessBoard、棋子动画、将军光圈、落子与吃子音效。游戏、练习、复盘共享棋盘 |
| client/lib/theatre.dart | GameHeader、ScrollDialog、ScrollPaper、WoodButton、Art、PracticeMenu、MatchTable、ReviewRoom。Art 的裁剪坐标依赖原图尺寸 |
| client/lib/lobby.dart、records.dart、puzzles.dart | 首页、历史对局及收藏筛选、残局选题和限步面板 |
| client/lib/scenery.dart、study.dart、continuation.dart、move_analysis.dart、plum.dart、plum_data.dart、tangerine_data.dart | 将死动画、实战谱库（宣纸卷轴与木牌风格）、棋谱解析与演示（study.dart）、本地本手作用/布局影响讲解（move_analysis.dart）、独立续弈页（continuation.dart：执黑翻转视角、五档难度、提示、240 手判和、悔棋、重来、保存并转入复盘）、梅花谱八局与橘中秘得先二十局坐标谱及复盘开局镜像匹配 |
| client/lib/sounds.dart、narration.dart、settings.dart | 菜单和提子音效、背景乐、复盘朗读、声音与密钥设置。AI 实战语音在 theatre.dart |
| client/lib/deepseek.dart、server/coach.cjs、server/engine.js | 客户端直连及 Node 服务端两条 AI 路径。改选招或点评 JSON 格式时两边一起改，候选必须合法 |
| client/assets、client/pubspec.yaml | 美术、声音和资源清单。背景含横屏 `mountain.png`（1344×756）与竖屏 `mountain-tall.png`（756×1344），`Scene` 按横竖屏自动切换。当前普通走棋为 move.wav，吃子为 strike.wav，选中棋子为 lift.wav。checkmate.wav 和 capture.wav 为旧素材 |
| client/courses.json、client/games.json | 321 条课程与练习、60 份棋谱。残局共 302 题，完整列表见 game.dart 的 puzzleIds，groups 保留原学棋目录。课程编号用于存档，新增时追加并维护分组 |
| client/test、server/test-online.cjs | 客户端规则和组件测试、服务端模拟模型测试 |

只在 client、server、scripts 和项目文档中维护源文件。普通 Flutter 环境可以直接构建 client。本机另有 .build-tools/client 工作副本，带 Windows 插件链接。仅修改副本会在同步时丢失。dist 是输出目录，旧版目录与 ZIP 可能仍在，核对实际启动路径。归档源码时不需要复制 .build-tools、.cosyvoice、dist、client/build 或用户密钥。

## 需要保留的体验

- 采用国风木牌、宣纸卷轴、红金印章和深色文字。顶部和弹窗复用公共组件。正式对弈只保留棋盘、双方信息、操作和必要的指导。设置页底板不透明。
- 本地练习包含同屏、自动及五档电脑、学棋和实战棋谱。根据卷轴花边宽度留内边距。残局选题固定卷轴，在纸面内滚动。检查首屏和最后一题。
- 残局允许任意合法着，参考路线外由引擎应招。只计红方步数，最后一手先判将死再判超限。中途不暴露答案。失败可重新挑战。
- 将军有印章与光环。将死保留动画，停在终局等用户选复盘或下一盘。不要恢复“绝杀无解”喊声。吃子以木棋碰撞为主。
- 复盘入口先显示历史，再打开单局。每两手一回合。点棋谱显示该手落子后局面，原局重试从此处继续，可执黑、悔棋、返回原进度，不修改原谱。
- AI 对练参考水平分和最近五局非同屏记录，每四回合微调。第一回合、每四回合和部分风险步给点评。红方长考 35 秒提示一次。实战使用系统 TTS，可关语音保留文字。在线接口失败时回退本地选招。
- SharedPreferences 主键 yijie.flutter.v1，学习棋谱 study.v1，音频配置 menuMusic、matchMusic、coachVoice。不要清空存档做排查。旧局没有耗时字段，时钟只在当前页面会话计时。

## 本轮性能和音效改动

1. Game.move 接到红方合法走法后先更新局面，再对落子前局面执行 compute(evaluate, previous)。计算耗时从等待时间中扣除。评估完成前这一步尚无 loss、better、alt，保持 busy 保护，不要在这段时间结算或持久化临时棋谱。
2. 选子只检查该子的目标点。棋盘木纹和棋子用 RepaintBoundary 隔离。时钟用 ValueNotifier 刷新文字，长考提示变化才触发整桌重建。
3. 原先音效依赖动画完成回调，下一手取消动画会漏播。现在按阵营和吃子类型复用播放器，300 毫秒移动在 216 毫秒触发落点声。快速连续走棋会先补发上一步，悔棋和离开页面取消未触发声音。减少动画模式立即触发。
4. 新测试覆盖红黑连续走棋、黑方吃子、悔棋静音、评估中撤销。onImpact 是测试观察入口，不验证声卡实际输出。未做实机帧率对比或双端扬声器验收，不能用测试通过代替听测。

## 本机验证及发布

PowerShell 7，在根目录执行。以下命令沿用本机 Flutter 3.38.5、Dart 3.10.4 和已有依赖缓存。第一次在新机器搭建时，先在 client 下用常规 Flutter SDK 执行 flutter pub get，再用 flutter analyze、flutter test、flutter build windows --release 和 flutter build web --release。常规构建打包时省略 -BuildDirectory。

~~~powershell
$ErrorActionPreference = 'Stop'
$t = (Resolve-Path .build-tools).Path
$env:Path = "$t\flutter\bin;$t;$env:Path"
$env:PUB_CACHE = "$t\pub"
$env:NUGET_PACKAGES = "$t\nuget"
$env:FLUTTER_ROOT = "$t\flutter"
$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:CI = 'true'
$dart = "$t\flutter\bin\cache\dart-sdk\bin\dart.exe"
$tool = "$t\flutter\bin\cache\flutter_tools.snapshot"
Copy-Item client/lib/*.dart "$t\client\lib" -Force
Copy-Item client/test/*.dart "$t\client\test" -Force
Copy-Item client/assets/* "$t\client\assets" -Recurse -Force
Copy-Item client/pubspec.yaml,client/courses.json,client/games.json "$t\client" -Force
node server/test-online.cjs
if ($LASTEXITCODE) { throw '服务测试失败' }
Push-Location "$t\client"
try {
  & $dart analyze
  if ($LASTEXITCODE) { throw '分析失败' }
  & $dart $tool --no-version-check test --no-pub --reporter expanded
  if ($LASTEXITCODE) { throw '测试失败' }
  & $dart $tool --no-version-check build windows --release --no-pub
  if ($LASTEXITCODE) { throw 'Windows 构建失败' }
  & $dart $tool --no-version-check build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run
  if ($LASTEXITCODE) { throw 'Web 构建失败' }
} finally { Pop-Location }
.\scripts\package.ps1 -Target Windows -BuildDirectory .build-tools/client/build
.\scripts\package.ps1 -Target Web -BuildDirectory .build-tools/client/build
~~~

- 上述同步适用于当前扁平目录。依赖或原生工程变更时同步对应项目文件并重新解析依赖。复制不会自动移除旧文件，排查残留时注意副本和发布目录。
- Windows 运行 dist/yijie-windows/yijie.exe，不能只复制 exe。运行中可能锁定 DLL 或 data，先保留旧窗口并另选新目录验证。
- Web 在 dist/yijie-flutter-web 执行 node server.cjs，用浏览器访问 http://localhost:4180 。不要直接双击 index.html。
- 在线配置见 README.md。用户密钥只通过设置或本机环境配置，不写入源码、测试、截图或交接文档。模拟服务测试不代表实际付费模型质量。
- 可选本地 CosyVoice 由 server/start-voice.ps1 启动，地址 http://127.0.0.1:9880/tts 。本地复盘优先调用，失败回退系统语音。它与实时指导棋是两条语音路径。
- 本机 .build-tools/client/test 下的 practice_temp.dart、book_temp.dart、records_temp.dart、guide_temp.dart 可单独用 Flutter test 指定文件生成预览。它们是本机构建辅助文件，部分用模拟数据，不随源码或发布包交付。

## 下一轮验收

1. 在同屏对局依次走 70→67、7→24、54→45、19→82，最后一步黑炮吃红马。快速与正常节奏各听一次，四步均应有声，最后一次是吃子声。再验证电脑应招、AI 应招、将死、悔棋、关闭动画、撤销和返回主页。
2. 若事件触发仍无声，分别查音频资源清单、播放器状态、Windows 输出设备、Web 首次用户交互和 TTS 并发。勿以提高系统音量掩盖漏播。
3. 在 profile 模式用 Flutter DevTools 对比首步与连续走棋的 UI 和 Raster 帧耗时。Web 的 compute 不提供原生后台 isolate，优先确认搜索是否卡住主线程。大存档的同步 JSON 序列化、残局偏离参考路线后的同步 rank 也值得测量。
4. 复查 390×844、800×600、1280×720、1920×1080。横竖屏检查卷轴上下沿、长文本、弹窗、棋盘选中及将军状态。对外报告区分自动化测试、截图、真实接口与听测。


