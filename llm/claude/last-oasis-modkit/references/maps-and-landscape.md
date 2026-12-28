# Custom maps, landscape & world population

Use this when the user is building a **custom map** — importing a landscape, getting it to
render, painting biomes, or placing POIs/camps/mobs. These are **field-tested findings** on UE
4.25.4; verify against the current Modkit and the repo's
[hosting guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md#custom-maps) (the operator/launch
side — `-MapPath`).

The recurring theme: **editor Python cannot do landscape work; use MistMCP or the
editor UI** (see §4). Expect a fresh landscape to render *black* until the virtual-texture
setup exists (§2) — that surprises everyone.

---

## 1. Landscape import crashes on a null LayerInfo (access violation 0x70)

In UE 4.25 the **New Landscape → Import from File** button crashes the editor with
`EXCEPTION_ACCESS_VIOLATION reading 0x00000070` in `ALandscapeProxy::Import()` when the Layers
array has a row with a **weightmap assigned but Layer Info = None** — import dereferences the
null `LayerInfo`.

This is easy to hit because **assigning a material like `M_LAND_Ground` auto-populates ~99 layer
rows, all with LayerInfo = None.** Setting a weightmap on any row before assigning its LayerInfo
arms the crash.

**Avoid it:**
- Every layer row you import must have **both** a valid LayerInfo and its weightmap — never
  weightmap-without-LayerInfo. Unused rows should have neither.
- Safest: **import heightmap-only first** (set Material → None so the Layers array is empty),
  create the landscape, *then* assign the material + layers.
- For a multi-tile map, prefer **World Composition → Import Tiled Landscape** (Window → Levels),
  adding only the layers you want with explicit LayerInfo + weightmap — instead of the 99-row
  auto-populated New Landscape list. (It auto-detects the tile grid + per-layer weightmaps from
  `_x{n}_y{n}_<layer>` filenames.)

The *other* common trigger of the same crash is wrong weightmap format — weightmaps must match
the heightmap resolution and be **8-bit grayscale** (mode L), heightmap **16-bit** (mode I;16).
Rule that out too.

## 2. `M_LAND_Ground` renders black without a Runtime Virtual Texture setup

The desert master material **`M_LAND_Ground`** (`/Game/Mist/Materials/Ground/GroundMaterial/`)
**samples Runtime Virtual Textures.** A landscape using it renders **flat black** — regardless
of whether weightmaps imported correctly — until the RVT setup exists. (This is the usual cause
of a "my imported map is all black" report; the weights are usually fine.)

To make a new landscape display it (mirror what the stock maps do):

1. **Render to Virtual Textures on the landscape:** select the Landscape actor **and all
   `LandscapeStreamingProxy` tiles** (multi-select so it applies to every World-Composition
   tile) → Details → Virtual Texture → "Render to Virtual Textures" → **2 elements, ORDER
   MATTERS: [0] = `RVT_LandscapeHeight`, [1] = `RVT_Landscape`.** Wrong order → still black. Set
   "Virtual Texture Pass Type" = "Virtual Texture AND Main Pass".
2. **Place the two RVT volume actors** — `/Game/Mist/Materials/Common/MistRuntimeVirtualTextureVolume`
   and `...Volume_Height` — into the level; verify each references the matching RVT (color vs
   height).
3. **Size each volume to the landscape:** Details → "Bounds Align Actor" = the Landscape → "Set
   Bounds", so the RVT covers the whole world extent.

Also add a **movable Sky Light** — a fresh level has none and looks dark otherwise.

## 3. `M_LAND_Ground` paintable layers (and there is NO Tundra)

`M_LAND_Ground` exposes only these landscape layers. A splat/weightmap config targeting a layer
**not** in this list simply won't appear in the import or Paint panel.

- **Desert_00..06**
- **CanyonLow_00..05** (+ variants: CanyonLowSand/Grass/Fern/Den_01, ...PurpleFlowers_01)
- **CanyonHigh_00..06** (+ CanyonHighGrass/Noise/Shelves_01)
- **CanyonOasis_00..06** (+ CanyonOasisSand/Grass/SandMoss/Shore_01)
- **Volcanic_00..05**, **VolcanicLow_00..07**, **VolcanicFill_00..07**
- NWB (non-weight-blended) feature layers: `CanyonHighFeature_NWB`, `CanyonLowFeature_NWB`,
  `CanyonLowFoliage*_NWB`, `CanyonOasisFeature_NWB`, etc.

**There is no Tundra layer in `M_LAND_Ground`.** `Tundra_*_LayerInfo` assets exist in
`Desert_2x2_sharedassets/`, but that folder is shared across maps and this desert material does
not paint Tundra. Pick a "peaks"/high biome from `Volcanic_*`, `CanyonHigh_*`, or `Desert_*`.

