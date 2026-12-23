# aidata context

What later agents need in order to continue this project.

## Project
- Purpose: Pinecone engine game (see `AGENTS.md`).
- Stack: Pinecone (Lua scripts in `scripts/`), Pinecone editor MCP on localhost.
- How to run: Open folder in Pinecone editor; scripts use `start()` / `update(dt)`.
- How to test: Pinecone MCP — `pinecone_debug_game`, `pinecone_test_game`, etc.

## Cursor / Antigravity + Pinecone MCP
- Pinecone writes `.mcp.json` at repo root and `.pinecone/mcp/server.json` (live port/url) while the editor has this project open.
- Each project gets a **stable hashed port** (`PORT_FIRST + fnv1a(abspath) % PORT_SPAN`); for `test_game_1` that is always **35127**.
- **Cursor** reads `.cursor/mcp.json` (HTTP URL). Run `.cursor/sync-pinecone-mcp.sh` after the editor restarts if Cursor loses the endpoint.
- **Antigravity** uses stdio `~/.local/bin/pinecone-mcp-bridge --project <dir>` (configured in `~/.gemini/config/mcp_config.json`). The bridge rediscovers the live URL from `server.json` (or the stable port) on every `initialize`, so Antigravity does not go stale when the editor restarts or another PineconeGames project is open.
- `.cursor/mcp.json` is gitignored (may contain bearer token). Antigravity config and the bridge live outside the repo.

## Shipping / update packages
- Export needs a **square PNG logo, 1..512 px** (`logo.png`). A 1254×1254 logo fails with `logo must be square, 1..512 pixels` and blocks Store updates.
- Compile: `pinecone-script compile scripts/voxel_world.lua exports/Voxel-Game-VERSION.pinecone --name "Voxel Game" --logo logo.png --version VERSION`
- Only `scripts/voxel_world.lua` is the game entry (`api_version` + `start`/`update`). Other `.lua` under `scripts/` are `import_script` fragments — selecting them in the Games dropdown makes Play/Export fail.
- Project metadata: `pinecone-project.json` `version`, `title`, `logo`, `last_game`.

## Conventions
-

## Pixel budget
- Engine ceiling is **14,000,000** estimated shaded pixels per frame (`pixels_est`). Over that, play reports a pixel-budget failure and low-end GPUs drop the frame. Water, leaves, and clouds count extra (cutout/translucent ×2). The load governor only shrinks view for **triangles and draw calls**, not pixels.
- `sync_terrain_lod()` therefore caps `render.height` on tall screens and keeps `world.render_distance` at 4–5 chunks. Do not put the old 6–7 chunk / `far_ring` 3 settings back without a 1080p pixel measurement.

## Scripted voxel world limits (not a game bug)
- **`world.generate`** builds an **infinite streamed** world (columns argument is legacy; ignored). **`world.render_distance(chunks, far_levels)`** sets view (0..63 chunks, 0..10 far rings; engine default **4, 3**). Governor may shrink view if a frame nears budget (200 draw calls, 30k triangles).
- Script still uses `world_blocks = 90` for spawn/cave **initial** placement near world origin; walking outward loads more terrain. Do not invent `world.view` / `world.stream` calls beyond `world.render_distance`.
- Background sim: cave carve runs only until `caves_done`; custom water flow runs only when `water_near_player()` (cheap neighbor check).

## Sky / day-night (`sky.speed`)
- **`sky.speed` is a time multiplier**, not “game-days per real day.” Engine default `day_length` is **600 real seconds** (10 min) at **`sky.speed(1)`**.
- Full cycle real time ≈ **`600 / speed`** (e.g. speed 72 ≈ 8 s, speed 1 ≈ 10 min). `sky.speed(0)` freezes time. No script API for `day_length` yet.

## Voxel block textures
- Import PNGs at top of script (`import_texture`); attach in `start()` with `block.texture(id, where, slot)` (where: 0 all, 1 top, 2 bottom, 3 sides).
- PNGs must be **8×8, 16×16, or 32×32** for the block atlas (GUI/model can use larger). Project block PNGs live in `scripts/textures/`, referenced as `textures/block_*.png`.

## World slots (title → Worlds)
- Six slots; seeds in globals `seed1`..`seed6`, persisted in player save kind 0 slot 15.
- Selecting a slot opens Play / Delete / Back inside the same `world_slots` menu (engine max 7 menus — do not add another).
- Play assigns a seed if empty, `save.write(0,15)`, then boots. Delete asks "Are you sure you want to delete this World?", then `save.delete(0,n)` + `save.delete(1,n)`, clears the seed, rewrites slot 15.
- Phases: 1 title, 2 slot list, 3 seed-save wait, 4 in world, 5 multiplayer, 6 world actions, 7 delete confirm.

## In-game settings (inventory)
- Tab inventory sidebar: cog button (`import_texture` slot 15 = `icon_cog.png`) opens settings (`inv_tab` 2). FOV via `var.fov` 40..120, drag bar; calls `player.fov` (engine API added 2026-11-07 — rebuild Pinecone editor if compile says unknown call).

