# Luo Craft World — Anime Art Direction

## Creative target
Luo Craft World is a playable anime fantasy adventure. The whole frame must read as one coherent animated world: hero, terrain, trees, creatures, sky, effects, camera and HUD share the same visual language. This is a production direction, not a title-screen-only reskin.

## Shape and character language
- Preserve the existing horned, white-bodied, digitigrade hero identity and recognizable silhouette.
- Push expressive anime readability: larger bright eyes with layered iris/pupil/highlight, visible brows, stylized dark hair locks, and a distinctive blue traveler's coat with warm gold accents.
- Favor clean silhouettes, slightly exaggerated proportions, readable equipment and distinct color blocks.
- Keep animation expressive but grounded: anticipatory lean, clear run cycle, springy jump pose, gentle idle breathing and decisive ability poses.

## Rendering
- Use toon diffuse and toon specular response for authored and imported StandardMaterial3D surfaces.
- Add restrained rim light to separate the hero and foreground objects from the environment.
- Avoid photorealistic roughness noise, muddy midtones and excessive micro-detail.
- Preserve texture and vertex-color identity on imported nature models while applying the shared toon response.
- Use the existing Mobile / GL Compatibility paths; no mandatory screen-space effects or high-cost post stack.

## Palette roles
- Sky: saturated azure overhead, pale cyan horizon, soft white cloud banks.
- Sunlight: warm ivory with peach-gold dawn and sunset transitions.
- Forest: emerald, jade and fresh spring greens with clear light/shadow grouping.
- Water: turquoise and cyan highlights over deep blue-green.
- Hero: ivory, deep indigo-blue, near-black hair/horns, bright cyan eyes and antique-gold trim.
- Magic and interaction: bright cyan/teal, warm gold, pink-white atmospheric motes.

## Sky and atmosphere
- Animated procedural cloud forms drift slowly across a layered blue sky.
- Sun glow, warm horizon tint and night stars are driven by the existing world clock.
- Small drifting pollen/petal motes add motion to otherwise still spaces; keep density low.
- Distant fog should be cool and bright in daylight, violet-blue at night, and warm at dawn/dusk.

## Motion language
- Wind is a shared environmental rhythm: canopy, grass, reeds, flowers and atmospheric motes respond together.
- Player movement uses readable run cadence, stronger arm/leg arcs, forward lean and subtle camera lift.
- Camera FOV breathes slightly during sprinting, then eases back to exploration framing.
- UI animation remains short, legible and responsive; no long unskippable transitions.

## Mobile quality bar
- Keep cloud math low-frequency and inexpensive, use a single sky shader, and batch atmospheric motes in one MultiMesh.
- Preserve collision meshes and all gameplay systems; presentation changes must not alter terrain sampling, spawn safety, save data or input.
- Validate shader compilation and gameplay smoke tests on both Mobile and GL Compatibility. Confirm visual quality on a real Android device before calling the look approved.

## Explicit exclusions
- No photorealistic PBR direction.
- No pixel-art conversion.
- No copying a specific copyrighted anime series, character, studio, or living artist.
- No replacement of the survival/crafting game loop with a different genre.
