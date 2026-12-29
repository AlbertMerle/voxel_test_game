-- Custom terrain heightmap (MIT-licensed Rust terrain mod port) for Pinecone Voxel worlds.
--   tt_fields / tt_default_config -> terrain settings, names, ranges and defaults
--   custom_height                 -> pure Lua heightmap callback registered with world.generator
-- Options are chosen in the Create World dialog (main_menu.lua).
-- World bounds are -50..900, sea level is 60; top_y / min_y are absolute max/min terrain heights.
-- The engine's surface clamp is max_y - 1 = 899, so tt_world_top is the highest generated surface.

tt_sea = 60
tt_world_min = -50
tt_world_max = 900
tt_world_top = 899
tt_gen_active = false
tt_pine_active = false
tt_pine_sea = 60
tt_pine_top = 264
tt_pine_min = 2
tt_pine_seed = 1

function tt_build_fields()
 return {
  {key="top_y", label="Max Height", kind="int", lo=61, hi=900, step=1, def=100, fmt="%d"},
  {key="min_y", label="Min Height", kind="int", lo=-50, hi=60, step=1, def=20, fmt="%d"},
  {key="vertical_scale", label="Vertical Scale", kind="float", lo=0.1, hi=4.0, step=0.025, def=1.125, fmt="%.3f"},
  {key="elevation_boost", label="Elevation Boost", kind="float", lo=0.0, hi=4.0, step=0.05, def=0.0, fmt="%.2f"},
  {key="continents_scale", label="Continents Scale", kind="float", lo=0.01, hi=1.0, step=0.01, def=0.13, fmt="%.2f"},
  {key="ocean_scale", label="Ocean Scale", kind="float", lo=0.01, hi=1.0, step=0.01, def=0.11, fmt="%.2f"},
  {key="ocean_offset", label="Ocean Offset", kind="float", lo=-1.5, hi=0.5, step=0.05, def=-0.8, fmt="%.2f"},
  {key="erosion_scale", label="Erosion Scale", kind="float", lo=0.01, hi=1.0, step=0.01, def=0.25, fmt="%.2f"},
  {key="ridge_scale", label="Ridge Scale", kind="float", lo=0.01, hi=1.0, step=0.01, def=0.25, fmt="%.2f"},
  {key="flat_skew", label="Flat Terrain Skew", kind="float", lo=-1.0, hi=1.0, step=0.05, def=0.1, fmt="%.2f"},
  {key="ocean_depth", label="Ocean Depth", kind="float", lo=-2.0, hi=0.0, step=0.01, def=-0.22, fmt="%.2f"},
  {key="deep_ocean_depth", label="Deep Ocean Depth", kind="float", lo=-2.0, hi=0.0, step=0.01, def=-0.45, fmt="%.2f"},
  {key="island_scale", label="Island Scale", kind="float", lo=0.01, hi=1.0, step=0.01, def=0.11, fmt="%.2f"},
  {key="islands", label="Islands", kind="bool", def=true},
  {key="rolling_hills", label="Rolling Hills", kind="bool", def=true},
  {key="jungle_pillars", label="Jungle Pillars", kind="bool", def=true},
  {key="temperature_scale", label="Temperature Scale", kind="float", lo=0.0, hi=1.0, step=0.01, def=0.25, fmt="%.2f"},
  {key="temperature_offset", label="Temperature Offset", kind="float", lo=-1.0, hi=1.0, step=0.05, def=0.0, fmt="%.2f"},
  {key="vegetation_scale", label="Vegetation Scale", kind="float", lo=0.0, hi=1.0, step=0.01, def=0.25, fmt="%.2f"},
  {key="vegetation_offset", label="Vegetation Offset", kind="float", lo=-1.0, hi=1.0, step=0.05, def=0.0, fmt="%.2f"},
 }
end
tt_fields = tt_build_fields()
-- Slot 15 saves tables (including an older tt_fields); restore the current definitions after loading it.
function tt_reset_fields()
 tt_fields = tt_build_fields()
