# Pinecone engine: fix the scripted-game limits and the memory/perf envelope

You maintain the Pinecone engine (`/home/albert/Work/pinecone-engine`). This is a work order from the game
author, written after building a Minecraft-like voxel game (`/home/albert/PineconeGames/test_game_1`) on the
shipped editor. Read it as requirements with evidence, not as suggestions. Nothing here is a request for new
features for their own sake: every item below is a wall we hit while shipping one ordinary game.

## 0. Target hardware (the whole point)

The engine exists to run games on this class of device:

- **SoC:** Allwinner A64, 4 x Cortex-A53 @ **1.2 GHz** (no big cores, no SMT, weak NEON)
- **RAM:** **1 GB total**, shared with the GPU and the OS — the game must live in roughly **600-700 MB RSS**
- **GPU:** **Mali-400 MP2** — OpenGL ES **2.0 only**, no compute shaders, no instancing worth using, very low
  fill rate, draw calls are the dominant cost
- **Storage/IO:** eMMC, so no streaming from disk mid-frame

A vanilla-ish Minecraft clone — a few hundred items and blocks, crafting, furnaces, mobs, caves, saves — must
run at a playable frame rate inside those numbers. It currently cannot, and mostly **not** because of rendering:
it cannot because of the script layer's arbitrary limits, which force the game to be written in a cramped style
that then makes it slow and fragile.

## 1. The blockers we actually hit (with evidence)

1. **The installed editor is stale and silently enforces ancient limits.** The shipped
   `~/.local/bin/pinecone-editor` is a **Nov 6** build. It rejects scripts at **64 globals** and **64 functions**,
   and caps the played script at **64 KiB**:
   - error: `too many global variables (64)`, `too many functions (64)`
   - error: `<script> is larger than 0 MiB` (the *message* is also broken: `apps/editor/src/paths.rs` formats
     `max_bytes / (1024*1024)` which is `0` for a 64 KiB limit)
   The current tree already has `MAX_GLOBALS = 1024` and `MAX_FUNCTIONS = 512`
   (`editor/api/src/lua/mod.rs`) — so the fix starts with **shipping what already exists**, and with making a
   stale binary impossible to miss (see 4.8).
2. **`MAX_SOURCE`/`MAX_SCRIPT_FILE` are still tiny for real games.** `apps/editor/src/editor.rs` sets
   `MAX_SCRIPT_FILE = 65_536`. A voxel game with hundreds of items is data plus code; 64 KiB cannot express it.
   The compiled program limit (`MAX_INSTRUCTIONS`, 131 072 in the compiler) is equally arbitrary.
3. **Geometry edits are capped at 8 per callback** (`editor/api/src/lua/vm.rs`: `MAX_GEOMETRY_EDITS: u8 = 8`,
   error "at most 8 water/voxel edits per callback"). Carving a cave system, growing a farm, or running water
   therefore has to be smeared across hundreds of frames by hand, and mining + digging + water in one frame
   *crashes the game with a script error*. This is the single most hostile limit in the API.
4. **Script voxel coordinates are hard-limited to `0..89`** (`editor/api/src/runtime.rs`, `voxel.set`/`voxel.fill`
   validation: "voxel coordinates must be 0..89"), even though the streamed world supports
   `LIMIT = 1_000_000` (`editor/api/src/voxel_stream.rs`). So the streamed world is **not scriptable**: no caves,
   no ores, no building beyond a 90-block box. The game has to lie to the player about its world size.
5. **Only 16 texture slots** (`import_texture`: "duplicate or out-of-range texture slot (0..15)").
   16 is not enough for block faces + tool icons + item icons; we are forced to give two different items the same
   icon and tint them.
6. **All numbers are `f32` with a hard `±1 000 000` cap** (`lua/vm.rs`: `LIMIT`, error "number out of range").
   There are no integers and no bit operations, so packing IDs, hashing, LCGs and RNGs have to be done with
   float tricks — and they *break* the moment a packed base-16 value exceeds 2^24 or the 1e6 cap.
