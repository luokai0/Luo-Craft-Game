# AETHERWILD — Mosslight Valley World Masterplan

**Status:** Approved implementation blueprint  
**Scope:** Complete playable-world land and environment pass for the existing Mosslight Valley  
**Engine:** Godot 4.7.2 / GDScript  
**Primary platform:** Android, offline-first  
**Primary renderer:** GL Compatibility; Vulkan Mobile is an optional higher tier with a tested fallback  
**World seed:** 734921 (preserve)  
**Current world generation version:** 4 (bump only when persistent world identity or placement semantics change)

---

## 0. Executive mandate

This document defines one coherent upgrade of the complete Mosslight Valley environment. It is not a proposal to replace the map, change its identity, or bolt on unrelated visual effects. The existing geography, route, landmarks, survival loop, and authored coordinates remain the foundation.

The production goal is a readable, believable, navigable temperate valley with a strong sense of place at third-person mobile camera distance. Terrain, water, paths, structures, vegetation, rocks, atmosphere, wildlife habitat, collision, resource placement, and save data must agree with one another. A change to one layer must be evaluated against every layer that depends on it.

**Implementation rule:** finish the full design and dependency map first; then make the world changes as one coordinated implementation pass. Internal work may follow technical dependencies, but do not ship a string of disconnected cosmetic commits. The integrated pass is complete only when the whole world passes geometry, navigation, determinism, renderer, save/load, and Android performance gates.

The target is not to maximize polygon count or foliage count. It is to maximize perceived quality, environmental coherence, navigation clarity, and useful interaction within a measured mobile budget.

## 1. Non-negotiable constraints

1. Preserve the current Mosslight Valley identity and spatial composition.
2. Preserve the current world seed, starter clearing, river route, bridge crossing, main trail, Wayfinder Shrine, Whispering Stone Circle, forest pockets, and ridge resource areas.
3. Preserve the current player scale (approximately 1.8 world units tall), controller, camera hierarchy, harvesting, survival, building, inventory, and save systems. World work must not destabilize them.
4. Keep the game playable offline. No runtime asset downloads, cloud dependencies, paid assets, or external services.
5. Keep Godot 4.7.2 and GDScript. Do not migrate renderer or engine as a shortcut.
6. Retain GL Compatibility as the broad-device baseline. Vulkan Mobile enhancements must have an explicit Compatibility fallback.
7. Keep all external assets pinned, hash-verified, licensed, and documented. Existing Quaternius Ultimate Nature Pack assets are CC0-1.0.
8. Use deterministic seeded generation and stable resource IDs. A reload must not reshuffle trees, rocks, plants, landmarks, or resource identities.
9. Never trade walkability or collision correctness for appearance.
10. Do not label the result production/AAA complete until visual review and profiling on physical Android hardware pass.

## 2. Verified current baseline

This section records the source state the implementation must preserve or deliberately improve.

| System | Current implementation |
|---|---|
| World footprint | Circular playable boundary inside a 92-unit radius; player is constrained and recovered if they fall below safe ground |
| Terrain | One 105 × 105 sampled grid (104 cells per side; about 1.77 units between samples) |
| Height function | Seeded broad noise, independent ridged field, detail noise, basin shaping, carved river channel and a 1.9-unit waterfall drop |
| Terrain collision | Jolt-compatible HeightMapShape3D sampled from the same height function; regression test maps render vertices to collision samples by world coordinates |
| River | One 128-row meandering surface ribbon, approximately 6.7-unit width, following the terrain height function |
| Waterfall | Mosslight Falls near z = 42, using a controlled elevation transition and low-cost mist layer |
| Main trail | Authored waypoint path; approximately 2.56-unit total width; now one continuous miter-joined indexed ribbon |
| Bridge | Old Timber Bridge crossing near z = -26; must remain walkable and connected to the path |
| Landmarks | Wayfinder Shrine at (48, -49); Whispering Stone Circle at (-43, 34) |
| Vegetation | Clustered forest pockets, 60 harvestable trees, 320 fern instances, 150 moss patches, 16 fallen logs, 108 river reeds, plus ground details and wildflowers |
| Other resources | 34 ridge rocks and 54 riverbank plants in the current resource pass |
| Shore detail | 112 instanced pebbles |
| Asset family | Five tree models, two rock models, two bush models selected from a hash-pinned CC0 nature pack, with procedural fallback |
| Atmosphere | Procedural sky, sun, ambient fill and fog; one directional shadow caster only on the Vulkan Mobile renderer |
| Wildlife | Five deer agents with simple wander/flee movement and wind-driven vegetation motion |
| Generation | Stable world seed 734921; generation version 4; separate deterministic streams for noise and scatter families |

The counts above are a baseline, not an instruction to blindly multiply objects. The first task is to improve composition, variation, grounding, and density distribution before increasing totals.

## 3. World experience and spatial plan

### 3.1 Core promise

The player wakes in a quiet, sheltered clearing and can understand the valley within seconds. The river is the dominant natural line. The old bridge provides the obvious crossing. The worn trail is a visual invitation, not a forced corridor. The shrine is the primary destination. The stone circle and outer ridges reward curiosity.

The world should communicate:
- where the player is;
- where water flows;
- where safe traversal is possible;
- where the forest thickens;
- where resources are likely to occur;
- which landmarks are reachable;
- which areas are calm, exposed, wet, rocky, or sheltered.

### 3.2 Fixed geography contract

Keep the following authored anchors unless a measured collision or terrain issue makes a tiny local correction necessary. Any such correction must be documented and must not change the overall route.

| Feature | Existing anchor / rule | Required outcome |
|---|---|---|
| Starter clearing | World origin (0, 0); first 13 units calm | Clear spawn, readable horizon, low clutter, nearby starter resources |
| Main river | Meandering north–south; centerline driven by _river_center(z) | Continuous channel, consistent banks, shallow edges, readable flow direction |
| Old Timber Bridge | Crossing near z = -26 | Deck joins both banks, no gaps, no collision snag, clear approach |
| Mosslight Falls | Waterfall transition near z = 39–44 | Visible vertical water movement, coherent plunge pool and mist, safe nearby footing |
| Mosslight Trail | Existing authored waypoint list, ending at the shrine | Continuous width, smooth joins, stable ground offset, legible shoulders |
| Wayfinder Shrine | (48, -49) | Strong silhouette from the approach, readable clearing, stable ground placement |
| Whispering Stone Circle | (-43, 34) | Optional discovery, balanced seven-stone composition, no blocked approach |
| Forest pockets | Western and eastern clusters around existing authored centers | Layered canopy masses with purposeful gaps and landmark sightlines |
| Outer ridges | Raised shoulders and boulder fields around the perimeter | Distinct skyline, exposed rock, resource reward, safe boundary readability |

