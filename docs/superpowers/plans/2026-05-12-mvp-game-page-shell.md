# MVP Game Page Shell Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the single-screen MVP with a navigable game shell that contains the core manager pages and keeps Tactical Lab available.

**Architecture:** Add a new `game_shell.tscn` main scene with a sidebar and page stack. `game_shell_controller.gd` owns page switching; individual pages remain lightweight placeholders except the Tactics page, which instances the existing `tactical_lab.tscn`.

**Tech Stack:** Godot 4.6.2, GDScript, existing `tests/run_all.gd` headless runner.

---

## File Map

- Create `scripts/app/game_shell_controller.gd`: navigation state and page switching.
- Create `scenes/ui/game_shell.tscn`: top-level MVP shell, navigation buttons, page containers.
- Modify `project.godot`: set main scene to `res://scenes/ui/game_shell.tscn`.
- Modify `tests/run_all.gd`: assert shell is main scene, page nodes exist, clicking nav buttons switches pages.
- Create `docs/modules/mvp-page-map.md`: product page map and scope.
- Modify `MEMORY.md`: record the shell navigation convention.

## Task 1: Red Tests

- [ ] **Step 1: Add failing tests**

Add assertions to `tests/run_all.gd` for:

```gdscript
ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/game_shell.tscn"
```

And instantiate `game_shell.tscn`, checking these unique nodes exist:

```gdscript
%DashboardNavButton
%InboxNavButton
%SquadNavButton
%TacticsNavButton
%MatchNavButton
%ReportsNavButton
%ClubNavButton
%DashboardPage
%InboxPage
%SquadPage
%TacticsPage
%MatchPage
%ReportsPage
%ClubPage
```

- [ ] **Step 2: Verify red**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: fail because `game_shell.tscn` does not exist and main scene is still Tactical Lab.

## Task 2: Implement Shell

- [ ] **Step 1: Create controller**

Create `scripts/app/game_shell_controller.gd` with a page map, title map, and `_show_page(page_id)` method.

- [ ] **Step 2: Create scene**

Create `scenes/ui/game_shell.tscn` with sidebar buttons and content pages. Instance `res://scenes/ui/tactical_lab.tscn` as the Tactics page.

- [ ] **Step 3: Update project**

Set `application/run/main_scene` to `res://scenes/ui/game_shell.tscn`.

- [ ] **Step 4: Verify green**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: all tests pass.

## Task 3: Docs And Full Verification

- [ ] **Step 1: Update documentation and memory**

Record the MVP page map and shell behavior.

- [ ] **Step 2: Full verification**

Run:

```bash
sh scripts/verify_project_skeleton.sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 2
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path . --quit-after 15
node --check tools/data_import/import_sortitoutsi_experiment.mjs
git diff --check
```

Expected: all commands exit 0 and Godot output contains no `SCRIPT ERROR|ERROR:`.

## Self-Review

- Spec coverage: defines all MVP pages requested before deep feature implementation.
- Placeholder scan: no placeholder steps or unknown paths.
- Type consistency: page IDs and node names are fixed in tests, scene, and controller.
