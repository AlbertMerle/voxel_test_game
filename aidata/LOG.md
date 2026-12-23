# aidata log

Append-only conversation and update history.

## 2026-11-19 — Fix export logo so the game can update
- User: make the game work and compile so it can be updated (Store/export package).
- Done: script already compiled (`pinecone_check` / `pinecone_debug_game` ok, 42709 instructions). Blocker for packaging was `logo.png` at 1254×1254 — resized to **512×512**. Bumped project to **0.1.1**, title `Voxel Game`; built `exports/Voxel-Game-0.1.1.pinecone` and headless-ran it (0 failed frames). Editor Play of `scripts/voxel_world.lua` enters world via menu.
- Decisions: keep logo ≤512 square; only export/play `scripts/voxel_world.lua` (not imported UI fragments).
- Next: Albert can Export / upload 0.1.1; say if a different version number is wanted. Distant black tree silhouettes still visible in preview (likely far LOD/lighting — not a compile failure).

## 2026-11-10 — Chicken combat, soul puff, raw/cooked chicken, healing
- User: invisible hitbox so punches land; each punch flashes the chicken red and makes it jump; 5 punches (2 damage of 10) kill it; on death a soul-like puff of particles rises; it drops raw chicken; raw chicken cooks in the furnace into cooked chicken; right-clicking while holding cooked chicken restores 25 health.
- Punching uses `entity.action(slot,"left_click","punch",4)` per chicken: the engine does the aiming, so no ray of our own and no false negatives from the player's own body or held items. `on_punch()` -> `chk_hit(event.who(),-1)`. The crosshair pick (`entity.pick`) stays only as the guard that stops block mining while a chicken is targeted.
- Hitbox: `entity.hitbox(s,0,0,0,0.7,0.9,0.75)` — wider than the 0.375 model so hits are forgiving; hitboxes are never drawn.
- Health: 10, 2 per punch. Hits taken are packed base 6 into one global (`chk_hp`), one digit per slot 13..18, because the build allows only 64 globals. `chk_hit(s,v)`: v >= 0 sets, v < 0 lands a punch.
- Hurt feedback: `entity.color(s,1,.15,.15)` red flash plus `chk_flt` timer (0.12 s) that restores white on all live chickens; `entity.velocity(s,0,6.3,0)` makes it hop.
- Death: 12 pale particles on emitter 12 (`particle.width/life/velocity/color + burst`) rise and fade, the entity is removed and `add_item(27,1)` drops raw chicken into the bag.
- Items: 27 raw chicken, 28 cooked chicken. Texture slots are capped at 16 and all are used, so both reuse the sticks icon (14) with different `tint()` colours (pink vs brown) — swap an import if real icons are wanted.
- Furnace: the input slot now carries its type in the parity of the count (`count*2 + type`, 0 = iron ore, 1 = raw chicken), output is collected as 21 or 28 from the same flag; `furn_ore` var raised to 0..1999 and the UI count decodes the packing. Cooking time stays 6 s.
- Eating: right-click with cooked chicken in the selected slot sets `health` +25 (capped at 100) and consumes one; the flag `ate` stops the same click from also placing or opening a block.
- Space: hit the walls again — 64 KiB source, 64 globals, 64 functions. Freed room by inlining `carve_step` into update and `is_tool` into its two callers, dropping `cave_v` (yaw momentum is now `sin(step*0.14)*7`, still a smooth curve), and shortening hot names (`ui`->`u`, `sget`/`sset`->`sg`/`sw`, `item_count`->`ic`, `refresh_all`->`ra`, ...). File is 64,586 bytes, 62 functions.
- Verified with the local harness (`pinecone-script test`): 5 punches kill and drop raw chicken, the furnace cooks chicken and still cooks iron ore, the chicken items keep their icon and are not placeable. `pinecone_debug_game` ok, 11,923 instructions, no draw errors.

## 2026-11-10 — Caves rebuilt from RustCraft's carver (no more staircases)
- User: cave tunnels looked like staircases, not natural; asked to find RustCraft on disk and copy its cave system.
- Found it at `/home/albert/Rustcraft`; the carver is `crates/rustcraft-core/src/worldgen/caves.rs` (a Java-compatible
  Alpha `MapGenCaves` port: damped random walk on yaw/pitch, `1.5 + sin(progress*pi) * radius` bore taper, `y_scale 0.66`
  flattening, branch recursion, water abort).
