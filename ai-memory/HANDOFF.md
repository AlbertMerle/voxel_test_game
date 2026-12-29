# HANDOFF
Updated: 2026-12-29 14:55

## Game summary
Voxel survival world (scripts/voxel_world.lua): terrain, tools, animals, wild carrots, doors, chests, menus, save slots.

## Latest changes (2026-12-29 14:55)
- **Minecraft-style 11k Animal AI, Head Rotation, Hunger/Diet, Distant Pre-Gen & Server Authority**:
  - **Hunger & Diet (`scripts/plants.lua`)**: `ANIMAL_HUNGRY_THRESH = 0.35`, higher walking/sprinting drain (`animal_walk_drain`, `animal_sprint_drain`). Pigs (`+0.60`) and sheep (`+0.55`) eat wild carrots and slowly graze grass up to `0.45`. Chickens **do not eat carrots** — they peck the ground (`+0.18` per `1.0s` peck, cap `0.75`).
  - **11,246-param Q8 PCNN brains (`tools/ai_training/animal_teachers.py`, `train_imitation.py`, `scripts/models/*.pcnn`)**: Pure-NumPy trainer (`59 -> 64r -> 44 -> 10`), repurposed `obs[44..47]` to `(move_urge, look_cue, goal_dx, goal_dz)`, expanded `obs[52]` player wariness to `5.5` blocks, added `head_yaw` (`action 8`) & `head_pitch` (`action 9`). Trained all 3 models (`11,644 bytes` each): `pig` MSE `0.01900`, `sheep` MSE `0.02063`, `chicken` MSE `0.01372`.
  - **Distant Pre-Gen, Exact-Spot Hibernation & Server-Side Authority (`scripts/animal_manager.lua`)**: Unified pool `128..163` (36 active / 24 Low-End), pre-generates up to 12 chunks (`192` blocks) before render, wakes within `128` blocks, hibernates beyond `144` blocks saving exact `(x, y, z, yaw, head_yaw, head_pitch, hunger, hp, panic_t, flee_x, flee_z)` & chunk bucket. Server-authoritative via `net.is_server()` (`boot_world_server()`, `world_defs_ensure_server()`, headless `update(dt)`), multi-player awareness via flat reusable arrays, unified hit/panic/drop (`net.on(0/1)`) and throttled head-look sync (`net.on(6)`).
  - **Refactored animals (`scripts/pigs.lua`, `sheep.lua`, `chickens.lua`, `voxel_world.lua`, `multiplayer_menu.lua`, `biomes.lua`)**: Independent `entity.head(s, 1, yaw, pitch)`, removed idle wobble & forced east drift, faster walk speeds (`pig 2.15`, `sheep 2.05`, `chicken 2.25`), alerted flee away from attacker position.
- **Verified**:
  - `pinecone_check` `OK mode=voxel instructions=76910`
  - Container `pinecone_smoke_test(scene=2, ticks=600)`: `ok=true`, `ticks=600`, `scene_final=2`, `world_loading=0`, `peak_entities=13`, `fault=null`, `anomalies=[]`
  - Container `pinecone_smoke_test(scene=1, ticks=120)`: `ok=true`, `ticks=120`, `scene_final=1`, `fault=null`
  - CLI `pinecone-script smoke-test scripts/voxel_world.lua --scene 2 --ticks 600 --steps-json ... --json`: `ok=true`, `ticks_run=600`, `effective_speed=24.8x`, `fault=null`
  - `pinecone_debug_game`: `ok=true`, `running=true`, `draw_errors=0`, `over_budget=null` (`triangles=4406`, `draw_calls=6`)
