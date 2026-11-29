# Aetherwild QA & Release Gates

## Operating standard

A feature is not complete because it parses, imports, or passes a single headless test. Every player-facing change must be checked in a playable Android build, exercised through its real input path, and covered by a regression test where practical.

Keep the existing Aetherwild: The Living Frontier direction. QA fixes should preserve Mosslight Valley's authored layout, landmarks, art direction, and survival-crafting loop unless a change is explicitly approved.

## Release gates

| Gate | Required evidence |
|---|---|
| Boot and rendering | Clean install, app reaches a non-blank gameplay frame, current camera, visible world and HUD, no fatal startup or shader-link errors |
| Player physics | Capsule contacts terrain, remains grounded on slopes, can jump/land, cannot escape the finite playable region, fall recovery works |
| Touch controls | Joystick, camera drag, action buttons, inventory and multi-touch do not steal or leave each other's input active |
| Interaction | Every harvestable target is reachable, correctly identified, gathered once, removed, and regrows at its stable world ID |
| Crafting | Recipes are reachable, station gates work, missing ingredients do not consume anything, output is granted exactly once |
| Construction | Placement is valid, costs are transactional, structures have expected collision, and saved structures restore at valid terrain heights |
| Survival | Hunger, thirst, stamina and health remain time-step based; warnings are legible; recovery resets motion and state safely |
| Persistence | Atomic write, backup recovery, schema validation, autosave, app-pause/close save, quit/relaunch round-trip |
| Mobile UX | Landscape, safe areas, readable text, touch target size, inventory fit and no clipped controls at supported aspect ratios |
| Compatibility | Android APK installs and launches on emulator; renderer errors are gated; physical-device matrix is recorded before compatibility claims |
| Performance | Release-like frame-time, memory, thermal and battery measurements on target hardware; no speculative optimization |
| Release artifact | APK checksum, ABI metadata, clean install/restart evidence, release notes and verified gameplay screenshot |

## Current findings

### Fixed or covered by current regression checks

- Player terrain support now uses a native HeightMapShape3D generated from the same sampled heightfield as the visible terrain.
- The headless smoke test checks the terrain collision shape, collision layers/masks, player capsule, floor contact and a ground ray at spawn.
- Saved player positions below terrain are corrected; player velocity is cleared after restore.
- Save schema version validation rejects malformed version values and backup recovery is tested against a structurally invalid primary.
- Touch routing now defers world-camera and joystick handling to _unhandled_input, allowing HUD Controls to consume button taps first.
- Inventory opening clears stale multi-touch movement/look state.
- The player is constrained to the authored valley radius and is recovered if below the terrain.
- Android CI now checks for GLES shader-link failures and rejects effectively blank screenshots rather than treating a live process as proof of gameplay.

### Open verification items

