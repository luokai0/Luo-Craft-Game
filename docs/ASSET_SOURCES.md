# World asset sources

## Quaternius — Ultimate Nature Pack

The world uses a deliberately small, hash-pinned selection of textured GLB models from the **Ultimate Nature Pack** by Quaternius.

- Official pack page: https://quaternius.com/packs/ultimatenature.html
- License: **CC0 1.0 Universal**; commercial use is permitted.
- License evidence: the upstream pack page identifies CC0; the Quaternius showcase LICENSES.md maps nature_pack to Ultimate Nature Pack and CC0-1.0: https://github.com/trebeljahr/quaternius-showcase/blob/0128ca510d653bb04d6d1e4885bd8890b5050b4f/LICENSES.md
- Source snapshot: trebeljahr/quaternius-showcase commit 0128ca510d653bb04d6d1e4885bd8890b5050b4f.
- Delivery: game/scripts/fetch_nature_assets.sh downloads the nine selected files and verifies each Git blob SHA-1 before Godot imports them. The assets are bundled into the APK; the running game does not access the network.
- No paid assets, accounts, or runtime services are required.

| Runtime family | Source files |
|---|---|
| Broadleaf trees | CommonTree_1.glb, CommonTree_3.glb, BirchTree_1.glb |
| Conifers | PineTree_1.glb, PineTree_3.glb |
| Gatherable bushes | Bush_1.glb, BushBerries_1.glb |
| Ridge outcrops | Rock_1.glb, Rock_4.glb |

All models remain separate from the game's original procedural terrain, bridge, shrines, river, moss, ferns, reeds and gameplay systems. The procedural models remain as an offline fallback if the optional nature pack is not present.
