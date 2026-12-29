# SQLite 存储迁移计划（Android / iOS / 桌面端）

> 适用范围：仅面向 Android、iOS 与桌面端（Windows / macOS / Linux），不做 Web 端构建。

## 1. 依赖与多端适配

- 在 `client/pubspec.yaml` 引入：
  - `sqflite`
  - `sqflite_common_ffi`
  - `sqlite3_flutter_libs`（为 Windows / Linux 桌面端打包原生 SQLite 动态库）
  - `path`
- **Android / iOS**：直接使用 `sqflite` 原生接口。
- **桌面端（Windows / macOS / Linux）**：应用启动时初始化 `sqfliteFfiInit()` 与 `databaseFactory = databaseFactoryFfi`。
- **单元测试**：使用 `sqflite_common_ffi` 内存库（`inMemoryDatabasePath`），保证现有 Flutter 测试快速、独立运行。

## 2. 数据库表结构（`yijie.db`）

将原 `SharedPreferences` 中整块 JSON（`yijie.flutter.v1`）拆分为 3 张表，实现按需增量写入：

1. `meta`（`k TEXT PRIMARY KEY, v TEXT`）
   - 存放 `score`、`mode`、`difficulty`、当前棋局 `log`、`migrated_v1` 等高频更新字段。
2. `progress`（`course_id INTEGER PRIMARY KEY, status INTEGER`）
   - 存放课程与残局完成状态（`1` = `done`，`2` = `mistakes`），单题增量更新。
3. `history`（`id INTEGER PRIMARY KEY AUTOINCREMENT, sort_order INTEGER, favorite INTEGER, payload TEXT`）
   - 存放每局对局记录；结束一局或切换收藏时仅写单条记录，不再每次走棋序列化全部历史，且可突破原 100 局上限。

## 3. 旧存档无损迁移与兼容

- 首次启动若检测到 `SharedPreferences` 存在 `yijie.flutter.v1` 且 SQLite 尚未迁移，则在单个事务中自动导入 `score`、`done`、`mistakes`、`history`、`mode`、`difficulty`、`log` 并标记 `migrated_v1`。
- `menuMusic`、`matchMusic`、`coachVoice`、`puzzle.steps`、`puzzle.topic`、`study.v1` 等轻量键值开关继续留在 `SharedPreferences`。
- `Game` 对外属性与调用方式保持兼容，界面层无需大改。