- The Android 15 emulator uses Google SwiftShader. Compatibility builds 59/60 hit a GLES3 uniform limit (261 vectors) and rendered a blank frame; lowering light budgets did not resolve it. Mobile/Vulkan Build 62 reached the gameplay-ready marker but rendered black with VkResult 5. This is a known Godot 4.7.2 Swappy frame-pacing bug in Android Emulator gfxstream ([Godot issue #121035](https://github.com/godotengine/godot/issues/121035), fixed upstream in [PR #121701](https://github.com/godotengine/godot/pull/121701) for 4.8). CI now exports a temporary emulator-only APK with Android frame pacing disabled, while the published APK retains frame pacing for physical devices. Build 64 confirmed that this removes the Vulkan queue-present error and reaches the game-ready marker; its screenshot was still covered by the first-launch immersive-mode dialog because the tap coordinates were stale. Build 66 replaces fixed taps with accessibility-tree button-bound detection. Build 59's release asset is diagnostic only and must not be treated as playable. Require a real gameplay screenshot and inspect the physical-device build separately.
- The Mobile renderer's Android baseline is Android 9 with Vulkan; Android 7/8 need the Compatibility route. Verify fallback on those OS versions or ship a separate legacy Compatibility APK before claiming broad Android coverage.
- The user's Poco X3 NFC / Adreno 618 still requires a physical-device install and play session. Emulator success is not a substitute.
- The game currently has manual/checkpoint saves but needs a dedicated, throttled autosave path and app-pause/close persistence.
- Placed shelter, workbench and campfire need physical collision and safe placement validation; visuals alone are not enough.
- The timber bridge needs a verified walkable approach from both banks, not just a deck mesh and collision.
- River drinking proximity currently compares against a fixed X coordinate instead of the meandering river centre; test both banks along the river curve.
- The HUD day label is currently fixed at DAY 01; add a persisted world-day counter and test midnight rollover.
- Procedural placement fallback points must preserve spacing and exclusion constraints when random attempts are exhausted.
- HUD safe-area and aspect-ratio checks need a landscape resolution sweep, including narrow and ultrawide phones.
- Measure and reduce the universal APK size only after inspecting ABI and asset contributions; do not trade away required device coverage without a documented packaging decision.

## High-value next work

1. Complete renderer validation and inspect the actual Android screenshot.
2. Add dedicated throttled autosave, load the newest valid manual/autosave snapshot, and save on Android pause/close.
3. Add placement validation and collision proxies for player-built structures; make costs transactional.
4. Make the bridge traversable with tested ramps and collision.
5. Add automated UI size/safe-area checks and inspect screenshots at multiple landscape aspect ratios.
6. Add audio buses, distinct interaction feedback and user volume controls.
7. Profile a release build on physical Android hardware; record frame-time, memory, thermal and battery measurements before adding more world density.

## Reporting rules

- Separate headless validation, emulator validation and physical-device validation.
- Report exact build/run IDs and the evidence inspected.
- A release workflow can pass while a screenshot is blank; inspect the screenshot and logcat.
- Never claim broad Android compatibility from one emulator ABI.
- Keep asset provenance and license records current.
- Treat the game as an evolving playable prototype/alpha until the complete vertical slice passes the release gates above.

## Gameplay opportunities after stability work

These are additive improvements, not a redesign. Build them only after the core interaction and Android gates are stable.

- **Build placement preview:** transparent ghost, rotate controls, slope/overlap feedback, clear resource cost preview, and confirm/cancel. Never charge materials until placement succeeds.
- **Camp progression:** storage crate, bedroll/checkpoint, cooking pot, tool durability and a small set of meaningful upgrades that deepen the existing gather-craft-build loop.
- **Exploration journal:** discovered landmarks, sketch-map fragments, useful trail notes and resource observations; make the shrine and stone circle reward curiosity.
- **Living valley:** weather fronts, wind/rain ambience, deer alertness and herd movement, and resource regrowth that respects nearby structures and occupied spaces.
- **Game feel:** distinct gather/tool/build sounds, responsive button feedback, restrained footstep layers, landing feedback and clear interaction confirmation.
- **Player options:** camera sensitivity, invert look, audio sliders, text scale, vibration toggle and a readable pause/settings flow.
- **World readability:** subtle compass bearings, landmark silhouettes, trail markers and clearer water/shore transitions without adding intrusive HUD clutter.

Each addition needs one small vertical slice, a testable acceptance criterion, and a performance check on the Android target.
## Physical-device acceptance pass

Run this on the user's Poco X3 NFC (Android 12 / Adreno 618) after the release APK is available. Record pass/fail and any screen recording or logcat evidence.

1. Clean install and first launch in landscape; confirm the player appears on the terrain and does not sink or fall.
2. Hold the movement joystick while dragging the camera; then tap every HUD action button and confirm none rotates the camera or leaves movement stuck.
3. Open/close inventory during movement; confirm the player stops and stays stopped.
4. Walk from both riverbanks and drink from the meandering river at more than one Z position.
5. Walk across the timber bridge from both approaches without jumping; check the ramp transitions and side rails.
6. Gather wood, stone and berries; craft tools; build a shelter, workbench and campfire; confirm costs and collision.
7. Put the app in the background, resume it, then force-close and relaunch; verify the latest inventory, position, structures and world day restore.
8. Play for at least 10 minutes; watch frame pacing, touch latency, heat, battery use, memory pressure and any crashes.
