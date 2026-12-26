# Engine agent prompt — unblock launcher/play for Custom worlds with world.bounds(-50, 900)

You maintain the Pinecone engine at `/home/albert/Work/pinecone-engine`.
The game project being tested is `/home/albert/PineconeGames/test_game_1` (Voxel mode).

## Task
Fix the engine-side validation bug that stops players from launching and playing Custom terrain worlds using the new variable world bounds `world.bounds(-50, 900)` / `world.sea_level(60)`.

## Error
Creating a Custom world with bounds `-50..900` (especially with tall terrain and/or Min Height lowered to `-50`) stops the game with:

```
[script] Line 6506: voxel coordinates must be 0..89 (0..15 in the 16 x 16 x 16 scene)
```

## Cause
`editor/api/src/runtime.rs` in `validate_classified`, at the `"voxel.set" | "voxel.fill"` match arm (around line 6181–6194):

```rust
"voxel.set" | "voxel.fill" => {
    if a.iter().any(|v| v.fract().abs() > f32::EPSILON) {
        return Err("voxel arguments must be integers");
    }
    let block = if name == "voxel.set" { a[3] } else { a[6] };
    if !(0.0..=255.0).contains(&block) {
        return Err("voxel block must be 0..255 (0..4 in the 16 x 16 x 16 scene)");
    }
    let coordinates = if name == "voxel.set" { &a[..3] } else { &a[..6] };
    if coordinates.iter().any(|v| !(0.0..90.0).contains(v)) {
        return Err("voxel coordinates must be 0..89 (0..15 in the 16 x 16 x 16 scene)");
    }
    if name == "voxel.fill" && (0..3).any(|axis| a[axis] > a[axis + 3]) {
        return Err("inverted voxel region");
    }
}
```

This rejects every `voxel.set` / `voxel.fill` coordinate outside `0..89` **before** `voxel_action` runs, so the new world bounds validation in `voxel_action` (`editor/api/src/voxel_world.rs`, which uses `SceneView::min_cell()/max_cell()` / the generator bounds) is never reached for `voxel.fill`/`voxel.set`.

The game's Lua cave carver in `scripts/caves.lua` calls `voxel.fill(...)` to carve tunnels. With the new bounds its Y range can be below 0 (down to -49 for `min_y = -50`) or above 89 (tall mountains up to 899). That triggers the old validator error and kills the game on load.

`voxel.put` / `voxel.get` / `voxel.state` already work at negative and tall Y because they go through `ScriptWorld` bounds (`voxel_world.rs`) and are not rejected by `validate_classified`; only `voxel.set` / `voxel.fill` have the stale 0..89 guard.

## Required fix
1. Relax the `voxel.set` / `voxel.fill` coordinate pre-validation so streamed worlds with runtime bounds (`world.bounds(min_y, max_y)`, current allowed min -256..0, max 16..2048, x/z limit ±1,000,000) can call them:
   - Either skip the coordinate-range check in `validate_classified` and let `voxel_action` enforce `edges.min_cell()/max_cell()` for a generated world (the existing legacy 16×16×16 check in `voxel_action` still rejects outside 0..15 when there is no generated world).
   - Or validate against broad numeric bounds: block `0..=255`; x/z within `±1_000_000`; y within `MIN_WORLD_Y..=MAX_WORLD_Y` (`-256..=2048`), leaving exact world bounds to `voxel_action`.
   - Keep the inverted-region check for `voxel.fill`.
   - Preserve legacy error behavior for the old fixed 16×16×16 / 90×90 scene as needed.
2. Confirm `voxel.fill` applies edits across arbitrary `-50..900` bounds (including negative Y, y > 119, and large y in the same world) and does not hit the fixed 0..89/512-cell assumptions.
3. If `gen.caves` / `gen.ore` / `gen.pool` are expected to work across custom bounds too, note they still validate heights as 0..119 in `editor/api/src/voxel_world.rs` (around the `"gen.caves"`, `"gen.ore"`, `"gen.pool"` arms); the game currently uses its own Lua cave carver, so the immediate blocker is item 1.
4. Optional but observed: `fog.bubble` / `fog.curve` / `fog.color` / `fog.layer_mode` / `fog.cull` compile and store into `Runtime.fog_bubbles` but `FogBubbles` is never read by the Voxel host/renderer/LOD planner. It has no visual or culling effect yet. Not blocking world launch, but needed for the 3D fog feature.

## Verification
- In `/home/albert/PineconeGames/test_game_1`, create a Custom world with `world.bounds(-50, 900)`, `world.sea_level(60)`, top height 900, min height -50; run 100+ updates: no `voxel coordinates must be 0..89` error; `cave_made` progresses; no other script errors; frame stats stay within budget.
- Create a Custom world with max height 900 only and with min height -50 only; both launch and play.
- `voxel.fill(x0,-20,z0,x1,-10,z1,0)` and `voxel.fill(... y up to 800 ...)` succeed inside `-50..900` and fail cleanly outside the world's bounds.

## Project status while this is fixed
- The game scripts are already updated (uncommitted working-tree edits) for `world.bounds(-50,900)`, `world.sea_level(60)`, absolute `top_y` 61..900 / `min_y` -50..60 sliders, dynamic plant/animal/cave bounds, and a bounded 256-entry surface-height cache with a 32-new-columns/frame budget to avoid the 200,000-instruction script callback limit.
- `saves/voxel_world` was restored from backup after testing; no engine files were modified by the game-side agent.