- Replaced `carve_step()` in `scripts/voxel_world.lua` with a port of that shape. Differences forced by Pinecone:
  no chunk block arrays (carves straight into the live world), no tables/recursion (one tunnel at a time, branch-free
  network that intersects naturally), no Java RNG (uses `random.range`), trig in degrees, one `voxel.fill` per 1-block
  step (a step whose centre is already air is skipped, so crossings are free).
- Why it fixes the staircase: the old code filled 4x3x2 boxes and always did `y = y - 1` after a 3-block horizontal step
  (a uniform 3:1 tread). Now the path advances one block per step on all three axes from `cos/sin` of the heading, so
  descents are ramps of single blocks and the heading keeps momentum, giving curves instead of steps.
- 34 tunnels (~1.8k fills, ~5 s at 5 fills/frame). 9 start at the surface with a steep dive = walk-in mouths. Every
  other step keeps 2 blocks of roof under `voxel.top`, the water check skips any box with water above it, and only
  blocks 1..5/20/21 are carved (so lakes, leaves and air are never eaten).
- Engine limits that shaped it: **8 geometry edits per callback** (mining, placing and water flow spend the same
  budget, so the carver stops at 5 and yields entirely while `water_near_player()`), **script source capped at 64 KiB**
  by the editor (`apps/editor/src/play.rs`, message reads "larger than 0 MiB"), **64 globals** in the installed
  (Nov 6) compiler, and `import_script` is not in that build, so the carver has to stay inline in `voxel_world.lua`.
- To make room: stripped the low-value `--` comments (decisions live here instead), merged the multi-line ones, and
  packed the four furnaces' x/y/z into one number each (`x*10000 + (y+1)*100 + z`, via `fget`/`fset`) — that freed
  8 globals and kept furnaces identical (`fget(i,2)` is still `-1` when unused).
- Verified: `pinecone-script test` probes pass — air exists underground across the map and fewer than 60 of 576 sampled
  surface columns are open, so only the mouths break through; `pinecone_debug_game` ok (11,566 instructions, no draw
  errors, no edit-budget errors over 600 updates). Editor runs long play sessions slowly (known) — restart it if
  `pinecone_test_game` reports "did not answer".
- Still open: caves exist only inside the 0..89 block world (script `voxel.*` coordinates are capped at 0..89), so
  terrain streamed beyond that has no carved caves; density/size are tunable in `cave_begin()`.

## 2026-11-08 — Frame budget + less background sim; crash triage
- User: keep game within engine limits, cut unnecessary background work; game crashes often.
- Done: `world.render_distance` 6,2 → 4,3 (default, ~96 draw calls / 14k tris headless vs ~129 / ~19k before); `carve_step` skipped after `caves_done`; `update_water` gated by `water_near_player()` (sea-level height + adjacent water blocks). Release `pinecone` headless 600/5000 frames clean.
- Crashes: today’s `coredumpctl` SIGABRT was MCP Docker headless 600f (deleted temp binary), not reproduced on host release build; `~/.local/state/pinecone/last-crash.log` latest is CLI `--hold` error, not in-game. If Play dies: use release editor (`PINECONE_EDITOR_BIN=.../release/pinecone-editor`), restart editor after long MCP test sessions (known ~4 updates/s degradation).
- Next: enable Pinecone MCP in Cursor if needed; visual play-test after editor restart.

