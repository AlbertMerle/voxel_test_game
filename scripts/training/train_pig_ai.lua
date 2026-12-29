api_version(2)
set_mode("2d")

-- Pig training meadow (2D). Uses the SAME 59-value observation layout and
-- 8 continuous action channels as scripts/pigs.lua so the trained .pcnn
-- transfers straight into the voxel world.
--
-- HUNGER: obs[1] = hunger/satiety 0..1 where 1 = FULL (100), 0 = starving.
-- Eating wild carrots raises it +0.65, grazing grass tops up to 0.65.
-- Low hunger drives food seeking (plants, or heading east +X if none visible).
-- High hunger (full) has no food drive: hang out with the herd and wander.
--
-- Observations:
--  0 const 1
--  1 hunger (satiety 0..1, 1 = full)
--  2 sleepiness 0..1   3 night flag
--  4 sin(tod)   5 cos(tod)
--  6 on grass   7 in water   8 shallow water here   9 grounded
-- 10 horizontal speed / 4   11 deep water here
-- 12..23 four nearest wild carrots (dx/24, dz/24, dist/24) each
-- 24..26 nearest shallow water vector (0,0,0 when standing in it; dist 1 if none)
-- 27..29 herd centre (dx/24, dz/24, dist/24)
-- 30..32 nearest other pig (dx/16, dz/16, dist/16)
-- 33 close neighbours within 4 / 3
-- 34 neighbours within 10 / 3
-- 35..39 player vector dx/24, dz/24, dist/24, speed/8, threat flag
-- 40 rolling flag  41 sleeping flag  42 night+close flag  43 carrot in reach
-- 44..45 fast (roll) phase sin/cos   46..47 slow wander phase sin/cos (0.35 rad/s)
-- 48 water_time / 8 (continuous seconds in water, capped 1)
-- 49 water_overstay 0..1 (after 1.2 s in water, saturates around 4.2 s)
-- 50 panic level 0..1 (panic timer / 5 s)
-- 51 panic active flag
-- 52 player_close 0..1 (inside 3.2 blocks)
-- 53 space_pressure 0..1 (nearest pig closer than 2.0 blocks)
-- 54 neighbours within 1.5 blocks / 3
-- 55 water_sleep_risk (in water * sleepy/night)
-- 56..58 shore escape vector when in water (dx/24, dz/24, dist/24), else 0,0,0
--
-- 8 actions: 0 move_x, 1 move_z, 2 sprint, 3 roll, 4 eat, 5 sleep, 6 graze, 7 vocal

WMIN = 6
WMAX = 114
PIG_SLOTS = {22, 23, 24, 25}
CARROT_COUNT = 10
SHALLOW_POOLS = {{x=50, z=54, r=14}, {x=84, z=76, r=10}}
DEEP_LAKES = {{x=30, z=88, r=9}, {x=90, z=34, r=9}}
EAT_TICKS = 11

function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function h2(ix, iz)
  local n = (ix * 37 + iz * 53 + 17) % 997
  n = (n * 131 + 71) % 997
  return n / 997.0
end

function water_at(x, z)
  for i = 1, #DEEP_LAKES do
    local p = DEEP_LAKES[i]
    local dx = x - p.x
    local dz = z - p.z
    if dx * dx + dz * dz <= p.r * p.r then return 2 end
  end
  for i = 1, #SHALLOW_POOLS do
    local p = SHALLOW_POOLS[i]
    local dx = x - p.x
    local dz = z - p.z
    if dx * dx + dz * dz <= p.r * p.r then return 1 end
  end
  return 0
end

function calc_shallow_dir(x, z)
  local best = 999999
  local bx = 0
  local bz = 0
  for i = 1, #SHALLOW_POOLS do
    local p = SHALLOW_POOLS[i]
    local dx = p.x - x
    local dz = p.z - z
    local d2 = dx * dx + dz * dz
    if d2 < best then best = d2 bx = p.x bz = p.z end
  end
  if best > 6400 then
    ns_x = 0
    ns_z = 0
    ns_d = 1
    return
  end
  local d = math.sqrt(best)
  ns_x = (bx - x) / 24
  ns_z = (bz - z) / 24
  ns_d = d / 24