The map is not to be stretched into an empty open world. The playable footprint remains compact and content-dense.

### 3.3 Route and sightline graph

**Cross-system correction discovered during implementation:** the previous trail waypoint sequence approached the river almost along its north–south centerline, while the bridge deck spans east–west across the channel. This made the intended trail/bridge crossing geometrically inconsistent. The integrated pass reroutes only the local approach: it reaches the west bank, crosses the bridge perpendicular to the river at z = -26, then rejoins the existing shrine approach. The bridge deck is widened in its north–south depth to support the trail width through the bank transitions, and its height is solved from both bank heights instead of being arbitrarily raised above the river center.

The world is organized around a golden path and optional loops:

1. **Spawn clearing:** teach movement, camera, first gatherables and the visual language of the valley.
2. **River reveal:** let the player identify the watercourse from its banks and sound.
3. **Bridge approach:** show the crossing from a readable angle; the deck and trail meet at the same elevation.
4. **Waterfall vista:** create a secondary focal point and a reason to inspect the lower/upper valley transition.
5. **Shrine approach:** use the trail, tree gaps and lantern silhouette to guide without invisible walls.
6. **Western forest loop:** denser understory, berries/fiber and the Whispering Stone Circle.
7. **Eastern forest loop:** conifer emphasis, fallen timber and quieter resource pockets.
8. **Outer ridge excursion:** visible boulder outcrops and broader valley views; return routes must remain legible.

Every major vista must have an intentional foreground, middle ground and background. Do not place dense trees, tall props or fog walls directly across a key landmark silhouette.

## 4. Target visual and physical standard

### 4.1 Visual direction

- Stylized high-fidelity naturalism; no generic low-poly replacement and no noisy photorealism.
- Deep pine, birch and moss greens; cool teal water; muted soil; slate stone; warm amber at the shrine and campfire.
- Natural roughness variation, restrained wetness, consistent scale and coherent light response.
- Large forms must read at mobile camera distance before micro-detail is added.
- Foliage silhouettes should overlap in layered masses, not form evenly spaced rows.
- Avoid visible repetition through rotation, scale, model choice, canopy grouping and density masks—without randomizing the world differently on each launch.
- Ground detail should support scale and biome identity, not become visual static.

### 4.2 Grounding standard

All static environment elements must derive their placement from the authoritative terrain sampler or a documented local support surface:
- tree trunks, rocks, bushes, resource nodes, ferns, moss, logs, reeds and flowers;
- trail vertices and bridge approaches;
- shrine and stone-circle bases;
- deer navigation and idle positions;
- construction placement validation.

No floating roots, buried harvestable collision, props hovering above slopes, or vegetation growing through the trail. Large objects need slope and clearance checks. Small ground cover may use a small, controlled offset.

### 4.3 Material standard

Create a small, coherent material library rather than one material per object:
- meadow grass / dry grass;
- damp soil / trail earth;
- moss / leaf litter;
- exposed rock / weathered stone;
- bark / dead wood;
- broadleaf foliage / conifer foliage;
- river water / wet bank;
- shrine stone / rune accent;
- reed and flower accents.

Use shared resources and vertex color or per-instance color only where it provides real variation. Avoid material duplication per instance. The Compatibility renderer must not depend on unsupported screen-space refraction or expensive shader features.

## 5. Complete world-system work packages

### WP-01 — Terrain form and geological language

**Purpose:** make the valley feel like one plausible landform, not a noise plane with props placed on top.

Work:
- Preserve the basin, broad valley floor, raised outer shoulders and carved river corridor.
- Replace the current single-scale impression with controlled multi-scale landforms: broad slope, secondary shoulder folds, restrained surface variation and a small high-frequency layer.
- Introduce domain-warped or directionally varied noise only where it improves geological continuity; avoid obvious procedural noise blobs.
- Shape ridge transitions with broad shoulders and exposed rock shelves. Keep ridges traversable where the current route expects them to be.
- Add gentle local depressions and raised ground around tree roots, boulder clusters and landmark foundations only when they remain consistent with the shared terrain function.
- Define a stable terrain material mask from elevation, slope, moisture, river distance and noise—not only raw elevation.
- Add a radial world-edge transition that communicates the playable boundary as natural ridge/forest closure, not an abrupt circular cut.
- Keep a safe, smooth spawn pad and preserve the existing valley centerline.

**Resolution strategy:**
- Current render spacing is about 1.77 units. The first integrated implementation uses a shared 257 × 257 render/collision grid across the 184-unit width (about 0.719 units per sample). This keeps visual and collision sampling identical while avoiding chunk seams.
- Evaluate an 8 × 8 terrain-chunk layout with approximately 23-unit chunks. Candidate render LOD spacing: 0.5 units near, 1 unit mid, 2 units far, 4 units horizon. These are design targets to benchmark, not permission to ship an unprofiled mesh.
- Use a seam strategy (shared boundary sampling, stitch indices or hidden skirts) and verify there are no cracks at every LOD transition.
- If chunking costs more CPU or draw calls than it saves on the target phone, retain one mesh and use a simpler higher-resolution grid. Measured results decide.
- Physics may use a coarser HeightMapShape3D than the visual mesh, but the collision surface must remain within 0.05 units of the visible ground at sampled test points and must never produce a walkable ledge mismatch.

**Acceptance:**
- Continuous silhouette and no terrain cracks.
- No player fall-through, snagging or floating.
- Spawn and landmark heights remain stable.
- No obvious visible grid facets at normal camera distance.
- Collision parity, slope and edge tests pass.
- Seed repeatability is exact.

### WP-02 — Terrain sampling, collision and navigation contract

Create one authoritative world-surface API (or a tightly grouped set of functions) for:
- height at X/Z;
- surface normal / slope;
- biome and material mask;
- moisture / wetness;
- river corridor distance;
- trail corridor distance;
- safe placement validation.