## 2026-11-08 — Wooden and stone tools, tool-specific mining, craft-only menu
- User: add wooden axe/shovel/sword and stone tools; pickaxe faster on stone and ores, shovel on dirt and sand, axe on wood; keep recipes out of the crafting menu until the player has everything needed.
- Done: items 10/14/15/16 wood pickaxe/axe/shovel/sword and 17/18/19/20 stone versions; `block.mining` now names the tool kind per block (pickaxe 1 for stone+ore, axe 2 for logs/planks/table, shovel 3 for grass/dirt/sand/gravel), so `block.mine_time` gives the right fast path and stone tier (2) is twice the wood tier (1); held tools are their own models (pickaxe/axe/shovel/sword `.glb`) tinted brown or grey, one white icon per shape shared by both materials.
- Crafting UI: category sidebar and the named recipe rows are gone; eight 48x48 cells in a 4x2 grid, each drawn only while `recipe_ready` says it can be made now, else hidden; an "empty" line shows when nothing is craftable. One cell per tool kind — it crafts the stone tool when stone is carried, otherwise the wooden one.
- Texture budget rework: 16 slots now = 8 block faces used by blocks and items (stone covers gravel, planks cover the table), iron ore 8, coal ore 9 (also the coal item icon), tool icons 10-13, sticks 14, torch 15. Dropped: gravel, log-end, crafting-table-top, cube icons, cog.
- Verified: compile 9,144 instructions, 61 functions, 59.4 KB; headless assertions pass (`block.query` kinds 1/3/2, stone pickaxe faster than wood on stone, shovel faster than bare hands on dirt, all four stone tools craftable); editor runs 210 updates with 55 draw calls / 7,972 triangles and no draw errors.
- Lag: an editor that has played many test runs degrades to ~4 updates/s regardless of the game (a 2-widget empty game was just as slow). Restarting the editor restored full speed (180 updates in 3.2 s). Not caused by the script.


## 2026-11-08 — Held items: real block textures, wrist attach, arm clips
- User: held blocks used the inventory icon; attach blocks/tools to the hand tip so they move with the animations; editor felt laggy.
- Done: `show_hand` now draws a block item with the block's own atlas texture (stone 0, dirt 1, sand 2, gravel 3, wood 4, leaves 5, planks/table 8, iron ore 12, coal ore 13) and no tint; the torch (item 12) and pickaxe (item 10) use their `.glb` models instead of a cube. Hold point moved to the wrist: `entity.attach(slot, -1, bone, 0, -0.75 + h*0.2, 0.1)`. The player's own rig now plays the mine clip (`player.play(3, 1)`) when a block is first targeted and the place clip (`player.play(4, 1)`) on placing, so the held item swings with the arm; idle/walk/jump/fall already animate it.
- Lag cause: the editor launched earlier to get past the stale `player.fov` compiler was a `dev` build (opt-level 0). Rebuilt `pinecone-editor-app` with `--release` (52 s) and relaunched that; runs are real-time again.
- Verified: compile 9,541 instructions; headless 90/140-frame held-item runs clean; editor `pinecone_test_game`/`pinecone_debug_game` OK (368 updates, 64 draw calls, 10,752 triangles, 0 draw errors). Test runs that "did not answer within 32 s" were caused by an invalid play step (`press: left_click` is not a key name), not the game.
- Next: install the release editor if it should replace `~/.local/bin/pinecone-editor` (`python3 editor/pinecone_editor.py install`), otherwise `PINECONE_EDITOR_BIN=... python3 editor/pinecone_editor.py app --project ...` keeps using the checkout build.


