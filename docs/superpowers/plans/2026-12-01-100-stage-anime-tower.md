# 100-Stage Anime Tower Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a physical anime-fantasy tower in Mosslight Valley with 100 replayable miniature worlds, persistent progression and safe return to the main world.

**Architecture:** Add a focused TowerSystem that owns the tower landmark, floor data, deterministic stage generation and transitions. Keep the existing game controller authoritative for player combat, inventory and survival, and serialize tower progress as plain data through the existing save system.

**Tech Stack:** Godot 4.7, typed GDScript, existing GL Compatibility renderer, current smoke-test and Android GitHub Actions workflow.

**Spec:** `docs/superpowers/specs/2026-12-01-100-stage-tower-design.md`

## Global Constraints
- Preserve the current Mosslight Valley world, player controller, survival, crafting, RPG and combat systems.
- Use the existing anime-fantasy art direction and Godot 4.7 APIs.
- Keep the feature offline and free of paid services or runtime asset dependencies.
- Preserve version-9 saves with a backward-compatible migration/default.
- Keep geometry, lights and effects within Android-friendly budgets.
- Do not claim an APK is ready until the current commit's Android workflow publishes it.

## Review Focus
- Floor generation determinism and disconnected layouts: add 200-seed connectivity test.
- Locked-floor entry and invalid floor indices: test 0, 1, 100 and 101.
- Repeated sigil claims and reward duplication: test idempotent clear handling.
- Leaving mid-stage and returning after reload: test saved return position and active floor.
- Legacy version-9 save: test loading it with default tower progress.

---

### Task 1: Tower progression data model

**Files:**
- Create: `game/scripts/systems/tower_progression.gd`
- Test: `game/tests/smoke_test.gd`

**Interfaces:**
- `floor_theme(floor: int) -> Dictionary`
- `floor_seed(world_seed: int, floor: int) -> int`
- `can_enter(floor: int, highest_unlocked: int) -> bool`
- `complete_floor(floor: int, highest_unlocked: int, cleared: Array[int]) -> Dictionary`
- `validate_floor(floor: int) -> bool`

- [ ] Write smoke assertions for floor bounds, ten theme bands, deterministic seeds, unlock progression and idempotent completion.
- [ ] Run the smoke test and confirm the new assertions fail before implementation.
- [ ] Implement typed, pure progression functions; do not depend on scene nodes or global RNG.
- [ ] Run the smoke test and confirm all progression assertions pass.
- [ ] Commit the progression model and tests.

### Task 2: Physical tower landmark and gate

**Files:**
- Create: `game/scripts/systems/tower_system.gd`
- Modify: `game/scripts/game.gd`
- Test: `game/tests/smoke_test.gd`

**Interfaces:**
- `configure(game: Node3D, world: Node3D, player: CharacterBody3D, terrain_height: Callable) -> void`
- `handle_interaction(target: Node3D) -> bool`
- `enter_floor(floor: int) -> bool`
- `return_to_valley() -> void`

- [ ] Assert tower node, visible gate, collision proxy and interaction metadata exist.
- [ ] Implement a distant-readable silhouette: tiered dark stone shaft, gold anime-rune bands, cyan/violet emissive gate, surrounding broken monoliths and a clear approach.
- [ ] Place the landmark within validated world bounds and align its foundation to the terrain sampler.
- [ ] Route gate interaction before resource-only interaction checks.
- [ ] Verify the player can approach and interact without disturbing existing gathering or enemy interaction.
- [ ] Commit the landmark and gate.

### Task 3: Compact stage-world generator

**Files:**
- Modify: `game/scripts/systems/tower_system.gd`
- Create if needed: `game/scripts/world/tower_stage_generator.gd`
- Test: `game/tests/smoke_test.gd`

**Interfaces:**
- `generate_stage(floor: int, seed: int) -> Dictionary`
- `is_stage_layout_connected(layout: Dictionary) -> bool`

- [ ] Write tests for safe spawn, reachable objective, reachable exit and bounded dimensions over 200 seeds.
- [ ] Run tests and confirm failure before implementation.
- [ ] Generate plain layout data independently from scene rendering, using floor-derived RNG.
- [ ] Validate connectivity; repair or reject invalid layouts before instancing geometry.
- [ ] Dress each stage family with distinct anime palette, silhouettes, props, sky tint and a limited set of emissive accents.
- [ ] Ensure milestone floors 10, 20, ... 100 use authored set-piece layouts and boss metadata.
- [ ] Run the seed sweep and smoke tests; commit the generator.

### Task 4: Stage objectives, encounters and rewards

**Files:**
- Modify: `game/scripts/systems/tower_system.gd`
- Modify: `game/scripts/game.gd`
- Modify: `game/scripts/actors/duskfang.gd` only if enemy hooks need extension.
- Test: `game/tests/smoke_test.gd`

- [ ] Add objective state and test that the exit sigil cannot clear a stage before its objective.
- [ ] Integrate existing combat/enemy defeat signals instead of duplicating combat logic.
- [ ] Add stage-family encounter compositions and milestone boss encounters with readable anime telegraphs.
- [ ] Add idempotent rewards that use the existing inventory/equipment progression.
- [ ] Verify stage clear unlocks exactly the next floor and replaying a cleared floor cannot duplicate its reward.
- [ ] Commit objective and encounter flow.

### Task 5: Return flow and persistence

**Files:**
- Modify: `game/scripts/systems/tower_system.gd`
- Modify: `game/scripts/game.gd`
- Modify: `game/tests/smoke_test.gd`

- [ ] Test save payload fields and version-9 legacy defaults before changing the save schema.
- [ ] Add tower progress and valley return coordinates as plain JSON-safe values.
- [ ] Increment save version and load old saves with floor 1 unlocked and no cleared stages.
- [ ] Test leaving mid-stage, saving, reloading, and resuming without losing tower progress or valley position.
- [ ] Verify autosave and manual save remain atomic through the existing SaveSystem.
- [ ] Commit persistence.

### Task 6: Android and visual verification

**Files:**
- Modify: `game/tests/smoke_test.gd` as needed.
- Modify: `.github/workflows/android-release.yml` only if a real workflow gap is found.

- [ ] Run Godot import, script compile, smoke tests and the 200-seed sweep.
- [ ] Run the main scene headlessly and inspect script/runtime errors.
- [ ] Verify low-cost renderer compatibility: no volumetric fog/SDFGI/SSAO dependency; bounded light and geometry counts.
- [ ] Run the Android release workflow and inspect each job and exported artifact.
- [ ] Commit only verified fixes; report the exact run and artifact state.