All dependent systems must query this contract instead of independently approximating ground height.

Collision:
- Retain HeightMapShape3D for the main continuous land surface unless profiling proves a better Jolt-compatible option.
- Keep terrain collision on a dedicated, documented collision layer.
- Use explicit collision proxies for bridge, rocks, trees, shrine and buildable structures.
- Decorative instancing must not create hundreds of unnecessary physics bodies.
- Validate player, deer, resource and building collision separately.
- Add ray samples across slopes, banks, bridge ends, trail bends, shoreline and landmark foundations.

Navigation:
- The first slice may use lightweight ground-following steering rather than a full navigation mesh.
- Define traversability masks from slope, water depth, obstacle radius and world boundary.
- Deer and future creatures must not walk through trees, bridge railings, shrine pillars or deep water.
- Keep the player's route open; decorative scatter must respect clearance corridors.

### WP-03 — River channel, banks and water surface

**Purpose:** make water feel embedded in the land and visually alive while preserving its existing path.

Work:
- Retain the authored meandering river centerline. Derive the visible water half-width by solving for the terrain/waterline intersection at each river row; the water surface must meet both banks instead of using a fixed width unrelated to the channel profile.
- Build a consistent cross-section: center channel, sloped submerged bed, shallow shelves, wet bank and dry transition.
- Ensure river surface height, riverbed cut and both banks agree at all samples. Use a 0.52-unit water depth above the centerline bed, a coherent river-corridor base with a 0.92-unit channel cut and a 2.2–4.8-unit bank transition, and a binary-searched waterline intersection for each row. No floating blue ribbon over an uncut flat plane.
- Introduce controlled width variation at bends and the falls approach; avoid sudden pinches or expansions.
- Create a shallow/deep visual mask from channel position and local bank geometry.
- Add subtle directional surface motion with a Compatibility-safe shader: two restrained scrolling normal/noise layers or equivalent, no mandatory screen-space refraction.
- Add shoreline foam or pale turbulence only at grounded edges, rocks and the waterfall plunge area. Keep alpha overdraw bounded.
- Add a small number of rock clusters and reeds where water speed and bank shape make sense. Keep the bridge channel unobstructed.
- Make water color respond to depth and light without relying on color alone to communicate drinkable/interactive water.

**Waterfall:**
- Preserve the existing 1.9-unit terrain drop and z ≈ 42 focal region.
- Build a readable upper lip, falling sheet or segmented ribbons, a plunge pool and restrained mist.
- Keep mist particles low-count, short-lived and distance-culled; use a static fallback on Compatibility if particle cost is excessive.
- Do not place the player spawn or critical trail on an unsafe fall edge.

**Acceptance:**
- Water has consistent direction and no visible holes.
- Banks meet terrain with no z-fighting or obvious gaps.
- Bridge deck clears the water and river corridor.
- Falls are visible from at least one authored approach angle.
- River proximity/drinking logic still works and does not depend on the visual mesh alone.

### WP-04 — Trail, shoulders and footpath integration

**Purpose:** make the path look walked-in, physically continuous and easy to follow.

Work:
- Preserve the existing authored waypoint path and 2.5-ish unit width.
- Retain the continuous miter-joined ribbon, but add a robust join policy for near-reversals, sharp bends and short segments. Clamp miter length and use a bevel/round fallback when a miter becomes visually or physically unstable.
- Generate smooth cross-sections along the path, not only at sparse control points. Interpolate the centerline with a shape-preserving curve or bounded subdivision that cannot overshoot through obstacles.
- Sample terrain height and normal for each generated cross-section. Offset the path enough to prevent z-fighting without making it float.
- Add a subtle width/edge shoulder and blend into the terrain using vertex colors or compatible decals/geometry.
- Use a material variation pattern with low contrast: packed earth, leaf litter and occasional exposed stone. Do not add a bright outline.
- Add limited edge wear, shallow ruts and embedded small stones in safe, non-colliding detail.
- Keep the spawn-to-shrine line readable from the camera; use tree gaps and landmark framing.
- Add explicit path clearance checks against trees, rocks, resources, bridge railings and landmark footprints.

**Acceptance:**
- No gaps, spikes, inverted faces or excessive widening at corners.
- No path segment buried by terrain or floating above it.
- Player collision remains smooth at every bend.
- Resources and large props do not block the main path.
- Path is visually legible without a minimap.

### WP-05 — Old Timber Bridge and crossings

**Purpose:** turn the crossing into a believable, dependable structure integrated with the banks.

Work:
- Preserve the crossing location near z = -26.
- Recalculate deck endpoints from the actual river banks and terrain heights. The bridge spans X across the river at z = -26; the trail must approach from the west bank and cross to the east bank along the deck. Solve deck elevation and small pitch from both bank heights.
- Keep deck slope within safe player traversal limits; both ends must meet the trail and ground. Increase the deck depth along the river direction to 3.8 units so the trail width and approach transitions remain supported.
- Build a coherent modular silhouette: deck planks, transverse supports, beams, posts, restrained rails and visible structural supports.
- Vary plank length/width and color subtly without random per-launch variation.
- Use simple, stable collision: one deck collider or a small number of joined collision sections; rail collision only where necessary.
- Prevent plank seams from becoming collision seams.
- Check deer route behavior and player camera collision around railings.
- Add weathering, dampness and moss to lower/support areas; keep the walking surface readable.

**Acceptance:**
- Walk across in both directions without snagging, falling or camera clipping.
- No gap between bank, trail and deck.
- Collision proxy matches the visible deck.
- Bridge remains stable after save/reload if it is later repairable or buildable.

### WP-06 — Forest composition and tree families

**Purpose:** replace scatter-looking forests with composed woodland pockets.