## 2026-11-08 — Caves, iron/coal ore, torches, held items
- User: add caves, iron and coal ore (iron drops the iron ore block, coal drops a coal item), textures, torch crafting (1 coal + 1 stick = 4 torches) with light from placed torches and from a held torch in either hand, and use the engine attachment system so held items (tools upright) are drawn in the hands.
- Done: blocks 20 iron ore and 21 coal ore placed by `gen.ore` veins; block 22 torch as a walk-through model block (`block.model(22, 2, -1)`, `block.light(22, 14)`); caves carved by `carve_start`/`carve_step` (random walk of 2x2x2 `voxel.fill` pockets + rooms, 7 fills a frame because the engine allows 8 geometry edits per callback) inside 96x96 around the middle; coal ore mines into item 11 (coal), iron ore into item 13, torch item 12 crafted from 1 coal + 1 stick = 4 (Building Blocks tab); F moves the selected stack to the off hand; held items are entities 20/21 attached to the player arm bones 3 (right) and 2 (left) with `entity.attach_turn`; a held torch drives particle emitter 0 via `particle.attach_player` + `particle.light`, and six recycled emitters light placed torches (a tiny holder entity per lamp lets mining a torch put its light out).
- New assets: `textures/block_iron_ore.png`, `block_coal_ore.png`, `icon_coal.png`, `icon_torch.png`, `models/torch.glb` (+ texture), `models/pickaxe.glb` (+ texture).
- Decisions: the engine has no cave generator and `block.light` is stored but not rendered ("lighting from block.light" is listed as not done), so caves are script-carved and torch glow is the per-vertex particle light (four nearest lights, no shadows, no bounce/indirect term). Texture slots cap at 16, so `block_log_end.png` and `block_crafting_table_top.png` are no longer imported (bark/planks reuse the existing textures) and the shared isometric cube icon covers all block items.
- Verified: `pinecone_check` OK (9,487 instructions, 60/64 functions, 64,909 bytes of the 65,536 cap); `pinecone_lint` clean; current checkout runtime `pinecone-script run` headless 400 frames with 0 failed frames (133 draw calls, 20,076 triangles); a temporary assertion build confirmed the cave carve finishes, both hands attach to the player and ore is present; an eight-torch placement run was clean. No `pinecone_debug_game`/`pinecone_test_game` run: the installed editor is a Nov 6 build whose compiler predates the (still uncommitted) `player.fov` call, so Play stops at line 240 first — the `pinecone-editor-app` binary has since been rebuilt from the current tree.
- Next: open the game with the rebuilt editor (`PINECONE_EDITOR_BIN=.../target/x86_64/x86_64-unknown-linux-gnu/debug/pinecone-editor python3 editor/pinecone_editor.py app --project <this project>`) or install it; then look at the torch glow and the in-hand items (visual check still outstanding).


## 2026-11-07 — Inventory settings + FOV slider
- User: cog icon in tab inventory → settings; FOV slider up to 120.
- Done: settings tab (`inv_tab` 2), cog `icon_cog.png`, drag bar + −/+ on `var.fov` 40..120, `player.fov` each change. Engine: `player.fov` call + `PlayerCamera.fov_y_degrees` in `pinecone-engine` (rebuild editor for MCP).
- Next: rebuild Pinecone editor if `player.fov` compile error.

## 2026-11-07 — player.fov unknown call (fixed in engine)
- User: compile failed line 233 `unknown call player.fov`.
- Done: pinecone-engine — `player.fov` handler used wrong `self.scene.camera`; fixed to `self.camera`; `CALLS` size 244→245; `python3 editor/pinecone_editor.py build` OK.
- Next: Pinecone editor **Tools → Restart MCP** so checker picks up rebuilt `pinecone-script`; script unchanged (correct).

## 2026-11-07 — Compile after MCP restart
- User: restarted MCP after `player.fov` fix.
- Done: `player.fov` OK on new compiler; script had 66 functions (limit 64) — inventory/FOV GUI stubs merged to `on_noop`; `pinecone-script check` OK.
- Next: —

## 2026-11-07 — First-person camera height nudge
- User: eye felt too low / close to torso.
- Done: `player.camera(0, 0.18, 0)` in `voxel_world.lua` (was height 0). `pinecone_debug_game` ok.
- Next: tweak height if user wants more/less.

## 2026-11-07 — Fix first-person body stutter
- User: body glitches/stutters when walking.
- Done: attach body entity to player (`entity.attach`), removed 10 Hz `entity.place`/`entity.yaw`, `player.bob(0)`, walk/idle hysteresis (0.45 / 0.12); death hide uses detach. `pinecone_debug_game` ok.
- Next: —

## 2026-11-07 — Water top animation request (API gap)
- User: animated / flowing still water tops on voxel water blocks.
- Done: verified live API (`block.texture` 3 args only; no `block.texture_*` / scroll); docs list “animated textures” not done for voxel. No script changes.
- Decisions: do not invent calls; Mesh `water.flow` is mesh-only, not voxel block tops.
- Next: owner engine feature or interim static still/flow PNGs + dual block id if user wants.