end

-- Bounded surface-height cache for analytic custom terrain: hot script scans around the
-- player share columns instead of re-running custom_height for every sample.
wc_x = {}
wc_z = {}
wc_h = {}
wt_budget = 0
wt_miss = -51
function world_top_cache_clear()
 local i = 1
 while i <= 256 do
  wc_x[i] = 999999
  wc_z[i] = 999999
  wc_h[i] = 0
  i = i + 1
 end
 wt_budget = 64
end
function world_top_budget_reset()
 wt_budget = 64
end

-- Exact surface query without the per-update cache budget (spawn, respawn, starter trees).
function world_surface_exact(x, z)
 if tt_gen_active and tt_gen_cfg ~= nil then
  local h = math.floor(tt_terrain_height(math.floor(x), math.floor(z)))
  local lo = tt_world_min
  local hi = tt_world_top
  if tt_pine_active then lo = tt_pine_min hi = tt_pine_top end
  if h < lo then h = lo end
  if h > hi then h = hi end
  return h
 end
 return voxel.top(x, z)
end

-- Fast surface query: custom terrain knows its height analytically; default worlds still use voxel.top.
-- Returns wt_miss (-51, below any world min) when this tick's sampling budget is spent, so callers
-- skip the column instead of treating it as ground at y = 0.
function world_top_at(x, z)
 if tt_gen_active and tt_gen_cfg ~= nil then
  if wc_x == nil or wc_z == nil or wc_h == nil then world_top_cache_clear() end
  local ix = math.floor(x)
  local iz = math.floor(z)
  local slot = (((ix % 1009) + 1009) % 1009 * 73 + ((iz % 1009) + 1009) % 1009 * 151) % 256 + 1
  if wc_x[slot] == ix and wc_z[slot] == iz then return wc_h[slot] end
  if (wt_budget or 0) <= 0 then return wt_miss end
  wt_budget = wt_budget - 1
  local h = math.floor(tt_terrain_height(ix, iz))
  local lo = tt_world_min
  local hi = tt_world_top
  if tt_pine_active then lo = tt_pine_min hi = tt_pine_top end
  if h < lo then h = lo end
  if h > hi then h = hi end
  wc_x[slot] = ix
  wc_z[slot] = iz
  wc_h[slot] = h
  return h
 end
 return voxel.top(x, z)
end

function tt_clamp(v, a, b)
 if v < a then return a end
 if v > b then return b end
 return v
end

function tt_lerp(a, b, t)
 return a + (b - a) * t
end

function tt_smooth(a, b, x)
 local t = (x - a) / (b - a)
 if t < 0 then t = 0 end
 if t > 1 then t = 1 end
 return t * t * (3.0 - 2.0 * t)
end

function tt_default_config()
 local c = {}
 local i = 1
 while i <= #tt_fields do
  local f = tt_fields[i]
  c[f.key] = f.def
  i = i + 1
 end
 return c
end

function tt_field_clamp(f, v)
 if v ~= v then return f.def end
 if f.kind == "int" then
  v = math.floor(v + 0.5)
  if v < f.lo then v = f.lo end
  if v > f.hi then v = f.hi end
  return v
 end
 if v < f.lo then v = f.lo end
 if v > f.hi then v = f.hi end
 return math.floor(v * 1000.0 + 0.5) / 1000.0
end

function tt_copy_config(src)
 local out = {}
 local i = 1
 while i <= #tt_fields do
  local f = tt_fields[i]
  local v = nil
  if type(src) == "table" then v = src[f.key] end
  -- Previous builds saved max_y as blocks above sea level; convert it to absolute top_y.
  if f.key == "top_y" and type(v) ~= "number" and type(src) == "table" and type(src.max_y) == "number" then
   v = tt_sea + src.max_y
  end
  -- Older custom worlds saved the ocean depth ("floor_depth") instead of min_y.
  if f.key == "min_y" and type(v) ~= "number" and type(src) == "table" and type(src.floor_depth) == "number" then
   v = tt_sea - src.floor_depth
  end
  if f.kind == "bool" then
   if type(v) == "boolean" then out[f.key] = v else out[f.key] = f.def end
  else
   if type(v) == "number" then out[f.key] = tt_field_clamp(f, v) else out[f.key] = f.def end
  end
  i = i + 1
 end
 return out
