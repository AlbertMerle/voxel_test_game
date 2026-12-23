# HANDOFF
Updated: 2026-12-22 22:19
## Game summary
Voxel survival world (scripts/voxel_world.lua): terrain, tools, animals, wild carrots, doors, chests, menus, multiplayer.
## Current task
Diagnosing user-reported bugs (not yet fixed): carrot pickup crash, triangle budget overruns, and a long-play sky crash. User asked to wrap up for today before fixes were applied.
## Recent changes
- No game files changed this session (diagnostics only; temporary scripts scripts/_diag_voxel.lua, scripts/_copy_test.lua, scripts/_mini.lua, scripts/_test_world.lua created and removed).
- Confirmed real rain bug in scripts/weather.lua: weather_update resets weather_eclipse_t=0 every tick while weather_rain ramps (`changed`), so weather_apply calls `sky.eclipse(3600, ...)` repeatedly; sky has MAX_SKY_EVENTS=8, 9th call fails with "sky event capacity exhausted". Even in steady rain it retriggers an eclipse every 60 s and events persist 3600 s. Fix: fire eclipse once per episode / bounded timer, do not reset timer on changed, cap duration and avoid stacking.
- Reproduced Lua runtime error "all tables together hold too many values (16384)" during world boot in a temporary fresh-world harness: saves slot 15 (menu seed save) contains inv_pixels/inv_colors because `config.set("save.tables",1)` persists and save.write(0,15) stores all global tables; menu_start save.read(0,15) loads that huge inv_pixels table, then boot_world -> inventory_ui_start -> inventory_icon_data rebuilds inv_pixels (~8.5k entries) while old one still alive, exceeding the 16384 shared table-entry pool. Likely root of restarting/re-entering world crashes and possibly pickup crash when pool near limit (e.g., add_item/ra path). Fix direction: keep transient UI tables (inv_pixels, inv_colors, block_names, item_names, menu_ui, mp, chests, desert_chunks, etc.) out of saves or clear/reuse inv_pixels instead of rebuilding; avoid accumulating desert_chunks/cactus_list.
- Voxel world entered via menu in actual slot 1 test: tests ran, stats showed triangles ~2072-2626, draw calls 4-6, over_budget null in initial short tests, so triangle overrun likely happens with larger render/other view or entities/cloud/chunk config (needs in-world sweep after table-pool fix). Models inspected so far small (player 72 tris, chest 36, etc.).
## Next steps
1. Fix scripts/weather.lua eclipse stacking (sky event capacity).
2. Fix Lua table pool exhaustion: stop saving/reloading transient tables (save.tables scope) and make inventory_icon_data rebuild safe/clear old tables; audit global tables (pigs/chickens per-slot tables, inv_pixels, desert_chunks, cactus_list, chests).
3. Reproduce carrot pickup in real gameplay path (break block 48/49 -> wild_carrot_drop slot 26..29 -> auto pickup add_item(34,1)); verify icon/held model path and table pool headroom.
4. Reproduce triangle overage with longer in-world movement/camera sweep/stats from pinecone_test_game and fix (render distance / models / entities / clouds).
5. Run full in-world regression tests + long smoke tests (rain cycles >1h to force eclipse triggers) and restore any test saves.
## Known problems
- All three reported issues remain unfixed.
- Harness `pinecone_*` tools were routed to the engine-repo server instead of this project; used `/tmp/pc.py` bridge (`~/.local/bin/pinecone-mcp-bridge --project /home/albert/PineconeGames/test_game_1`) to call the project-bound server on port 35127.
- Test saves backup made at /tmp/saves_backup_* (do not rely on /tmp surviving).
- Existing script imports resolve under scripts/models, scripts/textures, scripts/sounds; root models/ is missing wild_carrot.glb and wild_carrot_sprout.glb copies (only scripts/models has them), project map reports misplaced files.