## 2026-11-03 — Block textures on terrain
- User: apply new block PNG textures to voxel terrain blocks.
- Done: resized `scripts/textures/block_*.png` to 32×32 (voxel atlas limit); `block.texture` for stone/dirt/sand/gravel/wood/leaves; grass uses dirt on sides/bottom, flat green top. `pinecone_debug_game` ok.
- Decisions: imports stay `textures/*.png` relative to `scripts/`.
- Next: optional dedicated grass top/side PNGs if user wants.

## 2026-11-03 — Fix day/night speed (was ~8 s, target ~10 min)
- User: cycle was ~10 s; wanted ~10 min. Prior agent used wrong scale (86400/speed).
- Done: `sky.speed(1)` in `voxel_world.lua`; documented in CONTEXT (`600/speed` seconds per cycle).
- Decisions: do not use mesh-doc “game days per real day” for script `sky.speed`.
- Next: —

## 2026-11-03 — Day/night cycle ~10 minutes (wrong scale)
- User: lengthen day/night cycle to about 10 minutes.
- Done: mistakenly set `sky.speed(144)` from incorrect docs interpretation.
- Decisions: superseded by fix above.
- Next: —

## 2026-11-01 — User confirms no chunk streaming yet
- User: still no chunk generation or render distance.
- Done: re-verified live `pinecone_api` (no stream/view calls); updated aidata CONTEXT/INDEX. Cannot implement in `scripts/` alone.
- Next: engine feature to hook scripted voxel to `ChunkStreamer` + script knobs (e.g. view radius, seed).

## 2026-11-01 — Chunk streaming request (API limit)
- User: chunk generation + render distance following player.
- Done: documented limit in script comments; bumped to `world.generate(5, 3)` (90×90 max), `gen.trees(1)`, full-map spawn search. No script API for streaming/view distance.
- Decisions: native voxel mode has ChunkStreamer in Rust; scripted games use one-shot `world.generate` only (columns 1..3).
- Next: engine would need calls like `world.view_distance` / streaming exposed to Lua; user may ask owner.

## 2026-11-01 — Sky, sun, and moon in voxel_world
- User: implement sky with sun and moon.
- Done: in `scripts/voxel_world.lua` `start()`, added `sky.hour/speed/clouds` and `light.palette/ambient/sun_strength`; `pinecone_debug_game` and `pinecone_test_game` ok.
- Decisions: moon is engine-driven with sky (no separate Lua call); `light.ambient` third arg is moon fill light.
- Next: tune cycle speed/colors; optional HUD or F-key sky events (`sky.flash`, etc.).

## 2026-11-01 — Pinecone MCP not visible to agent
- User: relaunched chat per prior advice; still no pinecone MCP in agent.
- Done: found `pinecone` in project `mcp-disabled.json`; CLI showed `needs approval`; ran `agent mcp enable pinecone` (now `ready`); cleared disabled list; sync script adds `"type": "http"`.
- Decisions: new chat alone is insufficient until MCP is approved/enabled.
- Next: start one more agent chat so tools bind; verify `pinecone_session` works.

## 2026-11-01 — Wire Pinecone MCP for Cursor
- User: wanted Pinecone editor MCP added to Cursor; could not find UI steps.
- Done: added `.cursor/sync-pinecone-mcp.sh`, generated `.cursor/mcp.json`, gitignored `.cursor/mcp.json`.
- Decisions: sync script is source of truth when port/token change; do not commit `.cursor/mcp.json`.
- Next: user reloads Cursor / new chat; keep Pinecone editor open on this project.

## 2026-11-11 — Minimal main menu and transparent inventory icons
- Added shared `scripts/main_menu.lua`, imported by `voxel_world.lua`. Entry `start()` builds a flat, dark earth/grass title screen: Voxel Game, Worlds, six slots and Back. Mouse, W/S or arrows + Space, Ctrl back. World initialization is deferred until selection.
- Six distinct seeds are numeric globals seed1..seed6, persisted in player save slot 15. Transient menu state is a table excluded from default saves. Selecting an existing slot regenerates its original terrain. Verified all six with `pinecone_saves` and repeated editor launches.
- Engine limits: world.generate is once per game launch, so switching worlds requires relaunching. Current world save API only persists legacy 16-cube grids, not streamed terrain edits. This implementation preserves seeds, not mining/building changes or inventory.
- Removed baked pure-black backgrounds from ten icon PNGs in scripts/textures, including icon_bars (the shared raw/cooked meat sprite), tools, torch, coal and cog. RGBA8 output; checked every RGB pixel is unchanged and black pixels alone have alpha zero. Existing transparent block icons and all world block textures are unchanged. Originals are under .pinecone/work/icon-originals.
- Verified pinecone_check (merged compact input, 12,879 instructions), pinecone_lint (no findings), debug_game mouse/keyboard launches and every slot, editor title/slots/gameplay/icon previews. No runtime errors or budget violations observed. MCP checker lacks gui.navigate while editor supports it, so navigation uses basic key_pressed calls. GUI menus must be explicitly opened despite the recipe claiming they start open.
- Final editor preview has fresh empty slots; all test save data is private under .pinecone/work/slot-proof.

