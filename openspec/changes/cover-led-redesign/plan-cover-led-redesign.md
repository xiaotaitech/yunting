# cover-led-redesign Implementation Plan

> **For agentic workers:** execute via `/opsx:apply` (subagent-driven-development or executing-plans). Tick tasks.md as tasks complete.

**Goal:** 界面中性、颜色来自书；书架改封面网格；进度数字可信。

**Architecture:** 纯函数（进度、取色、对比度）在 `domain/` 与 `features/common/`；`BookTheme` 把色调变成局部 Theme；界面组件只读 Theme。

**Tech Stack:** Flutter / Dart、flutter_riverpod、drift、flutter_test。

**Spec:** `proposal.md`, `specs/`, `design.md` in this change directory — the binding authority.

## Global Constraints

- 不改抽屉导航，不恢复底部导航，不恢复书架上的续听大卡片。
- 不打包自定义字体（安装包要留在 jsDelivr 20MB 上限内）。
- 不改应用图标与品牌标志。
- 不改播放核心、下载、登录、网盘访问的行为。
- 不请求第三方封面或刮削服务。
- 不修演示模式要求登录的问题（另行派单）。
- 文档、界面文案、规格一律用简体中文；规格里的 SHALL/MUST 保留英文关键字。
- `flutter analyze` 与全量 `flutter test` — run once by the controller at verification, not per task.

公共前置：`cd ~/workspace/my-tools/yunting && source ./env.sh && cd app`；改 provider 或 arb 后跑 `dart run build_runner build -d` / `flutter gen-l10n`。每个任务：先写测试并看到失败，再实现，测试通过后勾选 tasks.md 一起提交。

---

### Task 1.1: 进度与剩余时间
**Satisfies:** `library-catalog` → 刚开始听；`cover-led-visuals` → 部分章节时长已知、倍速影响剩余时间、时长全部未知
**Model:** sonnet
**Kind:** code
**Files:** `lib/domain/listening_progress.dart`、`lib/domain/entities.dart`；`test/domain/listening_progress_test.dart`

### Task 1.2: watchProgress
**Satisfies:** `library-catalog` → 刚开始听、书架展示进度
**Model:** sonnet
**Kind:** code
**Files:** `lib/data/local/series_dao.dart`、`lib/app/providers.dart`；`test/data/shelf_progress_test.dart`

### Task 1.3: 取色与对比度
**Satisfies:** `cover-led-visuals` → 不同的书颜色不同、灰度封面、封面读不出来、极端颜色
**Model:** opus
**Kind:** code
**Files:** `lib/features/common/book_tone.dart`；`test/features/book_tone_test.dart`

### Task 1.4: 中性主题与 BookTheme
**Satisfies:** `cover-led-visuals` → 不同的书颜色不同
**Model:** opus
**Kind:** code
**Files:** `lib/app/theme.dart`、`lib/features/common/widgets/book_theme.dart`

### Task 2.1: 排版书封
**Satisfies:** `covers` → 没有封面的中文书
**Model:** opus
**Kind:** code
**Files:** `lib/features/common/widgets/{cover_jacket,series_cover}.dart`；`test/features/cover_jacket_test.dart`

### Task 2.2: 书架网格
**Satisfies:** `library-catalog` → 书架展示进度、刚开始听、网盘文件已被删除
**Model:** opus
**Kind:** code
**Files:** `lib/features/shelf/`；`test/features/shelf_tile_test.dart`

### Task 2.3: 详情页
**Satisfies:** `listening-progress` → 详情页继续收听
**Model:** opus
**Kind:** code
**Files:** `lib/features/library/series_detail_page.dart`、`widgets/{series_header,episode_list}.dart`；`test/features/series_header_test.dart`

### Task 2.4: 播放页与底部播放条
**Satisfies:** `cover-led-visuals` → 不同的书颜色不同、部分章节时长已知
**Model:** opus
**Kind:** code
**Files:** `lib/features/player/`

### Task 2.5: 面板
**Satisfies:** `cover-led-visuals` → 选倍速
**Model:** opus
**Kind:** code
**Files:** `lib/features/player/widgets/{player_actions,sheet_shell,chapter_sheet}.dart`；`test/features/player_sheets_test.dart`

### Task 3.1: 文档
**Kind:** docs
**Model:** haiku
**Files:** `app/assets/help.md`、`README.md`。人工核对：`grep -n '继续收听' app/assets/help.md README.md`

### Task 3.2: 模拟器验证
**Kind:** verification
**Model:** haiku
书架、详情、播放页、面板、抽屉、管理模式，各看亮 / 暗；再看 1.3 倍字号与 360dp 宽。

## Uncovered scenarios

- 自动封面、断点续播、移除书籍等既有场景：行为未改，沿用现有测试。
