# Legendary Football Manager Memory

## 2026-05-11 Godot 项目骨架

- 初始化 Godot 4.x 项目骨架，入口为 `project.godot` 和 `scenes/ui/main.tscn`。
- 建立基础 Autoload 服务：`EventBus`、`DataRepository`、`SaveService`、`GameSession`。
- 静态 MVP 数据先采用 JSON：俱乐部、球员、联赛、战术、事件。
- 测试入口为 `tests/run_all.gd`，可通过 `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd` 运行。
- `scripts/verify_project_skeleton.sh` 提供不依赖 Godot 的文件结构校验。
- 服务脚本避免直接引用 Autoload 全局名，使用 `get_tree().root.get_node_or_null()` 并加 `is_inside_tree()` 防护，保证脚本可被测试直接加载。