## 2026-11-17 — Doors, fence gates, fences and a texture pass
- User: "maybe make the textures nicer i guess? ... Add doors and fences and fence gates too".
- Built eight block models with `pinecone_build_voxel_model` (specs in `tools/model_specs/`): door_x/door_z (1x2x1, clips close=0/open=1), gate_x/gate_z, fence_post/fence_x/fence_z/fence_cross. Copied to `scripts/models/` because `import_model` resolves under `scripts/`.
- Blocks 40..47 with states, mining (axe), drops and `block.model`; `scripts/blocks.lua` holds the mappings, fence joining, door/gate toggles and the E-key nearest-door scan. Main script stayed at 64,053 bytes by splitting that code out (editor test runner refuses >64 KiB per file even though the compiler allows 512 KiB).
- The installed compiler does not know `block.hitbox`/`block.on` (docs are newer), so open doors are toggled by scanning, and fences update neighbours with explicit `fence_touch()` calls. Do not re-add those calls without checking `pinecone_api`.
- Redrew all 13 block textures as 16x16 pixel art (4-8 colours, no per-pixel noise): stone, dirt, grass top/side, sand, gravel, log side/end, leaves (the old gray specks are gone), planks, iron/coal ore, crafting-table top. Bound gravel (slot 10), log ends (11) and the crafting-table top (12), which were previously drawing stone/planks.
- Baked tool, torch, door, fence and gate inventory icons by extending `tools/render_inventory_icons.py`; `scripts/inventory_pixels.lua` regenerated. Crafting tab re-laid out to 12 recipes (6+6) with new door (6 planks -> 3), fence (4 planks + 2 sticks -> 3) and gate (2 planks + 4 sticks -> 1) recipes.
- Verified: `pinecone_check` ok (36,498 instructions), `pinecone_lint` no findings, headless `pinecone_run_tests` 6/6 (fence joining, door/gate open-close, item drops, recipes, E scan), `pinecone_debug_game` ok (1,388 triangles / 7 draw calls at spawn). Originals backed up in `.pinecone/work/tex-originals/` and `.pinecone/work/script-originals/`.
- Limits found: editor test runner per-file 64 KiB; no block.hitbox/block.on in the installed binary; fences are one block tall (jumpable) and models only face south.

## 2026-11-17 — Footsteps, mining, placing and chicken sounds
- User: sounds for walking, mining and placing, then chicken sounds too.
- Synthesized ten effects with `pinecone_make_sound` (WAV, 48 kHz mono, all 0.05-0.35 s, peak 0.80): step_grass, step_grass2, step_stone, mine_stone, mine_wood, mine_dirt, place_block, chicken_cluck, chicken_hurt, chicken_death. Files in `sounds/` and copied to `scripts/sounds/` because `import_audio` resolves under `scripts/`.
- `import_audio` slots 0..9 in `voxel_world.lua`; `scripts/game_audio.lua` adds `step_tick` (walk 0.46 s / sprint 0.34 s, stone vs grass from the block underfoot), `mine_hit_sound` (0.22 s throttle, stone/wood/soft by block id), `place_sound`, `chicken_voice`, `chicken_cluck` and `play_at`.
- Wired: `step_tick`/`mine_tick` in `update`; `mine_hit_sound(id)` while mining; `place_sound(pb)` on a successful placement; `chicken_voice` on a punch/death in `chk_hit`; 5% cluck chance per live chicken in `on_flock` (every 2 s).
- **Installed compiler has no `sound.at` or `sound.pitch`**; `play_at` computes squared-ish distance falloff (`1 - d/range`) and pan from the player's yaw instead. Chicken voices guard `entity.alive(s) == 1`.
- Verified: `pinecone_check` ok (36,852 instructions), headless tests (audio calls with a live chicken) 2/2, `pinecone_debug_game` ok, `pinecone_test_game` package 379,631 bytes with 27 reused assets (17 models + 10 sounds), no draw errors. Main script 64,787 bytes.

