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
3. **Check before you say it works**: `pinecone_check` (the real compiler) and `pinecone_lint`; turn errors into fixes
   with `pinecone_explain`. After every edit run `pinecone_debug_game` (it compiles and plays the game and tells you the line, the call and the right usage for each error; repeat until `ok` is true). Then look at it: `pinecone_test_game`, `pinecone_preview_model`, `pinecone_preview_texture`
   show the result in the editor window.
4. **Assets** go in `models/`, `textures/` and `sounds/`: `pinecone_build_model`, `pinecone_paint_texture`,
   `pinecone_import_audio`. Budgets: 6,000 triangles per model, 30,000 triangles and 200 draw calls per frame.
5. If the API cannot do what is asked, say so. Do not invent a call.

## Layout

- `scripts/` game scripts (`.lua`) - `models/` `.glb` models - `textures/` `.png` pixel art - `sounds/` audio
- `pinecone-project.json` the project file (the editor's Save Project writes it)
- `.mcp.json` and `.pinecone/mcp/` the MCP server's client config, token and log (private; do not commit)
