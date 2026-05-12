# Tactical Lineup Slot Assignment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let players assign a specific home squad player to a Tactical Lab slot and have that assignment affect fit and match events.

**Architecture:** Keep slot assignment as a per-run override inside `slot_overrides`, so static tactic JSON remains unchanged. The UI manages selected slot/player state, and `TacticalLabService` preserves valid assigned player IDs before filling remaining slots automatically.

**Tech Stack:** Godot 4.6.2, GDScript, existing `tests/run_all.gd` headless runner.

---

## File Map

- Modify `scripts/services/tactical_lab_service.gd`: preserve `player_id` supplied in `slot_overrides` and avoid assigning that player twice.
- Modify `scripts/app/tactical_lab_controller.gd`: add player selection state, populate home squad players, and apply selected player to selected slot.
- Modify `scenes/ui/tactical_lab.tscn`: add `PlayerOption` and `ApplyPlayerButton` near role controls.
- Modify `tests/simulation/test_tactical_lab.gd`: assert requested player ID appears in `applied_tactic` and `fit_summary`.
- Modify `tests/run_all.gd`: assert Tactical Lab scene exposes player assignment controls.
- Modify `docs/modules/tactical-lab-role-seed-controls.md`: extend the workflow with player assignment.
- Modify `MEMORY.md`: record the per-run slot assignment convention.

## Task 1: Service Player Assignment

**Files:**
- Modify: `tests/simulation/test_tactical_lab.gd`
- Modify: `scripts/services/tactical_lab_service.gd`

- [ ] **Step 1: Write failing service test**

Add a test that calls:

```gdscript
service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 616161, {
	"slot_overrides": {
		"amr": {"player_id": "player_fc_bayern_munchen_29221846"}
	}
})
```

Expected assertion: `applied_tactic.slots[amr].player_id` and the `amr` fit row both equal `player_fc_bayern_munchen_29221846`.

- [ ] **Step 2: Verify red**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: fail because auto assignment overwrites explicit `player_id`.

- [ ] **Step 3: Implement preservation**

Update `_assign_players_to_slots()` to collect valid existing `player_id` values first, then only auto-fill empty slots.

- [ ] **Step 4: Verify green**

Run the same Godot test command. Expected: all tests pass.

## Task 2: UI Player Controls

**Files:**
- Modify: `tests/run_all.gd`
- Modify: `scenes/ui/tactical_lab.tscn`
- Modify: `scripts/app/tactical_lab_controller.gd`

- [ ] **Step 1: Write failing UI test**

Assert `tactical_lab.tscn` exposes:

```gdscript
%PlayerOption
%ApplyPlayerButton
```

- [ ] **Step 2: Verify red**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: fail because controls do not exist.

- [ ] **Step 3: Implement controls**

Populate `PlayerOption` from selected home team players, store `player_id` into the selected slot override, and show the assigned player name in `SlotList`.

- [ ] **Step 4: Verify green**

Run the same Godot test command. Expected: all tests pass.

## Task 3: Docs And Full Verification

**Files:**
- Modify: `docs/modules/tactical-lab-role-seed-controls.md`
- Modify: `MEMORY.md`

- [ ] **Step 1: Update docs**

Document the Tactical Lab flow as: select slot, apply role, apply player, run fixed-seed simulation.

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

- Spec coverage: implements a key Tactical Lab MVP requirement: "安排球员并查看适配度".
- Placeholder scan: all commands and file paths are concrete.
- Type consistency: `slot_overrides[slot_id].player_id` is the only player assignment contract.
