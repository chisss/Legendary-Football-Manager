# Tactical Lab MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable Tactical Lab where tactical parameters affect a deterministic staged AI match and produce explainable commentary/report output.

**Architecture:** Keep domain logic outside UI. `TacticalLabService` orchestrates data, fit calculation, staged simulation, commentary, and report generation. UI consumes service output and never computes match rules.

**Tech Stack:** Godot 4.x, GDScript, JSON seed data, headless test runner at `tests/run_all.gd`.

---

## File Structure

Create:

- `scripts/domain/models/player_model.gd`
- `scripts/domain/models/tactic_model.gd`
- `scripts/domain/models/match_event.gd`
- `scripts/domain/rules/fit_calculator.gd`
- `scripts/domain/simulators/random_stream.gd`
- `scripts/domain/simulators/staged_match_simulator.gd`
- `scripts/services/tactical_lab_service.gd`
- `scripts/services/commentary_builder.gd`
- `scripts/services/report_builder.gd`
- `scripts/app/tactical_lab_controller.gd`
- `scenes/ui/tactical_lab.tscn`
- `tests/simulation/test_tactical_lab.gd`

Modify:

- `project.godot`
- `tests/run_all.gd`
- `data/players/players.json`
- `data/tactics/tactics.json`
- `docs/testing/README.md`

## Task 1: Data Shape Expansion

**Files:**

- Modify: `data/players/players.json`
- Modify: `data/tactics/tactics.json`
- Create: `scripts/domain/models/player_model.gd`
- Create: `scripts/domain/models/tactic_model.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [x] **Step 1: Write failing data-shape tests**

Add tests that load players and tactics, then assert every player has `positions`, `attributes`, `preferences`, and `condition`; every tactic has `team_tactic` and `slots`.

- [x] **Step 2: Run test to verify failure**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd`  
Expected: FAIL because current seed data lacks the expanded fields.

- [x] **Step 3: Expand seed data**

Give each player full attribute, preference, and condition dictionaries. Give tactics `team_tactic` values and slot definitions for at least one formation.

- [x] **Step 4: Add model constructors**

`PlayerModel.from_dict(data)` returns normalized player data. `TacticModel.from_dict(data)` returns normalized team tactic and slots.

- [x] **Step 5: Run tests**

Run the headless command again. Expected: PASS for data-shape tests.

## Task 2: Fit Calculator

**Files:**

- Create: `scripts/domain/rules/fit_calculator.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing fit tests**

Assert that a player with low `inside_cut` preference scores lower in a slot requiring high `inside_cut`. Assert high stamina and work rate improve high-press fit.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because `FitCalculator` does not exist.

- [ ] **Step 3: Implement `FitCalculator.calculate(player, slot, team_tactic)`**

Return `score`, `grade`, `strengths`, `conflicts`, and `modifiers`. Include `execution`, `stamina_cost`, `error_risk`, and `creativity` modifiers.

- [ ] **Step 4: Run tests**

Expected: PASS for fit tests and previous data-shape tests.

## Task 3: Deterministic Random Stream

**Files:**

- Create: `scripts/domain/simulators/random_stream.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing determinism tests**

Create two streams with seed `12345` and assert five generated floats match exactly. Create a stream with a different seed and assert the sequence differs.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because `RandomStream` does not exist.

- [ ] **Step 3: Implement random stream**

Wrap `RandomNumberGenerator`, set `seed`, implement `next_float()` and `roll_chance(chance)`.

- [ ] **Step 4: Run tests**

Expected: PASS for deterministic random tests.

## Task 4: Match Event Model

**Files:**

- Create: `scripts/domain/models/match_event.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing event tests**

Assert an event dictionary contains `minute`, `phase`, `team_id`, `player_ids`, `zone`, `event_type`, `outcome`, `reason_tags`, `confidence`, and `future_2d_hint`.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because `MatchEvent` does not exist.

- [ ] **Step 3: Implement event factory**

Create `MatchEvent.create(...)` that returns a dictionary with all required fields and default empty arrays/dictionaries.

- [ ] **Step 4: Run tests**

Expected: PASS for event-shape tests.

## Task 5: Staged Match Simulator

**Files:**

- Create: `scripts/domain/simulators/staged_match_simulator.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing simulation tests**

