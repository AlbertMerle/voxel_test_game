# Engine limitation report & proposal: variable world height (-50..900), sea level 60, cubic LOD + 3D fog bubble

Date: 2026-12-24
Project: `test_game_1` (Pinecone Voxel game, `scripts/voxel_world.lua`)
Requested by: game author

## 1. Copy-ready Pinecone Engine Limitation Report

### Requested feature and expected behavior
Custom Voxel worlds should let the creator configure their vertical extent independently of the
current fixed 120-block world:

- Minimum world height can go down to **-50** (caves, oceans and generated terrain can extend below y=0).
- Maximum world height can go up to **900** (mountains, builds and camera movement up to y=900).
- Sea level stays at **60** and does not move when the min/max height is changed.
- Existing Voxel features keep working across that range: `world.generator("fn")` Lua heightmap,
  `voxel.get/put/state/top/fill`, caves/ores/pools, saves, lighting, collision and terrain streaming.
- The renderer stays within the device budgets on the A64/Mali-400 target (<= 43 000 triangles,
  <= 200 draw calls, <= 14 M pixels/frame, ~600-750 MB RSS): cubic-chunk LODs cover the taller
  world, and LOD terrain fades into a customizable 3D fog bubble (varying radii/degrees and
  transparency per layer) rather than the current single radial start/end fog.

Expected script shape (after engine support):

```lua
world.bounds(-50, 900)          -- absolute playable Y range (min >= -50, max <= 900)
world.sea_level(60)             -- stays 60
world.generator("custom_height") -- callback now returns an absolute Y in -50..900
world.generate(seed, 3)
```

### Engine limitation and exact blockers
The Voxel world is hardcoded to 120 blocks tall, from y=0 through y=119 (generator surface max y=118).
There is no script call to change vertical bounds, and every relevant layer assumes the fixed height:

1. **World/column constants**
   - `pinecone-voxel/crates/voxel-world/src/column.rs`:
     `COLUMN_SIZE = 30`, `COLUMN_HEIGHT = 120`; `Column` is a dense fixed
     `Box<[BlockId]>` of `30 * 30 * 120` blocks, with `y` in `0..120`.
   - `editor/api/src/voxel_world.rs`: `const HEIGHT: i32 = 120;`; streamed world uses
     `WORLD_HEIGHT` (`COLUMN_HEIGHT`) in bounds checks (`0..WORLD_HEIGHT`).
   - `editor/api/src/voxel_stream.rs`: `HEIGHT = COLUMN_HEIGHT as i32`.

2. **Generator clamp**
   - `editor/api/src/voxel_stream.rs` (`generate_custom_column`, `custom_block_at`,
     `fast_far_lod_grid`, `summarize_terrain_skybox`) clamps `world.generator` heights with
     `(raw_h.floor() as i32).clamp(0, HEIGHT - 2)`, i.e. **0..118**.
   - `Shared::height_range()` returns `(0, (HEIGHT - 1) / 16)` = chunk rows **0..7**;
     `world.generate`/`world.generator` docs say "120 blocks tall", "surface block Y height (0..118)".
   - `scripts/custom_terrain.lua` already reflects this: `tt_world_top = 118`,
     `max_y` is clamped to 52 above sea level 66.

3. **Script voxel API**
   - Voxel coordinate validation is tied to `WORLD_HEIGHT` (`editor/api/src/voxel_world.rs`,
     `0..WORLD_HEIGHT` checks, top/limit queries); `voxel.*` cannot address negative Y or y>119.

4. **Save/chunk path**
   - `pinecone-voxel/crates/voxel-world` columns and world saves assume the 120-block column;
     edited chunk storage and the 512-edited-chunk cap are sized around that.
   - `pinecone-mode-voxel/src/chunk.rs` already uses `16 x 16 x 16` chunks with a 3D `ChunkPos`
     (x, y, z) and says the world "stacks chunks with no height limit of its own; the generator
     says which rows hold anything". The 120 limit is therefore in the **column/generator/API/save
     plumbing**, not in the cube-chunk data type itself.

