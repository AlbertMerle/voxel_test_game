# HANDOFF
Updated: 2026-11-22 15:45
## Game summary
Voxel survival world (scripts/voxel_world.lua): terrain, tools, chickens, doors, menus.
## Current task
Stay under the pixel budget on low-end screens.
## Recent changes
- sync_terrain_lod caps render.height at 320 (screens >=700) or 400 (>=1000).
- View is 4 chunks, or 5 with one far ring on the sharpest tier. Far rings are thinner.
- particles.max 24, lights.max 2, lod.shrink_above 0.72.
## Next steps
1. Play on the low-end device and confirm the pixel warning is gone.
2. If the view feels too short, raise render_distance by one chunk only after a pixel check.
## Known problems
The installed game CLI cannot report pixels_est at 1080p. Preview pane is small, so it does not reproduce the crash.