end

function calc_shore_dir(x, z)
  sh_x = 0
  sh_z = 0
  sh_d = 0
  local best = 999999
  for i = 1, #DEEP_LAKES do
    local p = DEEP_LAKES[i]
    local dx = x - p.x
    local dz = z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= p.r then
      local rem = p.r - d
      if rem < best then
        best = rem
        local ux = dx / math.max(d, 0.01)
        local uz = dz / math.max(d, 0.01)
        local ex = p.x + ux * p.r
        local ez = p.z + uz * p.r
        sh_x = ex - x
        sh_z = ez - z
        sh_d = rem
      end
    end
  end
  for i = 1, #SHALLOW_POOLS do
    local p = SHALLOW_POOLS[i]
    local dx = x - p.x
    local dz = z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= p.r then
      local rem = p.r - d
      if rem < best then
        best = rem
        local ux = dx / math.max(d, 0.01)
        local uz = dz / math.max(d, 0.01)
        local ex = p.x + ux * p.r
        local ez = p.z + uz * p.r
        sh_x = ex - x
        sh_z = ez - z
        sh_d = rem
      end
    end
  end
end

function reset_carrot(i)
  pig_carrot_spawn = pig_carrot_spawn + 1
  local n = i * 17 + pig_ep * 37 + pig_carrot_spawn * 131
  for _ = 1, 14 do
    local ang = h2(n, 11) * 360
    local rad = 5 + h2(n, 29) * 20
    local cx = pig_start_x + math.sin(ang) * rad
    local cz = pig_start_z + math.cos(ang) * rad
    if cx < WMIN + 2 then cx = WMIN + 2 elseif cx > WMAX - 2 then cx = WMAX - 2 end
    if cz < WMIN + 2 then cz = WMIN + 2 elseif cz > WMAX - 2 then cz = WMAX - 2 end
    local ok = 1
    if water_at(cx, cz) ~= 0 then ok = 0 end
    if pig_carrot_spawn > 12 then
      for _, s in ipairs(PIG_SLOTS) do
        local dx = pig_x[s] - cx
        local dz = pig_z[s] - cz
        if dx * dx + dz * dz < 4 then ok = 0 end
      end
    end
    if ok == 1 then
      pig_cx[i] = cx
      pig_cz[i] = cz
      return
    end
    n = n + 13
  end
  pig_cx[i] = 60.5
  pig_cz[i] = 60.5
end

