# AETHERWILD — Visual Direction & Production Standard

## Target
A premium-feeling, Android-first 3D survival adventure. The first biome is Mosslight Valley. The target is stylized high-fidelity realism, not generic low-poly primitives and not noisy photorealism.

## Visual language
- **Silhouette:** readable at third-person mobile camera distance; forests mix broadleaf and conifer masses, rocks form irregular outcrops, the understory layers ferns/moss/fallen timber, riverbanks carry reeds and pebbles, and wildlife has anatomically readable proportions.
- **Palette:** deep pine and moss greens, cool river teal, slate stone, warm amber firelight, muted leather and linen. Keep gameplay resources distinguishable without relying on color alone.
- **Materials:** mostly matte natural surfaces (roughness 0.68–0.96); water is the deliberate glossy/translucent exception; metal and wet surfaces are sparse accents.
- **Lighting:** one primary sun, restrained ambient fill, fog for depth, warm local lights at camps. Avoid relying on expensive mobile-only unsupported effects.
- **Composition:** an open starter clearing, a carved meandering river, clustered woodland pockets, raised outer ridges, a walkable timber crossing, a readable earth trail and a lantern-lit shrine destination.
- **Motion:** wind is slow and layered; player locomotion has anticipation, alternating limbs and grounded foot contact; wildlife uses state-driven locomotion and idle behaviour; impacts use restrained camera and particle feedback.
- **UI:** landscape-first, touch-first, safe-area aware, high contrast, scalable text, no essential action hidden behind a tiny target.

## Technical frame
- Engine: Godot 4.7.2, GDScript, GL Compatibility renderer.
- Target: Android phones, including lower/mid-range devices.
- Reference viewport: 1280×720 landscape; UI must adapt to wider and narrower landscape aspect ratios.
- World units: one metre-like unit per gameplay unit; player capsule height 1.8.
- Repeated small foliage: MultiMesh/instancing; share materials and mesh resources.
- Keep transparent overdraw, shadow casters, real-time lights and per-frame allocations bounded.
- Use seeded generation and preserve stable world IDs for resources.

## Asset production rules
1. Approve one visual target per family before expanding the family.
2. Build variants from shared proportions, palette roles, light direction and material response.
3. Keep runtime meshes, textures, collision proxies and LODs separate where practical.
4. Use native procedural assets where they are sufficient; replace greybox/prototype meshes with authored production models when the pipeline is available.
5. No third-party asset enters the build without a source, license, modification note and attribution record.
6. Validate every family at actual camera distance on a phone-sized display.

## Current status
- Native-mesh scout and deer are **prototype visuals**, not final production character assets.
- Procedural tree canopy clusters, grass and wildflower instances establish the first foliage family.
- Terrain, river, rocks, plants, camp structures and HUD are functional prototype assets.
- game/assets/asset-manifest.json tracks provenance and status. Technical smoke checks are not visual approval.

## AAA acceptance gates
A feature cannot be called finished because it exists or compiles. It must pass:
- **Visual:** consistent silhouette, materials, lighting, animation, readable detail and native-resolution screenshot review.
- **Gameplay:** teachable, responsive, edge-case-safe interaction with meaningful feedback.
- **Audio:** correct bus routing, distinct material-specific SFX, controlled loudness and user volume settings.
- **Persistence:** versioned, atomic save/load round-trip; placed structures, harvested state, inventory and player state survive relaunch.
- **Performance:** release-like build profiled on physical devices; CPU/GPU frame times, memory, thermal behaviour and battery measured; quality tiers tested.
- **Compatibility:** install, launch, play, save and reload across a documented Android device/API/ABI matrix.
- **Accessibility:** readable text, adjustable controls, left-handed layout, motion/shake options and reduced flashing.
- **Release:** clean install and restart test, checksum, crash-free gameplay loop, release notes and reproducible build.

## Production sequence
1. Stabilize movement, camera, interaction and survival loop.
2. Finish resource gathering, crafting progression, construction placement and inventory UX.
3. Build a coherent production-quality player rig and wildlife rigs with proper locomotion/idle/interaction states.
4. Expand the environment into authored landmark beats layered over deterministic terrain; add foliage LOD and density tiers.
5. Add ambient, footsteps, harvest, crafting, construction, wildlife and UI audio with bus-based settings.
6. Add weather and ecology only when their visual and gameplay feedback is legible and affordable on target devices.
7. Profile and tune Low/Medium/High presets on physical Android hardware.
8. Complete the 10–15 minute vertical slice, then expand content only after the slice is polished.

## Non-negotiable honesty
Until the vertical slice passes all gates on physical Android devices, describe the project as an evolving playable prototype/alpha. “AAA” is the production target, not a label to apply prematurely.