7. **No tables** (`Lua tables, closures and the standard library are not implemented`, per
   `pinecone_capabilities`). A game cannot declare `items = { ... }` as data; every item, recipe and block
   must be written as hand-unrolled `if` chains. That is what pushed a modest game into the 64 KiB / 64 function
   wall in the first place. **Data has to be data.**
8. **16-frame recursion depth** (`MAX_DEPTH = 16`) and a 512-slot value stack; no way to do a flood fill, a
   breadth-first search or a tree walk.
9. **Memory design hazards on a 1 GB device.**
   - `voxel_stream.rs` keeps up to **512 edited chunks x 12 KiB = 6 MiB** of *duplicated* chunk data, plus the
     column cache (24 columns), plus the far-tile cache. On a 1 GB machine that is a large share of the budget
     and it grows with play time.
   - The editor degrades to ~4 updates/s after many play sessions in one process (seen repeatedly), which looks
     like a leak or accumulated renderer state in the app, not the game.
10. **No `import_script` / `import_scene` in the shipped build** although the current tree has them — so a game
    cannot even be split into files on the shipped editor.

## 2. What has to be true when you are done

A reference game in the repo must demonstrate all of the following, unmodified, on the target device:

1. **Content is data.** Define **300+ items, 100+ blocks and 150+ recipes** from a data table/JSON loaded at
   start, without hand-unrolling code. Item and block IDs must be numbers with a stable save format.
2. **Streamed world is fully scriptable.** Caves, ores, structures and player edits work out to **at least
   100 000 blocks** from the origin, in every direction including Y, with the same API as now.
3. **Editing has a sane budget.** A script may change **at least 4 096 blocks per frame** without a script error,
   spread over as many calls as it likes; the engine, not the game author, decides what is safe to defer to the
   next frame (queue it, apply it across frames, or rebuild one chunk per frame).
4. **Real numbers.** Integer arithmetic that is exact to 2^53, bitwise operators (`&`, `|`, `~`, `<<`, `>>`,
   `^`), and `math.floor`/`math.random`-class helpers. The `±1e6` cap must go or be raised far above any legal
   world coordinate.
5. **Tables/arrays**, at least `array` semantics: `t = {}`, `t[1] = x`, `#t`, `for i = 1, #t`, and nested tables
   for item/recipe definitions, read-only at runtime, sized by a memory budget rather than a count cap.
6. **Textures: at least 256 slots**, with an atlas or array texture so a Mali-400 ES 2.0 device still issues
   **few draw calls**; a per-frame budget that is about *bytes and draw calls*, not slot counts.
7. **Recursion/flood-fill** usable to depth 256, or a documented iterative escape hatch (work queue).
8. **A stale engine must be impossible to miss.** The MCP server and the editor must refuse to run a game when
   its own version is older than the API the script asks for, and say so in one sentence with the exact build
   date and the fix (`pinecone_editor.py install`). No silent `64`-limit rejects from a 2026-11-06 binary.

## 3. How the limits should be expressed instead

Replace every **policy count** with a **measured budget**, enforced where the cost is actually paid, and reported
to the author as a number, not an error:

| Old limit (arbitrary) | New behaviour |
|---|---|
| 64 KiB source | 4 MiB source; the editor streams/compiles off the UI thread |
| 64 / 1024 globals, 512 functions | memory-bounded: globals+locals+functions <= 1 MiB of VM memory |
| 8 geometry edits per callback | up to 4096 block writes per frame, **queued by the engine**, applied in a bounded slice |
| `voxel.*` coords 0..89 | full streamed range (currently 1e6), validated only for integer-ness |
| 16 textures | 256+ slots, atlas-backed, budget stated in bytes and draw calls |
| ±1 000 000 numbers | f64 semantics for integers (exact to 2^53), no artificial cap |
| no tables | arrays + nested read-only data tables |
| depth 16 | depth 256 |
| 64/64/64 in the shipped build | no such limits; version handshake blocks stale builds |

Every one of these must come with a **diagnostic the author can act on**, e.g.
`frame 412: this script wrote 5 134 blocks; 1 038 were deferred to the next frame` — not
`at most 8 water/voxel edits per callback`.

## 4. Performance and memory work (Mali-400 / 1 GB specific)