5. **3D fog is only linear radial fog**
   - `crates/pinecone-render3d/src/lib.rs`: `Fog { color, start, end }` and
     `Renderer3d::set_fog(color, start, end)`; shaders compute
     `v_fog = clamp((end - distance(eye, pos)) / (end - start), 0, 1)`.
   - `editor/api/src/settings.rs`: only `fog.start`, `fog.end`, `fog.ease`.
   - `editor/api/src/skybox3d.rs`: separate `sky3d.fog(start, end)` + `sky3d.fog_color`.
   - There is no 3D fog volume/bubble, directional radius, inner/outer degree curve, per-layer
     transparency/density, or fog-driven LOD culling.

### Evidence and reproduction steps
Project evidence:
- `pinecone-project.json`: `last_game = scripts/voxel_world.lua`, Voxel mode.
- `scripts/custom_terrain.lua`: `tt_sea = 66`, `tt_world_top = 118`,
  `custom_height` returns `0..118`; `max_y` field `hi = 52`.
- `scripts/voxel_world.lua`: `world.sea_level(66)`; `world.generator("custom_height")`.
- Requested slider test: Max Height was capped at 52 because `66 + 52 = 118`.
- Engine docs (`editor/knowledge/api/script-calls.md`):
  - `world.generator`: "returns the surface block Y height (0..118)" and "4096 ops/column".
  - `world.generate`: "120 blocks tall".
  - `world.sea_level(y)`: range 8..100.
- Source references above (`column.rs`, `voxel_world.rs`, `voxel_stream.rs`,
  `pinecone-render3d/src/lib.rs`, `settings.rs`, `skybox3d.rs`).
- Existing maximum verified in project: a Custom world with `max_y=52` can only reach world y=118.
  There is no `world.bounds`/`world.height` call in the live API (486 calls checked via `pinecone_api`);
  script-side workarounds cannot create blocks or terrain outside 0..119.

Reproduction:
1. In `scripts/voxel_world.lua` / `scripts/custom_terrain.lua`, request max height 600 above sea;
   the API/docs reject it (slider capped to 52; `custom_height` returns values that are clamped
   to 118 by `voxel_stream.rs`).
2. Try any `voxel.put(x, -1, z, ...)` or `voxel.put(x, 899, z, ...)`: rejected by the fixed
   world-height validation.
3. Look at current fog: `fog.start/fog.end` only produce one spherical/radial falloff; there is no
   call to shape vertical or directional fog or transparency layers.

### Impact and workarounds
Impact: the game cannot offer genuinely tall mountains, deep negative-Y caves/oceans, or tall
floating builds. It also cannot hide the edge of high-altitude LOD rings with a vertical fog bubble,
so tall worlds would pop or expose coarse LOD at altitude.
What was tried: Custom terrain max height slider capped to 52; min height slider changed to 0..60
with cave floor and ocean floor wired to it, but terrain still cannot go below y=0 and mountains
cannot exceed y=118. No script-side workaround can move the hard height boundary because storage,
validation, generator clamp and LOD height range are all fixed in the engine.

### Requested engine support
1. Runtime Voxel world bounds: min world Y >= -50, max world Y <= 900; sea level independent
   (60 in this game; keep existing default world 0..119/sea as a compatibility default).
2. A `world.bounds(min_y, max_y)` (or equivalent) call usable before `world.generate`; update
   `world.generator` callback range, `voxel.*` validation and `gen.caves/ore/pool` ranges to
   absolute bounds; expose bounds to Lua.
3. Sparse cubic chunk storage for arbitrary vertical bounds (do not allocate a dense 30x30x950
   column), with versioned save support and memory-bounded edit storage.
4. Cubic LODs that honour arbitrary `min_y..max_y` without collapsing vertical relief, skip
   empty/out-of-bubble tiles, and keep the existing triangle/draw-call/pixel budgets.
5. A customizable 3D fog volume/bubble API + shader support: per-axis/offset ellipsoid bubble(s),
   inner/outer falloff degrees, opacity/transparency, color, multiple layers, and LOD culling
   tied to the bubble extent.

## 2. Optimized implementation proposal

### 2.1 API and world model
Add before `world.generate` (and saved per world slot):

- `world.bounds(min_y, max_y)` — allowed `min_y` in `[-50, 0]`, `max_y` in `[119, 900]`
  (or allow a full configurable subset inside `-50..900` with `max_y - min_y >= 32`). Validate
  `min_y < max_y`; reject out-of-range values with a clear error.
