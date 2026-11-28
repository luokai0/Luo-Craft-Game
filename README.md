# LUO CRAFT GAME

**An Android-first open-world survival crafting adventure.**

Luo Craft Game is a long-term, systems-driven crafting game. The ambition is premium, console-inspired world depth and presentation, engineered around real Android hardware from day one.

**Working title:** AETHERWILD: The Living Frontier  
**Engine:** Godot 4.7.x · GDScript · 3D  
**Platform:** Android only  
**Distribution:** Every successful APK build is published to a GitHub Release.

## The core idea
You awaken on a vast frontier where the land is alive. Weather, soil, water, wildlife, plants and player-built structures form connected systems. What you gather changes what can grow; what you build changes how a settlement survives; what you discover unlocks new ways to shape the world.

The goal is not to copy Minecraft or any single survival game. Luo Craft should have its own identity: **a beautiful, tactile, living world where crafting is discovery and building leaves a lasting ecological footprint.**

## Development doctrine
Before every game-development task, agents must read the router and relevant specialist skills from [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills). Follow [AGENTS.md](AGENTS.md) and the local skill mirror in [.agent-skills/](.agent-skills/).

## First playable target
1. Polished third-person Android controller and camera.
2. One valley biome.
3. Harvestable trees, stone, plants and water interactions.
4. Inventory, hotbar, crafting recipes and satisfying placement.
5. Shelter/base building with snap and free placement.
6. Day/night, weather and a small wildlife ecosystem.
7. Versioned local save/load, settings and complete mobile HUD.
8. Installable Android APK tested on physical devices and published as a GitHub Release.

## Quality bar
- Stable frame pacing and configurable visual quality on mid-range Android hardware.
- Responsive thumb-first controls, safe areas and accessibility options.
- Animation, sound, particles, haptics where supported and clear state feedback.
- Deterministic world seeds, robust saves and recovery from interruptions.
- No fake functionality, unlicensed assets or untested release claims.

## Repository map
- AGENTS.md — mandatory agent workflow and quality gate.
- .agent-skills/ — pinned working copies and provenance for upstream skills.
- docs/GAME_VISION.md — creative direction, systems and roadmap.
- game/ — Godot project, added as the first playable slice is implemented.
- .github/workflows/android-release.yml — Android build and release pipeline.

## Releases
Install the latest APK from [GitHub Releases](https://github.com/luokai0/Luo-Craft-Game/releases). Every APK produced by the release workflow is attached to a release entry.

## Credits and licenses
The game and original project materials are developed for Luo's Creations. Third-party skill files are separately attributed to [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) and remain subject to its Apache-2.0 license. External asset licenses will be recorded individually.
