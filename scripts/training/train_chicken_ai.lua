api_version(2)
set_mode("2d")

-- Chicken training meadow (2D). Uses the SAME 59-value observation layout and
-- 8 continuous action channels as scripts/chickens.lua so the trained .pcnn
-- transfers straight into the voxel world.
--
-- HUNGER: obs[1] is hunger/satiety 0..1 where 1 = FULL (100), 0 = starving.
-- Wild carrots give +0.55; pecking grass tops up only to 0.65.
-- Low hunger seeks plants / heads east (+X); full birds hang with the flock.
--
-- Observations:
--  0 const 1
--  1 hunger (satiety 0..1, 1 = full)   2 alert 0..1   3 night flag
--  4 sin(tod)   5 cos(tod)
--  6 on grass   7 in water   8 shallow water here   9 grounded
-- 10 horizontal speed / 4   11 deep water here
-- 12..17 two nearest other chickens (dx/16, dz/16, dist/16) each
-- 18..20 flock centre (dx/24, dz/24, dist/24)
-- 21 neighbours within 4 / 5     22 neighbours within 10 / 5
-- 23 night & nearest neighbour < 5
-- 24..26 nearest shore vector when in water (dx/16, dz/16, dist/16), else 0,0,0
-- 27 alert duplicate
-- 28..32 player dx/24, dz/24, dist/24, speed/8, threat flag
-- 33..35 third nearest chicken (dx/16, dz/16, dist/16)
-- 36 pecking flag   37 sprinting flag   38 resting flag   39 night+close flag
-- 40..42 nearest edible plant vector (dx/24, dz/24, dist/24); none = 0,0,1
-- 43 near plant flag
-- 44..45 fast phase sin/cos   46..47 slow wander phase sin/cos (0.35 rad/s)
-- 48 water_time / 8 (continuous seconds in water, capped 1)
-- 49 water_overstay 0..1 (after 1.2 s in water, saturates around 4.2 s)
-- 50 panic level 0..1 (panic timer / 5 s)
-- 51 panic active flag
-- 52 player_close 0..1 (inside 3.2 blocks)
-- 53 space_pressure 0..1 (nearest chicken closer than 2.0 blocks)
-- 54 neighbours within 1.5 blocks / 3
-- 55 water_sleep_risk (in water * night/rest drive)
-- 56..58 shore escape vector when in water (dx/24, dz/24, dist/24), else 0,0,0
--
-- 8 actions: 0 move_x, 1 move_z, 2 sprint, 3 peck/eat, 4 flap, 5 jump, 6 vocal, 7 rest

WMIN = 6
WMAX = 114
BIRD_SLOTS = {13, 14, 15, 16}
CARROT_COUNT = 10
EAT_TICKS = 11
SHALLOW_POOLS = {{x=36, z=44, r=8}, {x=86, z=82, r=8}}
DEEP_LAKES = {{x=32, z=88, r=10}, {x=90, z=36, r=10}}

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

function water_info(x, z)
  for i = 1, #DEEP_LAKES do
    local p = DEEP_LAKES[i]
    local dx = x - p.x
    local dz = z - p.z
    if dx * dx + dz * dz <= p.r * p.r then
      w_type = 2
      return
    end
  end
  for i = 1, #SHALLOW_POOLS do
    local p = SHALLOW_POOLS[i]
    local dx = x - p.x
    local dz = z - p.z
    if dx * dx + dz * dz <= p.r * p.r then
      w_type = 1
      return
    end
  end
  w_type = 0
end

function calc_shore_dir(x, z)
  sx = 0
  sz = 0
  sd = 0
  local best = 999999
  for i = 1, #DEEP_LAKES do
    local p = DEEP_LAKES[i]
    local dx = x - p.x
    local dz = z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= p.r then
      local dist = p.r - d
      if dist < best then
        best = dist
        local ux = dx / math.max(d, 0.01)
        local uz = dz / math.max(d, 0.01)
        local ex = p.x + ux * p.r
        local ez = p.z + uz * p.r
        sx = (ex - x) / 16
        sz = (ez - z) / 16
        sd = dist / 16
      end
    end
  end
  for i = 1, #SHALLOW_POOLS do
    local p = SHALLOW_POOLS[i]
    local dx = x - p.x
    local dz = z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= p.r then
      local dist = p.r - d
      if dist < best then
        best = dist
        local ux = dx / math.max(d, 0.01)
        local uz = dz / math.max(d, 0.01)
        local ex = p.x + ux * p.r
        local ez = p.z + uz * p.r
        sx = (ex - x) / 16
        sz = (ez - z) / 16
        sd = dist / 16
      end
    end
  end