- `world.sea_level(60)` — keep sea independent; require `min_y < sea_level < max_y`; default
  unchanged for old worlds/saves.
- `world.height_bounds()` -> `(min_y, max_y)` for scripts/fog/LOD.
- `world.generator("fn")`: `fn(x, z)` returns absolute surface block Y (floored/clamped to
  `min_y..max_y-2`; keep 4096-op budget per column). The callback cost is per (x,z), so a 950-block
  world does not increase Lua call count or op cost.
- `voxel.get/put/state/top/fill/target` accept any Y inside world bounds; `voxel.top(x,z)` returns
  the highest non-air/non-liquid? (existing surface semantics) within bounds; add
  `voxel.height_bounds` validation away from the constant `WORLD_HEIGHT`.
- Update `gen.caves(amount,size,min_y,max_y,openings)`, `gen.ore`, `gen.pool` to operate in absolute
  Y, clamped into `min_y+1 .. max_y-1` (bedrock margin); default ranges scale with bounds; old
  calls using 0..119 still work.
- `world.sea_level` remains 8..100 (60 is valid); global lighting/sky uses y=sea consistently and
  does not assume world top 120.

### 2.2 Storage: sparse 16^3 cubic sections instead of full-height columns
Current `Column` is a dense 30×30×120 = 108,000-cell allocation, cached up to 48 columns. Raising
dense columns to 950 blocks would be 855,000 cells (~0.86 MB) per column and ~41 MB of column cache
alone, plus generation loops over every block in the column — unacceptable on a 1 GB device.

Replace with sparse cubic sections:

- Keep `16 x 16 x 16` chunk sections (already `ChunkPos {x,y,z}` in
  `crates/pinecone-mode-voxel/src/chunk.rs`); allow negative Y (`div_euclid`/`rem_euclid` already
  used in `ChunkPos`).
- Store loaded sections in a bounded map keyed by `(cx, cy, cz)`; allocate only sections that
  are actually loaded/non-empty. Empty sections are represented by absence, not a 4 KiB buffer.
- For heightmap generators (built-in terrain and `world.generator` Lua callback), do not retain a
  full 3D column at all: retain a per-column **vertical summary** (surface Y, surface/filler/stone
  ids, biome/height for trees/ores/caves) and synthesize a 16³ section around a requested Y when
  meshing, collision, queries or edits need it. The summary is O(30×30) per column independent of
  world height; far terrain derives directly from the callback `ground_y`.
- For full 3D generators (density noise with underground cavities), generate sections on demand
  using the 3D density lattice clipped to the section; skip sections proven empty/solid by the
  height bounds. Cache only an LRU of sections around the camera.
- Saves: versioned world save stores `(min_y, max_y, sea_level)` plus only edited/made-dirty
  sections, with palette/bit-packed or sparse cell storage; loading a save restores bounds before
  generating/validating. Unmodified terrain is regenerated from seed/bounds/generator callback.
  Keep old 0..119 saves loading under default bounds.
- Edits: keep a sparse per-section edit map (already keyed by `ChunkPos`); replace the fixed
  512-chunk count with a byte budget visible in stats (e.g. 8-16 MiB) and evict far edited sections
  to save/regenerate on demand. `voxel.fill` limit stays measured in operations/bytes.
- Memory target: loaded near-world sections + far LOD grids + edits stay under ~150-250 MB of the
  750 MB RSS ceiling at render distance 4/3 and 950-block bounds, regardless of total height.

### 2.3 Cubic chunks / LOD streaming
Much of the cubic LOD machinery already exists and is 3D-aware:

- `crates/pinecone-world/src/lod.rs`: `Tile {level,x,y,z}`, `CubicPlan::build(config, center,
  min_y, max_y, previous)` already clips an octree plan to chunk rows `min_y..=max_y` and uses
  weighted 3D distance. `MAX_LEVEL=10`, `MAX_NEAR=64`.
- `crates/pinecone-mode-voxel/src/lod_mesh.rs`: `LodGrid` (dense `side^3`, `side<=16` cells,
  each cell `LodCell` block+light), `reduce_lod_grids`, `mesh_lod_grid` seam culling + greedy
  meshing; `tile_vertical_span` already preserves vertical relief over a height range.