end

function tt_compact_config(cfg)
 local out = {}
 local i = 1
 while i <= #tt_fields do
  local f = tt_fields[i]
  local v = cfg[f.key]
  if v ~= f.def then out[f.key] = v end
  i = i + 1
 end
 return out
end

function tt_change_field(cfg, f, dir)
 if f.kind == "bool" then
  cfg[f.key] = not cfg[f.key]
  return
 end
 local v = cfg[f.key] + dir * f.step
 v = tt_field_clamp(f, v)
 cfg[f.key] = v
end

function tt_reset_field(cfg, f)
 cfg[f.key] = f.def
end

function tt_format_field(f, v)
 if f.kind == "bool" then
  if v then return "ON" end
  return "OFF"
 end
 return string.format(f.fmt, v)
end

-- Deterministic value noise using a prebuilt 1024-entry random table (fast in the
-- per-column world.generator callback; the table is snapshotted with the generator).
tt_rand = {}
tt_rand_ready = 0
function tt_build_rand()
 if tt_rand_ready == 1 then return end
 local n = 12345
 local i = 0
 while i < 1024 do
  n = (n * 73 + 41) % 4093
  tt_rand[i] = n / 4093.0
  i = i + 1
 end
 tt_rand_ready = 1
end

function tt_hash(ix, iz, seed)
 local i = ((ix % 1024) * 131 + (iz % 1024) * 197 + (seed % 1024) * 257) % 1024
 return tt_rand[i]
end

function tt_noise(x, z, seed)
 local t = tt_rand
 local ix = math.floor(x)
 local iz = math.floor(z)
 local fx = x - ix
 local fz = z - iz
 local ux = fx * fx * (3.0 - 2.0 * fx)
 local uz = fz * fz * (3.0 - 2.0 * fz)
 local sx = (ix % 1024) * 131
 local sx1 = ((ix + 1) % 1024) * 131
 local sz = (iz % 1024) * 197
 local sz1 = ((iz + 1) % 1024) * 197
 local ss = (seed % 1024) * 257
 local n00 = t[(sx + sz + ss) % 1024]
 local n10 = t[(sx1 + sz + ss) % 1024]
 local n01 = t[(sx + sz1 + ss) % 1024]
 local n11 = t[(sx1 + sz1 + ss) % 1024]
 local nx0 = n00 + (n10 - n00) * ux
 local nx1 = n01 + (n11 - n01) * ux
 return (nx0 + (nx1 - nx0) * uz) * 2.0 - 1.0
end

function tt_fbm(x, z, seed, oct)
 local amp = 1.0
 local norm = 0.0
 local sum = 0.0
 local f = 1.0
 local i = 1
 while i <= oct do
  sum = sum + amp * tt_noise(x * f + i * 17.3, z * f - i * 9.7, seed + i * 101)
  norm = norm + amp
  amp = amp * 0.5
  f = f * 2.0
  i = i + 1
 end
 return (sum / norm) * 1.8
end

function tt_cont_spline(a)
 if a < 0.4 then return a * 1.4375 end
 if a < 0.48 then return 0.575 + (a - 0.4) * 1.3125 end
 return 0.68 + (a - 0.48)
end

-- Generator snapshot state, set before world.generate (pure Lua; no engine calls in callback).
tt_gen_cfg = nil
tt_gen_seed = 1
tt_gen_nc0 = 0.0
tt_c_top_y = 100
tt_c_min_y = 20
tt_c_max_y = 40
tt_c_floor_depth = 40
tt_c_fc = 0.0059
tt_c_fo = 0.0042
tt_c_fe = 0.0178
tt_c_fr = 0.0227
tt_c_fi = 0.0069
tt_c_ft = 0.025
tt_c_fv = 0.025
tt_c_od = 1.0
tt_c_dod = 1.0