## 2026-11-17 — Hotbar scroll direction
- User: scrolling the hotbar is inverted.
- Swapped the two bindings in `scripts/voxel_world.lua`: `wheel_up` -> `prev_item`, `wheel_down` -> `next_item`. The handlers themselves are unchanged.
- Verified `pinecone_check` ok (36,852 instructions) and `pinecone_debug_game` ok.

## 2026-11-17 — Offhand swap and hotbar keys
- User: number keys to the hotbar, and R to swap to the offhand and back.
- `event.key("R","swap_offhand")` added; `on_swap_offhand` (in `scripts/blocks.lua`) swaps the selected hotbar stack with the offhand stack, so pressing R again swaps back. F keeps its old move-to-offhand behaviour.
- Number keys cannot be bound: the compiler rejects `event.key("1", ...)` with "not a control games can use" — scripts only get the 20 controller-safe controls (WASD, arrows, space, ctrl, shift, E R F, tab, escape, clicks, wheel). Added Left/Right arrows as a keyboard fallback for previous/next slot; the wheel bindings are unchanged.
- Verified `pinecone_check` ok (36,899 instructions), headless swap test 2/2 (before the arrow addition), `pinecone_debug_game` ok.

## 2026-11-22 — Pixel budget on large screens
- User: game crashes on low-end hardware with a pixel-limit overrun; optimize without changing play.
- Done: `sync_terrain_lod` now sets `render.height` (0 under 700 lines, 320 from 700, 400 from 1000), `world.render_distance` 4/0, 4/1, or 5/1, thinner far rings, fog in closer, `particles.max` 24, `lights.max` 2, `lod.shrink_above` 0.72 / `lod.grow_below` 0.5. Mining, placing, movement, inventory unchanged.
- Decisions: pixel estimate is fill, not triangle count. The load governor only watches triangles and draw calls, so resolution and view distance are what keep pixels under 14,000,000. File is 65504 bytes.
- Verified: `pinecone_check` OK (47589 instructions). `pinecone_debug_game` entered a world (space, space, walk): 10118 triangles, 69 draw calls, `over_budget` null. Preview pane is ~564×317, so it does not reproduce a 1080p pixel crash. `pinecone --game` cannot pass `--hold`/`--screenshot`.
- Next: confirm on the device. Do not raise view distance until that check passes.

## 2026-11-17 — Names for every block and item
- User: "name all blocks and items".
- Added `scripts/names.lua` (imported by `voxel_world.lua` after `blocks.lua`): `block_names` / `item_names` tables keyed by id, plus `block_name(id)` and `item_name(id)` (unknown ids say "Unknown Block/Item <id>"). No engine call exists for item/block names, so this table is the only source.
- Blocks covered: 0 air, 1 stone, 2 grass block, 3 dirt, 4 sand, 5 gravel, 6 water, 10 oak log, 11 oak leaves, 12 oak planks, 13 crafting table, 14 furnace, 20 iron ore, 21 coal ore, 22 torch, 40/41 oak door, 42/43 fence gate, 44..47 oak fence. Items 1..31: block items, stick (8), coal (11), iron ingot (21), raw/cooked meat (27/28), wooden/stone/iron tools (10/14/15/16, 17..20, 23..26), door (29), fence (30), gate (31).
- `scripts/inventory_ui.lua` `draw()` now draws the hovered slot's name at the cursor (shadow + white text) and the carried stack's name while dragging. Inventory stays empty at spawn, so names show once something is picked up or crafted.
- Verified: `pinecone_check` ok (37,221 instructions), `pinecone_lint` on `names.lua` no findings, `pinecone_debug_game` ok, `pinecone_test_game` played into world 1 (349 updates, 102 draw calls, 0 draw errors) with a temporary item grant that exercised `ui.text(..., item_name(5))`; the grant was removed again. `voxel_world.lua` is 65,068 bytes, still under the editor's 64 KiB (65,536-byte) per-file limit.