- `editor/api/src/voxel_stream.rs`: detailed/grid far tiles, custom height callback handling.
- `crates/pinecone-mode-voxel/src/view.rs`: `ChunkVisibility` and `VERTICAL_WEIGHT = 2`; plans
  and retention are centered on the camera chunk `(x,y,z)`.

Changes needed:

1. **Parameterize height range**
   - `ChunkGenerator::height_range()` returns section rows
     `(floor(min_y/16), floor(max_y/16))` (e.g. `-4..56` for `-50..900`) instead of `(0,7)`.
   - `world.rs`/`voxel_stream.rs` `HEIGHT` constants become per-world bounds; generator,
     skybox terrain summary and LOD clamp use `min_y..max_y-2` (not `0..HEIGHT-2`).
   - `voxel_world.rs` queries/edit validation use bounds rather than `0..WORLD_HEIGHT`.
2. **Vertical streaming window**
   - Center real-chunk loading on the camera section `(cx,cy,cz)` and load only a vertical window
     around the player (frustum + collision floor/ceiling + `lod.vertical_weight`/`vertical_reach`
     config), not the whole 950-block stack. Keep a short downward guarantee under a falling player
     (or generate-on-query) so gravity/collision never hits unloaded air.
   - Expose `lod.vertical_weight`/`lod.vertical_reach` (defaults preserve current 120 world feel);
     `CubicPlan` already takes chunk row bounds, so tall worlds work without a second planner.
3. **Vertical LOD resolution & empty-tile skipping**
   - Let far tiles split along Y as the octree already does; clamp each tile's `height_range` to
     its own Y span/visible band rather than the entire 950-block range so a 950-block tile at
     level 10 does not collapse vertical relief to one coarse cell.
   - For heightmap/non-cave worlds, precompute min/max surface Y per tile; skip tiles wholly above
     max surface (or wholly outside `min_y..max_y`) and skip tiles wholly outside the fog bubble.
     This keeps far tile counts and triangles flat as height grows.
   - Keep near-section meshing and edits section-local (dirty flags per 16³ section, remesh only
     the changed section and face neighbours) so a tall world does not dirty a 30×120 column.
4. **Budgets / GPU**
   - Preserve the existing load governor (`lod.governor`, shrink/grow thresholds) and budgets:
     <= 43,000 triangles/frame, <= 200 draw calls, <= 14 M pixels, <= 1 GiB RAM.
   - Far tiles: one combined opaque pass per tile (already in `voxel_stream`/`lod_mesh`), greedy
     `mesh_lod_grid`, no skirts, seam clipping `MAX_CLIP=8`; cap far tiles per frame and prioritize
     nearest/visible tiles.
   - Chunk job scheduling: bounded per-frame `chunks_per_frame` + `tiles_per_frame`; vertical
     section work is ordered by distance to camera and view frustum; section buffers are pooled
     to avoid per-frame allocation.

### 2.4 3D fog bubble with customizable degrees and transparency
Current fog is one color with linear `start..end` distance from eye, applied per-vertex (block/mesh
shaders) and copied to separate `sky3d.fog` scaling. It cannot make vertical/directional fog shapes,
multi-layer density, or fog-driven LOD cutoff.

Proposed API (all mode-agnostic where possible, Voxel LOD-aware):

```lua
-- Layer 0..N (e.g. 0..7): additive/mixed analytic ellipsoid fog layers around an anchor
fog.bubble(0, 0, 0, 0, 240, 120, 240)   -- center offset x,y,z and radii rx,ry,rz (blocks)
fog.curve(0, 0.20, 0.95, 2.0)          -- inner, outer (0..1 of radius), falloff power (degrees)
fog.color(0, 0.62, 0.72, 0.88, 0.0)    -- rgb + opacity/transparency weight
fog.layer_mode(0, "smooth")            -- smooth | linear | exp | step
fog.cull(0, 1)                         -- use layer outer radius as LOD/far-tile cull extent
-- legacy fog.start/fog.end/map to one spherical layer automatically if fog.bubble is unused
```

Implementation:

- Renderer `Fog`/block scene fog becomes a small uniform block: up to e.g. 4-8 bubble layers,
  each with center/offset (eye or world anchor), rx/ry/rz, inner/outer, falloff power, rgb+alpha,
  blend weight/mode, plus the existing linear fog fallback. Total uniforms fit GLES 2.0 limits
  (`mediump vec4`/`float`, no texture reads, no loops with dynamic bounds).