- **Additional fixes (2026-12-29 15:10)**:
  - Fixed AI slot pool to strictly use `0..31` (`1..19` and `22..31`, skipping player `0` and held items `20..21`); moved block outline edges `1..12 → 128..139` and dropped carrots `26..29 → 140..143`.
  - Fixed 16,384 Lua table pool overflow by removing eager per-slot table pre-fills in `pigs.lua`/`sheep.lua`/`chickens.lua` and capping `ANIMAL_MAX_RECORDS = 128`.
  - Separated Title Screen (`scripts/scenes/title.lua`, Scene 1) and Live 3D World (`scripts/scenes/world.lua`, Scene 2) via `import_scene`, guarding `meta_flag` to Scene 1.
  - Added mandatory Scene 2 + Scene 1 container & CLI verification gate to `AGENTS.md`.
  - Fixed `pinecone-engine/editor/api/src/runtime.rs` `ScriptGame::start_headless()` missing `self.scene.prepare_audio(audio)` (which caused tick-123 `"sound not loaded"` in headless smoke tests); `pinecone-script` unit tests 339/339 passed, rebuilt & installed `pinecone-script` and `pinecone-editor`.
  - Fixed preview mouse capture (`scripts/scenes/title.lua`, `scripts/scenes/world.lua`, `scripts/voxel_world.lua`).
  - Fixed line-4235 animal pregen crash (`scripts/animal_manager.lua`): zero-alloc integer `animal_chunk_key`, bounded `animal_chunk_done` (`160`), capped `ANIMAL_MAX_RECORDS = 64`, clamped `voxel.get` heights, and headless spawn fallback (`rgx, 64, rgz`). Verified 1,800-tick Scene 2 smoke test passes with `animal_record_count=14`, `peak_entities=15`, `fault=null`.
  - Split editor LOD tab into two independent panels: **High-End** (`PaneTab::LodHigh`, `world_lod_high.*`, 86k tris) and **Low-End** (`PaneTab::LodLow`, `world_lod_low.*`, 42k tris) in `pinecone-engine/apps/editor/src/lod_view.rs` & `editor.rs`.
  - Codified Game + Engine Co-Development Flow in `AGENTS.md` (included by `CLAUDE.md` and `GEMINI.md`): always test both `test_game_1` and `pinecone-engine`, rebuild & install all 5 Linux binaries (`pinecone`, `pinecone-editor`, `pinecone-script`, `pinecone-server`, `pinecone-agent`), restart `pinecone-editor`, and re-run the Scene 2 + Scene 1 verification gate.
  - Cleaned remaining `lod_view.rs` test warning; `pinecone-editor-app` 120/120 & `pinecone-script` 339/339 passed; rebuilt & installed all 5 Linux binaries to `/home/albert/.local/bin/` and restarted `pinecone-editor`.

## Latest changes (2026-12-27 21:46)
- **Seamless 3D terrain skybox blending (`pinecone-engine/editor/api/src/skybox3d.rs`, `voxel_stream.rs`)**: Lowered `REBUILD_MOVE_BLOCKS` (`96 → 32`) and auto `inner` radius (`0.82 → 0.55` of `reach_blocks`) so skybox terrain always underlies streaming LOD tiles with zero popping/gaps; upgraded Average tier to `72` polar sectors and 1-block vertical precision (no 4-block stair steps) and matched Taiga darker green grass.
- **Multi-layer 3D skyboxes (`sky3d.layer`, `sky3d.layer_fog`, `sky3d.object_layer`)**: Added 4 independent parallax layers (`0..=3`), raised max `scale` from `512` → `16,384` so ~80-tri models can read as colossal distant planets, support disabling fog per layer (`end = 0`), and render layers furthest-first with depth clears between them. Appended opcodes `493..=495` in `compiler.rs` (`CALLS: [Call; 496]`) and `runtime.rs`.
- **Automatic tier-aware Low-End cushioning (`crates/pinecone-mode-voxel/src/view.rs`, `scripts/voxel_world.lua`)**: `LoadGovernor` now targets `active_hardware_tier().max_triangles()` (`42k` Low-End / `86k` Average), and `voxel_world.lua` enables `lod.governor` automatically on Low-End tiers.
- **Verified**: `skybox3d` (3/3), `pinecone-script` (338/338), `pinecone-editor-app` (119/119) passed; all 3 release binaries rebuilt with 0 warnings, installed, editor restarted; `check` & `smoke-test --ticks 300` PASS.

## Latest changes (2026-12-27 21:19)
- **Eliminated giant blocky far-LOD cubes on Average tier**:
  - `editor/api/src/voxel_world.rs`: On Average hardware, `set_render_distance()` boosts real 1×1×1 chunks by `+2` (up to `8`, so `4 → 6` = 96 blocks of full detail before LOD starts) and `+1` far ring. Low-End stays unchanged.
  - `editor/api/src/voxel_stream.rs`: In `fast_far_lod_grid()`, added 2×2 box-filtered height sampling on dry land (`cell_xz >= 4`, Average tier) to smooth jagged ridges without affecting shorelines/oceans, and replaced giant isolated `top_raw + 1` leaf cubes on `cell_xz >= 4` with surface foliage tinting so distant forests read as smooth wooded hillsides.
  - `scripts/voxel_world.lua`: Tuned 720p/1080p fog transition (`140..780` and `180..960`) to blend distant LOD rings into the horizon skirt.
  - `apps/editor/src/editor.rs`: Silenced `Action::PreviewWindow` dead-code warning.
