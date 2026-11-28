# AETHERWILD: The Living Frontier
## Creative direction and game design foundation

### High concept
A premium-feeling, Android-first 3D survival crafting adventure set in a mysterious frontier whose ecology responds to the player's choices. Exploration reveals materials and knowledge; knowledge unlocks crafting; crafting enables shelter, tools and machines; those constructions reshape the local environment and open new routes.

### Player fantasy
"I arrived with nothing, learned how this world works, and turned a dangerous wilderness into a thriving home without destroying the wonder that brought me here."

### Design pillars
1. **A world that reacts.** Weather, seasons, water, soil, plant growth, wildlife routines and player activity interact through understandable systems.
2. **Crafting as discovery.** Recipes are learned through observation, recovered field notes and experimentation. The interface explains why a recipe works.
3. **Building with purpose.** Modular construction supports fast snap placement and expressive free placement. Structures solve real problems: shelter, storage, cooking, farming, crafting, transport and defense.
4. **Exploration with layered rewards.** Every trip offers a near reward (materials), medium reward (recipe, landmark, shortcut) and long reward (mystery, rare biome, new technology).
5. **Premium game feel on a phone.** Strong silhouettes, tactile interactions, responsive animation, readable UI, excellent sound and stable frame pacing matter as much as feature count.
6. **Respect the player's time.** No energy timers, forced ads, pay-to-win systems or artificial grind. Offline single-player is the baseline.

### Core loop
Prepare at camp → choose an expedition goal → explore and read terrain → gather, hunt, fish and forage → manage stamina, temperature and carrying capacity → return or improvise shelter → refine materials → craft tools and structures → improve the settlement → unlock a farther frontier.

### Differentiator: the Living Weave
A systemic ecology layer links habitat health (vegetation, water, soil and disturbance), species pressure (food, shelter, season and predator/prey balance), and human footprint (harvesting, fire, building, pollution and restoration). The first slice implements only a legible subset: tree and plant regrowth, a small herbivore routine, water proximity and a simple habitat score. Deeper simulation is gated behind profiling and clear feedback.

### World structure
- Streamed regions rather than one monolithic scene.
- Hand-authored landmarks and traversal beats layered over seeded terrain.
- Initial biome: **Mosslight Valley** — temperate valley, river, pine/birch woodland, rocky ridges, ruins and sheltered starter clearing.
- Future candidates: Saltglass Coast, Ember Highlands, Mistfen, Frostline Forest and Skyroot Basin.
- Each biome gets a distinct palette, materials, ambient audio, resource ecology, weather and traversal identity.

### Crafting and progression
Resource families: raw natural, processed, crafted components and rare discoveries. Workstations create meaningful tiers: handcrafting → camp workbench → kiln/smelter → precision bench → advanced field machinery. Recipes are data-driven, with ingredients, station, unlock condition, output, time and discovery hint. Avoid hundreds of shallow recipes; each recipe must create a useful decision or unlock a possibility. Early progression reaches a satisfying shelter and reliable tools quickly.

### Survival model
Needs should be readable and non-punitive. Health and stamina are visible when relevant. Temperature and exposure are contextual with strong environmental cues. Hunger and thirst create planning decisions, not constant chores. Death and recovery rules are forgiving enough for exploration and transparent before risk.

### Controls and camera
Landscape orientation. Left thumb movement, right thumb camera, contextual interaction, jump and primary action. Contextual action changes to harvest, open, collect, talk or use based on focus. Adjustable sensitivity, invert camera, left-handed layout, button scale and opacity. Camera collision, target framing and motion-sickness options are mandatory. Controller support is desirable; touch remains primary.

### Visual identity
Stylized high-fidelity realism: handcrafted forms, coherent materials, rich atmospheric depth, restrained color grading and expressive weather. Readability at phone size beats noisy micro-detail and excessive foliage overdraw. Define scale, silhouette, palette, roughness, lighting, VFX density and asset budgets before mass production. Track provenance and licenses.

### Audio identity
Layered biome ambience, positional environmental cues, material-specific harvest sounds, readable UI feedback and adaptive music. Mix must remain clear on phone speakers and headphones; expose independent music, ambience and effects controls.

### Technical direction
Godot 4.7.x, GDScript, Android Vulkan compatibility tested with a documented fallback path. Use chunked world streaming, object pooling, LOD, culling and distance-based simulation. Data-driven resources for items, recipes, build pieces, biomes and creatures. Versioned save schema, atomic writes, rotating backups and migration tests. Offline-first single-player; multiplayer is a future research track, not a first-slice blocker.

### Performance tiers
Define a physical-device matrix before claiming support. Initial goals: mid-range Android stable 30 FPS on low; newer mid-range/flagship 60 FPS on scalable quality. Expose render scale, shadow distance, foliage density, effects, view distance and texture quality. Track CPU/GPU frame time, memory, thermal throttling, battery drain, load time and APK size. Profile real devices, never guess.

### First vertical slice: Mosslight Valley
A 10–15 minute playable loop:
1. Wake at a ruined trail shelter.
2. Learn movement, camera and contextual interaction.
3. Gather branches, stone, fiber and edible plants.
4. Craft a crude tool and repair a campfire.
5. Build a small shelter and storage crate.
6. Discover a field note unlocking a water filter or improved tool.
7. Observe wildlife and plant regrowth.
8. Save, quit, relaunch and continue with the same location, inventory and world state.

### Roadmap
- **M0 Foundation:** engine pin, input prototype, CI skeleton and Android export proof.
- **M1 Feel prototype:** movement, camera, harvesting, interaction, touch UX and feedback.
- **M2 Crafting loop:** inventory, items, recipes, stations and building placement.
- **M3 Living valley:** chunked terrain, water, foliage, day/night, weather and basic wildlife.
- **M4 Persistence and polish:** robust save/load, onboarding, accessibility, audio and optimization.
- **M5 Closed Android alpha:** device matrix, crash/performance QA and release candidate.
- **M6 Content expansion:** biomes, discoveries, creatures, structures and narrative.
- **M7 Public release:** store assets, support, localization, compatibility and updates.

### First-slice non-goals
No MMO, always-online requirement, unprofiled infinite simulation, monetization/loot boxes, huge empty maps or copied art, branding, assets and progression.