function tt_prepare_generator(cfg, seed)
 tt_build_rand()
 tt_gen_cfg = tt_copy_config(cfg)
 local c = tt_gen_cfg
 tt_gen_seed = seed % 990000
 local sea = tt_sea
 local top_y = c.top_y
 if top_y < 61 then top_y = 61 end
 if top_y > tt_world_max then top_y = tt_world_max end
 local max_y = top_y - sea
 if max_y < 1 then max_y = 1 end
 local min_y = c.min_y
 if min_y < tt_world_min then min_y = tt_world_min end
 if min_y > sea then min_y = sea end
 if min_y >= top_y then min_y = top_y - 1 end
 local floor_depth = sea - min_y
 if floor_depth < 0 then floor_depth = 0 end
 if floor_depth > sea - tt_world_min then floor_depth = sea - tt_world_min end
 tt_c_top_y = top_y
 tt_c_min_y = min_y
 tt_c_max_y = max_y
 tt_c_floor_depth = floor_depth
 local h_stretch = 1.0 + math.max(0.0, (max_y - 40.0) / 120.0)
 tt_c_fc = (c.continents_scale / 22.0) / h_stretch
 tt_c_fo = c.ocean_scale / 26.0
 tt_c_fe = (c.erosion_scale / 18.0) / h_stretch
 tt_c_fr = (c.ridge_scale / 16.0) / h_stretch
 tt_c_fi = c.island_scale / 16.0
 tt_c_ft = c.temperature_scale / 10.0
 tt_c_fv = c.vegetation_scale / 10.0
 tt_c_od = tt_clamp(-c.ocean_depth / 0.22, 0.05, 3.0)
 tt_c_dod = tt_clamp(-c.deep_ocean_depth / 0.45, 0.05, 3.0)
 tt_gen_nc0 = tt_fbm(48.0 * tt_c_fc + 13.1, 48.0 * tt_c_fc - 7.3, tt_gen_seed + 101, 2)
end