## Doors, fences and fence gates
- Blocks 40/41 are doors in an east-west / north-south wall; 42/43 are gates; 44/45/46/47 are fence post / X run / Z run / cross. Models are slots 9..16.
- `block.model(id, slot, -1)` accepts the models even though their bounding boxes are thinner than a block (the engine measures the declared 1x1x1 / 1x2x1 size).
- A door is 2 cells tall: `voxel.put` on the anchor fills both; `door_toggle` steps down from the top cell. State 0 is solid/closed, state 1 is walk-through/open. Clips are `close` = 0, `open` = 1; always `voxel.put` then `block.anim`.
- No `block.hitbox` in the installed compiler, so an open door cannot be aimed at; E (`event.key("E","door")`) calls `nearest_door()`, which scans ±4 blocks and toggles the nearest door/gate in front. The scan skips a door's top cell (`voxel.get(x,y-1,z) == id`).
- Fences choose their variant at placement (`place_id` -> `fence_kind`) and `fence_touch(x,y,z)` re-fixes the cell and its ±X/±Z neighbours after placing/mining. There are no neighbour events, so any new world edit that adds/removes a fence must call `fence_touch` too.
- Models always face south; the two door/gate orientations cover both wall axes. Fences are 1 block tall and solid as a full cell.

## Block and item names
- `scripts/names.lua` (imported by `voxel_world.lua` right after `blocks.lua`) holds `block_names` and `item_names` (numeric id -> display text) plus `block_name(id)` / `item_name(id)`; unknown ids return "Unknown Block/Item <id>". There is no engine call for names, so this table is the single source of truth.
- Blocks: 0 air, 1 stone, 2 grass block, 3 dirt, 4 sand, 5 gravel, 6 water, 10 oak log, 11 oak leaves, 12 oak planks, 13 crafting table, 14 furnace, 20 iron ore, 21 coal ore, 22 torch, 40/41 oak door, 42/43 fence gate, 44..47 oak fence.
- Items 1..31: 1 stone, 2 dirt, 3 sand, 4 gravel, 5 log, 6 leaves, 7 planks, 8 stick, 9 crafting table, 10/14/15/16 wooden pickaxe/axe/shovel/sword, 11 coal, 12 torch, 13 iron ore, 17/18/19/20 stone tools, 21 iron ingot, 22 furnace, 23/24/25/26 iron tools, 27 raw meat, 28 cooked meat, 29 door, 30 fence, 31 fence gate.
- `scripts/inventory_ui.lua` `draw()` shows the hovered slot's item name at the cursor (and the carried stack's name while dragging). Keep the ids in step with `block_item()` in `blocks.lua` and the recipes/furnace in `voxel_world.lua`.

## Texture slots (16 max)
- 0 stone, 1 dirt, 2 sand, 3 wood side, 4 leaves, 5 grass top, 6 grass side, 7 planks, 8 iron ore, 9 coal ore, 10 gravel, 11 log end, 12 crafting-table top, 13 sword icon, 14 meat/bars icon, 15 torch icon.
- Tools and the torch have baked inventory icons now (`tools/render_inventory_icons.py` renders their GLBs), so slots 10-12 were free for block textures. Item 8 (sticks), 11 (coal), 21 (iron ingot), 27/28 (meat) still use the old fallback textures.

## Multiplayer voice chat
- `use_multiplayer()` + `use_voice_chat()` at top of `scripts/voxel_world.lua`. After connect, `net.own(0,-1)` in `mp_connect` success path (`scripts/multiplayer_menu.lua`) so proximity uses the player. Defaults: full volume within 8 blocks, silent at 20.
- Engine Settings > Voice Chat: On/Off, Voice Activated or Hotkey (V / controller Home). Local mic icon is engine-drawn bottom-right while sending. Mic capture: Linux/Pinebook only (others hear but do not send yet).
- **No Lua call** for “is seat N talking”. Cannot draw a speaking icon above remote nametags without a new engine API (e.g. expose `voice.talking(seat)` / `net.talking(seat)` from `VoiceChat::talking`).

## Audio (footsteps, mining, placing, chickens)
- Ten effects, slots 0..9: 0/1 grass steps, 2 stone step, 3 stone mine, 4 wood mine, 5 soft mine, 6 place, 7 chicken cluck, 8 chicken hurt, 9 chicken death. WAVs live in `sounds/` and `scripts/sounds/` (imports resolve under `scripts/`); `import_audio(slot, "sounds/x.wav", "effect")` at the top of `voxel_world.lua` converts them to Opus at compile time.
- `scripts/game_audio.lua` holds the timers and helpers: `step_tick` (0.46 s walk, 0.34 s sprint, stone vs grass by the block underfoot), `mine_hit_sound` (0.22 s throttle, stone/wood/soft by block id), `place_sound`, `chicken_voice`, `chicken_cluck`, and `play_at` (manual distance falloff + pan).
- **The installed compiler has no `sound.at` or `sound.pitch`** (docs are newer). `play_at` computes `volume = vol * (1 - distance/range)` and pan from the player's yaw; do not use positional sound calls without checking `pinecone_api`.

## Gotchas
- **Play “line 2: supported callbacks…”** — the editor Games list is every `.lua` sorted by newest mtime; with no selected script (project open clears `play.script` and does not restore `last_game`), Play compiles the newest file. Helpers like `inventory_ui.lua` / `main_menu.lua` fail alone. Always Play `scripts/voxel_world.lua`; after editing a helper, touch or Play that main file so it stays newest.
- Pinecone MCP can show in config but stay off: check `~/.cursor/projects/<workspace>/mcp-disabled.json` for `"pinecone"`, and run `agent mcp list` — status `needs approval` means enable/approve in MCP UI or `agent mcp enable pinecone`.
- `.cursor/mcp.json` should include `"type": "http"` (sync script writes this); project root `.mcp.json` is written by the editor.

## Secrets
- Record only where secrets live (env files, password managers). Never store secret values.