Work:
- Preserve western/eastern cluster identities and the current conifer/broadleaf contrast.
- Author forest zones as data: cluster centers, extents, dominant species, density, understory type, ground moisture and sightline openings.
- Keep deterministic placement with per-instance stable seeds.
- Introduce multiple tree silhouettes from existing pinned CC0 models; procedural fallback remains valid.
- Add controlled scale, rotation, species mix and spacing variation.
- Prevent tree overlap with trail, river, bridge, spawn pad, landmarks, build zones and resource nodes.
- Use tree trunk collision proxies only for gameplay-relevant trunks; do not collide with every branch/canopy.
- Improve tree grounding on slopes and adjust root contact.
- Add distance-based foliage density and visual LOD. Distant forest should become coherent canopy masses, not hundreds of individually detailed trees.
- Keep the player camera's near field clear enough to avoid foliage obscuring the character; use camera-aware fade only if it is stable and cheap.
- Use canopy wind motion sparingly and in phases; do not rotate every full tree root every frame if it causes collision or CPU problems.

**Acceptance:**
- Forests read as distinct clusters and have interior/exterior transitions.
- Landmark sightlines and trail corridors remain clear.
- No repeated obvious copy/paste pattern from normal play distance.
- Tree collisions and harvestable hit targets are reliable.
- Low quality can reduce density without changing resource identity or save IDs.

### WP-07 — Understory, ground cover and ecological layering

**Purpose:** make the ground tell the same story as the terrain and canopy.

Families:
- moss mats in damp shade;
- leaf litter and exposed roots under broadleaf trees;
- pine needles and fallen cones in conifer pockets;
- ferns and low shrubs in sheltered clearings;
- grasses and flowers in the open meadow;
- reeds and sedges at shallow water;
- pebbles and wet stones along banks;
- fallen logs in forest interiors and edges.

Work:
- Replace uniform random placement with masks driven by moisture, slope, shade proxy, river distance, forest zone and trail distance.
- Keep MultiMesh for repeated decorative detail.
- Use a small number of mesh/material families with per-instance color and scale.
- Give every family a density budget per 23-unit terrain region.
- Keep foliage out of the first 13 units around spawn, the trail corridor, bridge deck, water interaction zone and structure footprints.
- Add seasonal/harvest state only when it can be persisted deterministically; do not make purely decorative instances individual save records.
- Limit alpha textures and intersecting cards; prefer simple opaque or alpha-scissor meshes where appropriate.
- Cull by distance and reduce density on low graphics preset.

**Acceptance:**
- Ground cover transitions logically between meadow, forest, bank and ridge.
- No dense visual carpet hides resource pickup points or the ground surface.
- No decorative instance causes physics or save bloat.
- Quality presets change visual density without altering gameplay.

### WP-08 — Rock formations, ridge geology and resource outcrops

**Purpose:** make the valley perimeter feel geologically intentional and provide clear exploration rewards.

Work:
- Keep the four outer ridge resource zones.
- Replace isolated sphere-like placement with clustered, irregular outcrops using existing rock models and procedural fallback variants.
- Compose each outcrop from one dominant mass, smaller support stones, fractured edges and sparse ground debris.
- Ground and orient rocks against the local surface normal within safe slope limits.
- Avoid impossible floating rocks, repeated identical clusters and rocks that block the only route.
- Use exposed rock material masks on steep terrain and near ridge shoulders.
- Give harvestable rock nodes a clear target silhouette and separate decorative stones from harvestable IDs.
- Add a few distant skyline rock shapes only if they improve orientation and fit the existing valley boundary.

**Acceptance:**
- Outcrops read as formations, not scattered props.
- Harvestable rocks remain targetable and collision-safe.
- Ridge paths remain navigable.
- Visual rock density is not confused with resource density.

### WP-09 — Shrines, stone circle and landmark dressing

**Purpose:** turn the two existing landmarks into memorable, grounded destinations without changing their positions.

Wayfinder Shrine:
- Preserve (48, -49), the weathered pillars, broken lintel, marker and warm lantern.
- Improve stone proportions and silhouette variation; use bevels/chipped edges through authored meshes or inexpensive mesh variation, not expensive per-pixel effects.
- Seat pillar bases into the ground and validate lintel alignment.
- Add a restrained approach apron, a few grounded stones and a deliberate clearing.
- Ensure the lantern reads at distance without adding unsupported point lights.

Whispering Stone Circle:
- Preserve (-43, 34), seven stones, moss altar and teal rune.
- Vary stone height, tilt, width and weathering while keeping the circular rhythm readable.
- Ensure every stone base is grounded and the central altar is not hidden by understory.
- Keep the rune as a restrained emissive focal point with Compatibility-safe material settings.

**Acceptance:**
- Both landmarks are visible and navigable.
- Their silhouettes are recognizable at camera distance.
- No structural part floats, clips or has missing collision where interaction requires it.
- Their clearings remain open after foliage generation.

### WP-10 — Climate, lighting, fog and sky

**Purpose:** make time of day and weather reinforce the same world rather than tinting an unrelated scene.

Work:
- Preserve the existing day/night clock and day persistence.
- Establish lighting references for dawn, midday, dusk and night with consistent sun direction, color temperature, ambient fill and fog.
- Keep the key light count low. Directional shadows remain renderer-aware: Mobile may use one sun shadow; Compatibility must retain a safe fallback.
- Set shadow distance and bias from measured player visibility and scene scale; avoid shadow acne and detached shadows.
- Use fog to create depth between near trees, middle-ground forest and far ridges; never obscure the player or important navigation landmarks.
- Add subtle wind direction and strength that affect grass, ferns, reeds, tree crowns and water consistently.
- Weather candidates: clear, overcast, light rain, misty dawn. Do not ship weather states until their gameplay/visual cues and performance are validated.
- Rain must not create a full-screen particle storm. Use local ambience and sparse particles; wetness can be a material parameter or color response.
- Lightning/storm systems are out of scope for the first integrated world pass unless a clear performance and gameplay case is demonstrated.

**Acceptance:**
- Landmarks and path remain readable at all clock phases.
- Night is dark enough to feel different but not unplayable.
- Fog does not hide critical routes.
- Compatibility and Mobile renderer behavior are both tested.

### WP-11 — Wildlife habitat and environmental motion

**Purpose:** make creatures belong to the land, rather than appear as moving props.

Work:
- Keep the existing deer population and simple behavior as a baseline.
- Define habitat zones and safe wander areas; use forest edges, meadow and river-adjacent clearings.
- Keep deer away from steep ridge faces, deep water, bridge railings and blocked forest pockets.
- Use deterministic initial placement and stable per-agent seeds.
- Update distant wildlife at reduced frequency and suspend costly animation outside useful range.
- Keep ground contact aligned to terrain height and local slope.
- Wind motion should be shared across foliage families and should not move collision proxies.
- Future species/ecology expansion is a separate content phase; do not add species simply to inflate counts.

