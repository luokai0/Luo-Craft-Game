# Mosslight Valley — World Layout

## Intended player journey
Mosslight Valley is a compact, readable starter region built around a simple visual promise: the player wakes in a quiet clearing, follows a worn trail through meadow and woodland, crosses a river, and discovers a lantern-lit stone shrine on the far ridge.

The route is a guide, not a forced corridor. Resource pockets and forest loops sit off the trail and rejoin it naturally.

## Spatial composition

- **Starting clearing (0, 0):** low-density grass and flowers, open camera sightlines, immediate access to basic materials. Keep the first 13 metres visually calm so the player can orient and learn controls.
- **Mosslight River:** a north–south meandering watercourse with a carved channel, shallow banks and pebble deposits. A deliberate 1.9-metre downstream drop forms Mosslight Falls near z = 42, giving the river a scenic focal point and a clear upper/lower valley transition.
- **Old Timber Bridge (river crossing near z = -26):** the primary crossing and a clear visual anchor. The deck spans the full channel and remains walkable; the approach trail meets the bridge at its centre.
- **Mosslight Trail:** a 2.5-metre-wide earth path from the starting clearing, through a gentle sequence of bends, over the bridge and up toward the shrine. Foliage scatter leaves the route legible.
- **Wayfinder Shrine (48, -49):** the first destination landmark. Three weathered pillars, a broken lintel, a carved marker and a warm lantern give the player a reason to follow the trail. Keep a deliberate clearing around it so the silhouette reads from the approach.
- **Whispering Stone Circle (-43, 34):** an optional western-ridge discovery. Seven standing stones surround a small moss altar and a quiet teal rune; it is a visual reward for leaving the main route.
- **Western and eastern forest pockets:** clustered broadleaf and conifer stands create alternating sheltered spaces and open views. Resource trees are kept off the river corridor and main trail.
- **Outer ridge and boulder fields:** the perimeter rises into rocky shoulders. Larger stone deposits live here, giving the player a visible secondary expedition goal.

## Terrain model
The heightfield combines decorrelated seeded fields:
- low-frequency FBM for broad landforms;
- an independent ridged field for the outer shoulders;
- a small detail field for natural surface variation;
- a distance-shaped basin and a shallow river-channel cut.

Ground colour is a separate moisture/elevation lookup: dry meadow, damp moss, warm riverbank soil and exposed ridge stone. The river and trail use the same height function as the terrain so their surfaces follow the land. A controlled elevation drop forms Mosslight Falls and its low-cost mist layer.

## Scatter rules
- Keep the spawn clearing and trail corridor free of large harvestables.
- Place forest trees around authored cluster centres, not uniformly across the map; enforce minimum spacing and preserve clear landmark sightlines.
- Use a deterministic per-tree visual seed so changing one canopy does not reshuffle the landscape.
- Concentrate berry and fiber plants along the river's moist banks.
- Concentrate boulders around the outer ridge and build them as irregular outcrops, not isolated spheres.
- Layer fern fronds, flattened moss carpets and fallen timber through forest pockets.
- Add reed clusters and pebble deposits along the water's shallow edges.
- Use MultiMesh for repeated shoreline pebbles, grass and wildflowers.
- Keep the same world seed and world-generation version in save data.

## Navigation and pacing
1. **Orient:** open clearing, readable skyline, visible river direction.
2. **Learn:** nearby resource pockets teach gathering without pressure.
3. **Follow:** trail bends and the bridge create a clear, optional route; the river's falls are a secondary sightline landmark.
4. **Discover:** the shrine provides a destination and a visual reward.
5. **Branch:** forest clusters and ridge boulder fields reward detours, then reconnect to the trail.

The first minutes should be calm. The route becomes more interesting through terrain and landmarks, not through arbitrary walls or forced combat.

## Next world-art passes
1. Replace the procedural placeholder trees, rocks and shrine pieces with coherent authored PBR asset families.
2. Add distant ridge silhouettes, a few distinctive rock arches and a waterfall/rapids beat where the river elevation allows it.
3. Add ground decals, exposed roots, fallen logs, fern clusters and species-specific understory.
4. Add river surface motion, shoreline foam and wind-driven foliage after mobile profiling.
5. Capture and review landscape screenshots at actual phone resolution before approving the art family.
