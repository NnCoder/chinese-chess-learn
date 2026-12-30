<div align="center">

<img src="docs/screenshots/app-icon.png" width="112" height="112" alt="弈阶 · 中国象棋" />

# 弈阶 · 中国象棋

**国风跨平台中国象棋学习与对弈应用**

古谱分支研习 · 讲解此步 · 任意一步续弈 · 限步残局挑战 · 逐手复盘 · 可选 AI 陪练

![Flutter](https://img.shields.io/badge/Flutter-3.38.5-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.10.4-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/Platforms-Windows%20%7C%20Web%20%7C%20Android-8a301e)
![Tests](https://img.shields.io/badge/Tests-45%20passed-195342)

</div>

---

## 界面预览

### 主界面（横屏桌面 / 竖屏自适应）

<table>
  <tr>
    <td width="64%" align="center">
      <img src="docs/screenshots/lobby-wide.png" alt="横屏主界面" /><br />
      <sub>横屏桌面：双龙浮雕「同屏对局」横幅 + 五项四字胡桃木牌匾</sub>
    </td>
    <td width="36%" align="center">
      <img src="docs/screenshots/lobby-portrait.png" alt="竖屏主界面" /><br />
      <sub>竖屏布局：山水阁楼 + 自适应菜单栏</sub>
    </td>
  </tr>
</table>

### 对弈与复盘

<table>
  <tr>
    <td width="34%" align="center">
      <img src="docs/screenshots/play-board.png" alt="同屏对局" /><br />
      <sub>同屏对局：木纹棋盘、流畅飞行动画与走子轨迹</sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/review-room.png" alt="对局复盘" /><br />
      <sub>对局复盘：棋盘尺寸与对弈页严格统一，实战/推荐对比箭头</sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/review-report.png" alt="复盘报告" /><br />
      <sub>复盘报告：关键步分析、开局/残局推荐与朗读</sub>
    </td>
  </tr>
</table>

### 棋谱练习与残局挑战

<table>
  <tr>
    <td width="32%" align="center">
      <img src="docs/screenshots/manuals-hub.png" alt="棋谱练习入口" /><br />
      <sub>独立「棋谱练习」：古谱与实战名局分列</sub>
    </td>
    <td width="32%" align="center">
      <img src="docs/screenshots/plum-study.png" alt="梅花谱研习" /><br />
      <sub>《梅花谱》研习：战术连线与「本手解析」</sub>
    </td>
    <td width="36%" align="center">
      <img src="docs/screenshots/endgame-puzzles.png" alt="残局练习" /><br />
      <sub>残局练习：302 道一至四步连将杀法挑战</sub>
    </td>
  </tr>
</table>

---

## 核心功能

- **五大独立主菜单（统一四字牌匾）**
  - **本地练习**：同屏双人对局、五档离线人机对弈（支持自动匹配难度）、零基础学棋课程。
  - **AI 对练**：支持配置个人 DeepSeek API Key 在线对弈与智能点评；未配置或离线时自动回退本地搜索。
  - **对局复盘**：历史对局筛选与收藏、外部棋谱导入、关键步红/绿对比箭头、原局重试，并自动匹配推荐可参考的《梅花谱》/《橘中秘》开局与残局练习（支持左右镜像识别）。
  - **残局练习**：收录 **302 道**一至四步杀法练习（70 / 94 / 86 / 52 题），支持按杀法专题筛选与错题重练；允许自行变招，限步内实际将死即可过关。
  - **棋谱练习**（独立国风入口页）：
    - **《梅花谱》屏风马破当头炮八局**（巡河车 5 局 / 过河车 3 局，共 142 条路线）
    - **《橘中秘》得先篇二十局**（顺炮、右炮破单提马、列手炮与屏风马，共 222 条路线）
    - **WXF 实战棋谱精选 60 局**（共 5,239 手，按红方首着筛选）
- **棋谱深度演练与续弈**
  - 括号变着完整解析为分支树，切换支线保留下游嵌套变化。
  - **点击讲解此步**：一键展示当前着法作用、战术保护/捉子关系、子力变化与后续谱着走向。
  - **从任意一步续弈**：支持执黑自动翻转视角与手动翻转、五档 AI 难度、提示箭头、240 手判和、悔棋，以及开局谱续弈「保存并复盘」。
- **国风视觉与流畅动画**
  - 内置双开源书法子集字体：`YijieBrush`（马善政毛笔楷书，用于菜单与标题）与 `YijieKai`（霞鹜文楷，用于棋子、记谱与正文），跨平台统一呈现且无方框缺字。
  - 双龙浮雕宣纸主横幅、鎏金包角胡桃木牌匾、木纹棋盘、流畅选子/飞行/吃子/落地动画（尊重系统「减少动态效果」设置）。
  - 支持竖屏 / 宽屏 / 移动端自适应布局，对弈页与复盘页棋盘尺寸严格统一。
- **语音复盘（可选）**
  - 默认使用 `flutter_tts` 调用系统/浏览器中文语音朗读复盘报告。
  - 可选接入本机 **CosyVoice-300M-SFT** 复盘语音服务（仅监听 `127.0.0.1:9880`，棋谱单字预生成拼接零推理延迟）。

---

## 开发计划

查看[象棋学习与陪练优化顺序](docs/DEVELOPMENT_PLAN.md)。

## 项目结构

```text
chinese-chess-learn/
├── client/                  # Flutter 客户端（Windows / Web / Android）
│   ├── lib/
│   │   ├── main.dart        # 主界面路由、对局与复盘装配
│   │   ├── lobby.dart       # 国风主界面（双龙横幅、五块胡桃木牌匾）
│   │   ├── board.dart       # 棋盘与棋子渲染、飞行与吃子动画
│   │   ├── chess.dart       # 象棋规则、记谱、估值与搜索
│   │   ├── game.dart        # 存档、难度、复盘与在线请求
│   │   ├── plum.dart        # 分支棋谱解析、讲解与镜像开局匹配
│   │   ├── plum_data.dart   # 《梅花谱》八局坐标谱
│   │   ├── tangerine_data.dart # 《橘中秘》得先二十局坐标谱
│   │   ├── study.dart       # 棋谱研习页面
│   │   ├── move_analysis.dart # 讲解此步与战术关系分析
│   │   ├── continuation.dart  # 从此处接着下（续弈与翻转）
│   │   ├── puzzles.dart     # 残局练习题册
│   │   ├── records.dart     # 对局记录与筛选
│   │   ├── scenery.dart     # 独立「棋谱练习」入口与古谱列表
│   │   ├── theatre.dart     # 对弈桌、复盘室、卷轴/木牌/顶栏组件
│   │   ├── settings.dart    # 设置与 API Key 管理
│   │   ├── deepseek.dart    # DeepSeek 在线选招与复盘直连
│   │   ├── narration.dart   # 复盘语音朗读
│   │   └── sounds.dart      # 音效与背景音乐
│   ├── assets/              # 图片、字体、音效与背景音乐
│   ├── test/                # 45 项单元与组件回归测试
│   ├── courses.json         # 基础课程与 302 道残局题数据
│   └── games.json           # 60 局 WXF 实战精选数据
├── server/                  # 可选 Node.js DeepSeek 代理与本机 CosyVoice 脚本
├── scripts/                 # 题库生成、棋谱导入、一键构建打包脚本
└── docs/screenshots/        # README 预览截图
```

---

## 快速开始

### 环境要求

- [Flutter](https://flutter.dev/) 3.38.5（Dart 3.10.4）
- Windows 构建需安装 Visual Studio Desktop C++ 工具链
- 可选代理服务需 Node.js 22+

### 运行与测试

```bash
cd client
flutter pub get
flutter analyze
flutter test

# 选择目标运行
flutter run -d windows
flutter run -d chrome
```

### 一键构建与打包（Windows / Web）

在项目根目录执行（自动同步、静态检查、运行测试并输出到 `dist/`，不生成 ZIP）：

```powershell
# 全端打包（Windows + Web）
.\scripts\build-and-package.ps1

# 仅打包单端
.\scripts\build-and-package.ps1 -Target Windows
.\scripts\build-and-package.ps1 -Target Web

# 快速打包（跳过分析/测试）
.\scripts\build-and-package.ps1 -Target Web -SkipAnalyze -SkipTest
```

运行打包产物：
- **Windows**：直接双击 `dist/yijie-windows/yijie.exe`（保留同目录 DLL 与 `data/`）
- **Web**：在 `dist/yijie-flutter-web` 执行 `node server.cjs`，访问 `http://localhost:4180`

### 棋力分析与 Pikafish

单局和近十局报告用六边形图显示开局、中局、残局、精准、稳定和失误后回稳。阶段不足四手或回稳机会不足两次时，对应维度留空。单局完成 Pikafish 复核后可选择「生成 DeepSeek 点评」，将棋谱、六维分、逐回合分差和最多三个重点回合的参考变化发送给已配置的模型，可能产生 API 费用。点评随棋谱缓存，旧复核记录仅提供已保存的推荐着法。

复盘时点击「本局棋力报告」，可查看红方走棋质量、分阶段均损和训练建议。默认按分差列出三手，点选可演示实战和推荐走法。「查看全部着法」按回合排列。单手分差达到 100 计入失误，超过 250 标记为大漏。

「Pikafish 深度复核」按需逐手查询引擎，以落子前后的评分估算损失。完整结果随棋谱保存在本机，可切换回本地分析。取消或服务中断时保留原报告。两种引擎的评分尺度不同，近十局统计与等级结算仍使用原始本地记录。

点击大厅等级或「对局复盘」中的「棋力分析」，可查看学1至学9、业1至业9的分数线及近十局表现。等级以游戏内水平分估算。红方走满四手的电脑或 AI 对局参与统计，包括主动结束并复盘的练习。同屏和棋谱续弈不计分。

从 [Pikafish 官方发布页](https://github.com/official-pikafish/Pikafish/releases) 下载并解压，将适合系统的可执行文件与配套的 `pikafish.nnue` 放在同一目录。在项目根目录启动服务，使用默认文件名时可直接解压到 `.build-tools/pikafish/`。使用其他目录时指定可执行文件路径，例如

```powershell
$env:PIKAFISH_PATH = 'D:\Pikafish\Pikafish-Windows-x86-64-universal.exe'
node server/server.cjs
```

本机桌面客户端连接 127.0.0.1:4180，Web 使用同源服务，Android 真机调试可用 `adb reverse tcp:4180 tcp:4180` 转发。独立安装包需另行配置引擎服务。困难、挑战分别请求 180、650 毫秒搜索，服务不可用时由内置引擎应招。复盘可点「Pikafish 分析关键步」或「分析当前局面」查看最佳变化。该服务独立于 DeepSeek 密钥。

### 可选：在线 AI（DeepSeek）

打开应用右上角 **「设置」**，填入个人 DeepSeek API Key，点击「验证连接」后保存即可直连。
- 原生端使用系统安全存储（`flutter_secure_storage`）。
- 网页端「本次使用」仅在当前页面内存中保留密钥，刷新即清空。
- 也可通过本机代理 `server/start-ai.ps1` 或环境变量 `DEEPSEEK_API_KEY` 启动（默认模型 `deepseek-flash`，其他兼容服务可配置 `AI_BASE_URL` / `AI_MODEL` / `AI_API_KEY`）。
- **注意**：仅建议在本地或可信环境使用，切勿将未鉴权的代理暴露至公网。

### 可选：本机 CosyVoice 复盘语音

若在本机 `.cosyvoice` 目录部署了 CosyVoice-300M-SFT，在项目根目录运行 `.\server\start-voice.ps1`（默认男声，可加 `-Speaker 中文女`），服务仅监听 `127.0.0.1:9880`。重新构建的 Windows 客户端与本机 Web 页会优先调用该服务，不可用时自动切回系统语音。

### 辅助数据脚本

- 测试模型接口：`node server/test-online.cjs`
- 重建 WXF 精选棋谱：`node scripts/import-games.cjs <WXF-PGNS路径>`
- 复现残局题库：`node scripts/generate-puzzles.cjs <输出路径>`

---

## 致谢与授权

- **字体（SIL Open Font License 1.1）**
  - `client/assets/fonts/YijieKai.ttf`：基于 [LXGW WenKai / 霞鹜文楷](https://github.com/lxgw/LxgwWenKai) 按应用字符子集化生成。
  - `client/assets/fonts/YijieBrush.ttf`：基于 [Ma Shan Zheng / 马善政毛笔楷书](https://fonts.google.com/specimen/Ma+Shan+Zheng) 按菜单标题字符子集化生成。
- **古谱与实战数据**
  - 《梅花谱》与《橘中秘》着法整理自 [The World at Play 所载改编本](https://theworldatplay.com/zh-CN/puzzles/xiangqi/games#g=juzhongmi-dexian-001)，仅使用古谱着法及局名，讲解文字为本项目原创。
  - WXF 实战棋谱来自 [CGLemon WXF ICCS 棋谱汇编](https://github.com/jxsword/qp-corpus/tree/main/CGLemon-PGN/wxf/ICCS)，筛选标准起局、完整结束且合法的对局。
- **背景音乐（CC BY 4.0）**
  - *“Eastern Thought”* — Kevin MacLeod ([incompetech.com](https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100682))，授权协议：[Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/)。

---

> 本项目目前未内置任何密钥与用户存档；Android 发布签名配置仅用于本机测试。更多客户端细节请参阅 [client/README.md](client/README.md)。
