# Pinecone game project

You are helping make a game for the Pinecone engine (low-power ARM, Lua-style scripts). The Pinecone MCP server for
this folder is already running (see `.mcp.json`); it reads and writes only inside this folder.

## Rules for the AI

1. **Never guess the API.** Look it up with the MCP tools, every time:
   - `pinecone_session` first, in every session.
   - `pinecone_api` is the whole live script API; `pinecone_call_help` gives one call's exact signature and example.
   - `pinecone_search` is the RAG search over the engine docs, recipes and skills; `pinecone_read` opens a cited document;
     `pinecone_examples` returns working games to start from.
2. **Write Lua-style scripts**: `.lua` files in `scripts/`, first line `api_version(2)`, then `set_mode("2d")` (or
   `"mesh"`, `"voxel"`), `function start()` and `function update(dt)`. The older PINEAPI v1 syntax is only for old files.
3. **Mandatory Verification Gate — NEVER stop on a failing run or after only testing the title screen!**
   - The title screen (`scripts/scenes/title.lua`, **Scene 1**) and the 3D world (`scripts/scenes/world.lua`, **Scene 2**) are separate scenes.
   - Before finishing ANY script/asset edit, ALL of the following MUST pass with zero errors:
     1. `pinecone_check` on `scripts/voxel_world.lua` (`ok == true`).
     2. **Container 3D-world smoke test**: `pinecone_smoke_test(path="scripts/voxel_world.lua", scene=2, ticks=600)` (runs on **Scene 2 = live 3D world**, NOT the title screen!) with zero errors, `peak_entities > 0`, and finite coordinates.
     3. **Container title-screen smoke test**: `pinecone_smoke_test(path="scripts/voxel_world.lua", scene=1, ticks=120)` with zero errors.
     4. **CLI headless 3D-world smoke test**: `pinecone-script smoke-test scripts/voxel_world.lua --scene 2 --ticks 600 --json` (`ok == true`, `peak_entities > 0`).
     5. `pinecone_debug_game` (`ok == true`, `draw_errors == 0`, `over_budget == null`).
   - Do NOT claim anything works or stop until every single check above passes. Turn errors into fixes with `pinecone_explain` and re-run until clean.
   - Note: Pinecone `ai.*` calls (`ai.enable`, `ai.model`, `ai.observe`, `ai.infer`, `ai.action`) strictly require slot **`0..31`** (only `entity.*` allows `0..254`).
4. **Game + Engine Co-Development Flow (Local Linux Loop)**:
   - Work on both `test_game_1` AND `/home/albert/Work/pinecone-engine` together whenever a game issue uncovers an engine or editor bug/limitation.
   - After ANY engine or editor change:
     1. Run engine unit tests (`cargo test --locked --offline --target x86_64-unknown-linux-gnu -p pinecone-editor-app -p pinecone-script --lib`).
     2. Rebuild release Linux binaries (`cargo build --release --locked --offline --target x86_64-unknown-linux-gnu -p pinecone-home -p pinecone-editor-app -p pinecone-script -p pinecone-agent`) and install ALL 5 (`pinecone`, `pinecone-editor`, `pinecone-script`, `pinecone-server`, `pinecone-agent`) to `/home/albert/.local/bin/`.
     3. Restart `/home/albert/.local/bin/pinecone-editor` cleanly so the live editor runs the new build.
     4. Re-run the Mandatory Verification Gate (check, Scene 2 600-tick smoke test, Scene 1 120-tick smoke test, and `pinecone_debug_game` / container smoke tests).
5. **Assets** go in `models/`, `textures/` and `sounds/`: `pinecone_build_model`, `pinecone_paint_texture`,
   `pinecone_import_audio`. Budgets: 6,000 triangles per model, 30,000 triangles and 200 draw calls per frame.
6. If the API cannot do what is asked, say so. Do not invent a call.

## Layout

- `scripts/` game scripts (`.lua`) - `models/` `.glb` models - `textures/` `.png` pixel art - `sounds/` audio
- `pinecone-project.json` the project file (the editor's Save Project writes it)
- `.mcp.json` and `.pinecone/mcp/` the MCP server's client config, token and log (private; do not commit)
