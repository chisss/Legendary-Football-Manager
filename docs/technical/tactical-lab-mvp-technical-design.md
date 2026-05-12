# Tactical Lab MVP 技术设计文档

> 模块：战术实验室 v0.1  
> 来源：`docs/modules/tactical-lab-mvp.md` 与 `docs/game-design/tactical-lab-mvp-game-design.md`  
> 引擎：Godot 4.x  
> 日期：2026-05-12

## 1. 技术目标

战术实验室的技术目标是建立可测试、可复现、可解释的比赛模拟核心。UI 是入口，领域层才是主系统。

关键要求：

- 模拟器输入完整数据，输出结构化结果。
- 固定随机种子能复现事件序列。
- 适配度、比赛事件和赛后报告共享同一套原因标签。
- 未来 2D 表现只消费事件数据，不重写模拟器。

## 2. 当前骨架

已有基础：`project.godot`、`scenes/ui/main.tscn`、`scripts/services/*`、`tests/run_all.gd`、`data/*/*.json`。技术实现应继续沿用当前目录与 Autoload 服务。

## 3. 模块边界

```text
Tactical Lab UI
  -> TacticalLabController
  -> TacticBuilder / FitCalculator / MatchSimulator
  -> CommentaryBuilder / ReportBuilder
  -> DataRepository
```

依赖规则：

- UI 只收集玩家输入和展示结果。
- 控制器负责编排一次实验。
- 适配度和模拟器不读取 Godot 节点。
- 报告从结构化事件和统计生成。
- 数据仓库只负责加载静态数据。

## 4. 文件结构

建议新增：`player_model.gd`、`tactic_model.gd`、`match_event.gd`、`fit_calculator.gd`、`random_stream.gd`、`staged_match_simulator.gd`、`tactical_lab_service.gd`、`commentary_builder.gd`、`report_builder.gd`、`tactical_lab_controller.gd`、`tactical_lab.tscn`、`test_tactical_lab.gd`。

可修改：`project.godot`、`tests/run_all.gd`、`data/players/players.json`、`data/tactics/tactics.json`、`docs/testing/README.md`。

## 5. 数据模型

### PlayerModel

字段：`id`、`name`、`club_id`、`positions`、`attributes`、`preferences`、`condition`。`attributes` 存技术、身体、精神属性；`preferences` 存行为习惯；`condition` 存体能、士气、伤病状态。

### TacticModel

字段：`team_tactic`、`formation_id`、`slots`。每个 slot 包含 `slot_id`、`position`、`player_id`、`behavior`。

### MatchEvent

字段：`minute`、`phase`、`team_id`、`player_ids`、`zone`、`event_type`、`outcome`、`reason_tags`、`confidence`、`future_2d_hint`。

## 6. 静态数据格式

球员 JSON 需要扩展：

```json
{"id":"player_fc_bayern_munchen_28049320","club_id":"club_fc_bayern_munchen","positions":["GK"],"attributes":{"passing":52,"stamina":68,"decision":74},"preferences":{"pressing_willingness":45,"risk_taking":35},"condition":{"fitness":100,"morale":60}}
```

战术 JSON 需要扩展：

```json
{"id":"tactic_balanced_442","team_tactic":{"mentality":"balanced","pressing":50,"tempo":50,"passing_risk":50},"slots":[]}
```

## 7. 适配度计算

`FitCalculator` 输入球员、槽位行为、球队战术，输出 `score`、`grade`、`strengths`、`conflicts`、`modifiers`。

推荐规则：

- 偏好与槽位参数差距越大，适配度越低。
- 关键能力不足时，适配度下降。
- 高压迫要求会额外读取耐力和工作投入。
- 高自由度要求会额外读取决策、视野、持球冒险。

`modifiers` 至少包含 `execution`、`stamina_cost`、`error_risk`、`creativity`。

## 8. 随机数

`RandomStream` 封装 Godot 随机源。

职责：

- 接收 seed。
- 提供 `next_float()`。
- 提供 `roll_chance(chance)`。
- 保证同一 seed 的调用序列可复现。

所有模拟随机都必须通过 `RandomStream`，禁止直接调用全局随机。

## 9. 阶段式模拟器

`StagedMatchSimulator.simulate(input)` 输入 `home_team`、`away_team`、`home_tactic`、`away_tactic`、`seed`，返回 `score`、`events`、`stats`、`player_ratings`、`reason_summary`、`seed`。

阶段顺序：

```text
recover_possession
build_from_back
progress_midfield
create_chance
finish_chance
transition
```

每个阶段输出零个或多个事件，并更新统计。

## 10. 原因标签

原因标签是解释系统的公共语言。

建议第一版：

```text
high_press
low_stamina
passing_risk
wide_attack
inside_cut
poor_fit
strong_fit
fast_tempo
defensive_line_high
player_preference_conflict
```

比赛事件、文字直播和赛后报告都应使用这些标签。

## 11. 文字直播生成

`CommentaryBuilder` 输入事件，输出文字。

规则：

- 根据 `event_type` 选择模板。
- 根据 `reason_tags` 添加解释短句。
- 保留 minute、team、player 信息。
- 不改变事件本身。

## 12. 赛后报告生成

`ReportBuilder` 输入比赛结果，输出 `summary`、`key_stats`、`tactical_takeaways`、`player_notes`、`recommendations`。报告通过统计 `reason_tags` 和阶段结果生成，不写死胜负文案。

## 13. UI 集成

`tactical_lab.tscn` 建议先做单屏工作台：

```text
顶部：主队、客队、阵型、种子
左侧：球队整体战术参数
中部：槽位列表和球员选择
右侧：适配度面板
底部：运行比赛按钮、直播、赛后报告
```

UI 控制器只调用 `TacticalLabService.run_experiment()`。

## 14. 测试策略

必须加入 headless 测试：

- 相同 seed 事件序列一致。
- 高压迫比低压迫产生更多压迫标签。
- 高传球风险增加威胁传球或失误。
- 偏好冲突降低适配度。
- 报告能聚合原因标签。

运行命令：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

## 15. 性能边界

- 单场模拟应在普通开发机上接近瞬时完成。
- 20 场连续模拟无阻塞错误。
- UI 不在滑杆拖动时运行完整比赛模拟。
- 适配度可以实时刷新，比赛模拟必须由按钮触发。

## 16. 不做内容

- 不做 2D 渲染。
- 不做联赛赛程。
- 不做转会合同。
- 不做训练成长。
- 不做复杂 AI 教练。
