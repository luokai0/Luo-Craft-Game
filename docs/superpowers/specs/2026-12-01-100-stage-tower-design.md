# The 100-Stage Anime Tower — Design

## Intent
Add a colossal, discoverable tower to the existing Mosslight Valley world. Its gate leads into a 100-stage progression of compact fantasy worlds. Players can return to the valley at any time and resume from their highest unlocked stage. The tower should feel like a signature anime-fantasy landmark, not a detached menu or replacement game mode.

## Goals
- Place a physically visible, traversable tower landmark and magical entrance inside the existing world bounds.
- Support 100 numbered stages, persistent highest-unlocked and cleared-floor progress, and safe return to the valley.
- Give each stage a distinct compact-world identity through ten biome families, procedural layouts, authored milestone variations and floor-specific palettes, silhouettes, hazards, enemies and rewards.
- Make milestone stages (10, 20, ... 100) visually and mechanically memorable, with stage 100 as the final encounter.
- Preserve survival, crafting, equipment, combat, character progression and existing saves.
- Keep anime art direction central: saturated but controlled color, stylized silhouettes, cel-shaded materials, emissive runes/crystals, atmospheric depth, dramatic scale and readable enemy telegraphs.
- Keep Android performance viable on lower-midrange devices through bounded geometry, pooled/reused props, limited real-time lights and no mandatory high-cost rendering features.

## Non-goals
- Do not replace Mosslight Valley or move the tower into a separate application.
- Do not create 100 separately hand-authored scene files or duplicate the entire world for every floor.
- Do not require network access, paid asset services or paid APIs.
- Do not remove or invalidate existing player saves.

## Player flow
1. Discover the tower in the main valley and approach its visible gate.
2. Interact with the gate to enter the highest unlocked stage (stage 1 initially).
3. Explore a self-contained miniature world, complete its combat/objective encounter and claim its stage sigil.
4. Unlock the next stage and receive a reward usable in the main world.
5. Use the return gate at any time to leave; save tower progress and restore the player's previous valley position.
6. Re-enter later at the highest unlocked stage; previously cleared stages remain replayable.

## Stage structure
- 100 stages grouped into ten visual families: Verdant Awakening (1–10), Frostbound Crown (11–20), Emberfall (21–30), Drowned Kingdom (31–40), Stormglass Peaks (41–50), Hollowwood (51–60), Astral Desert (61–70), Shattered Citadel (71–80), Eclipse Realm (81–90), Celestial Throne (91–100).
- Each floor is a compact generated layout with a safe arrival area, readable critical path, optional reward branch, encounter arena, and exit/sigil.
- A deterministic floor seed derived from world seed and floor index makes replay layouts stable without coupling tower generation to the valley's RNG.
- Milestone floors get authored set-piece layouts and boss identities; other floors use biome-specific procedural combinations.
- A floor is cleared only after its objective is completed; reaching the exit alone must not auto-clear it.

## Architecture
- A focused TowerSystem owns the exterior landmark, gate interaction, floor state, stage-world generation, floor completion, return position and tower save data.
- The existing game controller remains authoritative for player movement, combat, inventory, world clock and save-file orchestration. TowerSystem communicates through narrow callbacks/signals and does not duplicate those systems.
- Tower state is plain serializable data: highest unlocked floor, cleared-floor IDs, active floor, and saved valley return coordinates. No live nodes or resources are written to JSON.
- Existing save version is incremented with a backward-compatible default for older saves.

## Art and technical constraints
- Use Godot 4.7 and the existing GL Compatibility baseline; do not rely on volumetric fog, SDFGI, SSAO or screen-space effects.
- Reuse the existing anime palette and material conventions. Use a small number of emissive materials and one controlled key light per stage at most.
- Keep floor geometry bounded and collision simple; all gates, walls and hazards need collision that agrees with visible geometry.
- Stage generation must be deterministic and tested across seeds, with a guaranteed reachable route from arrival to objective and exit.
- Tower entry/exit must never strand the player below the terrain or outside world bounds.
- Existing valley quest, resource, equipment, survival and save behavior must remain intact.

## Acceptance criteria
- The tower is visible from a meaningful distance and has a physically interactive gate.
- Floors 1–100 can be represented and visited; locked floors cannot be entered.
- A cleared floor unlocks exactly the next floor; repeated claims do not duplicate rewards.
- Leaving during a floor preserves the unlocked/cleared state and safely returns the player to the valley.
- Save/reload preserves tower progress and remains compatible with version-9 saves.
- At least 200 deterministic floor seeds produce reachable layouts with no invalid spawn or exit.
- Headless smoke tests cover gate entry, floor completion, unlock rules, return flow, save/load and milestone floor selection.
- The Android export and smoke workflow pass before any APK is described as ready.