4.1 **Frame budget is a hard contract.** 1.2 GHz x 4 A53 cannot absorb per-frame allocation, per-frame matrix
    churn, or 200 draw calls. Target: **<= 120 draw calls**, **<= 25 000 triangles**, **0 heap allocations per
    frame** in the steady state. Add a headless benchmark that fails CI when the numbers regress.
4.2 **Chunk memory must be a fixed ceiling** with an eviction policy that is visible in the stats. On 1 GB,
    total engine RSS must stay under **750 MB** with a 90 x 90 x 90 world loaded, script edits included; prove it
    with an RSS soak test (see 5.4).
4.3 **Editor session leak.** Reproduce and fix the "~4 updates/s after many play runs" degradation in one
    process; add a soak test that plays 50 runs and asserts the per-frame time is flat.
4.4 **GLES 2.0 purity.** No compute, no ES 3 features on the A64 path; check the shaders actually compile on
    Mali-400 drivers (they are stricter than Mesa).
4.5 **Streaming is scripted-editable.** Read-modify-write of a chunk must not duplicate the chunk in RAM
    (`voxel_stream.rs` edits map); apply edits into the column cache and persist only a compressed delta.

## 5. Acceptance tests (add these to the repo, run them in CI and on device)

5.1 `games/mc-reference` (new): 300+ items, 100+ blocks, 150+ recipes, all from data tables, plus a save file.
    It must compile, run, and pass `pinecone-script test` with **zero** use of unrolled per-item code.
5.2 **Limits test:** a script that declares 5 000 globals, 1 000 functions and a 2 MiB source compiles and runs.
5.3 **Edit test:** in one frame, write 4 096 blocks with `voxel.fill`/`voxel.put` — no error, and the next frame
    observes all of them.
5.4 **Soak/perf:** 10 minutes of play with cave carving, water flow and mobs; assert
    (a) no script error, (b) p99 frame time <= 16.7 ms on the A64, (c) RSS <= 750 MB and flat, (d) no growth in
    draw calls or chunk count.
5.5 **Version test:** point the MCP at an older editor binary and assert it refuses to play and prints the
    one-line fix.
5.6 **Mali-400 check:** run the reference game in the ARM container with the ES 2.0 renderer and assert zero
    shader/driver errors, plus the draw-call/triangle numbers from 4.1.

## 6. Do not regress

- Existing games (`pinecone-test-*`, the shipped examples) must keep compiling and running; keep API v2 calls
  and their opcodes, add new capability under new calls or new `api_version` numbers.
- Keep every call documented in `editor/knowledge/api/`; update `pinecone_call_help` (signature, range, example)
  and `pinecone_api` (mode, slot, outputs) for anything that changes, and add a migration note.
- Keep the sandbox rules: the MCP still only reads/writes inside the project folder, still refuses paths that
  escape it; scripts stay deterministic for a given seed and tick (fixed-point where practical).

## 7. Report back with

1. A table: old limit -> new limit or budget -> the file and line where it is enforced -> the test that proves it.
2. Measured numbers on the A64: RSS, draw calls, triangles, p50/p99 frame time, and the same for a 90x90x90
   world with 4 096 block writes per frame.
3. The exact commands to reproduce each measurement, and the before/after of anything you touched in the
   renderer or the streamer.
4. Anything you deliberately did **not** change and why (e.g. if `MAX_DEPTH` must stay low, say what replaces
   flood fill).

## 8. Context: how the limits hurt in practice

These are real costs from one game, so you can see the shape of the problem:

- Cave carving had to be smeared over ~400 frames because of the 8-edits rule, and had to *skip* frames while
  water flowed, because mining + placing + water + carving in one frame exceeds 8 and kills the game.
- Per-chicken health for 6 chickens had to be packed into one float as base-6 digits, because 6 variables did not
  fit in 64 globals; the same packing overflowed the 1e6 number cap on the first attempt.
- Two new items could not get icons, because all 16 texture slots were taken.
- Reaching 64 functions forced inlining helper functions into their callers, and the game lost its comments to
  stay under 64 KiB.
- Caves could not extend past block 89, so a "90-block world" is all the scripting API can touch.

None of that is a game design problem. All of it is the engine making an ordinary game impossible to write.