- **Verified**: `pinecone-script` (338/338) & `pinecone-editor-app` (119/119) unit tests passed; all 3 release binaries (`pinecone`, `pinecone-editor`, `pinecone-script`) rebuilt with 0 warnings, installed, editor restarted; `check` & `smoke-test --ticks 300` PASS.

## Latest changes (2026-12-27 20:45)
- **Fixed Play in Window & moved to split dropdown next to Play (`pinecone-engine/apps/editor/src/editor.rs`)**:
  - Root cause: `/home/albert/.local/bin/pinecone` was still the older pre-32-texture binary, so preview windows rejected the 21-texture package and exited immediately. Rebuilt and installed all 3 release binaries (`pinecone`, `pinecone-editor`, `pinecone-script`).
  - Removed `"Preview in Another Window..."` from the `Tools` menu.
  - Added a `v` dropdown beside `Play F5` (`[ Play F5 ][ v ]  [ Stop F6 ]`) with a `[x] Play in Window` checkbox. When checked, clicking `Play F5` or pressing `F5` launches the game in a separate `pinecone` window, and `Stop F6` closes it.
  - Added `play_in_window_toggle_flips_flag_and_closes_menu` unit test; `pinecone-editor-app` 119 tests passed.
  - Restarted `pinecone-editor-restart.service`.

## Latest changes (2026-12-27 20:39)
- **Hardware tiers: `Low-End` (42k tris / 200 calls) vs `Average` (86k tris / 200 calls) (`pinecone-engine`)**:
  - `crates/pinecone-render/src/lib.rs` & `crates/pinecone/src/lib.rs`: Set `MAX_TRIANGLES_PER_FRAME = 42_000`, added `MAX_TRIANGLES_AVERAGE = 86_000`, kept `MAX_DRAW_CALLS_PER_FRAME = 200` for both, added `HardwareTier::max_triangles()`, renamed labels to `"Low-End"` / `"Average"`, added `active_hardware_tier()` / `set_active_hardware_tier()` / `detect_and_set_hardware_tier()`, and `FrameStats::budget_violation_for()`.
  - `crates/pinecone-mode-voxel/src/stream.rs`: Far LOD `tile_cells()` uses `DETAILED_LEVELS = 2` on Low-End and `AVERAGE_DETAILED_LEVELS = 4` on Average (2× sharper per axis on levels 3–4, same draw calls).
  - `editor/api/src/voxel_stream.rs`, `voxel_world.rs`, `runtime.rs`: Auto-detect tier on `play_on()`, draw distant tree canopies on custom/Pine Wilds far tiles on Average tier, double skybox terrain skirt rings (up to 48) on Average tier, and use tier triangle budget in governor/debug overlay.
  - `apps/editor/src/lod_view.rs` & `editor.rs`: Renamed presets to `"Low-End"` / `"Average"`, wired `set_active_hardware_tier()`, displayed active tier budget (`42k tris / 200 calls` vs `86k tris / 200 calls`) and tier name in the live stats HUD and limit warnings.
  - **100% multiplayer-compatible**: All tier differences are strictly client-side rendering LOD only.
- **Verified**: All unit tests passed across `pinecone-render`, `pinecone-mode-voxel`, `pinecone-script` (338), and `pinecone-editor-app` (118). Release binaries rebuilt (0 warnings), installed, editor restarted; `check` & `smoke-test --ticks 300` PASS.

## Latest changes (2026-12-27 20:32)
- **Dynamic top-20% snow line (`pinecone-engine/editor/api/src/voxel_stream.rs`)**: Added `ScriptGenerator::custom_snow_line()` = `sea + ((terrain_top - sea) * 4) / 5` (where `terrain_top = max_y - 16`). Updated `custom_surface_and_filler()` and `summarize_terrain_skybox()` so snow always starts at the top 20% of the configured world height, with rock transitioning below it. Added `custom_snow_line_starts_at_top_20_percent` test.
- **Game snow palette & Pine Wilds bounds (`scripts/voxel_world.lua`, `scripts/custom_terrain.lua`)**: Removed the old `if cty > 140 then world.palette(8, 2)` workaround so tall custom worlds get real snow caps; aligned Pine Wilds bounds to `280` (`tt_pine_top = 264`).
- **Verified**: `pinecone-script` unit tests 338 passed; release `pinecone-editor` & `pinecone-script` rebuilt/installed/restarted; `check` & `smoke-test --ticks 300` PASS.