-- Pure Lua heightmap callback for world.generator("custom_height").
-- Returns the surface block Y (world bounds -50..900); the engine fills stone/dirt/sand/grass/water/snow.
function custom_height(x, z)
 local cfg = tt_gen_cfg
 local seed = tt_gen_seed
 local sea = tt_sea
 local max_y = tt_c_max_y
 local min_y = tt_c_min_y
 local floor_depth = tt_c_floor_depth
 local fc = tt_c_fc
 local nc = tt_fbm(x * fc + 13.1, z * fc - 7.3, seed + 101, 2)
 nc = nc - tt_gen_nc0 + 0.66
 local rc = cfg.ocean_offset + tt_cont_spline(math.abs(nc))
 rc = tt_clamp(rc, -1.2, 1.6)

 if rc < -0.2 then
  local ofn = tt_noise(x * tt_c_fo - 9.2, z * tt_c_fo + 4.4, seed + 307) * 1.8
  local deep_t = tt_smooth(-0.25, -0.75, rc)
  local depth = tt_lerp(0.32 * tt_c_od, tt_c_dod, deep_t) * (1.0 + 0.16 * ofn)
  depth = tt_clamp(depth, 0.05, 1.25)
  local hab = -floor_depth * depth
  if cfg.islands and deep_t > 0.05 then
   local isl = tt_noise(x * tt_c_fi + 5.7, z * tt_c_fi - 3.1, seed + 211) * 1.8
   local im = tt_smooth(0.45, 0.78, isl)
   if im > 0.0 then
    local fr = tt_c_fr
    local rn = tt_noise(x * fr - 4.2, z * fr + 8.6, seed + 59) * 1.8
    local ridge = 1.0 - math.min(1.0, math.abs(rn) * 1.7)
    ridge = ridge * ridge
    local ih = (0.05 + 0.5 * tt_smooth(0.38, 0.85, isl) * (0.35 + 0.65 * ridge)) * max_y
    hab = tt_lerp(hab, ih, im * deep_t)
   end
  end
  if hab < -floor_depth then hab = -floor_depth end
  local h = sea + hab
  if h < min_y then h = min_y end
  if h > tt_world_top then h = tt_world_top end
  return h
 end

 local fe = tt_c_fe
 local e = tt_noise(x * fe + 3.7, z * fe - 1.9, seed + 41) * 1.8
 local fr = tt_c_fr
 local rn = tt_noise(x * fr - 4.2, z * fr + 8.6, seed + 59) * 1.8
 local ridge = 1.0 - math.min(1.0, math.abs(rn) * 1.3)
 ridge = ridge * ridge
 local inland = tt_smooth(-0.05, 0.55, rc)
 local coast = tt_smooth(-0.2, 0.05, rc)
 local base = 0.035 + 0.09 * coast
 local m = tt_smooth(0.60, 0.15, math.abs(e))
 local mount = m * (0.35 + 0.65 * ridge) * (0.35 + 0.65 * inland)
 local hills = 0.0
 if cfg.rolling_hills then
  hills = 0.07 * tt_noise(x * 0.045 + 2.1, z * 0.045 - 8.3, seed + 97) * 1.8
 end
 local skew = cfg.flat_skew
 if skew > 0 then
  base = base * (1.0 - 0.55 * skew)
  hills = hills * (1.0 - 0.4 * skew)
 elseif skew < 0 then
  base = base * (1.0 - 0.35 * skew)
  hills = hills * (1.0 - 0.5 * skew)
 end
 local raw = base + hills * 0.5 + mount * 0.58
 raw = raw * cfg.vertical_scale + cfg.elevation_boost * inland * inland * 0.22 * (0.4 + mount)
 if cfg.jungle_pillars and inland > 0.3 then
  local temp = tt_noise(x * tt_c_ft + 1.1, z * tt_c_ft - 2.3, seed + 71) * 1.8 + cfg.temperature_offset
  if temp > 0.25 then
   local veg = tt_noise(x * tt_c_fv - 4.4, z * tt_c_fv + 6.2, seed + 83) * 1.8 + cfg.vegetation_offset
   if veg > 0.25 then
    local pn = tt_noise(x * 0.09 + 7.7, z * 0.09 + 1.3, seed + 131) * 1.8
    raw = raw + 0.18 * tt_smooth(0.5, 0.85, pn) * inland
   end
  end
 end
 raw = tt_clamp(raw, 0.0, 1.0)
 local h = sea + raw * max_y
 if h > tt_world_top then h = tt_world_top end
 return h
end


-- ============================================================
-- PINE WILDS WORLD (terrain_type 2): stretched continents 450 high
-- ============================================================
function tt_prepare_pine(seed)
 tt_build_rand()
 tt_gen_seed = math.floor(seed or 1) % 990000
 tt_pine_seed = tt_gen_seed
 tt_pine_active = true
 tt_gen_active = true
 tt_gen_cfg = tt_default_config()
 tt_gen_cfg.top_y = 280
 tt_gen_cfg.min_y = 0
end

function tt_terrain_height(x, z)
 if tt_pine_active then return pine_height(x, z) end
 return custom_height(x, z)
end