- Shader math per fragment/vertex (prefer per-fragment for large triangles):
  `q = length((worldPos - center) / vec3(rx, ry, rz))`;
  `t = clamp((q - inner) / (outer - inner), 0, 1)`;
  apply degree curve `t^power` (smooth/exp variants); accumulate layer alpha
  `a = 1 - product(1 - t_i * opacity_i)` (or mix if `a` used as transparency weight).
  For LOD terrain we can evaluate the same bubble in the existing vertex fog path where safe
  (linear interpolation between vertices is sufficient for far tiles) and exact fragment math
  for near blocks/water/skybox; skybox `sky3d.fog` uses the same layer radii/colors so horizon
  and distant terrain agree.
- “Varying degrees and transparencies”: per-layer `power`/`curve` shapes density by direction/
  altitude (anisotropic rx/ry/rz), per-layer `opacity`/alpha blends layers, layer color gives
  vertical/altitude tint bands (e.g. thicker ground mist, thinner high-altitude haze), and layer
  `enabled`/height offset lets creators make a bubble centered below/above the camera.
- LOD coupling: the far-tile planner clips its octree by the maximum enabled bubble radius (in
  chunks, including vertical ry) and fog-mask culling; tiles beyond `outer` are never generated/
  meshed, saving draw calls. Use hysteresis (`fog.ease`, `lod.grow_hold`) so tiles/bubbles don't
  pop at the boundary. If no bubble is configured, preserve current render-distance fog.
- Performance on Mali-400: keep bubble layers analytic (no 3D textures, no per-pixel noise loops);
  cap default to 2-4 layers, allow up to 8 with documented cost; keep fog in existing opaque
  passes (no extra transparent draw call unless the creator asks for a volumetric overlay);
  use `lowp/mediump` and early-out per vertex; because fog culls far tiles, average triangle/draw
  cost should stay at or below the current 120-block world.
- Extend `crates/pinecone-render3d` (`Fog`/uniform upload in `set_fog`, block/terrain/mesh/water
  shaders and `shadow.rs` fog-injection helper), `editor/api/src/settings.rs` (new `fog.*` settings
  in addition to legacy), `skybox3d.rs`, and docs/API registry (`fog.bubble`, `fog.curve`,
  `fog.color`, `fog.layer_mode`, `fog.cull`).

### 2.5 Acceptance criteria / tests for the engine implementation
1. Create worlds with bounds `(-50, 900)` and sea level `60`; `world.generator` returns
   surface heights including negative and >120 values; `voxel.get/put/top/fill` work at -50, -1,
   0, 119, 500, 899.
2. A 950-block-high test terrain at seed X has no holes above/below old bounds; caves reach
   `min_y+1`; saves round-trip bounds, edits and generated terrain; old 0..119 saves still load.
3. Headless memory/performance check on A64 target profile: at render distance 4/3 and bounds
   -50..900, total RSS <= 750 MB, <= 43k triangles, <= 200 draw calls, <= 14M pixels, no per-frame
   heap growth; vertical flight from -40 to 880 streams sections without generating full columns
   or stalling a frame.
4. Cubic LOD: no holes at near/far boundary at altitude 50, 300, 850; far tiles clip to tile
   Y range and skip empty/out-of-bubble tiles; governed triangle/draw counts stay within budget.
5. 3D fog: single and multiple bubble layers with different radii/powers/transparency produce
   visible directional/vertical falloff; `sky3d` matches; legacy `fog.start/end` unchanged when
   bubble API is unused; fog cull removes far tiles beyond outer radius without popping when
   easing.

## 3. Immediate game-side state
Until the engine supports the above, `scripts/custom_terrain.lua` / `scripts/main_menu.lua` keep
the engine-safe caps: Max Height slider 8..52 above sea level 66 (world top y=118), Min Height
slider 0..60 for cave/ocean floor (bedrock preserved at y=0). When engine bounds land, switch
this game to `world.bounds(-50, 900)`, `world.sea_level(60)`, make Custom terrain sliders span
-50..900 where applicable, and configure the fog bubble/layers for LOD fade.
