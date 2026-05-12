# 测试文档

本目录用于记录玩法测试、技术测试和平衡测试方案。

## 测试类型

- 单元测试：比赛模拟、积分榜、训练、转会、存档等纯逻辑模块。
- 集成测试：赛季推进、比赛后结算、转会窗口、存档读档。
- 可玩性测试：玩家是否能无阻塞完成一个赛季。
- 平衡测试：强弱队表现、球员成长速度、转会价格、伤病概率。
- UI 测试：关键页面是否能正确展示数据和响应操作。

## MVP 验收标准

- 至少完成 3 次完整赛季模拟。
- 固定随机种子的比赛结果可复现。
- 存档读档后关键状态一致。
- 主要页面不存在阻塞性报错。

## Tactical Lab MVP 测试

Tactical Lab 的自动化测试入口：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

推荐使用严格输出扫描，避免 Godot 在脚本解析错误时仍返回 0：

```bash
set -o pipefail
output=$(/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd 2>&1)
printf '%s\n' "$output"
if printf '%s\n' "$output" | rg -q 'SCRIPT ERROR|ERROR:'; then
  exit 1
fi
```

当前覆盖范围：

- 球员和战术 JSON 数据形状。
- `PlayerModel`、`TacticModel`、`MatchEvent` 模型工厂。
- `FitCalculator` 对球员偏好、体能和工作投入的适配度影响。
- `RandomStream` 固定 seed 的可复现随机序列。
- `StagedMatchSimulator` 固定 seed 复现和高压迫事件影响。
- `CommentaryBuilder` 与 `ReportBuilder` 的输出结构。
- `TacticalLabService.run_experiment()` 端到端结果结构。
- `scenes/ui/tactical_lab.tscn` 可加载并实例化。

主场景启动验证：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 2
```

骨架文件验证：

```bash
sh scripts/verify_project_skeleton.sh
```