## 4. Automating landscape work: use MCP, not Python

MistMCP has landscape tools: `mist.create_landscape`, `mist.set_landscape_heightmap`,
`mist.create_landscape_layer_info`, `mist.assign_landscape_layer_info`,
`mist.set_landscape_weights_batch` and `mist.auto_paint_landscape`. A region is limited to 1,048,576
samples, so work in chunks. Creating a landscape and writing
heights was tested and works. Painting needs a layer info for each layer; the tools for that are newer
and untested here, so try them on a test map first. For full-size maps, importing files is more
practical than sending values through MCP.

Editor **Python** (2.7, experimental plugin) is not viable for this — confirmed empirically:

- Landscape heightmap/weightmap **import is not exposed to Python.** The Import Tiled Landscape
  dialog stays manual.
- `Material.expressions` is read-protected and `get_landscape_layer_names()` isn't bound — you
  **can't read a material's landscape layers from Python** (grep FName strings out of the
  `.uasset` binary instead, which is how the §3 list was obtained).
- A Python-built material lacks the settable `used_with_landscape` flag → assigning it to a
  landscape **crashes the render thread**. And the stock `MF_*` ground functions have required
  inputs that a naive wiring leaves empty → the material fails to compile → gray fallback.

**Conclusion:** use the MCP tools or the editor UI for import and material assignment, reusing
a known-good stock landscape material (e.g. the one the `2x2Desert` map uses) rather than a
Python-built one.

**Level setup a new map also needs:**

- The level Blueprint's parent class must be `MistLevelActor`, compiled **and** saved. Otherwise PIE
  exits with "The level actor is not set up properly".
- The weather actor needs its `WeatherConteiner` set (spelled that way), e.g. `WC_Canyon`.
- `MistWorldDataHolder` needs its weightmap cache: size the `MapBackground` AreaBounds box to the map,
  then call `update_weightmaps()` from editor Python. Without it the log fills with "outside of saved
  bounds". A 12 km map took about 20 minutes.
- World Composition tiles default to a 500 m streaming distance, so everything further away is fog.
  Stock maps use a "Main" layer at 130,000 cm with two generated LODs.

## 5. Populating a map — POIs, camps, trade, mobs (markers, not spawner actors)

LO distributes POIs, rupu camps, trade stations, ancient crafting sites, pyramids, and mobs via
a **marker + data-asset** system — you do **not** hand-place spawner actors, and you do **not**
bake positions into a data asset. Two pieces:

1. **`MistPoiSpawnPosition`** — a placeable marker whose only meaningful property is
   **`position_group` (Name)**. Its world transform is a candidate spawn position. **Place the
   `TestPoiSpawnPosition` Blueprint** (`/Game/Mist/Props/Poi/Common/`), *not* the native
   `MistPoiSpawnPosition` class — the native actor spawned via script has no movable scene root,
   so every marker stacks at (0,0,0).
2. **`MistPoiSpawnInfo`** (`/Game/Mist/Data/Poi/<Biome>PoiSpawnInfo` — Canyon/Volcano/Cradle/…)
   — a data-only Blueprint holding the **rules** keyed by group name: `actor_spawn_locations`,
   `respawning_actors` (with `num_actors_to_spawn`, `min_distance_to_same_group_poi`,
   `min_distance_to_player_structures`, weighted actors), `mob_spawns`, `trade_station_class` +
   chance, `pyramid_class` + chance, `ancient_crafting_site_class` + chance.

`SpawnLocation` has **no transform field** — positions come purely from the level's markers
grouped by `position_group`. So to populate a map you only **place markers**; at runtime LO
finds all markers of a group and fills them per that group's rules.

**Wiring a level to a rule set:** place a **`MistWorldDataHolder`** actor; it owns a read-only
`poi_spawn_component` (`MistPoiSpawnComponent`) whose **`poi_spawn_info_class`** (a
`TSubclassOf<MistPoiSpawnInfo>`) you set to the PoiSpawnInfo Blueprint's `_C` class. A freshly
imported map has zero `MistWorldDataHolder` actors — you must place one.

Example Canyon position groups: `MAIN` (→ trade station), `MountainTopCamps`, `Merchants`,
`SavannahRupuCamps`, `BasinRupuCamps`, `SaltFlatsNurrLairs`, `TreasureChest`, `SpecialEvents`.

---

## Related

- Repo guide: [custom maps on a server](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md#custom-maps) — the `-MapPath`
  launch flag and server side of shipping a map.
- `server-side-modding.md` — gameplay logic once the map exists.
- `troubleshooting.md` — black-landscape / import-crash quick refs.
