# aidata index

Status: Compiles and plays (`scripts/voxel_world.lua`, ~42.7k instructions). Package `exports/Voxel-Game-0.1.1.pinecone` builds; project version **0.1.1**. Title menu + multiplayer menu + inventory UI are split into imported scripts.
Current goal: stay under the 14M shaded-pixel budget on large low-end screens. `sync_terrain_lod` in `scripts/voxel_world.lua` caps `render.height` (320 if the screen is at least 700 lines, 400 if at least 1000), draws 4 chunks (5 plus one far ring on the sharpest tier), 2 point lights, 24 particles. Play/Export **`scripts/voxel_world.lua`** only. Keep `logo.png` square ≤512px. Main file must stay ≤65536 bytes.
Next steps:
- Use Games dropdown / Play on `scripts/voxel_world.lua` only; imported helpers (`main_menu.lua`, `inventory_ui.lua`, …) fail alone with “supported callbacks: start/update/draw”.
- Cave look: `carve_step`/`cave_begin`/`cave_advance` in `scripts/voxel_world.lua` are a port of RustCraft's Alpha carver; tune `cave_total` (34), radius and `cave_len` there.
- **Per-file limit in the editor's test runner is 64 KiB**, not the compiler's 512 KiB. `scripts/voxel_world.lua` is ~65 KiB; new block code lives in `scripts/blocks.lua` (imported). Check with `wc -c` before adding much to the main file.
- The installed compiler has **no `block.hitbox`, `block.on`, `block.off`, `block.tick`, `block.schedule`** (docs are newer than the binary). Doors use states + `block.anim`; E uses `event.key("E","door")` + a nearest-door scan; fences update neighbours with `fence_touch()` calls, not events.
- Audio: `scripts/game_audio.lua` + slots 0..9 in `voxel_world.lua`; `sound.at`/`sound.pitch` are not in the installed compiler, so `play_at` does distance/pan by hand.
- Doors/fences/gates: see `tools/model_specs/*.json`, `models/*.glb` and `scripts/models/*.glb` (imports resolve under `scripts/`). Textures are redrawn 16x16; tool/torch icons are baked, freeing texture slots 10-12 for gravel, log end and crafting-table top.
- **`player.fov` at line 240 means the editor binary is old**: the call is an uncommitted engine change; the installed `~/.local/bin/pinecone-editor` (Nov 6) does not know it. Rebuilt from the current tree: run `PINECONE_EDITOR_BIN=/home/albert/Work/pinecone-engine/target/x86_64/x86_64-unknown-linux-gnu/debug/pinecone-editor python3 editor/pinecone_editor.py app --project /home/albert/PineconeGames/test_game_1`, or install that build.
- If agent has no `pinecone` tools: Cursor Settings → MCP → enable **pinecone**, or `agent mcp enable pinecone` (first connect needs approval, not just a new chat).
- Re-run `.cursor/sync-pinecone-mcp.sh` if MCP auth/port fails (editor restarted).
Blockers: **chunk streaming / render distance** — not in script API (see CONTEXT.md). MCP: `mcp-disabled.json` or unapproved MCP keeps pinecone off even after reload.
Backup: `.pinecone/backup/voxel_world-2026-11-08-tools.lua` is the tool-era script (byte-identical to the source embedded in `/tmp/voxel.pinecone`). If the editor ever reverts `scripts/voxel_world.lua`, restore with `cp .pinecone/backup/voxel_world-2026-11-08-tools.lua scripts/voxel_world.lua`, or re-extract from a compiled package (the source sits at the first `api_version(2)` up to the next NUL byte).
Important paths:
- `scripts/voxel_world.lua` — game script
- `.cursor/sync-pinecone-mcp.sh` — refresh Cursor MCP from Pinecone editor
- `pinecone-project.json` — project file