## 2026-11-30 — Fix Play unsupported-callbacks (wrong script)
- User: fix line 2 unsupported callbacks and make the game launch.
- Done: diagnosed Play defaulting to newest .lua (`inventory_ui.lua` line 2 = `function inventory_ui_start()`). Touched `scripts/voxel_world.lua` so it is newest; started/saved Play on that file. Title menu Worlds/Multiplayer runs (~53k instructions).
- Decisions: only `voxel_world.lua` is a playable entry; helpers stay import-only. Editor does not restore `last_game` into Play on open.
- Next: if the error returns after editing a helper, Play/touch `voxel_world.lua` again.

## 2026-11-30 — Disable directional shadows
- User: remove shadows; use block light only.
- Done: `shadow.enable(0)` in `scripts/voxel_world.lua`; removed shadow.* setup, `block`/`entity` cast_shadow calls, `shd` var and Settings “Shadow darkness” slider (`inventory_ui.lua`). Kept `block.light`, `light.range`, palette/ambient/sun.
- Decisions: no directional shadow mapping; voxel brightness from sky + block light only.
- Next: none for this ask.

## 2026-11-30 — World delete UI
- User: Selecting a world should show Play / Delete / Back; Delete needs confirmation.
- Done: scripts/main_menu.lua adds action + confirm views inside world_slots; save.delete(0/1,slot) and seed clear on Yes.
- Decisions: Reuse world_slots widgets (already at 7-menu cap); No is default focus on confirm.
- Next: optional play-test on a real packaged save.

## 2026-11-30 — Voice chat + speaking icons (blocked)
- User: make voicechat work for Voxel multiplayer and show a speaking icon above others gamertags when talking.
- Done: Confirmed already wired: `use_voice_chat()` in `voxel_world.lua`, `net.own(0,-1)` on MP connect in `multiplayer_menu.lua`; `pinecone_check` OK (53957 instructions). Engine draws local mic bottom-right while sending.
- Decisions / blocker: No Lua API to query remote talking. Rust has `VoiceChat::talking(seat)` in pinecone-audio but it is not exposed; cannot implement nametag speaking icons in-script alone. Waiting on Albert: add engine API vs accept limitation.
- Next: if Albert wants engine work, expose `voice.talking(seat)` then add GUI icons above `mp_tag_*`.

## 2026-11-30 — Antigravity Pinecone MCP port sync
- User: make sure Pinecone MCP is connected to Antigravity.
- Done: Antigravity `~/.gemini/config/mcp_config.json` was pointing at dead port 22744; updated to live `http://127.0.0.1:35127/mcp`. Verified initialize + tools/list (52 tools, `pinecone_session` ok). Extended `.cursor/sync-pinecone-mcp.sh` to also write Antigravity config (and tolerate missing token file).
- Decisions: keep one sync script for Cursor + Antigravity; Antigravity uses `url` (not `serverUrl`).
- Next: reload Antigravity MCP Servers UI if an open session still shows the old endpoint.

## 2026-11-30 — Durable Antigravity Pinecone MCP bridge
- User: make sure Antigravity can always pick up the Pinecone MCP.
- Done: Installed `~/.local/bin/pinecone-mcp-bridge` (stdio→HTTP; rediscovers live `server.json` / stable project port). Reconfigured Antigravity MCP to stdio via that bridge for `test_game_1`. Smoke: 52 tools + `pinecone_session`. Sync script now keeps Antigravity on the bridge instead of a hard-coded URL. Note: old Antigravity URL was Drive's port 22744, not test_game_1's 35127.
- Decisions: Antigravity = stdio bridge (always rediscover); Cursor stays HTTP. Do not overwrite Antigravity with a static URL.
- Next: reload Antigravity MCP Servers UI / start a new agent turn so it spawns the bridge.