function push_obs(s)
  local x = pig_x[s]
  local z = pig_z[s]
  local w = water_at(x, z)
  local on_grass = 1
  if w ~= 0 then on_grass = 0 end
  local tod = pig_tod
  local rad = tod * 15.0
  local ts = math.sin(rad)
  local tc = math.cos(rad)
  local night = 0
  if tod >= 19 or tod < 5 then night = 1 end
  local sleepy = clamp(tc * 0.5 + 0.5, 0, 1)
  local shallow_here = 0
  if w == 1 then shallow_here = 1 end
  local deep_here = 0
  if w == 2 then deep_here = 1 end
  local cidx = {}
  local cdist = {}
  for i = 1, CARROT_COUNT do
    if pig_carrot_cd[i] <= 0 then
      local dx = pig_cx[i] - x
      local dz = pig_cz[i] - z
      cdist[i] = dx * dx + dz * dz
      cidx[#cidx + 1] = i
    end
  end
  for i = 1, #cidx do
    for j = i + 1, #cidx do
      if cdist[cidx[j]] < cdist[cidx[i]] then
        local t = cidx[i]
        cidx[i] = cidx[j]
        cidx[j] = t
      end
    end
  end
  local csel = {}
  for k = 1, 4 do
    csel[k] = cidx[k]
  end
  calc_shallow_dir(x, z)
  local sdx = ns_x
  local sdz = ns_z
  local sd = ns_d
  if shallow_here == 1 then
    sdx = 0
    sdz = 0
    sd = 0
  end
  local hx, hz, hc = 0, 0, 0
  local ndx, ndz, nd = 0, 0, 1
  local close_n, mid_n, crowd_n = 0, 0, 0
  for _, o in ipairs(PIG_SLOTS) do
    if o ~= s then
      local ox = pig_x[o]
      local oz = pig_z[o]
      local dx = ox - x
      local dz = oz - z
      local d2 = dx * dx + dz * dz
      local d = math.sqrt(d2)
      if hc == 0 or d < nd then nd = d ndx = dx ndz = dz end
      if d <= 4 then close_n = close_n + 1 end
      if d <= 10 then mid_n = mid_n + 1 end
      if d <= 1.5 then crowd_n = crowd_n + 1 end
      hx = hx + ox
      hz = hz + oz
      hc = hc + 1
    end
  end
  local hdx, hdz, hd = 0, 0, 1
  if hc > 0 then
    hdx = hx / hc - x
    hdz = hz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  else
    nd = 1
    ndx = 0
    ndz = 0
  end
  local pdx = pig_px - x
  local pdz = pig_pz - z
  local pd = math.sqrt(pdx * pdx + pdz * pdz)
  local threat = 0
  if pd < 6 and pig_pspeed > 4.5 then threat = 1 end
  local near_carrot = 0
  if pig_hunger[s] < 0.80 then
    for i = 1, CARROT_COUNT do
      if pig_carrot_cd[i] <= 0 then
        local dx = pig_cx[i] - x
        local dz = pig_cz[i] - z
        if dx * dx + dz * dz <= 1.6 * 1.6 then near_carrot = 1 break end
      end
    end
  end

  local water_t = pig_water_t[s]
  local panic = clamp(pig_panic[s] / 5.0, 0, 1)
  local panic_flag = 0
  if pig_panic[s] > 0.05 then panic_flag = 1 end
  local player_close = clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = 0
  if hc > 0 then space_press = clamp((2.0 - nd) / 2.0, 0, 1) end
  local water_sleep_risk = 0
  if w ~= 0 then
    water_sleep_risk = math.max(sleepy, night)
  end
  local shx, shz, shd = 0, 0, 0
  if w ~= 0 then
    calc_shore_dir(x, z)
    shx = sh_x / 24
    shz = sh_z / 24
    shd = sh_d / 24
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, pig_hunger[s]) ch = ch + 1
  ai.observe(s, ch, sleepy) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, 1 - on_grass) ch = ch + 1
  ai.observe(s, ch, shallow_here) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, clamp(pig_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep_here) ch = ch + 1
  for k = 1, 4 do
    local i = csel[k]
    if i ~= nil then
      local dx = pig_cx[i] - x
      local dz = pig_cz[i] - z
      local d = math.sqrt(dx * dx + dz * dz)
      ai.observe(s, ch, clamp(dx / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, clamp(dz / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, clamp(d / 24, 0, 1)) ch = ch + 1
    else
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 1) ch = ch + 1
    end
  end
  ai.observe(s, ch, clamp(sdx, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(sdz, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(sd, 0, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(ndx / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(ndz / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(nd / 16, 0, 1)) ch = ch + 1
  ai.observe(s, ch, close_n / 3) ch = ch + 1
  ai.observe(s, ch, mid_n / 3) ch = ch + 1
  ai.observe(s, ch, clamp(pdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pig_pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  ai.observe(s, ch, pig_rolling[s]) ch = ch + 1
  ai.observe(s, ch, pig_sleeping[s]) ch = ch + 1
  local nc = 0
  if night == 1 and hc > 0 and nd < 5 then nc = 1 end
  ai.observe(s, ch, nc) ch = ch + 1
  if near_carrot == 1 and pig_hunger[s] > 0.35 then near_carrot = 0 end
  ai.observe(s, ch, near_carrot) ch = ch + 1
  local cycle = math.floor(pig_time / 5.0 + s * 0.7)
  local move_urge = ((cycle % 3) == 0) and 1 or 0
  local look_cue = math.sin(pig_time * 0.9 + s * 2.1)
  local gang = (cycle * 2.39996 + s * 1.1)
  local gdx = move_urge == 1 and math.sin(gang) or 0
  local gdz = move_urge == 1 and math.cos(gang) or 0
  ai.observe(s, ch, move_urge) ch = ch + 1
  ai.observe(s, ch, look_cue) ch = ch + 1
  ai.observe(s, ch, gdx) ch = ch + 1
  ai.observe(s, ch, gdz) ch = ch + 1
  ai.observe(s, ch, clamp(water_t / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, clamp((water_t - 1.2) / 3, 0, 1)) ch = ch + 1
  ai.observe(s, ch, panic) ch = ch + 1
  ai.observe(s, ch, panic_flag) ch = ch + 1
  ai.observe(s, ch, player_close) ch = ch + 1
  ai.observe(s, ch, space_press) ch = ch + 1
  ai.observe(s, ch, crowd_n / 3) ch = ch + 1
  ai.observe(s, ch, water_sleep_risk) ch = ch + 1
  ai.observe(s, ch, clamp(shx, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(shz, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(shd, 0, 1))
end

function reset_episode()
  pig_ep = pig_ep + 1
  random.seed(100 + pig_ep)
  pig_tod = (pig_ep * 7) % 24
  pig_time = 0
  pig_px = 60
  pig_pz = 60
  pig_pspeed = 4
  pig_ep_done = 0
  pig_carrot_spawn = 0
  pig_attack_t = 4.0 + ((pig_ep * 29) % 30) * 0.1
  local start_mode = pig_ep % 4
  local scx = 60
  local scz = 60
  if start_mode == 1 then
    scx = 103
    scz = 16
  elseif start_mode == 2 then
    scx = 82
    scz = 74
  elseif start_mode == 3 then
    scx = 14
    scz = 104
  end
  if pig_ep % 2 == 0 then
    pig_px = scx + 3.5
    pig_pz = scz + 3.5
  end
  pig_start_x = scx
  pig_start_z = scz
  local spread = 1.5 + ((pig_ep * 37) % 100) * 0.09
  for _, s in ipairs(PIG_SLOTS) do
    local a = (s - 22) * 1.5708 + pig_ep * 0.7
    pig_x[s] = scx + math.sin(a * 57.2958) * spread
    pig_z[s] = scz + math.cos(a * 57.2958) * spread
    if pig_x[s] < WMIN + 1 then pig_x[s] = WMIN + 1 elseif pig_x[s] > WMAX - 1 then pig_x[s] = WMAX - 1 end
    if pig_z[s] < WMIN + 1 then pig_z[s] = WMIN + 1 elseif pig_z[s] > WMAX - 1 then pig_z[s] = WMAX - 1 end
    pig_hunger[s] = 0.18 + h2(s * 7 + pig_ep * 13, 91) * 0.72
    pig_spd[s] = 0
    pig_rolling[s] = 0
    pig_sleeping[s] = 0
    pig_water_t[s] = 0
    pig_panic[s] = 0
    pig_prev_cd[s] = 99
    pig_prev_wd[s] = 99
    pig_prev_x[s] = pig_x[s]
    pig_starved[s] = 0
    pig_eat_t[s] = 0
    pig_eat_i[s] = 0
    pig_anchor_x[s] = pig_x[s]
    pig_anchor_z[s] = pig_z[s]
    pig_anchor_t[s] = 0
    pig_turn_acc[s] = 0
    pig_heading[s] = 999
    entity.place(s, pig_x[s], pig_z[s], 0)
    ai.model_reset(s)
  end
  pig_carrot_cd = {}
  for i = 1, CARROT_COUNT do
    pig_carrot_cd[i] = 0
    reset_carrot(i)
  end
end

function start()
  pig_ep = -1
  pig_x = {}
  pig_z = {}
  pig_hunger = {}
  pig_spd = {}
  pig_rolling = {}
  pig_sleeping = {}
  pig_water_t = {}
  pig_panic = {}
  pig_prev_cd = {}
  pig_prev_wd = {}
  pig_prev_x = {}
  pig_starved = {}
  pig_eat_t = {}
  pig_eat_i = {}
  pig_anchor_x = {}
  pig_anchor_z = {}
  pig_anchor_t = {}
  pig_turn_acc = {}
  pig_heading = {}
  pig_cx = {}
  pig_cz = {}

  -- Tunable point system rules
  ai.rule(0, 12.0, "Eat wild carrot")
  ai.rule(1, 0.15, "Graze grass")
  ai.rule(2, 0.35, "Stay with herd")
  ai.rule(3, 2.5, "Brief roll in shallow water")
  ai.rule(4, 4.0, "Sleep together at night")
  ai.rule(5, -8.0, "Sleep in daytime")
  ai.rule(6, 0.15, "Active in daytime")
  ai.rule(7, 1.0, "Keep distance from player")
  ai.rule(8, -3.0, "Avoid deep water")
  ai.rule(9, -18.0, "Do not starve")
  ai.rule(10, 1.2, "Seek food when hungry (east if none)")
  ai.rule(11, 0.8, "Approach shallow water when full")
  ai.rule(12, -8.0, "Do not stay put, spin, or roll wrongly")
  ai.rule(13, -14.0, "Do not linger or sleep in water")
  ai.rule(14, -6.0, "Give herd mates space")
  ai.rule(15, 2.0, "Panic together away from player")

  for _, s in ipairs(PIG_SLOTS) do
    ai.enable(s, 2)
    entity.spawn(s, 60, 60, 0, 10, 8, 1, 0.95, 0.65, 0.68)
  end
  reset_episode()
end

function update(dt)
  dt = 0.1
  if ai.reset_requested() == 1 then
    reset_episode()
    for _, s in ipairs(PIG_SLOTS) do push_obs(s) end
    return
  end
  pig_tod = pig_tod + dt * 1.2
  if pig_tod >= 24 then pig_tod = pig_tod - 24 end
  pig_time = pig_time + dt
  if pig_ep % 2 == 0 then
    local hx = 0
    local hz = 0
    for _, s in ipairs(PIG_SLOTS) do
      hx = hx + pig_x[s]
      hz = hz + pig_z[s]
    end
    hx = hx / 4
    hz = hz / 4
    local pdx = hx - pig_px
    local pdz = hz - pig_pz
    local pdd = math.sqrt(pdx * pdx + pdz * pdz)
    if pdd > 2.4 then
      local step = 4.0 * dt
      if step > pdd - 2.4 then step = pdd - 2.4 end
      pig_px = pig_px + pdx / pdd * step
      pig_pz = pig_pz + pdz / pdd * step
    end
    if pig_time % 8 > 6.5 then
      pig_pspeed = 5.5
    else
      pig_pspeed = 4.0
    end
    if pig_px < 6 then pig_px = 6 elseif pig_px > 114 then pig_px = 114 end
    if pig_pz < 6 then pig_pz = 6 elseif pig_pz > 114 then pig_pz = 114 end
  else
    local u = (pig_time * 4 + 20 + (pig_ep % 5) * 16) % 80
    if u <= 40 then pig_px = 20 + u else pig_px = 100 - (u - 40) end
    pig_pz = 60 + math.sin(pig_time * 0.35 * 57.2958) * 8
    pig_pspeed = 4.0
  end
  local night = 0
  if pig_tod >= 19 or pig_tod < 5 then night = 1 end
  for i = 1, CARROT_COUNT do
    if pig_carrot_cd[i] > 0 then
      pig_carrot_cd[i] = pig_carrot_cd[i] - 1
      if pig_carrot_cd[i] <= 0 then
        pig_carrot_cd[i] = 0
        reset_carrot(i)
      end
    end
  end

  for _, s in ipairs(PIG_SLOTS) do
    if pig_panic[s] > 0 then
      pig_panic[s] = pig_panic[s] - dt
      if pig_panic[s] < 0 then pig_panic[s] = 0 end
    end
  end
  pig_attack_t = pig_attack_t - dt
  if pig_attack_t <= 0 then
    pig_attack_t = 10.0 + ((pig_ep * 13 + math.floor(pig_time * 10)) % 40) * 0.1
    local hurt = PIG_SLOTS[1]
    local best_d = 999999
    for _, s in ipairs(PIG_SLOTS) do
      local dx = pig_x[s] - pig_px
      local dz = pig_z[s] - pig_pz
      local d2 = dx * dx + dz * dz
      if d2 < best_d then best_d = d2 hurt = s end
    end
    local hx = pig_x[hurt]
    local hz = pig_z[hurt]
    for _, s in ipairs(PIG_SLOTS) do
      local dx = pig_x[s] - hx
      local dz = pig_z[s] - hz
      if dx * dx + dz * dz <= 256 then pig_panic[s] = 4.0 end
    end
  end

  -- Apply actions and move
  for _, s in ipairs(PIG_SLOTS) do
    local mx = clamp(ai.action(s, 0), -1, 1)
    local mz = clamp(ai.action(s, 1), -1, 1)
    local mag = math.sqrt(mx * mx + mz * mz)
    if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
    local sprint = clamp(ai.action(s, 2), 0, 1)
    local roll_cmd = clamp(ai.action(s, 3), -1, 1)
    local eat_cmd = ai.action(s, 4)
    local sleep_cmd = ai.action(s, 5)
    local graze_cmd = ai.action(s, 6)
    local panic_on = 0
    if pig_panic[s] > 0.05 then panic_on = 1 end

    local x = pig_x[s]
    local z = pig_z[s]
    local w = water_at(x, z)
    local shallow = 0
    local deep = 0
    if w == 1 then shallow = 1 elseif w == 2 then deep = 1 end
    local sleeping = 0
    if sleep_cmd > 0.30 and w == 0 and panic_on == 0 then sleeping = 1 end
    local rolling = 0
    if sleeping == 0 and shallow == 1 and pig_water_t[s] < 1.2 and roll_cmd > 0.1 and panic_on == 0 and pig_hunger[s] >= 0.45 then rolling = 1 end

    -- Timed plant eating: lock in place ~1.1 s, then remove carrot + gain hunger.
    local eating = 0
    if pig_eat_t[s] > 0 then
      if panic_on == 1 or w ~= 0 then
        pig_eat_t[s] = 0
      else
        eating = 1
        pig_eat_t[s] = pig_eat_t[s] - 1
        if pig_eat_t[s] <= 0 then
          local ci = pig_eat_i[s]
          if ci >= 1 and ci <= CARROT_COUNT and pig_carrot_cd[ci] <= 0 then
            local before = pig_hunger[s]
            pig_hunger[s] = clamp(pig_hunger[s] + 0.65, 0, 1)
            if before < 0.80 then ai.score(s, 0, 1.0) end
            pig_carrot_cd[ci] = 100
          end
          pig_eat_t[s] = 0
          pig_eat_i[s] = 0
        end
      end
    elseif sleeping == 0 and rolling == 0 and panic_on == 0 and w == 0 and eat_cmd > 0.15 and pig_hunger[s] < 0.80 then
      local pick = 0
      local best = 2.56
      for i = 1, CARROT_COUNT do
        if pig_carrot_cd[i] <= 0 then
          local dx = pig_cx[i] - x
          local dz = pig_cz[i] - z
          local d2 = dx * dx + dz * dz
          if d2 <= best then best = d2 pick = i end
        end
      end
      if pick > 0 then
        eating = 1
        pig_eat_t[s] = EAT_TICKS
        pig_eat_i[s] = pick
      end
    end

    local spd = 0
    local moved = 0
    if eating == 0 and sleeping == 0 and rolling == 0 then
      local eff_sprint = sprint
      if panic_on == 1 and eff_sprint < 0.85 then eff_sprint = 0.85 end
      spd = 1.35 + eff_sprint * 1.4
      x = x + mx * spd * dt
      z = z + mz * spd * dt
      if x < WMIN then x = WMIN elseif x > WMAX then x = WMAX end
      if z < WMIN then z = WMIN elseif z > WMAX then z = WMAX end
      moved = spd * mag
    end
    local w_new = water_at(x, z)
    if w_new ~= 0 then
      pig_water_t[s] = pig_water_t[s] + dt
    else
      pig_water_t[s] = 0
    end
    local burn = 0.0008
    if moved > 0.1 and eating == 0 and sleeping == 0 and rolling == 0 then
      burn = burn + clamp(moved / 2.15, 0, 1) * 0.0055
    end
    if sprint > 0.05 and eating == 0 and sleeping == 0 and rolling == 0 then
      burn = burn + sprint * 0.0065
    end
    if sleeping == 1 then burn = burn * 0.4 end
    if eating == 0 then
      pig_hunger[s] = clamp(pig_hunger[s] - burn * dt, 0, 1)
    end
    pig_spd[s] = moved

    -- Reward head-look while standing still, penalize whole-body spin
    local head_yaw_cmd = ai.action(s, 8)
    if moved < 0.12 and math.abs(head_yaw_cmd) > 0.15 and sleeping == 0 then
      ai.score(s, 2, dt * 0.5)
    end

    -- Graze on grass (tops hunger up to 0.65 only)
    if eating == 0 and sleeping == 0 and rolling == 0 and panic_on == 0 and graze_cmd > 0.15 and w == 0 and moved < 0.5 and pig_hunger[s] < 0.65 then
      local before = pig_hunger[s]
      pig_hunger[s] = clamp(pig_hunger[s] + 0.0018 * dt, 0, 0.65)
      if pig_hunger[s] > before then
        ai.score(s, 1, dt)
      end
    end

    if pig_hunger[s] <= 0.05 and pig_starved[s] == 0 then
      pig_starved[s] = 1
      ai.score(s, 9, 1.0)
    elseif pig_hunger[s] > 0.25 then
      pig_starved[s] = 0
    end

    -- Heading tracking for staying-put / spinning penalty.
    local active = 0
    if sleeping == 0 and rolling == 0 and eating == 0 and graze_cmd <= 0.15 then active = 1 end
    if active == 1 then
      local mdx = x - pig_anchor_x[s]
      local mdz = z - pig_anchor_z[s]
      local stepx = mx * spd * dt
      local stepz = mz * spd * dt
      local stepd = math.sqrt(stepx * stepx + stepz * stepz)
      if stepd > 0.02 then
        local ang = math.atan2(stepx, stepz)
        if pig_heading[s] ~= 999 then
          local da = ang - pig_heading[s]
          while da > 3.14159 do da = da - 6.28318 end
          while da < -3.14159 do da = da + 6.28318 end
          local aa = math.abs(da)
          pig_turn_acc[s] = pig_turn_acc[s] + da
        end
        pig_heading[s] = ang
      end
      pig_anchor_t[s] = pig_anchor_t[s] + dt
      if pig_anchor_t[s] >= 4.0 then
        local dd = math.sqrt(mdx * mdx + mdz * mdz)
        if dd < 1.2 then
          ai.score(s, 12, 1.0 - dd / 1.2)
        end
        local ta = pig_turn_acc[s]
        if ta < 0 then ta = -ta end
        if ta > 4.2 then
          ai.score(s, 12, clamp((ta - 4.2) / 3.5, 0, 1))
        end
        pig_anchor_x[s] = x
        pig_anchor_z[s] = z
        pig_anchor_t[s] = 0
        pig_turn_acc[s] = 0
      end
    else
      pig_anchor_x[s] = x
      pig_anchor_z[s] = z
      pig_anchor_t[s] = 0
      pig_turn_acc[s] = 0
      pig_heading[s] = 999
    end

    pig_rolling[s] = rolling
    pig_sleeping[s] = sleeping
    pig_x[s] = x
    pig_z[s] = z
    entity.place(s, x, z, 0)
  end

  -- Score collective and perceptual rewards, then push observations
  for _, s in ipairs(PIG_SLOTS) do
    local x = pig_x[s]
    local z = pig_z[s]
    local w = water_at(x, z)
    local shallow = 0
    local deep = 0
    if w == 1 then shallow = 1 elseif w == 2 then deep = 1 end
    local sleeping = pig_sleeping[s]
    local rolling = pig_rolling[s]
    local sprint = clamp(ai.action(s, 2), 0, 1)
    local sleep_cmd = ai.action(s, 5)
    local water_t = pig_water_t[s]
    local panic_on = pig_panic[s] > 0.05

    local cd = 99
    for i = 1, CARROT_COUNT do
      if pig_carrot_cd[i] <= 0 then
        local dx = pig_cx[i] - x
        local dz = pig_cz[i] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < cd then cd = d end
      end
    end
    if cd > 99 then cd = 99 end
    if night == 0 and hunger_yes(pig_hunger[s]) then
      local delta_c = pig_prev_cd[s] - cd
      if delta_c > 0.5 then delta_c = 0.5 end
      if cd < 99 and delta_c > 0 then ai.score(s, 10, delta_c) end
      if cd >= 99 then
        local dxp = x - pig_prev_x[s]
        if dxp > 0 then ai.score(s, 10, math.min(dxp, 0.3)) end
      end
    elseif night == 0 and pig_hunger[s] >= 0.85 then
      local delta_c = pig_prev_cd[s] - cd
      if delta_c > 0.5 then delta_c = 0.5 end
      if delta_c > 0 then ai.score(s, 10, -delta_c) end
    end
    pig_prev_cd[s] = cd
    pig_prev_x[s] = x

    calc_shallow_dir(x, z)
    local wd = ns_d
    if shallow == 1 then wd = 0 end
    local delta_w = pig_prev_wd[s] - wd
    if delta_w > 0.5 then delta_w = 0.5 end
    if delta_w > 0 and shallow == 0 and night == 0 and pig_hunger[s] >= 0.45 and pig_hunger[s] >= 0.72 then ai.score(s, 11, delta_w) end
    pig_prev_wd[s] = wd

    local nd = 99
    local ndx, ndz = 0, 0
    for _, o in ipairs(PIG_SLOTS) do
      if o ~= s then
        local dx = pig_x[o] - x
        local dz = pig_z[o] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < nd then nd = d ndx = dx ndz = dz end
      end
    end
    if nd < 99 then
      local band = clamp(1 - math.abs(nd - 2.2) / 2.2, 0, 1)
      ai.score(s, 2, dt * band)
      if nd < 1.4 then
        ai.score(s, 14, dt * clamp((1.4 - nd) / 1.4, 0, 1))
      end
    end
    if rolling == 1 then
      if night == 0 and pig_hunger[s] >= 0.45 and shallow == 1 and water_t <= 1.2 and not panic_on then
        ai.score(s, 3, dt)
      else
        ai.score(s, 12, dt * 0.5)
      end
    end
    if night == 1 then
      if sleeping == 1 then
        local cl = 0
        if nd < 5 then cl = clamp(1 - nd / 5, 0, 1) end
        ai.score(s, 4, dt * (0.3 + 0.7 * cl))
      end
    else
      if sleeping == 1 then ai.score(s, 5, dt) end
      if sleeping == 0 and pig_spd[s] > 0.4 then ai.score(s, 6, dt) end
    end
    if deep == 1 then ai.score(s, 8, dt) end

    local over = clamp((water_t - 1.2) / 3.0, 0, 1)
    if over > 0 and not panic_on then ai.score(s, 13, dt * over) end
    if w ~= 0 and sleep_cmd > 0.15 then ai.score(s, 13, dt * 2.0) end

    local pdx = pig_px - x
    local pdz = pig_pz - z
    local pd = math.sqrt(pdx * pdx + pdz * pdz)
    local away_x = 0
    local away_z = 0
    if pd > 0.01 then
      away_x = -pdx / pd
      away_z = -pdz / pd
    end
    local mx = clamp(ai.action(s, 0), -1, 1)
    local mz = clamp(ai.action(s, 1), -1, 1)
    local ml = math.sqrt(mx * mx + mz * mz)
    local dot_away = 0
    if ml > 0.05 then
      dot_away = (mx * away_x + mz * away_z) / ml
    end
    if panic_on then
      if sprint > 0.5 and dot_away > 0.2 then
        ai.score(s, 15, dt)
        if nd > 1.25 and nd < 3.2 then ai.score(s, 15, dt * 0.5) end
      end
    elseif (pd < 7 and pig_pspeed > 3.2 and sprint > 0.3) or pd < 2.9 then
      if dot_away > 0.2 then ai.score(s, 7, dt) end
    end
    push_obs(s)
  end
end

-- Hunger helper kept local: low hunger (satiety < 0.72) means seek food.
function hunger_yes(h)
  if h < 0.72 then return 1 end
  return 0
end