**Acceptance:**
- Deer stay on land, do not get trapped in tree collision, and remain visible from useful viewing distances.
- Their movement is stable at varying frame rates.
- Offscreen agents have a bounded CPU cost.

### WP-12 — Resource placement, regrowth and stable world identity

**Purpose:** preserve the survival loop while making resources feel naturally distributed.

Work:
- Maintain clear spatial rules: starter resources near spawn, berries/fiber around moist banks and forest edges, wood in forest pockets, stone on ridges.
- Keep a minimum spacing table per resource type.
- Reject placements inside trail, bridge, water, steep slope, landmark, spawn and construction exclusion zones.
- Separate decorative plants from harvestable plants.
- Keep stable world IDs derived from world seed, generation version and deterministic placement index.
- Persist harvested state and regrowth timers using stable IDs only.
- Quality presets may hide/reduce decorative scatter but must never remove or relocate gameplay resources.
- Add resource distribution diagnostics: counts per zone, nearest-neighbor distance, invalid slope count, blocked interaction count.

**Acceptance:**
- All expected resource counts are present and distributed by biome logic.
- No harvestable node is buried, unreachable or hidden behind a non-interactive prop.
- Save/reload preserves harvested/regrown states and resource identity.
- Changing visual density never changes gameplay inventory or resource placement.

### WP-13 — Determinism, generation versioning and save compatibility

**Purpose:** let the world evolve without corrupting existing player saves.

Work:
- Keep the current world seed and make each system use its own deterministic random stream.
- Avoid one shared RNG whose call order changes when a new flower or rock is added.
- Define stable placement IDs by family and stable slot index.
- Record world generation version in saves and validate migration behavior.
- If only visual mesh detail changes and persistent placements remain stable, avoid unnecessary generation version bumps.
- If persistent resource coordinates/IDs or map topology change, increment generation version and write an explicit migration/fallback strategy.
- Keep player-built structures and their facing, positions and materials independent of decorative regeneration.
- Verify save/load with old schema versions, harvested resources, regrowth timers, campfires, shelters and workbenches.

**Acceptance:**
- Same seed and generation version produce the same gameplay layout.
- Existing saves load without resource duplication or missing placed structures.
- Save files remain small; decorative instances are regenerated, not serialized one by one.

### WP-14 — Android rendering, memory and thermal budgets

**Purpose:** make the world look good on the actual target hardware, not only in the editor.

Reference device: Poco X3 NFC (Snapdragon 732G / Adreno 618, Android 12) as the first physical performance and visual review target. Also test at least one lower-memory/older Android device and one newer mid-range device before broad compatibility claims.

Initial budgets (to be measured and adjusted from device captures):
- Low preset: stable 30 FPS target; 33.3 ms frame budget, with headroom for gameplay and OS variation.
- Medium preset: 30 FPS stable on the reference device; target 60 FPS only on devices that sustain it thermally.
- High preset: 60 FPS target on newer mid-range/flagship hardware, not a promise for the reference device.
- Keep world CPU frame time, GPU frame time, draw calls, visible instances, texture memory, total memory, load time, thermal throttling and battery drain in the test report.
- Avoid unbounded per-frame allocations, per-instance Nodes for decorative objects, excessive transparency and multiple shadowed lights.
- Use MultiMesh, shared meshes/materials, frustum/distance culling, LOD and reduced offscreen simulation.
- Prefer static baked-looking detail over expensive real-time effects.
- Provide low/medium/high world density, view distance, shadow and effect settings only after they have measurable differences and safe defaults.

**Acceptance:**
- A repeatable fixed-seed camera path is profiled.
- Capture cold start, spawn, forest view, bridge, waterfall and shrine.
- Record frame-time percentiles and memory, not only average FPS.
- No thermal crash, sustained severe throttling or memory growth across a 15-minute loop.
- APK remains installable across the declared ABI/API matrix.

### WP-15 — Visual QA, diagnostics and acceptance harness

Build automated checks around the whole environment:
- terrain sample count, mesh index count, normal orientation and normal length;
- terrain-to-collider sample parity by world coordinates;
- terrain chunk seam/LOD boundary continuity;
- world boundary and spawn safety;
- river mesh continuity, bank coverage and water height;
- waterfall drop and plunge zone placement;
- trail topology, miter bounds, centerline deviation and ground offset;
- bridge endpoint alignment, deck slope and collider coverage;
- tree/rock/plant grounding, spacing and exclusion-zone overlap;
- landmark foundation alignment and clear approach;
- wildlife slope/water/obstacle constraints;
- stable seed and stable world IDs;
- save/load and old-generation compatibility;
- Compatibility and Mobile renderer import/run/export checks.

Visual review captures must include:
1. spawn clearing at eye-level third-person camera;
2. spawn-to-river reveal;
3. bridge from both banks;
4. waterfall from upper and lower approach;
5. trail at its sharpest bend;
6. shrine approach and front silhouette;
7. stone circle from entry and center;
8. western forest interior and edge;
9. eastern forest interior and edge;
10. outer ridge skyline and resource outcrop;
11. dawn, midday, dusk and night;
12. low-graphics and high-graphics settings.

A smoke test is not a substitute for screenshot review. A successful APK export is not a substitute for physical-device play.

## 6. World architecture and data boundaries

The current monolithic game script contains world generation, player logic, UI and survival systems. The integrated pass should move world concerns toward cohesive modules without rewriting unrelated gameplay.

Target conceptual boundaries:
- **WorldDefinition:** seed, generation version, radius, fixed landmark anchors and region definitions.
- **TerrainSampler:** height, normal, slope, moisture, biome/material masks and placement validation.
- **TerrainBuilder:** render mesh/chunks, collision heightmap and LOD transitions.
- **WaterBuilder:** river channel, water surface, banks, falls and shoreline details.
- **PathBuilder:** authored path, interpolation, joins, shoulders and clearance.
- **StructureBuilder:** bridge, shrine and stone circle.
- **BiomeScatter:** forest zones, ground cover, rocks, reeds and flowers.
- **ResourceSpawner:** stable harvestable placement IDs and exclusion zones.
- **WorldDiagnostics:** deterministic distribution and geometry validation.
- **WorldQualityProfile:** renderer-aware density, LOD, shadows, effects and distance budgets.

