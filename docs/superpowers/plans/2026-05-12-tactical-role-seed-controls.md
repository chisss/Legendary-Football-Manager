# Tactical Role Seed Controls Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Tactical Lab experiments reproducible and let player role presets change slot behavior before simulation.

**Architecture:** Keep the service layer as the source of truth for applying tactical overrides. The UI only edits team parameters, seed, and selected slot role presets, then sends a compact override dictionary to `TacticalLabService.run_experiment()`.

**Tech Stack:** Godot 4.6.2, GDScript, existing headless test runner at `tests/run_all.gd`.

---

## File Map

- Modify `scripts/services/tactical_lab_service.gd`: accept `team_tactic` and `slot_overrides` without breaking old top-level override calls.
- Modify `scripts/app/tactical_lab_controller.gd`: add fixed seed input, role preset options, slot override state, and display role names in the slot list.
- Modify `scenes/ui/tactical_lab.tscn`: add `SeedLineEdit`, `RolePresetOption`, and `ApplyRoleButton`.
- Modify `tests/simulation/test_tactical_lab.gd`: test service-level slot override and fixed seed reproducibility.
- Modify `tests/run_all.gd`: test Tactical Lab UI exposes the new controls.
- Modify `docs/modules/tactical-lab-mvp.md`: record the new Tactical Lab workflow.
- Modify `MEMORY.md`: record implementation notes and Godot 4.6.2 verification command.

## Task 1: Service Overrides

**Files:**
- Modify: `tests/simulation/test_tactical_lab.gd`
- Modify: `scripts/services/tactical_lab_service.gd`

- [ ] **Step 1: Write failing tests**

Add tests that call `run_experiment()` with `slot_overrides` and assert the effective tactic contains the applied role behavior.

- [ ] **Step 2: Verify red**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: fail because `applied_tactic` or `slot_overrides` is not implemented.

- [ ] **Step 3: Implement service support**

Add `result["applied_tactic"]`, parse nested `team_tactic`, and apply slot behavior by `slot_id`.

- [ ] **Step 4: Verify green**

Run the same Godot test command. Expected: all tests pass.

## Task 2: UI Controls

**Files:**
- Modify: `tests/run_all.gd`
- Modify: `scripts/app/tactical_lab_controller.gd`
- Modify: `scenes/ui/tactical_lab.tscn`

- [ ] **Step 1: Write failing UI tests**

Instantiate `tactical_lab.tscn` and assert these unique nodes exist:

```gdscript
%SeedLineEdit
%RolePresetOption
%ApplyRoleButton
```

- [ ] **Step 2: Verify red**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
```

Expected: fail because the new nodes do not exist yet.

- [ ] **Step 3: Implement controls**

Add a seed line edit with a deterministic default, role preset option data in the controller, and an apply button that writes slot-specific behavior overrides.

- [ ] **Step 4: Verify green**

Run the same Godot test command. Expected: all tests pass.

## Task 3: Documentation And Final Verification

**Files:**
- Modify: `docs/modules/tactical-lab-mvp.md`
- Modify: `MEMORY.md`

- [ ] **Step 1: Update docs**

Document that Tactical Lab now supports fixed seeds and role presets that affect both fit summary and simulation.

- [ ] **Step 2: Run full verification**

Run:

```bash
sh scripts/verify_project_skeleton.sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 2
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path . --quit-after 15
node --check tools/data_import/import_sortitoutsi_experiment.mjs
git diff --check
```

Expected: all commands exit 0 and no `SCRIPT ERROR|ERROR:` appears in Godot output.

## Self-Review

- Spec coverage: advances Tactical Lab MVP, tactical setup, fixed seed reproducibility, and player role impact.
- Placeholder scan: no task depends on undefined files or unknown commands.
- Type consistency: service receives a `Dictionary` override; controller emits `team_tactic` and `slot_overrides`; tests assert the same fields.
