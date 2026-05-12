# Tactical Lab 职责预设与 Seed 控制

> 模块：战术实验室 v0.2  
> 目标：让一次战术实验可复现，并让球员职责预设和槽位球员指派真正影响适配度和比赛模拟。  
> 日期：2026-05-12

## 1. 本轮范围

本轮在既有 Tactical Lab MVP 上补齐两个可玩性缺口：

- 固定 seed 输入：玩家可以复跑同一场实验，比较单一战术改动的影响。
- 职责预设：玩家选择阵型槽位后应用职责，职责会覆盖该槽位行为参数。
- 球员指派：玩家可以把主队球员指派到具体槽位，适配度和事件参与球员会使用该选择。

这不是最终的完整职责系统，而是职责玩法的第一层可交互版本。

## 2. 交互流程

```text
选择主队、客队、战术
  -> 输入 seed
  -> 选择一个阵型槽位
  -> 选择职责预设并应用
  -> 选择主队球员并指派到槽位
  -> 调整球队整体压迫、节奏、传球风险
  -> 运行模拟
  -> 对比适配度、文字直播和赛后报告
```

默认 seed 为 `20260512`。当输入为空或不是整数时，控制器会回退到默认 seed。

## 3. 职责预设

当前内置职责：

| 职责 | 设计意图 |
| --- | --- |
| 平衡支援 | 稳定传接、轻度前插、保持防守纪律 |
| 内切组织者 | 高内切、高自由度、高冒险传球 |
| 边路冲击手 | 高前插和下底，制造边路推进 |
| 压迫前锋 | 高逼抢和射门欲望，承担前场防守触发 |
| 拖后屏障 | 高回撤、高防守纪律，降低冒险 |

职责预设和球员指派都写入 `slot_overrides`，由 `TacticalLabService` 合并到本场实验的 `applied_tactic`。原始战术数据不会被修改。

## 4. 球员指派

球员下拉框只显示当前主队球员。玩家选择槽位后点击 `Assign`，控制器会把 `player_id` 写入该槽位覆盖。

服务层规则：

- 如果 `slot_overrides` 中的 `player_id` 属于主队球员，并且没有被其他槽位先占用，则保留该指派。
- 空槽位继续由服务自动按位置匹配球员。
- 无效或重复的 `player_id` 会被清空，再参与自动补位。

这样可以保证 MVP 阶段既支持手动布阵，又不要求玩家必须填满 11 个槽位。

## 5. 技术接口

`TacticalLabService.run_experiment()` 的第五个参数支持：

```gdscript
{
	"team_tactic": {
		"pressing": 77,
		"tempo": 72,
		"passing_risk": 68,
	},
	"slot_overrides": {
		"amr": {
			"role_id": "inverted_creator",
			"role_name": "内切组织者",
			"player_id": "player_fc_bayern_munchen_29221846",
			"behavior": {
				"inside_cut": 92,
				"risk_taking": 74,
				"freedom": 78,
			}
		}
	}
}
```

服务返回 `applied_tactic`，用于测试和调试确认本场实验实际使用的战术。

## 6. 回归测试

新增测试覆盖：

- 固定 seed 下 `TacticalLabService` 的事件和比分完全一致。
- `slot_overrides` 会写入 `applied_tactic` 并改变槽位行为。
- 显式指派的球员会保留在 `applied_tactic` 和 `fit_summary` 中。
- Tactical Lab 场景必须暴露 `SeedLineEdit`、`RolePresetOption`、`ApplyRoleButton`、`PlayerOption`、`ApplyPlayerButton`。

运行命令：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```
