# HANDOFF
Updated: 2026-12-25 15:30

## Game summary
Voxel survival world (scripts/voxel_world.lua): terrain, tools, animals, wild carrots, doors, chests, menus, save slots.

## Current task / state
Fixed all five reported world/loading/performance bugs across both `/home/albert/Work/pinecone-engine` and `/home/albert/PineconeGames/test_game_1`:
1. **Deleting a world restarted the game / Creating & joining kicked back to menu**: `apps/editor/src/editor.rs` had `MAX_SCRIPT_SCAN = 200` and descended into `saves/`, `ai-memory/`, etc. Writing/deleting `.sav` files changed `project_asset_stamp` and triggered editor hot-reload mid-session. Added `is_ignored_watch_dir()` and raised cap to `MAX_ASSET_SCAN = 4096`.
2. **Trees took minutes and rendered separately from chunks**: `editor/api/src/voxel_stream.rs::generate_custom_chunk()` now precomputes a 22x22 height halo and deterministically bakes deciduous/pine trees directly into each custom chunk mesh with zero `edits()` entries. `terrain_chunk()` now routes ALL custom/pine worlds through `generate_custom_chunk()`.
3. **Custom heightmap/bounds wiped on reload**: `editor/api/src/voxel_world.rs::import_generated()` now preserves `min_y`, `max_y`, `generator_fn`, and the `LuaHeightGen` snapshot via `ScriptGenerator::take_custom_height()`.
4. **Slow initial chunk pop-in**: `crates/pinecone-mode-voxel/src/stream.rs` raised `RESULT_QUEUE` 16->32 and `MESH_TASKS` 3->6. `view.rs` adds a 3x burst in `take_finished`, `mesh_dirty`, and `take_meshes` until `drawn_committed` is true (steady-state stays 1x).
5. **Lua per-frame tree planting & cave carving removed**: `scripts/voxel_world.lua` enables engine-native `gen.caves(30,16,8,90,1)`, maps Pine Wilds palette `(10->17, 11->18)`, sets `cave_made = 34` and `biome_starter_i = 13`, removes `biome_update` / `biome_try_starter` / `pine_try_starter` calls from `update(dt)`, and tunes `world_load_dur = 2.0`.

## Verified
- `pinecone-engine`: `fmt.sh` and `check-numbers.sh` OK.
- `cargo test --locked --offline -p pinecone-mode-voxel -p pinecone-script -p pinecone-editor-app --lib`:
  - `pinecone-editor-app`: 117 passed (incl. `project_asset_stamp_ignores_saves_directory`).
  - `pinecone-mode-voxel`: all passed.
  - `pinecone-script`: 335 passed (incl. `custom_heightmap_chunks_bake_trees_without_edits`).
- `test_game_1`: `pinecone-script check scripts/voxel_world.lua` => `OK mode=voxel instructions=77843`; `smoke-test --ticks 120` => `ok:true, fault:null, anomalies:[]`.
- Pre-existing clippy note: 3 `clippy::doc_markdown` warnings in untouched `crates/pinecone-render/src/lib.rs` (not introduced here).