This is a target separation, not a demand to create 10 empty scripts. Extract a module only when it owns a coherent data contract and has tests. Keep the initial integration small enough to avoid a risky architecture rewrite.

## 7. Dependency order for the integrated implementation

The following order is an engineering dependency graph, not a series of separately shippable visual patches.

1. **Freeze the world contract:** record anchors, seed, dimensions, collision layers, generation IDs and current save assumptions.
2. **Build the shared sampler:** terrain height/normal/slope/material masks and exclusion-zone queries.
3. **Upgrade terrain geometry and collision together:** mesh resolution/chunks, LOD seams, heightmap samples, edge and spawn safety.
4. **Rebuild river and banks against the same sampler:** channel profile, water surface, foam zones, falls and bridge clearance.
5. **Rebuild trail and bridge against the final land/water geometry:** curve interpolation, joins, shoulders, deck endpoints and collision.
6. **Re-author scatter masks and placement rules:** trees, rocks, plants, understory, logs, reeds, pebbles and wildflowers.
7. **Dress and ground the landmarks:** shrine and stone circle, clearing masks, approach sightlines and collision.
8. **Connect wildlife and resources to traversability and habitat masks:** stable seeds, slope limits, water limits, regrowth IDs.
9. **Integrate lighting, wind, fog, water motion and weather candidates:** renderer-safe quality profiles.
10. **Run the complete automated suite, capture the visual review set and profile the same camera path on Android.**
11. **Fix cross-system regressions before release:** do not accept a prettier river if the bridge is broken, a richer forest if the trail is blocked, or a denser world if the phone overheats.

The world pass should be committed as a cohesive set of related changes after the integrated validation is green. The blueprint itself is committed separately so the implementation has a stable reference.

## 8. Release gates

### Gate A — Structural correctness
- No parser errors, missing resources or invalid imported models.
- World creates deterministically.
- All world anchors and generated meshes exist.
- All collision layers and proxies are valid.

### Gate B — Geometry correctness
- Terrain visual/collision parity passes.
- No mesh cracks or inverted surfaces.
- River banks, bridge, trail and landmark bases are connected.
- No player fall-through, snagging or out-of-bounds escape.

### Gate C — Gameplay correctness
- Spawn, gathering, drinking, traversal, shelter, workbench and campfire remain usable.
- Resource placement and regrowth work.
- Wildlife does not become trapped.
- Save/load preserves world state and built structures.

### Gate D — Visual correctness
- Review all required camera angles at phone resolution.
- No obvious floating props, repeated scatter grids, broken joins, clipping or landmark obstruction.
- Day/night and weather candidates preserve readability.
- Low and high quality profiles remain coherent.

### Gate E — Device performance
- Profile the Poco X3 NFC and additional Android devices.
- Measure CPU/GPU frame time, memory, thermals, battery and load time.
- Verify renderer fallback.
- No performance claims based only on editor or CI.

### Gate F — Release integrity
- CI import and smoke tests pass.
- Android APK export and ABI/package verification pass.
- APK is attached to a GitHub Release.
- Install, launch, play, save, reload and clean restart are verified on physical hardware.

## 9. Explicit non-goals for this pass

- No replacement world, new map identity or arbitrary map expansion.
- No new biome continent or procedural infinite world.
- No multiplayer, online services or runtime asset downloads.
- No wholesale player, HUD, crafting or survival redesign.
- No unprofiled high-cost global illumination, screen-space refraction, volumetric fog or dense particle storms.
- No random content inflation (hundreds of extra trees/rocks/flowers) as a substitute for composition.
- No paid asset dependency or unverified third-party asset.
- No claim of physical-device validation until an actual device run has been completed.

## 10. Completion definition

Mosslight Valley is considered upgraded only when the world behaves as one coherent environment:

- the terrain defines the river, banks, ridge and clearings;
- the river and trail follow that terrain;
- the bridge connects both banks and the path;
- vegetation and rocks respond to biome, moisture, slope and sightlines;
- landmarks sit naturally in their clearings;
- wildlife and resources respect traversability and habitat;
- collision agrees with visible geometry;
- seeds and saves preserve player-facing world identity;
- renderer fallbacks remain safe;
- the complete world is visually reviewed and profiled on Android.

**No isolated subsystem is called finished if its neighboring systems have not been rechecked.**


## 11. First integrated implementation decisions

The first coordinated implementation pass adopts these measured, low-risk decisions:

- Raise the shared terrain render/collision grid from 105 × 105 to 257 × 257 samples. Across the 184-unit width this is approximately 0.719 units per sample. This improves slope and shoreline representation without introducing chunk seams or hundreds of terrain nodes.
- Extract the authoritative terrain and biome sampling math into a dedicated `TerrainSampler` resource. All existing placement and geometry functions continue to call the same game-level wrappers, so callers retain a stable interface.
- Add slope-derived exposed-rock and moisture-derived moss color masks. Do not add a second terrain material pass or costly screen-space effect.
- Add a Compatibility-safe, time-scrolling water shader with no screen-space refraction. It uses existing river UVs and a restrained dual-wave albedo response.
- Keep the existing river width, path anchors, bridge location, landmarks and resource IDs unchanged in this first implementation. The next integrated pass may add curve interpolation and outcrop composition after the new baseline is reviewed.
- Keep a single terrain mesh for the first resolution increase. Chunking/LOD remains conditional on a measured need; the current world is only 184 units across and 66k terrain samples are a manageable starting point.
- Add regression checks for the 257 × 257 terrain, sampler consistency, slope mask bounds and river shader assignment. Existing collision parity and traversal tests remain mandatory.

These are implementation choices, not claims of physical-device performance. The reference phone must be profiled before any density or effect budget is increased.


### 11.1 Integrated river-crossing geometry decisions