## Latest changes (2026-12-27 20:28)
- **Gentler mountains (`scripts/custom_terrain.lua`)**: Added horizontal `h_stretch` proportional to `max_y` in `tt_prepare_generator()`, softened ridge sharpness in `custom_height()` (`1.3` / `0.58`), broadened mountain belts & ridge wavelengths in `pine_height()` (`uphill` 420→185, softer plateau transitions `0.36..0.64`, `plevel` 34+26).
- **Single terrain type toggle button (`scripts/main_menu.lua`)**: Replaced the 3 separate `cw_terrain_default`/`cw_terrain_custom`/`cw_terrain_pine` buttons with one centered `cw_terrain_cycle` button that cycles Default → Custom → Pine Wilds on click.
- **Larger text game-wide**: Uncapped menu scale `k` from `1.0` to `2.2` and boosted text scales ~25–40% across `scripts/main_menu.lua`, `scripts/voxel_world.lua` (`tu`/`itu` = `sk * 1.4`, pause menu, loading screen, death title, craft category tabs), `scripts/chat_ui.lua`, and `scripts/chests.lua`.
- **Verified**: `pinecone-script check scripts/voxel_world.lua` → `OK mode=voxel instructions=78103`; `pinecone-script smoke-test scripts/voxel_world.lua --ticks 300` → PASS.

## Current task / state
Fixed floating/clipped trees, boxy pine trees, opaque leaves, identical pine/oak textures, and pine-biome grass color across both `/home/albert/Work/pinecone-engine` and `/home/albert/PineconeGames/test_game_1`:

### Engine (`/home/albert/Work/pinecone-engine`)
1. **Cave carving under trees (`pinecone-voxel/crates/voxel-gen/src/caves.rs`)**: Added `terrain_ground_y()` ignoring `WOOD`/`LEAVES` so caves no longer treat tree canopies as ground, and protected the 3x3 neighborhood around trunks from cave mouths. Strengthened `caves_keep_the_bedrock_the_water_and_the_trees` to assert no `WOOD` floats.
2. **Raised `import_texture` limit 16 -> 32**: Updated `MAX_TEXTURES` / `MAX_TEXTURE_SLOTS` and fixed-size texture arrays in `editor/api/src/texture.rs`, `lua/gui.rs`, `lua/vm.rs`, `voxel_world.rs`, `runtime.rs`, `world2d/binding.rs`, `world2d/mod.rs`, and `particle.rs`.
3. **Optional pine palette roles 12..=14 (`pinecone-voxel/crates/voxel-gen/src/features.rs`, `editor/api/src/voxel_world.rs`)**: `12 = pine_wood`, `13 = pine_leaves`, `14 = pine_grass` stored separately on `Palette` so the 11-byte `.sav` palette format stays 100% compatible.
4. **Custom-chunk tree clipping & pine silhouettes (`editor/api/src/voxel_stream.rs`)**: Fixed sky fast path to use the 22x22 halo `halo_max_h`, spaced trees on stride 5 (no merged blobs), replaced boxy pines with 3 layered conifer variants (heights 10–12, trunks stop below needle tips), used `pine_wood`/`pine_leaves`/`pine_grass` in Taiga/highlands, and added `custom_heightmap_tree_trunks_never_float`.

### Game (`test_game_1`)
- Generated 6 16x16 RGBA textures in `scripts/textures/`: cutout transparent `block_leaves.png` and `block_pine_leaves.png`, dark spruce `block_pine_wood.png` and `block_pine_log_end.png`, darker cool-green `block_pine_grass_top.png` and `block_pine_grass_side.png`.
- `scripts/voxel_world.lua`: imported slots 16–20, set leaf blocks `11` and `18` to cutout (`flags = 1`), updated pine log `17`, defined pine grass `23`, registered `world.palette(12..=14)`, kept oak/pine separate in Pine Wilds, updated grass drop check.
- `scripts/blocks.lua`: updated leaf decay for both `(10, 17)` logs and `(11, 18)` leaves with `world_max_y or 119`.
- `scripts/chickens.lua`, `pigs.lua`, `sheep.lua`, `wild_carrot.lua`: accept block `23` alongside block `2` for spawning/grazing.

## Verified
- `cargo test --locked --offline --target x86_64-unknown-linux-gnu -p voxel-gen -p pinecone-mode-voxel -p pinecone-script -p pinecone-editor-app --lib`: all passed (`voxel-gen`: 46 passed, `pinecone-script`: 337 passed).
- Rebuilt release `pinecone-editor` and `pinecone-script` with zero warnings and installed to `/home/albert/.local/bin/`.
- Restarted `/home/albert/.local/bin/pinecone-editor` and MCP backend.
- `pinecone-script check scripts/voxel_world.lua` => `OK mode=voxel instructions=78159`.
- `pinecone-script smoke-test scripts/voxel_world.lua --ticks 300` => PASS.