-- Stretched heightmap: continents ~500-800 blocks wide, long mountain belts, flat-topped
-- plateaus/mesas, broad coastal lowlands/beaches. Returns the surface block Y (2..449).
function pine_height(x, z)
 local seed = tt_pine_seed
 local sea = tt_pine_sea
 -- Continents: very low frequency value noise, stretched across the world.
 local c = tt_noise(x / 620.0 + 11.3 - seed * 0.0011, z / 620.0 - 7.7 + seed * 0.0006, seed + 71) * 1.55
 c = c + tt_noise(x / 290.0 - 4.1, z / 290.0 + 9.2, seed + 137) * 0.55
 -- A great home continent around the spawn area (fades out into ocean/other continents).
 local dc = math.sqrt(x * x + z * z)
 c = c + 2.0 * (1.0 - tt_smooth(40.0, 360.0, dc))
 local shore_t = tt_smooth(-0.38, 0.12, c)   -- 0 deep ocean .. 1 coast/inland
 local land_t = tt_smooth(0.02, 1.15, c)      -- 0 shoreline .. 1 far inland
 -- Ocean floor: smooth shelf near shore, deep basin further out (skip when inland >= 1.0).
 local ocean_e = 0.0
 if shore_t < 1.0 then
  local od = 0.5 + 0.5 * tt_noise(x / 230.0 + 2.3, z / 230.0 - 8.8, seed + 211)
  local depth = 9.0 + 29.0 * od
  depth = depth * (0.35 + 0.65 * (1.0 - shore_t))
  ocean_e = -depth * (1.0 - shore_t)
 end
 if land_t <= 0.0 then
  local h = math.floor(sea + ocean_e)
  if h < tt_pine_min then h = tt_pine_min end
  if h > tt_pine_top then h = tt_pine_top end
  return h
 end
 -- Rolling lowlands and coastal plains (stretched hills).
 local h1 = tt_noise(x / 145.0 + 5.1, z / 145.0 + 3.3, seed + 307)
 local h2 = tt_noise(x / 67.0 - 2.7, z / 67.0 + 8.1, seed + 401)
 local plain = 0.5 + 0.5 * (h1 * 0.62 + h2 * 0.38)
 local base = land_t * (4.0 + 21.0 * plain)
 -- Mountain ranges: broad belts of gentler ridged noise (skip ridge octaves outside belts).
 local uphill = 0.0
 local bn = tt_noise(x / 380.0 + 13.7, z / 380.0 - 6.1, seed + 503) * 1.5
 local belt = tt_smooth(0.05, 0.82, bn) * tt_smooth(0.10, 0.72, c)
 if belt > 0.0 then
  local r1 = 1.0 - math.abs(tt_noise(x / 240.0 + 4.2, z / 240.0 - 8.6, seed + 601) * 1.35)
  if r1 < 0 then r1 = 0 end
  r1 = r1 * r1
  local r2 = 1.0 - math.abs(tt_noise(x / 115.0 - 3.4, z / 115.0 + 7.9, seed + 701) * 1.35)
  if r2 < 0 then r2 = 0 end
  r2 = r2 * r2
  local mount = belt * (0.65 * r1 + 0.35 * r2)
  uphill = 185.0 * mount * (0.45 + 0.55 * belt)
 end
 -- Plateaus / mesas: broad gentle slopes up to flat-topped highlands (skip plevel when pl == 0).
 local pn = tt_noise(x / 240.0 + 9.1, z / 240.0 - 4.6, seed + 809) * 1.8
 local pl = tt_smooth(0.36, 0.64, pn)
 local plevel = 0.0
 if pl > 0.0 then
  plevel = 34.0 + 26.0 * (0.5 + 0.5 * tt_noise(x / 430.0 + 1.9, z / 430.0 - 5.3, seed + 907))
  plevel = plevel + 1.4 * tt_noise(x / 24.0 + 2.2, z / 24.0 - 7.4, seed + 911)
 end
 local rel = ocean_e + base * (1.0 - 0.25 * pl) + uphill * (1.0 - 0.55 * pl) + pl * plevel * land_t
 local h = math.floor(sea + rel)
 if h < tt_pine_min then h = tt_pine_min end
 if h > tt_pine_top then h = tt_pine_top end
 return h
end

-- Engine world.cover callback: a 1/16 snow layer on dry ground in snowy Pine Forests.
function pine_cover(x, z, h)
 if not tt_pine_active then return 0 end
 if pine_cover_wanted(x, z, h) == 1 then return 19 end
 return 0
end