end

function reset_carrot(i)
  bird_carrot_spawn = bird_carrot_spawn + 1
  local n = i * 19 + bird_ep * 41 + bird_carrot_spawn * 137
  for _ = 1, 14 do
    local ang = h2(n, 13) * 360
    local rad = 5 + h2(n, 31) * 19
    local cx = bird_start_x + math.sin(ang) * rad
    local cz = bird_start_z + math.cos(ang) * rad
    if cx < WMIN + 2 then cx = WMIN + 2 elseif cx > WMAX - 2 then cx = WMAX - 2 end
    if cz < WMIN + 2 then cz = WMIN + 2 elseif cz > WMAX - 2 then cz = WMAX - 2 end
    local ok = 1
    water_info(cx, cz)
    if w_type ~= 0 then ok = 0 end
    if bird_carrot_spawn > 12 then
      for _, s in ipairs(BIRD_SLOTS) do
        local dx = bird_x[s] - cx
        local dz = bird_z[s] - cz
        if dx * dx + dz * dz < 4 then ok = 0 end
      end
    end
    if ok == 1 then
      bird_cx[i] = cx
      bird_cz[i] = cz
      return
    end
    n = n + 13
  end
  bird_cx[i] = 60.5
  bird_cz[i] = 60.5
end

function push_obs(s)
  local x = bird_x[s]
  local z = bird_z[s]
  water_info(x, z)
  local w = w_type
  local on_grass = 0
  local in_water = 0
  local shallow = 0
  local deep = 0
  if w == 0 then
    on_grass = 1
  elseif w == 1 then
    in_water = 1
    shallow = 1
  else
    in_water = 1
    deep = 1
  end
  local tod = bird_tod
  local rad = tod * 15.0
  local ts = math.sin(rad)
  local tc = math.cos(rad)
  local night = 0
  if tod >= 19 or tod < 5 then night = 1 end
  calc_shore_dir(x, z)
  local sdx = sx
  local sdz = sz
  local sdist = sd
  local order = {}
  local odist = {}
  for _, o in ipairs(BIRD_SLOTS) do
    if o ~= s then
      local dx = bird_x[o] - x
      local dz = bird_z[o] - z
      local d2 = dx * dx + dz * dz
      order[#order + 1] = o
      odist[o] = d2
    end
  end
  for i = 1, #order do
    for j = i + 1, #order do
      if odist[order[j]] < odist[order[i]] then
        local t = order[i]
        order[i] = order[j]
        order[j] = t
      end
    end
  end
  local hx, hz, hc = 0, 0, 0
  local close_n, mid_n, crowd_n = 0, 0, 0
  for _, o in ipairs(BIRD_SLOTS) do
    if o ~= s then
      local dx = bird_x[o] - x
      local dz = bird_z[o] - z
      local d = math.sqrt(dx * dx + dz * dz)
      if d <= 4 then close_n = close_n + 1 end
      if d <= 10 then mid_n = mid_n + 1 end
      if d <= 1.5 then crowd_n = crowd_n + 1 end
      hx = hx + bird_x[o]
      hz = hz + bird_z[o]
      hc = hc + 1
    end
  end
  local hdx, hdz, hd = 0, 0, 1
  if hc > 0 then
    hdx = hx / hc - x
    hdz = hz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  end
  local pdx = bird_px - x
  local pdz = bird_pz - z
  local pd = math.sqrt(pdx * pdx + pdz * pdz)
  local threat = 0
  if pd < 6 and bird_pspeed > 4.5 then threat = 1 end
  local alert = clamp(1 - pd / 10, 0, 1) * clamp(bird_pspeed / 4, 0, 1)
  local night_close = 0
  if night == 1 and #order > 0 then
    local no = order[1]
    local nd = math.sqrt(odist[no])
    if nd < 5 then night_close = 1 end
  end

  -- nearest active carrot (plant obs 40..43)
  local near_plant = 0
  local pldx, pldz, pld = 0, 0, 24
  local best_c = 99999
  local near_c = 0
  for i = 1, CARROT_COUNT do
    if bird_carrot_cd[i] <= 0 then
      local dx = bird_cx[i] - x
      local dz = bird_cz[i] - z
      local d2 = dx * dx + dz * dz
      if d2 < best_c then
        best_c = d2
        pldx = dx
        pldz = dz
        pld = math.sqrt(d2)
      end
      if bird_hunger[s] < 0.80 and d2 <= 1.6 * 1.6 then near_c = 1 end
    end
  end
  if best_c >= 99999 then pldx = 0 pldz = 0 pld = 24 end
  near_plant = near_c

  local nearest_d = 999
  if #order > 0 then nearest_d = math.sqrt(odist[order[1]]) end
  local water_t = bird_water_t[s]
  local panic = clamp(bird_panic[s] / 5.0, 0, 1)
  local panic_flag = 0
  if bird_panic[s] > 0.05 then panic_flag = 1 end
  local player_close = clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = 0
  if nearest_d < 999 then space_press = clamp((2.0 - nearest_d) / 2.0, 0, 1) end
  local water_sleep_risk = 0
  if in_water == 1 then water_sleep_risk = night end
  local shx, shz, shd = 0, 0, 0
  if in_water == 1 then
    shx = sx * 16 / 24
    shz = sz * 16 / 24
    shd = sd * 16 / 24
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, bird_hunger[s]) ch = ch + 1
  ai.observe(s, ch, alert) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, in_water) ch = ch + 1
  ai.observe(s, ch, shallow) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, clamp(bird_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep) ch = ch + 1
  for k = 1, 2 do
    local o = order[k]
    if o ~= nil then
      local dx = bird_x[o] - x
      local dz = bird_z[o] - z
      local d = math.sqrt(dx * dx + dz * dz)
      ai.observe(s, ch, clamp(dx / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, clamp(dz / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, clamp(d / 16, 0, 1)) ch = ch + 1
    else
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 1) ch = ch + 1
    end
  end
  ai.observe(s, ch, clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, close_n / 5) ch = ch + 1
  ai.observe(s, ch, mid_n / 5) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  if in_water == 1 then
    ai.observe(s, ch, clamp(sdx, -1, 1)) ch = ch + 1
    ai.observe(s, ch, clamp(sdz, -1, 1)) ch = ch + 1
    ai.observe(s, ch, clamp(sdist, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
  end
  ai.observe(s, ch, alert) ch = ch + 1
  ai.observe(s, ch, clamp(pdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(bird_pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  local o3 = order[3]
  if o3 ~= nil then
    local dx = bird_x[o3] - x
    local dz = bird_z[o3] - z
    local d = math.sqrt(dx * dx + dz * dz)
    ai.observe(s, ch, clamp(dx / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, clamp(dz / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, clamp(d / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 1) ch = ch + 1
  end
  ai.observe(s, ch, bird_pecking[s]) ch = ch + 1
  ai.observe(s, ch, bird_sprinting[s]) ch = ch + 1
  ai.observe(s, ch, bird_resting[s]) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  ai.observe(s, ch, clamp(pldx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pldz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, clamp(pld / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  local cycle = math.floor(bird_time / 5.0 + s * 0.7)
  local move_urge = ((cycle % 3) == 0) and 1 or 0
  local look_cue = math.sin(bird_time * 0.9 + s * 2.1)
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
  bird_ep = bird_ep + 1
  random.seed(300 + bird_ep)
  bird_tod = (bird_ep * 5) % 24
  bird_time = 0
  bird_px = 60
  bird_pz = 60
  bird_pspeed = 4
  bird_attack_t = 4.0 + ((bird_ep * 31) % 25) * 0.1
  bird_carrot_spawn = 0
  local start_mode = bird_ep % 4
  local scx = 60
  local scz = 60
  if start_mode == 1 then
    scx = 32
    scz = 88
  elseif start_mode == 2 then
    scx = 102
    scz = 18
  elseif start_mode == 3 then
    scx = 84
    scz = 40
  end
  if bird_ep % 2 == 0 then
    bird_px = scx + 3.2
    bird_pz = scz + 3.2
  end
  bird_start_x = scx
  bird_start_z = scz
  local spread = 1.5 + ((bird_ep * 37) % 100) * 0.09
  for _, s in ipairs(BIRD_SLOTS) do
    local a = (s - 13) * 1.1 + bird_ep * 0.6
    bird_x[s] = scx + math.sin(a * 57.2958) * spread
    bird_z[s] = scz + math.cos(a * 57.2958) * spread
    if bird_x[s] < WMIN + 1 then bird_x[s] = WMIN + 1 elseif bird_x[s] > WMAX - 1 then bird_x[s] = WMAX - 1 end
    if bird_z[s] < WMIN + 1 then bird_z[s] = WMIN + 1 elseif bird_z[s] > WMAX - 1 then bird_z[s] = WMAX - 1 end
    bird_hunger[s] = 0.18 + h2(s * 5 + bird_ep * 11, 71) * 0.72
    bird_spd[s] = 0
    bird_pecking[s] = 0
    bird_sprinting[s] = 0
    bird_resting[s] = 0
    bird_water_t[s] = 0
    bird_panic[s] = 0
    bird_prev_fd[s] = 99
    bird_prev_sd[s] = 99
    bird_prev_x[s] = bird_x[s]
    bird_prev_cd[s] = 99
    bird_starved[s] = 0
    bird_eat_t[s] = 0
    bird_eat_i[s] = 0
    bird_anchor_x[s] = bird_x[s]
    bird_anchor_z[s] = bird_z[s]
    bird_anchor_t[s] = 0
    bird_turn_acc[s] = 0
    bird_heading[s] = 999
    entity.place(s, bird_x[s], bird_z[s], 0)
    ai.model_reset(s)
  end
  bird_carrot_cd = {}
  for i = 1, CARROT_COUNT do
    bird_carrot_cd[i] = 0
    reset_carrot(i)
  end
end

function start()
  bird_ep = -1
  bird_x = {}
  bird_z = {}
  bird_hunger = {}
  bird_spd = {}
  bird_pecking = {}
  bird_sprinting = {}
  bird_resting = {}
  bird_water_t = {}
  bird_panic = {}
  bird_prev_fd = {}
  bird_prev_sd = {}
  bird_prev_x = {}
  bird_prev_cd = {}
  bird_starved = {}
  bird_eat_t = {}
  bird_eat_i = {}
  bird_anchor_x = {}
  bird_anchor_z = {}
  bird_anchor_t = {}
  bird_turn_acc = {}
  bird_heading = {}
  bird_cx = {}
  bird_cz = {}

  ai.rule(0, 0.8, "Peck grass")
  ai.rule(1, 0.8, "Flock together")
  ai.rule(2, 1.5, "Keep distance from player")
  ai.rule(3, -3.0, "Avoid deep water")
  ai.rule(4, 0.25, "Active in daytime")
  ai.rule(5, -1.0, "Rest in daytime")
  ai.rule(6, 1.2, "Rest together at night")
  ai.rule(7, 0.3, "Approach flock")
  ai.rule(8, 1.2, "Seek food when hungry (east if none)")
  ai.rule(9, -18.0, "Do not starve")
  ai.rule(10, -14.0, "Do not linger or rest in water")
  ai.rule(11, -6.0, "Give flock mates space")
  ai.rule(12, 2.0, "Panic together away from player")
  ai.rule(13, -1.5, "Stay out of water")
  ai.rule(14, 12.0, "Eat wild carrot")
  ai.rule(15, -8.0, "Do not stay put or spin")

  for _, s in ipairs(BIRD_SLOTS) do
    ai.enable(s, 2)
    entity.spawn(s, 60, 60, 0, 8, 8, 1, 0.95, 0.95, 0.85)
  end
  reset_episode()
end

function update(dt)
  dt = 0.1
  if ai.reset_requested() == 1 then
    reset_episode()
    for _, s in ipairs(BIRD_SLOTS) do push_obs(s) end
    return
  end
  bird_tod = bird_tod + dt * 1.2
  if bird_tod >= 24 then bird_tod = bird_tod - 24 end
  bird_time = bird_time + dt
  if bird_ep % 2 == 0 then
    local hx = 0
    local hz = 0
    for _, s in ipairs(BIRD_SLOTS) do
      hx = hx + bird_x[s]
      hz = hz + bird_z[s]
    end
    hx = hx / 4
    hz = hz / 4
    local pdx = hx - bird_px
    local pdz = hz - bird_pz
    local pdd = math.sqrt(pdx * pdx + pdz * pdz)
    if pdd > 2.2 then
      local step = 4.0 * dt
      if step > pdd - 2.2 then step = pdd - 2.2 end
      bird_px = bird_px + pdx / pdd * step
      bird_pz = bird_pz + pdz / pdd * step
    end
    if bird_time % 8 > 6.5 then
      bird_pspeed = 5.5
    else
      bird_pspeed = 4.0
    end
    if bird_px < 6 then bird_px = 6 elseif bird_px > 114 then bird_px = 114 end
    if bird_pz < 6 then bird_pz = 6 elseif bird_pz > 114 then bird_pz = 114 end
  else
    local u = (bird_time * 4 + 12 + (bird_ep % 5) * 16) % 80
    if u <= 40 then bird_px = 20 + u else bird_px = 100 - (u - 40) end
    bird_pz = 60 + math.sin((bird_time * 0.35 + 1.0) * 57.2958) * 8
    bird_pspeed = 4.0
  end
  local night = 0
  if bird_tod >= 19 or bird_tod < 5 then night = 1 end

  for i = 1, CARROT_COUNT do
    if bird_carrot_cd[i] > 0 then
      bird_carrot_cd[i] = bird_carrot_cd[i] - 1
      if bird_carrot_cd[i] <= 0 then
        bird_carrot_cd[i] = 0
        reset_carrot(i)
      end
    end
  end

  for _, s in ipairs(BIRD_SLOTS) do
    if bird_panic[s] > 0 then
      bird_panic[s] = bird_panic[s] - dt
      if bird_panic[s] < 0 then bird_panic[s] = 0 end
    end
  end
  bird_attack_t = bird_attack_t - dt
  if bird_attack_t <= 0 then
    bird_attack_t = 10.0 + ((bird_ep * 17 + math.floor(bird_time * 10)) % 40) * 0.1
    local hurt = BIRD_SLOTS[1]
    local best_d = 999999
    for _, s in ipairs(BIRD_SLOTS) do
      local dx = bird_x[s] - bird_px
      local dz = bird_z[s] - bird_pz
      local d2 = dx * dx + dz * dz
      if d2 < best_d then best_d = d2 hurt = s end
    end
    local hx = bird_x[hurt]
    local hz = bird_z[hurt]
    for _, s in ipairs(BIRD_SLOTS) do
      local dx = bird_x[s] - hx
      local dz = bird_z[s] - hz
      if dx * dx + dz * dz <= 256 then bird_panic[s] = 4.0 end
    end
  end

  for _, s in ipairs(BIRD_SLOTS) do
    local mx = clamp(ai.action(s, 0), -1, 1)
    local mz = clamp(ai.action(s, 1), -1, 1)
    local mag = math.sqrt(mx * mx + mz * mz)
    if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
    local sprint_cmd = clamp(ai.action(s, 2), 0, 1)
    local peck_cmd = ai.action(s, 3)
    local rest_cmd = ai.action(s, 7)
    local panic_on = 0
    if bird_panic[s] > 0.05 then panic_on = 1 end
    local x = bird_x[s]
    local z = bird_z[s]
    water_info(x, z)
    local w = w_type
    local on_grass = 0
    local in_water = 0
    local deep = 0
    if w == 0 then
      on_grass = 1
    elseif w == 2 then
      in_water = 1
      deep = 1
    else
      in_water = 1
    end
    local resting = 0
    if rest_cmd > 0.15 and w == 0 and panic_on == 0 then resting = 1 end
    local pecking = 0
    if peck_cmd > 0.15 and on_grass == 1 and resting == 0 and panic_on == 0 then pecking = 1 end

    -- Timed plant eating (1.1 s); peck action triggers it when in reach.
    local eating = 0
    if bird_eat_t[s] > 0 then
      if panic_on == 1 or w ~= 0 then
        bird_eat_t[s] = 0
      else
        eating = 1
        bird_eat_t[s] = bird_eat_t[s] - 1
        if bird_eat_t[s] <= 0 then
          local ci = bird_eat_i[s]
          if ci >= 1 and ci <= CARROT_COUNT and bird_carrot_cd[ci] <= 0 then
            local before = bird_hunger[s]
            bird_hunger[s] = clamp(bird_hunger[s] + 0.55, 0, 1)
            if before < 0.82 then ai.score(s, 14, 1.0) end
            bird_carrot_cd[ci] = 100
          end
          bird_eat_t[s] = 0
          bird_eat_i[s] = 0
        end
      end
    elseif resting == 0 and panic_on == 0 and on_grass == 1 and peck_cmd > 0.15 and bird_hunger[s] < 0.82 then
      local pick = 0
      local best = 2.56
      for i = 1, CARROT_COUNT do
        if bird_carrot_cd[i] <= 0 then
          local dx = bird_cx[i] - x
          local dz = bird_cz[i] - z
          local d2 = dx * dx + dz * dz
          if d2 <= best then best = d2 pick = i end
        end
      end
      if pick > 0 then
        eating = 1
        bird_eat_t[s] = EAT_TICKS
        bird_eat_i[s] = pick
      end
    end

    local spd = 0
    local moved = 0
    if eating == 0 and resting == 0 and pecking == 0 then
      local eff_sprint = sprint_cmd
      if panic_on == 1 and eff_sprint < 0.85 then eff_sprint = 0.85 end
      spd = 1.45 + eff_sprint * 1.4
      x = x + mx * spd * dt
      z = z + mz * spd * dt
      if x < WMIN then x = WMIN elseif x > WMAX then x = WMAX end
      if z < WMIN then z = WMIN elseif z > WMAX then z = WMAX end
      moved = spd * mag
    end
    water_info(x, z)
    if w_type ~= 0 then
      bird_water_t[s] = bird_water_t[s] + dt
    else
      bird_water_t[s] = 0
    end
    local drain = 0.0009
    if moved > 0.1 and eating == 0 and resting == 0 and pecking == 0 then
      drain = drain + clamp(moved / 2.25, 0, 1) * 0.0060
    end
    if sprint_cmd > 0.05 and eating == 0 and resting == 0 and pecking == 0 then
      drain = drain + sprint_cmd * 0.0070
    end
    if resting == 1 then drain = drain * 0.4 end
    if eating == 0 then bird_hunger[s] = clamp(bird_hunger[s] - drain * dt, 0, 1) end

    if eating == 0 and pecking == 1 then
      -- chickens peck the ground to restore less hunger than a carrot (up to 0.75)
      if bird_hunger[s] < 0.75 then
        local before = bird_hunger[s]
        bird_hunger[s] = clamp(bird_hunger[s] + 0.18 * dt, 0, 0.75)
        if bird_hunger[s] > before then ai.score(s, 0, dt) end
      end
    end

    local head_yaw_cmd = ai.action(s, 8)
    if moved < 0.12 and math.abs(head_yaw_cmd) > 0.15 and resting == 0 then
      ai.score(s, 1, dt * 0.5)
    end
    if bird_hunger[s] <= 0.05 and bird_starved[s] == 0 then
      bird_starved[s] = 1
      ai.score(s, 9, 1.0)
    elseif bird_hunger[s] > 0.25 then
      bird_starved[s] = 0
    end

    local active = 0
    if eating == 0 and resting == 0 and pecking == 0 then active = 1 end
    if active == 1 then
      local mdx = x - bird_anchor_x[s]
      local mdz = z - bird_anchor_z[s]
      local stepx = mx * spd * dt
      local stepz = mz * spd * dt
      local stepd = math.sqrt(stepx * stepx + stepz * stepz)
      if stepd > 0.02 then
        local ang = math.atan2(stepx, stepz)
        if bird_heading[s] ~= 999 then
          local da = ang - bird_heading[s]
          while da > 3.14159 do da = da - 6.28318 end
          while da < -3.14159 do da = da + 6.28318 end
          local aa = math.abs(da)
          bird_turn_acc[s] = bird_turn_acc[s] + da
        end
        bird_heading[s] = ang
      end
      bird_anchor_t[s] = bird_anchor_t[s] + dt
      if bird_anchor_t[s] >= 4.0 then
        local dd = math.sqrt(mdx * mdx + mdz * mdz)
        if dd < 1.2 then ai.score(s, 15, 1.0 - dd / 1.2) end
        local ta = bird_turn_acc[s]
        if ta < 0 then ta = -ta end
        if ta > 4.2 then ai.score(s, 15, clamp((ta - 4.2) / 3.5, 0, 1)) end
        bird_anchor_x[s] = x
        bird_anchor_z[s] = z
        bird_anchor_t[s] = 0
        bird_turn_acc[s] = 0
      end
    else
      bird_anchor_x[s] = x
      bird_anchor_z[s] = z
      bird_anchor_t[s] = 0
      bird_turn_acc[s] = 0
      bird_heading[s] = 999
    end

    bird_spd[s] = moved
    bird_pecking[s] = pecking
    if eating == 1 then bird_pecking[s] = 1 end
    bird_sprinting[s] = 0
    if sprint_cmd > 0.3 then bird_sprinting[s] = 1 end
    bird_resting[s] = resting
    bird_x[s] = x
    bird_z[s] = z
    entity.place(s, x, z, 0)
  end

  for _, s in ipairs(BIRD_SLOTS) do
    local x = bird_x[s]
    local z = bird_z[s]
    water_info(x, z)
    local w = w_type
    local deep = 0
    local in_water = 0
    if w == 2 then
      deep = 1
      in_water = 1
    elseif w == 1 then
      in_water = 1
    end
    local resting = bird_resting[s]
    local sprint_cmd = clamp(ai.action(s, 2), 0, 1)
    local rest_cmd = ai.action(s, 7)
    local peck_cmd = ai.action(s, 3)
    local water_t = bird_water_t[s]
    local panic_on = bird_panic[s] > 0.05
    local nd = 99
    for _, o in ipairs(BIRD_SLOTS) do
      if o ~= s then
        local dx = bird_x[o] - x
        local dz = bird_z[o] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < nd then nd = d end
      end
    end
    local delta_f = bird_prev_fd[s] - nd
    if delta_f > 0.5 then delta_f = 0.5 end
    if delta_f > 0 and nd < 90 and nd > 1.8 then ai.score(s, 7, delta_f) end
    bird_prev_fd[s] = nd

    -- Food seeking: approach nearest carrot when hungry, else drift east.
    local cd = 99
    for i = 1, CARROT_COUNT do
      if bird_carrot_cd[i] <= 0 then
        local dx = bird_cx[i] - x
        local dz = bird_cz[i] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < cd then cd = d end
      end
    end
    if cd > 99 then cd = 99 end
    if night == 0 and bird_hunger[s] < 0.72 then
      local delta_c = bird_prev_cd[s] - cd
      if delta_c > 0.5 then delta_c = 0.5 end
      if cd < 99 and delta_c > 0 then ai.score(s, 8, delta_c) end
      if cd >= 99 then
        local dxp = x - bird_prev_x[s]
        if dxp > 0 then ai.score(s, 8, math.min(dxp, 0.3)) end
      end
    elseif night == 0 and bird_hunger[s] >= 0.85 then
      local delta_c = bird_prev_cd[s] - cd
      if delta_c > 0.5 then delta_c = 0.5 end
      if delta_c > 0 then ai.score(s, 8, -delta_c) end
    end
    bird_prev_cd[s] = cd
    bird_prev_x[s] = x

    if nd < 99 then
      local band = clamp(1 - math.abs(nd - 2.0) / 2.0, 0, 1)
      ai.score(s, 1, dt * band)
      if nd < 1.25 then
        ai.score(s, 11, dt * clamp((1.25 - nd) / 1.25, 0, 1))
      end
    end
    if deep == 1 then ai.score(s, 3, dt) end
    if in_water == 1 and not panic_on then
      ai.score(s, 13, dt)
      local over = clamp((water_t - 1.2) / 3.0, 0, 1)
      if over > 0 then ai.score(s, 10, dt * over) end
      if rest_cmd > 0.15 or peck_cmd > 0.15 then ai.score(s, 10, dt * 2.0) end
    end
    if night == 0 then
      if resting == 1 then
        ai.score(s, 5, dt)
      elseif bird_spd[s] > 0.4 then
        ai.score(s, 4, dt)
      end
    else
      if resting == 1 and nd < 5 then
        ai.score(s, 6, dt * clamp(1 - nd / 5, 0, 1))
      end
    end
    if resting == 1 and nd < 1.25 then
      ai.score(s, 11, dt * clamp((1.25 - nd) / 1.25, 0, 1))
    end
    local pdx = bird_px - x
    local pdz = bird_pz - z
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
      if sprint_cmd > 0.5 and dot_away > 0.2 then
        ai.score(s, 12, dt)
        if nd > 1.15 and nd < 3.0 then ai.score(s, 12, dt * 0.5) end
      end
    elseif (pd < 7 and bird_pspeed > 3.2 and sprint_cmd > 0.3) or pd < 2.8 then
      if dot_away > 0.2 then ai.score(s, 2, dt) end
    end
    push_obs(s)
  end
end
