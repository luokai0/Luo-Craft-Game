# Luo Craft Game agent rules

## Mandatory skill gate
Before every game-development task, read the upstream router and the smallest relevant specialist skills from https://github.com/gamedev-skills/awesome-gamedev-agent-skills. Local mirror: `.agent-skills/upstream/`; file map: `.agent-skills/UPSTREAM.md`.

1. Read the router first.
2. Fingerprint the project. `game/project.godot` pins Godot 4.7.2 and GDScript; do not switch engines without a documented decision.
3. Classify the task and read relevant specialist SKILL.md files in full before designing or changing code. For survival crafting use `survival-crafting`; procedural world work use `procedural-gen`; game feel use `game-feel`; mobile UI use `game-ui-ux` and `godot-ui-control`; 3D scene work use `godot-3d-essentials`; physics use `godot-physics`; GDScript use `godot-gdscript`; Android packaging use `godot-export`; persistence use `save-systems`.
4. If a required skill is missing or stale, fetch the current upstream file before proceeding. Never claim to have read a skill that was not read.
5. In substantial task summaries, name the skills read and explain which decisions they informed.
6. Route to the minimum relevant 2–4 skills; expand only when the task spans disciplines.

Upstream skill files are third-party material. Preserve Apache-2.0 attribution and license notices.

## Product constraints
- Android is the only supported player platform. Every distributable APK must be attached to a GitHub Release.
- Build and test in playable vertical slices. A successful import or export alone is not a finished feature.
- Profile representative Android hardware. Establish frame-time, memory, thermal, battery, loading and APK-size budgets.
- Touch-first UX, safe areas, scalable UI, readable text, accessibility and configurable graphics are release requirements.
- Track source, license, attribution and modifications for every external asset.
- Before editor import, export or smoke testing, run `bash game/scripts/fetch_nature_assets.sh`; it downloads the pinned CC0 GLBs and verifies Git blob hashes. CI runs this automatically in both validation and Android jobs.
- Keep the asset source commit and expected hashes pinned. Never switch to an unverified asset mirror or runtime download.
- Prefer deterministic seeded generation and versioned save data.
- Do not claim AAA quality from a prototype. Earn quality through content, animation, sound, systemic depth, QA and sustained performance.

## Definition of done
A feature is done only when it works in a playable build, has appropriate tests, handles relevant edge cases and save/load, performs on target Android devices, and meets written acceptance criteria. A release candidate must install, launch, reach gameplay, save, reload and survive a clean restart.
