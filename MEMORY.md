# Legendary Football Manager Memory

## 2026-05-11 Godot 项目骨架

- 初始化 Godot 4.x 项目骨架，入口为 `project.godot` 和 `scenes/ui/main.tscn`。
- 建立基础 Autoload 服务：`EventBus`、`DataRepository`、`SaveService`、`GameSession`。
- 静态 MVP 数据先采用 JSON：俱乐部、球员、联赛、战术、事件。
- 测试入口为 `tests/run_all.gd`，可通过 `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd` 运行。
- `scripts/verify_project_skeleton.sh` 提供不依赖 Godot 的文件结构校验。
- 服务脚本避免直接引用 Autoload 全局名，使用 `get_tree().root.get_node_or_null()` 并加 `is_inside_tree()` 防护，保证脚本可被测试直接加载。

## 2026-05-12 Tactical Lab MVP

- 主场景已切换为 `scenes/ui/tactical_lab.tscn`，控制器为 `scripts/app/tactical_lab_controller.gd`。
- Tactical Lab 领域层位于 `scripts/domain`：模型、适配度、确定性随机流、阶段式比赛模拟器均不依赖 UI 节点。
- `TacticalLabService.run_experiment(home_id, away_id, tactic_id, seed, tactic_overrides := {})` 编排数据、适配度、模拟、文字直播和赛后报告。
- 高压迫、内切、传球风险等战术原因统一通过 `reason_tags` 在事件、直播和报告之间传递。
- Godot headless 测试需要同时检查退出码和输出中的 `SCRIPT ERROR|ERROR:`，因为脚本解析错误可能不导致非零退出码。

## 2026-05-12 实验球队数据

- 使用 sortitoutsi FM26 页面导入 4 支实验球队：`club_fc_bayern_munchen`、`club_real_madrid`、`club_paris_saint_germain`、`club_manchester_city`。
- 每队导入 24 名一线队/页面表格球员，素材路径写入 `assets.logo`、`assets.stadium`、`assets.portrait`。
- 本地素材放在 `resources/images/clubs` 与 `resources/images/players`，来源清单为 `resources/asset_sources/sortitoutsi_fm26.json`。
- 真实队徽/肖像/球场图仅用于本地实验，发布前必须替换为原创或明确授权资源。