- The main trail approaches the river from the west bank, crosses along X at z = -26, and continues from the east bank toward the shrine. The crossing segment is centered on the existing river centerline.
- The bridge deck remains 9.2 units across the river and becomes 3.8 units deep along the river. Its top surface is aligned to the sampled bank heights at both ends, with a small deck pitch derived from the bank-height difference.
- The river uses three vertices per row (left shoreline, center channel, right shoreline). Each row shares one water level, while the left and right shoreline distances are independently found by binary search against the same terrain sampler, because procedural terrain is not perfectly symmetric. The waterline must meet terrain within 0.06 units on both sides.
- Blend the broad terrain base toward the river centerline across the valley floor so independent noise cannot leave one bank below the waterline. Retain a 0.92-unit channel cut with a 2.2–4.8-unit bank transition and a 0.52-unit water depth. The 0.52-unit water depth is explicit and is reused by the waterfall surface.
- Regression tests must prove the trail crosses perpendicular to the river, the bridge deck meets both banks, and every river row meets the terrain at both edges.


### 11.2 Forest and shoreline placement decisions

- Ferns, moss mats and fallen logs are now generated only from valid forest-floor samples. Invalid samples are retried rather than snapped to a cluster center, which previously created visible clumps and could intrude into the trail or landmark clearings.
- Forest-floor placement uses the shared terrain slope and moisture queries. The starter clearing, trail, river corridor, shrine clearing and stone-circle clearing are explicit exclusion zones.
- Resource plants, reeds and pebbles are placed relative to the independently solved left/right river banks instead of fixed X offsets from the river centerline.
- Decorative ground grass, wildflowers and deer use dedicated deterministic random streams so adding or adjusting decorative detail does not reshuffle harvestable resource positions.
- The shrine and stone circle receive smooth, level foundation pads in the shared terrain function; the pads blend back into the surrounding land rather than adding floating flat platforms.
- Resource IDs and the authored tree/rock/plant counts remain unchanged. The pass does not add harvestables or move the authored landmarks.


### 11.3 Waterfall motion and shared vegetation wind

- The waterfall curtain now has vertical UVs and a restrained time-scrolling streak shader. The shader uses alpha prepass and does not depend on screen-space refraction.
- Fern and reed MultiMeshes share one wind-sway shader with separate amplitude/speed parameters. Sway is vertex-driven, so it does not create per-instance Nodes or per-frame CPU transform updates.
- The waterfall and foliage materials remain renderer-compatible and are covered by import/smoke checks. Physical GPU cost still requires Android profiling.


### 11.4 Physical landmark and bridge integration

- The bridge deck, both rail beams and all eight rail posts now have collision proxies that match their visible geometry.
- The Wayfinder Shrine's three pillars and lintel receive collision proxies; the foundation remains open rather than becoming an impassable solid slab.
- The Whispering Stone Circle's seven standing stones and central altar receive matching collision proxies. Decorative rune and moss remain non-blocking.
- Automated checks count the expected collision shapes so visual structures cannot silently become walk-through geometry.


### 11.5 Shared terrain sample cache and slope derivation

- Generate one 257 × 257 height buffer from the authoritative sampler. Reuse that exact buffer for terrain mesh vertices and the HeightMapShape3D collider.
- Derive per-vertex biome slope masks from neighboring cached height samples, rather than making four additional procedural height queries for every terrain vertex.
- Preserve a sampler fallback for non-grid queries (resource placement, wildlife, building placement and isolated diagnostics).
- Validate cached central-difference slopes against the sampler at representative grid positions. Keep the existing full-grid render/collision parity test.
- This is a load-time CPU reduction and data-consistency improvement; it does not reduce vertex count or visual detail. Android frame time and load-time measurement remain separate acceptance requirements.


### 11.6 Sculpted valley form, spawn meadow and multi-seed validation

- Move all terrain noise ownership into `TerrainSampler`; each field receives an independent deterministic seed derived from the world seed.
- Bend broad landforms and ridge fields with two decorrelated low-frequency warp fields. Keep fine detail separate so the terrain does not become noisy or jagged.
- Shape the outer 24% of the world into a continuous low perimeter shoulder, blending into the existing ridge field. This closes the playable basin without an abrupt circular wall.
- Add a gently levelled spawn meadow pad with a broad transition, plus a matching ground-color clearing mask. The player spawn should begin on intentionally composed terrain, not merely a random noise sample.
- Derive moisture from an independent moisture field plus a restrained river-bank and lowland influence. This makes wetness masks respond to geography rather than unrelated noise alone.
- Increment world generation version from 4 to 5 because the land surface changes. Existing save migration already preserves inventory, survival progress and placed structures while grounding the player and rebuilding world-dependent resource state on the new terrain.
- Add a 200-seed headless sweep for finite elevations/normals, flat spawn and landmark pads, a carved river channel, repeatability and distinct terrain signatures. Keep the production world seed fixed at 734921.


### 11.7 Ground-path continuity and directional river flow

- Densify the authored trail into eight samples per waypoint segment using a bounded Catmull–Rom centerline on the forest approaches.
- Keep the west-bank bridge approach, perpendicular bridge crossing and east-bank exit straight. The bridge remains the geometric anchor; smoothing must not bend the player off its deck.
- Build a single miter-joined ribbon from the dense centerline, clamp miter length, sample terrain height at every edge vertex and retain all authored waypoints exactly.
- Use the generated centerline for vegetation/resource exclusion distances so the visual trail and scatter-clearance logic agree.
- Correct the river shader's time scroll to follow the longitudinal U axis. U increases with river row/z, while V spans the channel width; the old shader moved the wave pattern across the river.
- Add a dedicated headless shader compile runner and execute it in CI after import. Resource loading alone does not force Godot's lazy shader compiler to validate source.


**Join refinement:** subdivision is adaptive rather than uniform. The forest approach/exit curves receive eight Catmull–Rom samples per authored segment; the bridge approach, crossing and exit retain their original single miter sections. This avoids introducing tiny twisted quads immediately beside the sharp bridge-corner miters while still smoothing the long approach arcs.


### 11.8 Procedural terrain surface material

- Retain terrain biome colors as vertex color; add a shared Compatibility-safe spatial material that layers two inexpensive world-space value-noise scales over those colors.
- Use world-space planar UVs derived from the terrain's X/Z coordinates, so the detail does not stretch or restart at grid cells.
- Keep the shader opaque, texture-free and low instruction-count: no screen reads, refraction, discard, alpha blending or per-pixel branches.
- Preserve the existing color masks for meadow, wet moss, riverbank soil and exposed rock; the shader adds restrained tonal/roughness variation rather than replacing the biome palette.
- Validate one UV per terrain vertex, shader resource assignment and explicit shader compilation in CI. CI must fail if the Godot shader compiler emits a shader error.


