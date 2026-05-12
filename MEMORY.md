# Legendary Football Manager Memory

## 2026-05-11 Godot 项目骨架

- 初始化 Godot 4.x 项目骨架，入口为 `project.godot` 和 `scenes/ui/main.tscn`。
- 建立基础 Autoload 服务：`EventBus`、`DataRepository`、`SaveService`、`GameSession`。
- 静态 MVP 数据先采用 JSON：俱乐部、球员、联赛、战术、事件。
- 测试入口为 `tests/run_all.gd`，可通过 `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd` 运行。
- `scripts/verify_project_skeleton.sh` 提供不依赖 Godot 的文件结构校验。
- 服务脚本避免直接引用 Autoload 全局名，使用 `get_tree().root.get_node_or_null()` 并加 `is_inside_tree()` 防护，保证脚本可被测试直接加载。

## 2026-05-12 Tactical Lab MVP

- Tactical Lab 场景为 `scenes/ui/tactical_lab.tscn`，控制器为 `scripts/app/tactical_lab_controller.gd`。
- Tactical Lab 领域层位于 `scripts/domain`：模型、适配度、确定性随机流、阶段式比赛模拟器均不依赖 UI 节点。
- `TacticalLabService.run_experiment(home_id, away_id, tactic_id, seed, tactic_overrides := {})` 编排数据、适配度、模拟、文字直播和赛后报告。
- Tactical Lab UI 已支持固定 seed 输入和职责预设应用；职责覆盖通过 `slot_overrides` 合并到单场 `applied_tactic`，不会改写静态战术 JSON。
- Tactical Lab UI 已支持给主队球员指派战术槽位；服务层会保留合法 `slot_overrides[slot_id].player_id`，再自动补齐空槽位。
- 高压迫、内切、传球风险等战术原因统一通过 `reason_tags` 在事件、直播和报告之间传递。
- Godot headless 测试需要同时检查退出码和输出中的 `SCRIPT ERROR|ERROR:`，因为脚本解析错误可能不导致非零退出码。

## 2026-05-12 MVP Game Shell

- 主场景已切换为 `scenes/ui/game_shell.tscn`，控制器为 `scripts/app/game_shell_controller.gd`。
- Game Shell 采用左侧导航和右侧页面栈，固定页面为 Dashboard、Inbox、Squad、Tactics、Match、Reports、Club。
- Tactics 页面嵌入现有 `scenes/ui/tactical_lab.tscn`，后续模块页面应优先接入 Game Shell，而不是重新切换主场景。
- `game_shell_controller.gd` 在场景实例化通知和 `_ready()` 中初始化导航，保证 headless 测试同帧触发按钮也能切页。

## 2026-05-12 实验球队数据

- 使用 sortitoutsi FM26 页面导入 4 支实验球队：`club_fc_bayern_munchen`、`club_real_madrid`、`club_paris_saint_germain`、`club_manchester_city`。
- 每队导入 24 名一线队/页面表格球员，素材路径写入 `assets.logo`、`assets.stadium`、`assets.portrait`。
- 本地素材放在 `resources/images/clubs` 与 `resources/images/players`，来源清单为 `resources/asset_sources/sortitoutsi_fm26.json`。
- 真实队徽/肖像/球场图仅用于本地实验，发布前必须替换为原创或明确授权资源。

## 2026-05-12 Bug 清理基线

- 本地 Godot 版本确认为 `/Applications/Godot.app/Contents/MacOS/Godot` 4.6.2 stable。
- 技术文档示例 ID 应使用当前实验数据，例如 `club_fc_bayern_munchen`、`player_fc_bayern_munchen_28049320`、`league_elite_experiment`。
- 验证 bug 清理时需同时运行结构校验、Godot headless 脚本测试、主场景 headless 启动和 `git diff --check`。
- Godot 4.6.2 编辑器会暴露更严格的 GDScript `:=` 类型推断错误；对 Autoload `get_node_or_null()` 结果优先用普通 `var` 或显式类型。
- sortitoutsi 下载资源必须校验图片文件头，避免把 JPEG 保存为 `.webp`；PSG 球场图当前使用 `stadium.jpg`。