Assert same seed returns the same event list. Assert high pressing creates more `high_press` tags than low pressing over 20 simulated matches.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because simulator does not exist.

- [ ] **Step 3: Implement staged simulation**

Implement phases: `recover_possession`, `build_from_back`, `progress_midfield`, `create_chance`, `finish_chance`, and `transition`. Each phase can emit events and update stats.

- [ ] **Step 4: Run tests**

Expected: PASS for determinism and pressing influence tests.

## Task 6: Commentary and Report Builders

**Files:**

- Create: `scripts/services/commentary_builder.gd`
- Create: `scripts/services/report_builder.gd`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing output tests**

Assert commentary contains minute and event text. Assert report aggregates `reason_tags` into tactical takeaways and recommendations.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because builders do not exist.

- [ ] **Step 3: Implement builders**

`CommentaryBuilder.build(events)` returns ordered text entries. `ReportBuilder.build(result)` returns `summary`, `key_stats`, `tactical_takeaways`, `player_notes`, and `recommendations`.

- [ ] **Step 4: Run tests**

Expected: PASS for commentary and report tests.

## Task 7: Tactical Lab Service

**Files:**

- Create: `scripts/services/tactical_lab_service.gd`
- Modify: `project.godot`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing integration test**

Assert `TacticalLabService.run_experiment(home_id, away_id, tactic_id, seed)` returns score, events, commentary, report, and fit summary.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because service is not registered.

- [ ] **Step 3: Implement service**

Load teams from `DataRepository`, calculate fit for selected slots, run simulator, build commentary and report, return one result dictionary.

- [ ] **Step 4: Register Autoload**

Add `TacticalLabService="*res://scripts/services/tactical_lab_service.gd"` to `project.godot`.

- [ ] **Step 5: Run tests**

Expected: PASS for integration test.

## Task 8: Tactical Lab UI

**Files:**

- Create: `scenes/ui/tactical_lab.tscn`
- Create: `scripts/app/tactical_lab_controller.gd`
- Modify: `project.godot`
- Test: `tests/simulation/test_tactical_lab.gd`

- [ ] **Step 1: Write failing scene test**

Assert `res://scenes/ui/tactical_lab.tscn` can be loaded and instantiated.

- [ ] **Step 2: Run test to verify failure**

Expected: FAIL because scene does not exist.

- [ ] **Step 3: Create UI scene**

Create a single-screen Control scene with team selectors, tactic sliders, slot list, fit panel, run button, commentary panel, and report panel.

- [ ] **Step 4: Implement controller**

Connect run button to `TacticalLabService.run_experiment()` and render commentary/report text into UI labels or rich text controls.

- [ ] **Step 5: Run tests**

Expected: PASS for scene load test and all domain tests.

## Task 9: Documentation and Verification

**Files:**

- Modify: `docs/testing/README.md`
- Modify: `MEMORY.md`

- [ ] **Step 1: Update testing docs**

Document the Godot headless command and the Tactical Lab test coverage expectations.

- [ ] **Step 2: Run full verification**

Run: `sh scripts/verify_project_skeleton.sh`  
Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd`  
Expected: both commands pass with no `SCRIPT ERROR` or `ERROR:`.

- [ ] **Step 3: Update memory**

Record implemented Tactical Lab modules, verification commands, and any non-obvious implementation decisions.

## Self-Review Checklist

- [ ] Game-design requirements map to Tasks 1-8.
- [ ] Technical model files are created before simulator logic.
- [ ] Simulator determinism is tested before UI work.
- [ ] UI consumes `TacticalLabService` and does not compute match rules.
- [ ] All tasks have exact file paths and verification commands.
