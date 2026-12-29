api_version(2)
set_mode("2d")

-- Sheep training meadow (2D). Same 59-value observation layout and 8 action
-- channels as scripts/sheep.lua. Sheep are trained separately from pigs:
-- they NEVER roll or wallow in water, leave water right away, and graze/eat
-- plants with their own reward rules (no shallow-water reward).
--
-- HUNGER: obs[1] = hunger/satiety 0..1 where 1 = FULL (100), 0 = starving.
-- Wild carrots +0.60, grazing grass tops up to 0.65.
-- Low hunger seeks plants / heads east (+X); full sheep stay with the flock.
--
-- 8 actions: 0 move_x, 1 move_z, 2 sprint, 3 unused(roll=0), 4 eat, 5 sleep, 6 graze, 7 vocal

WMIN = 6
WMAX = 114
SHEEP_SLOTS = {22, 23, 24, 25}
CARROT_COUNT = 10
EAT_TICKS = 16
SHALLOW_POOLS = {{x=50, z=54, r=14}, {x=84, z=76, r=10}}
DEEP_LAKES = {{x=30, z=88, r=9}, {x=90, z=34, r=9}}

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

function calc_shore_dir(x, z)
  ssh_x = 0
  ssh_z = 0
  ssh_d = 0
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
        ssh_x = ex - x
        ssh_z = ez - z
        ssh_d = rem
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
        ssh_x = ex - x
        ssh_z = ez - z
        ssh_d = rem
      end
    end
  end
end

function reset_carrot(i)
  sheep_carrot_spawn = sheep_carrot_spawn + 1
  local n = i * 19 + sh_ep * 41 + sheep_carrot_spawn * 139
  for _ = 1, 14 do
    local ang = h2(n, 13) * 360
    local rad = 5 + h2(n, 31) * 20
    local cx = sheep_start_x + math.sin(ang) * rad
    local cz = sheep_start_z + math.cos(ang) * rad
    if cx < WMIN + 2 then cx = WMIN + 2 elseif cx > WMAX - 2 then cx = WMAX - 2 end
    if cz < WMIN + 2 then cz = WMIN + 2 elseif cz > WMAX - 2 then cz = WMAX - 2 end
    local ok = 1
    if water_at(cx, cz) ~= 0 then ok = 0 end
    if sheep_carrot_spawn > 12 then
      for _, s in ipairs(SHEEP_SLOTS) do
        local dx = sh_x[s] - cx
        local dz = sh_z[s] - cz
        if dx * dx + dz * dz < 4 then ok = 0 end
      end
    end
    if ok == 1 then
      sh_cx[i] = cx
      sh_cz[i] = cz
      return
    end
    n = n + 13
  end
  sh_cx[i] = 60.5
  sh_cz[i] = 60.5
end

