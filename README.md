# LUO CRAFT GAME

**Android-first 3D survival crafting adventure.**

Working title: **AETHERWILD: The Living Frontier**  
Engine: **Godot 4.7.2 / GDScript**  
Target: **Android (ARMv7 + ARM64 + x86 + x86_64)**  
Current playable slice: **Mosslight Valley**

## First playable systems

- Third-person character controller, collision-aware SpringArm camera and touch joystick.
- Five roaming deer with simple flee/wander AI and wind-driven tree/campfire motion.
- Seeded valley terrain with a carved meandering river, Mosslight Falls, a walkable timber bridge, an authored trail, the Wayfinder Shrine and Whispering Stone Circle.
- Clustered broadleaf/conifer forests with textured Quaternius CC0 trees, bushes, berries and rocks; instanced ferns, moss carpets, fallen logs, river reeds, pebble banks, grass and wildflowers.
- Dynamic dawn/day/dusk/night sky, ambient light and fog color.
- Resource gathering for wood, stone, fiber and edible berries, with timed biome regrowth after harvesting.
- Data-driven `.tres` recipes for a stone axe, workbench-gated stone pickaxe and field torch.
- Modular atomic save/load service with backup recovery.
- Workbench, campfire and modular field shelter construction; stone tools improve gathering.
- Hunger, thirst, health and stamina survival loop; eat berries and drink from the river.
- Sprinting, shelter rest recovery and campfire healing.
- Day/night lighting cycle.
- Local versioned save data with a temporary write and backup fallback.
- Mobile HUD plus keyboard/mouse development controls.
- Multi-ABI Android export (ARMv7, ARM64, x86 and x86_64) for broader device coverage.
- Android 15 x86_64 emulator launch test in CI before every APK release.
- Custom vector-coded launcher icon: legacy, adaptive foreground/background and Android 13+ themed monochrome variants.

## World development

The complete Mosslight Valley upgrade is governed by the [World Masterplan](docs/MOSSLIGHT_WORLD_MASTERPLAN.md). It defines the full environment scope, preserved geography, implementation dependencies, Android budgets and release gates.

## Build locally

1. Install Godot **4.7.2** and matching export templates.
2. Open `game/project.godot` in Godot.
3. Run the project.
4. For Android, install the Android export templates and configure the Android SDK/JDK in Editor Settings, then export the **Android** preset.

The project uses the Compatibility renderer for broader Android device coverage. The Android APK embeds a custom vector-coded Luo Craft launcher icon with legacy, adaptive and themed variants. The APK bundles all four common Android CPU ABIs; CI verifies the native runtime libraries and launches the exported APK in an Android 15 emulator before publishing. The world mixes original procedural terrain, landmarks and foliage systems with a small, hash-pinned selection of Quaternius Ultimate Nature Pack models under CC0-1.0. Run `bash game/scripts/fetch_nature_assets.sh` before opening the project locally; CI does this automatically. The game has no runtime network dependency.

## Controls

| Action | Touch | Desktop testing |
|---|---|---|
| Move | Left virtual joystick | WASD / arrows |
| Look | Drag upper-right area | Hold right mouse and drag |
| Gather / use | ACTION | E |
| Jump | JUMP | Space |
| Craft stone axe | CRAFT | HUD button |
| Eat berries | EAT BERRIES | HUD button |
| Drink river water | ACTION near river | HUD button |
| Build field shelter | BUILD SHELTER | HUD button |
| Build workbench | BUILD BENCH | HUD button |
| Craft tools | Inventory → recipe buttons | Inventory → recipe buttons |
| Toggle torch | TORCH toggle (after crafting) | TORCH toggle (after crafting) |
| Sprint | SPRINT toggle | Hold Shift |
| Build campfire | BUILD FIRE | HUD button |
| Inventory | BAG | I |
| Save | Inventory → SAVE WORLD | F5 |

Gather 3 wood and 2 stone to craft a stone axe. Gather 4 wood and 2 stone to build a campfire. An axe improves tree yields.

## Skill-first development

Before every game-development task, read the router and relevant specialist skills from [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills). Follow [AGENTS.md](AGENTS.md), then consult the mirrored files under `.agent-skills/upstream/`. Preserve the upstream Apache-2.0 attribution and license.

## Android releases

Every successful Android APK build is intended to be attached to a GitHub Release. The APK is not considered release-ready until the import, smoke tests, export, install and device checks pass. No signed production keystore is committed; debug builds use CI-only signing material.

## Quality status

This is the first playable foundation, not a claim of finished AAA quality. Next priorities: replace remaining procedural player/deer/structure prototypes with coherent authored asset families, refine character animation and audio, deepen building and ecology systems, and test on physical Android devices.