### 11.9 Biome-aware scatter, stable placement streams and terrain alignment

- Give tree, ridge-rock and river-plant placement independent seeded random streams. Cosmetic grass and flower calls must not perturb gameplay-resource positions.
- Preserve the existing resource counts and ID prefixes/order; generation version 6 records the new deterministic placement layout.
- Define the six forest cluster centers once and derive a continuous forest-influence mask from distance to those centers.
- Place meadow grass and wildflowers only in open, walkable meadow space: outside spawn exclusion, trail, river and landmark clearances, below the slope limit and outside the forest interior mask.
- Keep flowers in distinct drifts with a minimum center spacing; keep grass as a denser low-cost MultiMesh family.
- Keep ferns in forest pockets only when moisture is sufficient; keep moss patches on damp forest floor; keep reeds and pebbles on the solved riverbank shelves.
- Align ground-cover instances to the sampled terrain normal (with species-appropriate lean) so moss, grass, flowers, pebbles and reeds sit with the land rather than hovering on a flat world-up plane.
- Keep trees upright for readability and existing trunk collision; preserve the partial terrain tilt on rock outcrop clusters.
- Add placement-point metadata to each MultiMesh family and headless checks for biome masks, moisture, spacing, resource bank placement and minimum family counts.


**Meadow generation performance refinement:** the valid meadow mask is sampled once into a deterministic, minimum-spaced candidate pool (up to 720 points). Grass samples from that pool with replacement; flower drifts select unique pool entries. This avoids repeatedly evaluating trail distance, slope and forest influence for every individual instance while keeping biome validation and placement deterministic.


### 11.10 Authored forest-pocket populations and species identity

- Give each of the six existing forest pockets its own deterministic placement stream, radius, target tree population and dominant-species probability.
- Keep the current west/east ecological contrast: western pockets remain broadleaf-dominant; eastern pockets remain conifer-dominant, with controlled minority species for natural variation.
- Use balanced but non-identical pocket populations (60 trees total) instead of choosing a random cluster for every tree. Adding trees to one pocket must not reshuffle the other five.
- Keep the existing 4.8-unit minimum tree spacing, trail/river/landmark clearances and slope gate. Fallback placements must remain inside their owning pocket.
- Persist cluster index and species as node metadata for diagnostics. Keep resource IDs in their existing tree_001–tree_060 sequence.
- Increment world generation version to 7 because the persistent tree layout changes; the save migration continues to preserve player inventory, survival state and built structures.
- Add tests for all six pockets, balanced counts, stable IDs and the intended broadleaf/conifer dominance.


**Species-mix guarantee:** cluster species are selected with a remaining-quota correction. Each pocket reaches its authored conifer target exactly (rounded from its configured share), while the per-tree random stream determines which spatially distributed tree receives each species. This prevents a small pocket from accidentally losing its intended dominant species to an unlucky random roll.


### 11.11 Shared wind response for meadow grass

- Bring meadow grass into the existing foliage wind system rather than leaving the open meadow static while ferns and reeds move.
- Reuse the already validated Compatibility-safe foliage sway shader; give the short grass blades a slightly stronger, slower sway tuned to their local mesh height.
- Use per-instance color variation from the dedicated grass RNG so the shader's vertex-color output preserves the meadow palette.
- Keep flowers static as readable color accents; keep fern and reed sway strengths distinct by habitat.
- Validate shader assignment and MultiMesh color usage without adding nodes or draw calls per blade.


### 11.12 Mid-height shrub layer in forest pockets

- Add a restrained decorative shrub layer using the existing pinned CC0 Bush_1 scene, with a procedural fallback if the model is unavailable.
- Place three shrub candidates per authored forest pocket using independent deterministic cluster streams; preserve the existing 60 harvestable trees and resource IDs.
- Enforce forest-influence, slope, trail, landmark, tree-trunk, ridge-rock and shrub-to-shrub clearances. Shrubs are visual dressing only and create no new physics bodies.
- Keep the shrub count modest (18 target instances) to add a mid-height transition between tree canopies and ferns/moss without inflating draw calls.
- Validate that every forest pocket receives shrubs, all placements remain in the forest habitat mask, and no shrub overlaps a tree clearance.


## Player presentation milestone — horned kangaroo-man and overhead third-person camera

### Character silhouette and materials
- Replace the current field-scout outfit with a readable humanoid male silhouette built from native Godot meshes: broad white torso/chest, white neck/head/arms/hands, two black swept horns rooted at the forehead, and two elongated brown hind legs.
- Model each kangaroo leg as a powerful thigh, long hock, ankle joint and elongated forward foot with three small toe claws. Preserve separate hip pivots so the existing gait system can animate the legs.
- Add deterministic, instanced brown fur strands over the thighs and hocks; use two MultiMesh families, not dozens of independent scene nodes.
- Keep the avatar asset-free and compatible with the project's Compatibility renderer. Do not introduce a new external model dependency.

### Third-person camera and mobile controls
- Keep one active Camera3D, always in third-person; do not add a first-person toggle or camera.
- Start with a higher over-the-shoulder view (28° downward pitch), a 7.4 m boom and a tighter 66° field of view so the full horned silhouette and nearby ground remain visible.
- Preserve 360° yaw orbit; allow touch-drag orbit on the right side and mouse-right-drag on desktop. Clamp elevation between 8° and 55° downward.
- Extend the collision ray to the new boom length and pull the camera in before it clips into world geometry.
- Move the camera target above the taller avatar's shoulder line, but keep the camera rig parented to the physical player so movement remains responsive.

### Physical integration and acceptance tests
- Extend the CharacterBody3D capsule to enclose the horned silhouette, with its lower end still at the feet and collision mask still including terrain.
- Keep movement, gathering ray, jump, survival, inventory, save/load and world bounds unchanged.
- Verify required body/horn/leg meshes, requested material colours, fur instance counts, collision height and foot-centred capsule placement in the headless smoke test.
- Verify the camera is current, elevated, third-person only, has a working obstruction ray and responds to touch-drag yaw and pitch without escaping its elevation clamp.
