# Luo Craft Game — agent operating rules

## Mandatory skill gate
Before every game-development task, read the upstream router and the smallest relevant set of specialist skills from https://github.com/gamedev-skills/awesome-gamedev-agent-skills. The local mirror is under .agent-skills/upstream/ and its file map is .agent-skills/UPSTREAM.md.

1. Read the router first.
2. Fingerprint the project and choose exactly one engine. This project uses Godot 4.7.x and GDScript unless a documented decision changes it.
3. Classify the task, then read relevant specialist SKILL.md files in full before designing or changing code. Survival-crafting tasks require survival-crafting; touch HUD work requires game-ui-ux plus godot-ui-control; procedural worlds require procedural-gen; feel requires game-feel; persistence requires save-systems; profiling requires performance-optimization; 3D scene work requires godot-3d-essentials; Android packaging requires godot-export.
4. If a skill is missing or freshness is uncertain, fetch the current upstream file before proceeding. Never claim to have read a skill that was not read.
5. In substantial task summaries, name the skills read and explain which decisions they informed.
6. Route to the minimum relevant 2–4 skills; expand only when the task spans disciplines.

Upstream skill files are third-party material. Preserve Apache-2.0 attribution and license notices.

## Product constraints
- Android is the only supported player platform. Every distributable APK must be attached to a GitHub Release.
- Build and test in playable vertical slices. A successful import or export alone is not a finished feature.
- Profile representative Android hardware. Establish frame-time, memory, thermal, battery, loading and APK-size budgets.
- Touch-first UX, safe areas, scalable UI, readable text, accessibility and configurable graphics are release requirements.
- Track source, license, attribution and modifications for every external asset.
- Prefer deterministic seeded generation and versioned save data.
- Do not claim AAA quality from a prototype. Earn quality through content, animation, sound, systemic depth, QA and sustained performance.

## Definition of done
A feature is done only when it works in a playable build, has appropriate tests, handles relevant edge cases and save/load, performs on target Android devices, and meets written acceptance criteria. A release candidate must install, launch, reach gameplay, save, reload and survive a clean restart.