function push_obs(s)
  local x = sh_x[s]
  local z = sh_z[s]
  local w = water_at(x, z)
  local on_grass = 1
  if w ~= 0 then on_grass = 0 end
  local tod = sh_tod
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
    if sh_carrot_cd[i] <= 0 then
      local dx = sh_cx[i] - x
      local dz = sh_cz[i] - z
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
  local hx, hz, hc = 0, 0, 0
  local ndx, ndz, nd = 0, 0, 1
  local close_n, mid_n, crowd_n = 0, 0, 0
  for _, o in ipairs(SHEEP_SLOTS) do
    if o ~= s then
      local ox = sh_x[o]
      local oz = sh_z[o]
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
  local pdx = sheep_px - x
  local pdz = sheep_pz - z
  local pd = math.sqrt(pdx * pdx + pdz * pdz)
  local threat = 0
  if pd < 6 and sheep_pspeed > 4.5 then threat = 1 end
  local near_carrot = 0
  if sh_hunger[s] < 0.80 then
    for i = 1, CARROT_COUNT do
      if sh_carrot_cd[i] <= 0 then
        local dx = sh_cx[i] - x
        local dz = sh_cz[i] - z
        if dx * dx + dz * dz <= 1.6 * 1.6 then near_carrot = 1 break end
      end
    end
  end
  local water_t = sh_water_t[s]
  local panic = clamp(sh_panic[s] / 5.0, 0, 1)
  local panic_flag = 0
  if sh_panic[s] > 0.05 then panic_flag = 1 end
  local player_close = clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = 0
  if hc > 0 then space_press = clamp((2.0 - nd) / 2.0, 0, 1) end
  local water_sleep_risk = 0
  if w ~= 0 then water_sleep_risk = math.max(sleepy, night) end
  local shx, shz, shd = 0, 0, 0
  if w ~= 0 then
    calc_shore_dir(x, z)
    shx = ssh_x / 24
    shz = ssh_z / 24
    shd = ssh_d / 24
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, sh_hunger[s]) ch = ch + 1
  ai.observe(s, ch, sleepy) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, 1 - on_grass) ch = ch + 1
  ai.observe(s, ch, shallow_here) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, clamp(sh_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep_here) ch = ch + 1
  for k = 1, 4 do
    local i = csel[k]
    if i ~= nil then
      local dx = sh_cx[i] - x
      local dz = sh_cz[i] - z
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
  -- 24..26 unused shallow-water vector (same layout as pig)
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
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
  ai.observe(s, ch, clamp(sheep_pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, sh_sleeping[s]) ch = ch + 1
  local nc = 0
  if night == 1 and hc > 0 and nd < 5 then nc = 1 end
  ai.observe(s, ch, nc) ch = ch + 1
  if near_carrot == 1 and sh_hunger[s] > 0.35 then near_carrot = 0 end
  ai.observe(s, ch, near_carrot) ch = ch + 1
  local cycle = math.floor(sheep_time / 5.0 + s * 0.7)
  local move_urge = ((cycle % 3) == 0) and 1 or 0
  local look_cue = math.sin(sheep_time * 0.9 + s * 2.1)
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
  ai.observe(s, ch, shx) ch = ch + 1
  ai.observe(s, ch, shz) ch = ch + 1
  ai.observe(s, ch, shd)
end

function reset_episode()
  sh_ep = sh_ep + 1
  random.seed(700 + sh_ep)
  sh_tod = (sh_ep * 5) % 24
  sheep_time = 0
  sheep_px = 60
  sheep_pz = 60
  sheep_pspeed = 4
  sheep_carrot_spawn = 0
  sheep_attack_t = 4.0 + ((sh_ep * 29) % 30) * 0.1
  local start_mode = sh_ep % 4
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
  if sh_ep % 2 == 0 then
    sheep_px = scx + 3.5
    sheep_pz = scz + 3.5
  end
  sheep_start_x = scx
  sheep_start_z = scz
  local spread = 1.5 + ((sh_ep * 37) % 100) * 0.09
  for _, s in ipairs(SHEEP_SLOTS) do
    local a = (s - 22) * 1.5708 + sh_ep * 0.7
    sh_x[s] = scx + math.sin(a * 57.2958) * spread
    sh_z[s] = scz + math.cos(a * 57.2958) * spread
    if sh_x[s] < WMIN + 1 then sh_x[s] = WMIN + 1 elseif sh_x[s] > WMAX - 1 then sh_x[s] = WMAX - 1 end
    if sh_z[s] < WMIN + 1 then sh_z[s] = WMIN + 1 elseif sh_z[s] > WMAX - 1 then sh_z[s] = WMAX - 1 end
    sh_hunger[s] = 0.18 + h2(s * 7 + sh_ep * 13, 97) * 0.72
    sh_spd[s] = 0
    sh_sleeping[s] = 0
    sh_water_t[s] = 0
    sh_panic[s] = 0
    sh_prev_cd[s] = 99
    sh_prev_x[s] = sh_x[s]
    sh_prev_hd[s] = 99
    sh_prev_inwater[s] = 0
    sh_starved[s] = 0
    sh_eat_t[s] = 0
    sh_eat_i[s] = 0
    sh_anchor_x[s] = sh_x[s]
    sh_anchor_z[s] = sh_z[s]
    sh_anchor_t[s] = 0
    sh_turn_acc[s] = 0
    sh_heading[s] = 999
    entity.place(s, sh_x[s], sh_z[s], 0)
    ai.model_reset(s)
  end
  sh_carrot_cd = {}
  for i = 1, CARROT_COUNT do
    sh_carrot_cd[i] = 0
    reset_carrot(i)
  end
end

function start()
  sh_ep = -1
  sh_x = {}
  sh_z = {}
  sh_hunger = {}
  sh_spd = {}
  sh_sleeping = {}
  sh_water_t = {}
  sh_panic = {}
  sh_prev_cd = {}
  sh_prev_x = {}
  sh_prev_hd = {}
  sh_prev_inwater = {}
  sh_starved = {}
  sh_eat_t = {}
  sh_eat_i = {}
  sh_anchor_x = {}
  sh_anchor_z = {}
  sh_anchor_t = {}
  sh_turn_acc = {}
  sh_heading = {}
  sh_cx = {}
  sh_cz = {}

  ai.rule(0, 12.0, "Eat wild carrot")
  ai.rule(1, 0.15, "Graze grass")
  ai.rule(2, 0.35, "Stay with flock")
  ai.rule(3, 4.0, "Sleep together at night")
  ai.rule(4, -8.0, "Sleep in daytime")
  ai.rule(5, 0.15, "Active in daytime")
  ai.rule(6, 1.0, "Keep distance from player")
  ai.rule(7, -3.0, "Avoid deep water")
  ai.rule(8, -18.0, "Do not starve")
  ai.rule(9, 1.2, "Seek food when hungry (east if none)")
  ai.rule(10, 0.4, "Approach flock centre")
  ai.rule(11, 2.0, "Panic together away from player")
  ai.rule(12, -6.0, "Give flock mates space")
  ai.rule(13, -8.0, "Do not stay put or spin")
  ai.rule(14, -12.0, "Do not linger or sleep in water")
  ai.rule(15, -2.0, "Do not chase plants when full")

  for _, s in ipairs(SHEEP_SLOTS) do
    ai.enable(s, 2)
    entity.spawn(s, 60, 60, 0, 10, 8, 1, 0.95, 0.95, 0.90)
  end
  reset_episode()
end

function update(dt)
  dt = 0.1
  if ai.reset_requested() == 1 then
    reset_episode()
    for _, s in ipairs(SHEEP_SLOTS) do push_obs(s) end
    return
  end
  sh_tod = sh_tod + dt * 1.2
  if sh_tod >= 24 then sh_tod = sh_tod - 24 end
  sheep_time = sheep_time + dt
  if sh_ep % 2 == 0 then
    local hx = 0
    local hz = 0
    for _, s in ipairs(SHEEP_SLOTS) do
      hx = hx + sh_x[s]
      hz = hz + sh_z[s]
    end
    hx = hx / 4
    hz = hz / 4
    local pdx = hx - sheep_px
    local pdz = hz - sheep_pz
    local pdd = math.sqrt(pdx * pdx + pdz * pdz)
    if pdd > 2.4 then
      local step = 4.0 * dt
      if step > pdd - 2.4 then step = pdd - 2.4 end
      sheep_px = sheep_px + pdx / pdd * step
      sheep_pz = sheep_pz + pdz / pdd * step
    end
    if sheep_time % 8 > 6.5 then
      sheep_pspeed = 5.5
    else
      sheep_pspeed = 4.0
    end
    if sheep_px < 6 then sheep_px = 6 elseif sheep_px > 114 then sheep_px = 114 end
    if sheep_pz < 6 then sheep_pz = 6 elseif sheep_pz > 114 then sheep_pz = 114 end
  else
    local u = (sheep_time * 4 + 20 + (sh_ep % 5) * 16) % 80
    if u <= 40 then sheep_px = 20 + u else sheep_px = 100 - (u - 40) end
    sheep_pz = 60 + math.sin(sheep_time * 0.35 * 57.2958) * 8
    sheep_pspeed = 4.0
  end
  local night = 0
  if sh_tod >= 19 or sh_tod < 5 then night = 1 end
  for i = 1, CARROT_COUNT do
    if sh_carrot_cd[i] > 0 then
      sh_carrot_cd[i] = sh_carrot_cd[i] - 1
      if sh_carrot_cd[i] <= 0 then
        sh_carrot_cd[i] = 0
        reset_carrot(i)
      end
    end
  end

  for _, s in ipairs(SHEEP_SLOTS) do
    if sh_panic[s] > 0 then
      sh_panic[s] = sh_panic[s] - dt
      if sh_panic[s] < 0 then sh_panic[s] = 0 end
    end
  end
  sheep_attack_t = sheep_attack_t - dt
  if sheep_attack_t <= 0 then
    sheep_attack_t = 10.0 + ((sh_ep * 13 + math.floor(sheep_time * 10)) % 40) * 0.1
    local hurt = SHEEP_SLOTS[1]
    local best_d = 999999
    for _, s in ipairs(SHEEP_SLOTS) do
      local dx = sh_x[s] - sheep_px
      local dz = sh_z[s] - sheep_pz
      local d2 = dx * dx + dz * dz
      if d2 < best_d then best_d = d2 hurt = s end
    end
    local hx = sh_x[hurt]
    local hz = sh_z[hurt]
    for _, s in ipairs(SHEEP_SLOTS) do
      local dx = sh_x[s] - hx
      local dz = sh_z[s] - hz
      if dx * dx + dz * dz <= 256 then sh_panic[s] = 4.0 end
    end
  end

  for _, s in ipairs(SHEEP_SLOTS) do
    local mx = clamp(ai.action(s, 0), -1, 1)
    local mz = clamp(ai.action(s, 1), -1, 1)
    local mag = math.sqrt(mx * mx + mz * mz)
    if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
    local sprint = clamp(ai.action(s, 2), 0, 1)
    local eat_cmd = ai.action(s, 4)
    local sleep_cmd = ai.action(s, 5)
    local graze_cmd = ai.action(s, 6)
    local panic_on = 0
    if sh_panic[s] > 0.05 then panic_on = 1 end

    local x = sh_x[s]
    local z = sh_z[s]
    local w = water_at(x, z)
    local sleeping = 0
    if sleep_cmd > 0.30 and w == 0 and panic_on == 0 then sleeping = 1 end

    local eating = 0
    if sh_eat_t[s] > 0 then
      if panic_on == 1 or w ~= 0 then
        sh_eat_t[s] = 0
      else
        eating = 1
        sh_eat_t[s] = sh_eat_t[s] - 1
        if sh_eat_t[s] <= 0 then
          local ci = sh_eat_i[s]
          if ci >= 1 and ci <= CARROT_COUNT and sh_carrot_cd[ci] <= 0 then
            local before = sh_hunger[s]
            sh_hunger[s] = clamp(sh_hunger[s] + 0.60, 0, 1)
            if before < 0.80 then ai.score(s, 0, 1.0) end
            sh_carrot_cd[ci] = 100
          end
          sh_eat_t[s] = 0
          sh_eat_i[s] = 0
        end
      end
    elseif sleeping == 0 and panic_on == 0 and w == 0 and eat_cmd > 0.15 and sh_hunger[s] < 0.80 then
      local pick = 0
      local best = 2.56
      for i = 1, CARROT_COUNT do
        if sh_carrot_cd[i] <= 0 then
          local dx = sh_cx[i] - x
          local dz = sh_cz[i] - z
          local d2 = dx * dx + dz * dz
          if d2 <= best then best = d2 pick = i end
        end
      end
      if pick > 0 then
        eating = 1
        sh_eat_t[s] = EAT_TICKS
        sh_eat_i[s] = pick
      end
    end

    local spd = 0
    local moved = 0
    if eating == 0 and sleeping == 0 then
      local eff_sprint = sprint
      if panic_on == 1 and eff_sprint < 0.85 then eff_sprint = 0.85 end
      spd = 1.3 + eff_sprint * 1.3
      x = x + mx * spd * dt
      z = z + mz * spd * dt
      if x < WMIN then x = WMIN elseif x > WMAX then x = WMAX end
      if z < WMIN then z = WMIN elseif z > WMAX then z = WMAX end
      moved = spd * mag
    end
    local w_new = water_at(x, z)
    if w_new ~= 0 then
      sh_water_t[s] = sh_water_t[s] + dt
    else
      sh_water_t[s] = 0
    end
    local burn = 0.0007
    if moved > 0.1 and eating == 0 and sleeping == 0 then
      burn = burn + clamp(moved / 2.05, 0, 1) * 0.0050
    end
    if sprint > 0.05 and eating == 0 and sleeping == 0 then
      burn = burn + sprint * 0.0060
    end
    if sleeping == 1 then burn = burn * 0.4 end
    if eating == 0 then sh_hunger[s] = clamp(sh_hunger[s] - burn * dt, 0, 1) end
    sh_spd[s] = moved

    local head_yaw_cmd = ai.action(s, 8)
    if moved < 0.12 and math.abs(head_yaw_cmd) > 0.15 and sleeping == 0 then
      ai.score(s, 2, dt * 0.5)
    end

    if eating == 0 and sleeping == 0 and panic_on == 0 and graze_cmd > 0.15 and w == 0 and moved < 0.5 and sh_hunger[s] < 0.65 then
      local before = sh_hunger[s]
      sh_hunger[s] = clamp(sh_hunger[s] + 0.0016 * dt, 0, 0.65)
      if sh_hunger[s] > before then ai.score(s, 1, dt) end
    end

    if sh_hunger[s] <= 0.05 and sh_starved[s] == 0 then
      sh_starved[s] = 1
      ai.score(s, 8, 1.0)
    elseif sh_hunger[s] > 0.25 then
      sh_starved[s] = 0
    end

    local active = 0
    if sleeping == 0 and eating == 0 and graze_cmd <= 0.15 then active = 1 end
    if active == 1 then
      local mdx = x - sh_anchor_x[s]
      local mdz = z - sh_anchor_z[s]
      local stepx = mx * spd * dt
      local stepz = mz * spd * dt
      local stepd = math.sqrt(stepx * stepx + stepz * stepz)
      if stepd > 0.02 then
        local ang = math.atan2(stepx, stepz)
        if sh_heading[s] ~= 999 then
          local da = ang - sh_heading[s]
          while da > 3.14159 do da = da - 6.28318 end
          while da < -3.14159 do da = da + 6.28318 end
          local aa = math.abs(da)
          sh_turn_acc[s] = sh_turn_acc[s] + da
        end
        sh_heading[s] = ang
      end
      sh_anchor_t[s] = sh_anchor_t[s] + dt
      if sh_anchor_t[s] >= 4.0 then
        local dd = math.sqrt(mdx * mdx + mdz * mdz)
        if dd < 1.2 then ai.score(s, 13, 1.0 - dd / 1.2) end
        local ta = sh_turn_acc[s]
        if ta < 0 then ta = -ta end
        if ta > 4.2 then ai.score(s, 13, clamp((ta - 4.2) / 3.5, 0, 1)) end
        sh_anchor_x[s] = x
        sh_anchor_z[s] = z
        sh_anchor_t[s] = 0
        sh_turn_acc[s] = 0
      end
    else
      sh_anchor_x[s] = x
      sh_anchor_z[s] = z
      sh_anchor_t[s] = 0
      sh_turn_acc[s] = 0
      sh_heading[s] = 999
    end

    sh_sleeping[s] = sleeping
    sh_x[s] = x
    sh_z[s] = z
    entity.place(s, x, z, 0)
  end

  for _, s in ipairs(SHEEP_SLOTS) do
    local x = sh_x[s]
    local z = sh_z[s]
    local w = water_at(x, z)
    local deep = 0
    local in_water = 0
    if w == 2 then
      deep = 1
      in_water = 1
    elseif w == 1 then
      in_water = 1
    end
    local sleeping = sh_sleeping[s]
    local sprint = clamp(ai.action(s, 2), 0, 1)
    local sleep_cmd = ai.action(s, 5)
    local water_t = sh_water_t[s]
    local panic_on = sh_panic[s] > 0.05

    local nd = 99
    local hx, hz, hc = 0, 0, 0
    for _, o in ipairs(SHEEP_SLOTS) do
      if o ~= s then
        local dx = sh_x[o] - x
        local dz = sh_z[o] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < nd then nd = d end
        hx = hx + sh_x[o]
        hz = hz + sh_z[o]
        hc = hc + 1
      end
    end
    local ripple_nd = 0
    if hc > 0 then
      local hdx = hx / hc - x
      local hdz = hz / hc - z
      ripple_nd = math.sqrt(hdx * hdx + hdz * hdz)
    end
    local delta_hd = sh_prev_hd[s] - ripple_nd
    if delta_hd > 0.5 then delta_hd = 0.5 end
    if delta_hd > 0 and ripple_nd > 2.0 and sleeping == 0 then ai.score(s, 10, delta_hd) end
    sh_prev_hd[s] = ripple_nd

    local cd = 99
    for i = 1, CARROT_COUNT do
      if sh_carrot_cd[i] <= 0 then
        local dx = sh_cx[i] - x
        local dz = sh_cz[i] - z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < cd then cd = d end
      end
    end
    if cd > 99 then cd = 99 end
    local delta_c = sh_prev_cd[s] - cd
    if delta_c > 0.5 then delta_c = 0.5 end
    if night == 0 and sh_hunger[s] < 0.72 then
      if cd < 99 and delta_c > 0 then ai.score(s, 9, delta_c) end
      if cd >= 99 then
        local dxp = x - sh_prev_x[s]
        if dxp > 0 then ai.score(s, 9, math.min(dxp, 0.3)) end
      end
    elseif night == 0 and sh_hunger[s] >= 0.85 then
      if delta_c > 0 then ai.score(s, 15, delta_c) end
    end
    sh_prev_cd[s] = cd
    sh_prev_x[s] = x

    if nd < 99 then
      local band = clamp(1 - math.abs(nd - 2.2) / 2.2, 0, 1)
      ai.score(s, 2, dt * band)
      if nd < 1.45 then
        ai.score(s, 12, dt * clamp((1.45 - nd) / 1.45, 0, 1))
      end
    end
    if night == 1 then
      if sleeping == 1 then
        local cl = 0
        if nd < 5 then cl = clamp(1 - nd / 5, 0, 1) end
        ai.score(s, 3, dt * (0.3 + 0.7 * cl))
      end
    else
      if sleeping == 1 then ai.score(s, 4, dt) end
      if sleeping == 0 and sh_spd[s] > 0.4 then ai.score(s, 5, dt) end
    end
    if deep == 1 then ai.score(s, 7, dt) end
    if in_water == 1 and not panic_on then
      ai.score(s, 14, dt)
      local over = clamp((water_t - 1.0) / 2.5, 0, 1)
      if over > 0 then ai.score(s, 14, dt * over) end
      if sleep_cmd > 0.15 then ai.score(s, 14, dt * 2.0) end
    end

    local pdx = sheep_px - x
    local pdz = sheep_pz - z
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
        ai.score(s, 11, dt)
        if nd > 1.3 and nd < 3.2 then ai.score(s, 11, dt * 0.5) end
      end
    elseif (pd < 7 and sheep_pspeed > 3.2 and sprint > 0.3) or pd < 2.9 then
      if dot_away > 0.2 then ai.score(s, 6, dt) end
    end
    push_obs(s)
  end
end
