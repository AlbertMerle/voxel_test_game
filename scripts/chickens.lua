-- Chickens driven by Pinecone AI (.pcnn model slot 1). Every chicken shares the
-- one loaded 505,440-parameter model; each slot keeps its own recurrent state.
-- The 59 observations (chicken_brain.pcnn) and 8 action channels match
-- scripts/training/train_chicken_ai.lua.
-- obs[1] is hunger/satiety 0..1 where 1 = FULL (100); obs[40..42] are the
-- nearest edible plant vector and obs[43] is the near-plant flag.
-- The peck action eats an edible plant over a timed 1.1 s peck animation
-- (grass rustle sounds, plant removed, hunger +0.55). Grass pecking tops up to
-- 0.65. Steering is smoothed, turn-limited and anti-linger.

chk_hp = 0
chk_ai_ready = false
chk_ai_time = 0
chk_ai_t = {}
chk_hunger = {}
chk_yaw = {}
chk_pecking = {}
chk_sprinting = {}
chk_resting = {}
chk_spd = {}
chk_px = {}
chk_pz = {}
chk_stuck = {}
chk_slide_t = {}
chk_slide_sign = {}
chk_snd = {}
chk_vocal_cd = {}
chk_flap_cd = {}
chk_peck_snd = {}
chk_water_t = {}
chk_panic_t = {}
chk_shore_x = {}
chk_shore_z = {}
chk_shore_d = {}
chk_sdx = 0
chk_sdz = 0
chk_sd = 0
chk_wbx = 0
chk_wbz = 0
chk_wbd = 24
chk_eat_t = {}
chk_eat_x = {}
chk_eat_y = {}
chk_eat_z = {}
chk_eat_snd_t = {}
chk_plant_x = {}
chk_plant_y = {}
chk_plant_z = {}
chk_plant_pid = {}
chk_steer_x = {}
chk_steer_z = {}
chk_linger_x = {}
chk_linger_z = {}
chk_linger_t = {}

for s = 13, 18 do
  chk_ai_t[s] = 0
  chk_hunger[s] = 0.7
  chk_yaw[s] = 0
  chk_pecking[s] = 0
  chk_sprinting[s] = 0
  chk_resting[s] = 0
  chk_spd[s] = 0
  chk_px[s] = 0
  chk_pz[s] = 0
  chk_stuck[s] = 0
  chk_slide_t[s] = 0
  chk_slide_sign[s] = 1
  chk_snd[s] = 3
  chk_vocal_cd[s] = 0
  chk_flap_cd[s] = 0
  chk_peck_snd[s] = 0
  chk_water_t[s] = 0
  chk_panic_t[s] = 0
  chk_shore_x[s] = 0
  chk_shore_z[s] = 0
  chk_shore_d[s] = 0
  chk_eat_t[s] = 0
  chk_eat_x[s] = 0
  chk_eat_y[s] = 0
  chk_eat_z[s] = 0
  chk_eat_snd_t[s] = 0
  chk_plant_x[s] = 0
  chk_plant_y[s] = 0
  chk_plant_z[s] = 0
  chk_plant_pid[s] = PLANT_NONE
  chk_steer_x[s] = 0
  chk_steer_z[s] = 0
  chk_linger_x[s] = 0
  chk_linger_z[s] = 0
  chk_linger_t[s] = 0
end

function chk_clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function chk_wrap_deg(a)
  a = a % 360
  if a < 0 then a = a + 360 end
  return a
end

function chk_turn_toward(cur, target, max_step)
  local diff = ((target - cur + 540) % 360) - 180
  if diff > max_step then diff = max_step
  elseif diff < -max_step then diff = -max_step end
  return chk_wrap_deg(cur + diff)
end

function chicken_ai_boot()
  if chk_ai_ready then return end
  chk_ai_ready = true
  for s = 13, 18 do
    ai.enable(s, 2)
    ai.model(s, 1)
    ai.model_reset(s)
  end
end

function chk_scan_area(x, y, z, bx, by, bz, in_water)
  local best_w = 999999
  local wbgx = 0
  local wbgz = 0
  local wb_found = 0
  local best_s = 999999
  local bsx = 0
  local bsz = 0
  local bs_found = 0
  local r = 7
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 4 then
        local above = voxel.get(tx, top + 1, tz)
        local dx = tx + 0.5 - x
        local dz = tz + 0.5 - z
        local d2 = dx * dx + dz * dz
        if above == 6 then
          if d2 < best_w then
            best_w = d2
            wbgx = dx
            wbgz = dz
            wb_found = 1
          end
        elseif above == 0 then
          local tb = voxel.get(tx, top, tz)
          if tb ~= 0 and tb ~= 6 and in_water == 1 then
            if math.abs((top + 1) - y) <= 5 and d2 < best_s then
              best_s = d2
              bsx = dx
              bsz = dz
              bs_found = 1
            end
          end
        end
      end
    end
  end
  if wb_found == 1 then
    chk_wbx = wbgx
    chk_wbz = wbgz
    chk_wbd = math.sqrt(best_w)
  else
    chk_wbx = 0
    chk_wbz = 0
    chk_wbd = 24
  end
  if in_water == 1 and bs_found == 1 then
    chk_sdx = bsx
    chk_sdz = bsz
    chk_sd = math.sqrt(best_s)
  else
    chk_sdx = 0
    chk_sdz = 0
    chk_sd = 0
  end
end

function chicken_ai_observe(s)
  local x = entity.get(s, 0)
  local y = entity.get(s, 1)
  local z = entity.get(s, 2)
  local bx = math.floor(x)
  local by = math.floor(y + 0.1)
  local bz = math.floor(z)
  if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
  local cur_b = voxel.get(bx, by, bz)
  local above_b = voxel.get(bx, by + 1, bz)
  local below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
  local in_water = 0
  if cur_b == 6 or above_b == 6 then in_water = 1 end
  local shallow = 0
  local deep = 0
  if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
    shallow = 1
  elseif in_water == 1 then
    deep = 1
  end
  local on_grass = 1 - in_water
  chk_scan_area(x, y, z, bx, by, bz, in_water)
  chk_shore_x[s] = chk_sdx
  chk_shore_z[s] = chk_sdz
  chk_shore_d[s] = chk_sd

  plant_find_near("chicken", x, y, z, 32)
  local cn = plant_n
  if cn > 0 then
    chk_plant_x[s] = plant_nx[1]
    chk_plant_y[s] = plant_ny[1]
    chk_plant_z[s] = plant_nz[1]
    chk_plant_pid[s] = plant_npid[1]
  else
    chk_plant_x[s] = 0
    chk_plant_y[s] = 0
    chk_plant_z[s] = 0
    chk_plant_pid[s] = PLANT_NONE
  end
  local near_plant = 0
  if cn > 0 and plant_nd[1] <= 2.56 and chk_hunger[s] < 0.80 then near_plant = 1 end

  local d1 = 999
  local d2 = 999
  local d3 = 999
  local x1 = 0
  local z1 = 0
  local x2 = 0
  local z2 = 0
  local x3 = 0
  local z3 = 0
  local hcx = 0
  local hcz = 0
  local hc = 0
  local close_n = 0
  local mid_n = 0
  local crowd_n = 0
  for o = 13, 18 do
    if o ~= s and entity.alive(o) == 1 then
      local ox = entity.get(o, 0)
      local oz = entity.get(o, 2)
      local dx = ox - x
      local dz = oz - z
      local dd = math.sqrt(dx * dx + dz * dz)
      if dd <= 4 then close_n = close_n + 1 end
      if dd <= 10 then mid_n = mid_n + 1 end
      if dd <= 1.5 then crowd_n = crowd_n + 1 end
      hcx = hcx + ox
      hcz = hcz + oz
      hc = hc + 1
      if dd < d1 then
        d3 = d2 x3 = x2 z3 = z2
        d2 = d1 x2 = x1 z2 = z1
        d1 = dd x1 = dx z1 = dz
      elseif dd < d2 then
        d3 = d2 x3 = x2 z3 = z2
        d2 = dd x2 = dx z2 = dz
      elseif dd < d3 then
        d3 = dd x3 = dx z3 = dz
      end
    end
  end
  local hdx = 0
  local hdz = 0
  local hd = 1
  if hc > 0 then
    hdx = hcx / hc - x
    hdz = hcz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  end

  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)
  local pspeed = player.get(7)
  local pdx = px - x
  local pdz = pz - z
  local pd = math.sqrt(pdx * pdx + pdz * pdz)
  local threat = 0
  if pd < 6 and pspeed > 4.5 then threat = 1 end
  local alert = chk_clamp(1 - pd / 10, 0, 1) * chk_clamp(pspeed / 4, 0, 1)

  local tod = var.get("tod")
  local ts = math.sin(tod * 15)
  local tc = math.cos(tod * 15)
  local night = 0
  if tod >= 19 or tod < 5 then night = 1 end
  local night_close = 0
  if night == 1 and d1 < 999 and d1 < 5 then night_close = 1 end

  local wt = chk_water_t[s]
  local panic = chk_clamp(chk_panic_t[s] / 5, 0, 1)
  local panic_flag = 0
  if chk_panic_t[s] > 0.05 then panic_flag = 1 end
  local player_close = chk_clamp((3.2 - pd) / 3.2, 0, 1)
  local space_press = 0
  if d1 < 999 then space_press = chk_clamp((2.0 - d1) / 2.0, 0, 1) end
  local water_sleep_risk = 0
  if in_water == 1 then water_sleep_risk = night end
  local shx = 0
  local shz = 0
  local shd = 0
  if in_water == 1 then
    shx = chk_clamp(chk_sdx * 16 / 24, -1, 1)
    shz = chk_clamp(chk_sdz * 16 / 24, -1, 1)
    shd = chk_clamp(chk_sd * 16 / 24, 0, 1)
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, chk_hunger[s]) ch = ch + 1
  ai.observe(s, ch, alert) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, in_water) ch = ch + 1
  ai.observe(s, ch, shallow) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, chk_clamp(chk_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep) ch = ch + 1
  for k = 1, 2 do
    if k == 1 and d1 < 999 then
      ai.observe(s, ch, chk_clamp(x1 / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, chk_clamp(z1 / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, chk_clamp(d1 / 16, 0, 1)) ch = ch + 1
    elseif k == 2 and d2 < 999 then
      ai.observe(s, ch, chk_clamp(x2 / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, chk_clamp(z2 / 16, -1, 1)) ch = ch + 1
      ai.observe(s, ch, chk_clamp(d2 / 16, 0, 1)) ch = ch + 1
    else
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 1) ch = ch + 1
    end
  end
  ai.observe(s, ch, chk_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, close_n / 5) ch = ch + 1
  ai.observe(s, ch, mid_n / 5) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  if in_water == 1 then
    ai.observe(s, ch, chk_clamp(chk_sdx / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(chk_sdz / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(chk_sd / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
  end
  ai.observe(s, ch, alert) ch = ch + 1
  ai.observe(s, ch, chk_clamp(pdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(pdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(pd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  if d3 < 999 then
    ai.observe(s, ch, chk_clamp(x3 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(z3 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(d3 / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 1) ch = ch + 1
  end
  ai.observe(s, ch, chk_pecking[s]) ch = ch + 1
  ai.observe(s, ch, chk_sprinting[s]) ch = ch + 1
  ai.observe(s, ch, chk_resting[s]) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  -- 40..42 nearest edible plant vector (dx/24, dz/24, dist/24); 43 near plant flag.
  if cn > 0 then
    local plant_dx = plant_nx[1] + 0.5 - x
    local plant_dz = plant_nz[1] + 0.5 - z
    local plant_d = math.sqrt(plant_nd[1])
    ai.observe(s, ch, chk_clamp(plant_dx / 24, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(plant_dz / 24, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(plant_d / 24, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 0) ch = ch + 1
    ai.observe(s, ch, 1) ch = ch + 1
  end
  ai.observe(s, ch, near_plant) ch = ch + 1
  local ph = chk_ai_time * 55 + s * 137
  local ph2 = chk_ai_time * 0.35 + s * 53
  ai.observe(s, ch, math.sin(ph)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph)) ch = ch + 1
  ai.observe(s, ch, math.sin(ph2)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph2)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(wt / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp((wt - 1.2) / 3, 0, 1)) ch = ch + 1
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

function chk_clear_slot(s)
  local i = s - 13
  local d = 1
  while i > 0 do d = d * 6 i = i - 1 end
  local q = chk_hp / d
  local old = (q - (q % 1)) % 6
  chk_hp = chk_hp - old * d
  if mp.in_game then net.set(0, chk_hp) end
end

function chk_hit(s, v, attacker)
  local i = s - 13
  local d = 1
  while i > 0 do d = d * 6 i = i - 1 end
  local q = chk_hp / d
  local old = (q - (q % 1)) % 6
  if v < 0 then
    if mp.in_game then chk_hp = net.get(0) old = math.floor(chk_hp / d) % 6 end
    v = old + 1
    if v < 5 then
      entity.color(s, 1, 0.15, 0.15)
      chk_flt = 0.12
    end
  end
  if v > 5 then v = 5 end
  if v > old then
    chicken_voice(s, v >= 5)
    raise_animal_panic(entity.get(s, 0), entity.get(s, 1), entity.get(s, 2))
  end
  chk_hp = chk_hp + (v - old) * d
  if mp.in_game and v > old then net.set(0, chk_hp) end
  if v >= 5 then
    particle.place(12, entity.get(s, 0), entity.get(s, 1) + 0.5, entity.get(s, 2))
    particle.life(12, 1.3)
    particle.size(12, 0.12, 0.5)
    particle.velocity(12, 0, 1.1, 0, 0.55)
    particle.color(12, 0.92, 0.96, 1, 0.85)
    particle.texture(12, -1)
    particle.burst(12, 12)
    if not mp.in_game or attacker == net.me() then add_item(27, 1)
    else net.send(1, attacker, 0, 0) end
    entity.remove(s)
  end
end

function spawn_flock()
  chicken_ai_boot()
  local dx = irand(-28, 28)
  local dz = irand(-28, 28)
  local far = dx * dx + dz * dz
  if far < 100 or far > 784 then return end
  local px = player.get(0)
  local pz = player.get(2)
  local cx = px - (px % 1) + dx
  local cz = pz - (pz % 1) + dz
  for ps = 22, 25 do
    if entity.alive(ps) == 1 then
      local ddx = entity.get(ps, 0) - cx
      local ddz = entity.get(ps, 2) - cz
      if ddx * ddx + ddz * ddz < 256 then return end
    end
  end
  if voxel.get(cx, world_top_at(cx, cz), cz) ~= 2 then return end
  local want = irand(2, 6)
  local made = 0
  local tries = 0
  local first_slot = 0
  local s = 13
  while s <= 18 and entity.alive(s) == 1 do s = s + 1 end
  while made < want and tries < 16 and s <= 18 do
    local x = cx + irand(-3, 3)
    local z = cz + irand(-3, 3)
    local top = world_top_at(x, z)
    if voxel.get(x, top, z) == 2 and voxel.get(x, top + 1, z) == 0 then
      local yaw = random.range(0, 360)
      entity.spawn(s, x + 0.5, top + 1, z + 0.5, 0.375, 0.75, 0.656, 1, 1, 1)
      entity.model(s, 8)
      entity.solid(s, 0)
      entity.gravity(s, 1)
      entity.yaw(s, yaw)
      entity.anim(s, 0, 1)
      entity.hitbox(s, 0, 0, 0, 0.55, 0.75, 0.55)
      chk_hunger[s] = random.range(0.55, 0.85)
      chk_ai_t[s] = random.range(0.04, 0.14)
      chk_yaw[s] = yaw
      chk_pecking[s] = 0
      chk_sprinting[s] = 0
      chk_resting[s] = 0
      chk_spd[s] = 0
      chk_px[s] = x + 0.5
      chk_pz[s] = z + 0.5
      chk_stuck[s] = 0
      chk_slide_t[s] = 0
      chk_slide_sign[s] = 1
      chk_snd[s] = random.range(1.0, 4.0)
      chk_vocal_cd[s] = 0
      chk_flap_cd[s] = 0
      chk_peck_snd[s] = 0
      chk_water_t[s] = 0
      chk_panic_t[s] = 0
      chk_shore_x[s] = 0
      chk_shore_z[s] = 0
      chk_shore_d[s] = 0
      chk_eat_t[s] = 0
      chk_eat_x[s] = 0
      chk_eat_y[s] = 0
      chk_eat_z[s] = 0
      chk_eat_snd_t[s] = 0
      chk_plant_x[s] = 0
      chk_plant_y[s] = 0
      chk_plant_z[s] = 0
      chk_plant_pid[s] = PLANT_NONE
      chk_steer_x[s] = 0
      chk_steer_z[s] = 0
      chk_linger_x[s] = x + 0.5
      chk_linger_z[s] = z + 0.5
      chk_linger_t[s] = 0
      ai.model_reset(s)
      chicken_ai_observe(s)
      ai.infer(s, 1)
      chk_clear_slot(s)
      chk_hit(s, 0)
      if first_slot == 0 then first_slot = s end
      made = made + 1
      s = s + 1
      while s <= 18 and entity.alive(s) == 1 do s = s + 1 end
    end
    tries = tries + 1
  end
  if made == 1 then entity.remove(first_slot) end
end

function chicken_tick(dt)
  if not mp_world_host() then return end
  chicken_ai_boot()
  chk_ai_time = chk_ai_time + dt
  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)
  local pspeed = player.get(7)

  for s = 13, 18 do
    if entity.alive(s) == 1 then
      if chk_panic_t[s] > 0 then
        chk_panic_t[s] = chk_panic_t[s] - dt
        if chk_panic_t[s] < 0 then chk_panic_t[s] = 0 end
      end
      local ex = entity.get(s, 0)
      local ey = entity.get(s, 1)
      local ez = entity.get(s, 2)
      if ey < world_min_y - 20 then
        entity.remove(s)
      else
        local dx = ex - px
        local dy = ey - py
        local dz = ez - pz
        local d2 = 9999
        if math.abs(dx) <= 30 and math.abs(dy) <= 30 and math.abs(dz) <= 30 then
          d2 = dx * dx + dy * dy + dz * dz
        end

        local bx = math.floor(ex)
        local by = math.floor(ey + 0.1)
        local bz = math.floor(ez)
        if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
        local cur_b = voxel.get(bx, by, bz)
        local above_b = voxel.get(bx, by + 1, bz)
        local below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
        local in_water = 0
        if cur_b == 6 or above_b == 6 then in_water = 1 end
        local deep = 0
        if in_water == 1 then
          if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
            deep = 0
          else
            deep = 1
          end
        end
        if in_water == 1 then
          chk_water_t[s] = chk_water_t[s] + dt
        else
          chk_water_t[s] = 0
        end
        local grounded_raw = entity.get(s, 6)
        local grounded = 0
        if grounded_raw and grounded_raw > 0.5 then grounded = 1 end
        local vy = entity.get(s, 4)

        chk_snd[s] = chk_snd[s] - dt
        if chk_snd[s] <= 0 then
          chk_snd[s] = random.range(3.5, 9.5)
          if d2 < 784 and random.range(0, 1) < 0.75 then chicken_cluck(s) end
        end
        if chk_vocal_cd[s] > 0 then chk_vocal_cd[s] = chk_vocal_cd[s] - dt end
        if chk_flap_cd[s] > 0 then chk_flap_cd[s] = chk_flap_cd[s] - dt end
        if chk_peck_snd[s] > 0 then chk_peck_snd[s] = chk_peck_snd[s] - dt end

        chk_ai_t[s] = chk_ai_t[s] - dt
        if chk_ai_t[s] <= 0 then
          chk_ai_t[s] = 0.16
          chicken_ai_observe(s)
          ai.infer(s, 1)
        end

        local mx = chk_clamp(ai.action(s, 0), -1, 1)
        local mz = chk_clamp(ai.action(s, 1), -1, 1)
        local mag = math.sqrt(mx * mx + mz * mz)
        if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
        local sprint_cmd = chk_clamp(ai.action(s, 2), 0, 1)
        local peck_cmd = ai.action(s, 3)
        local flap_cmd = ai.action(s, 4)
        local jump_cmd = ai.action(s, 5)
        local vocal_cmd = ai.action(s, 6)
        local rest_cmd = ai.action(s, 7)

        if vocal_cmd > 0.6 and chk_vocal_cd[s] <= 0 and d2 < 900 then
          chk_vocal_cd[s] = 3.0
          chicken_cluck(s)
        end
        if flap_cmd > 0.55 and chk_flap_cd[s] <= 0 and d2 < 784 then
          chk_flap_cd[s] = 0.7
          chicken_flap_sound(s)
        end

        local panic_on = 0
        if chk_panic_t[s] > 0.05 then panic_on = 1 end
        local pdh = math.sqrt(dx * dx + dz * dz)
        local player_near = 0
        if pdh < 2.8 then player_near = 1 end
        if panic_on == 1 then
          if sprint_cmd < 0.85 then sprint_cmd = 0.85 end
          if pdh > 0.01 then
            local ux = dx / pdh
            local uz = dz / pdh
            if mag < 0.1 or (mx * ux + mz * uz) < 0.15 then
              mx = ux
              mz = uz
              mag = 1
            end
          end
        elseif player_near == 1 and pdh > 0.01 then
          local ux = dx / pdh
          local uz = dz / pdh
          if mag < 0.65 or (mx * ux + mz * uz) < 0.25 then
            mx = ux * 0.9
            mz = uz * 0.9
            mag = 0.9
          end
        end
        if in_water == 1 and chk_water_t[s] > 1.2 then
          local shl = math.sqrt(chk_shore_x[s] * chk_shore_x[s] + chk_shore_z[s] * chk_shore_z[s])
          if shl > 0.01 then
            local ux = chk_shore_x[s] / shl
            local uz = chk_shore_z[s] / shl
            local w = 0.8
            if panic_on == 1 then w = 0.4 end
            local nx = mx * (1 - w) + ux * w
            local nz = mz * (1 - w) + uz * w
            local nl = math.sqrt(nx * nx + nz * nz)
            if nl > 0.001 then
              mx = nx / nl
              mz = nz / nl
              mag = 1
            end
            if sprint_cmd < 0.6 then sprint_cmd = 0.6 end
          end
        end

        -- Plant eating state: peck clip 1 plays once (~1.1 s), grass rustle
        -- sound, then the plant disappears and hunger rises.
        local eating_hold = 0
        if chk_eat_t[s] > 0 then
          eating_hold = 1
          if panic_on == 1 or player_near == 1 or in_water == 1 then
            chk_eat_t[s] = 0
            entity.anim_speed(s, 1)
            entity.anim(s, 0, 1)
          else
            chk_eat_t[s] = chk_eat_t[s] - dt
            chk_eat_snd_t[s] = chk_eat_snd_t[s] - dt
            if chk_eat_snd_t[s] <= 0 then
              chk_eat_snd_t[s] = 0.4
              animal_eat_sound(ex, ey, ez)
            end
            chk_spd[s] = 0
            chk_pecking[s] = 1
            chk_resting[s] = 0
            chk_sprinting[s] = 0
            chk_steer_x[s] = 0
            chk_steer_z[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, chk_yaw[s])
            entity.anim_speed(s, 1)
            entity.anim(s, 1, 0)
            if chk_eat_t[s] <= 0 then
              local pid = plant_eat_at(chk_eat_x[s], chk_eat_y[s], chk_eat_z[s])
              if pid ~= PLANT_NONE then
                plant_eat_chicken = plant_eat_chicken + 1
                chk_hunger[s] = chk_clamp(chk_hunger[s] + plant_gain("chicken", pid), 0, 1)
              end
              chk_eat_t[s] = 0
              entity.anim_speed(s, 1)
              entity.anim(s, 0, 1)
            end
          end
        elseif panic_on == 0 and player_near == 0 and in_water == 0 and grounded == 1 and rest_cmd <= 0.15 and peck_cmd > 0.15 and chk_hunger[s] < 0.82 and chk_plant_pid[s] ~= PLANT_NONE then
          local epx = chk_plant_x[s] + 0.5 - ex
          local epz = chk_plant_z[s] + 0.5 - ez
          if epx * epx + epz * epz <= 2.56 then
            eating_hold = 1
            chk_eat_t[s] = plant_eat_duration("chicken")
            chk_eat_x[s] = chk_plant_x[s]
            chk_eat_y[s] = chk_plant_y[s]
            chk_eat_z[s] = chk_plant_z[s]
            chk_eat_snd_t[s] = 0.4
            chk_yaw[s] = math.atan2(epx, epz)
            chk_steer_x[s] = 0
            chk_steer_z[s] = 0
            chk_spd[s] = 0
            chk_pecking[s] = 1
            chk_resting[s] = 0
            chk_sprinting[s] = 0
            chk_linger_x[s] = ex
            chk_linger_z[s] = ez
            chk_linger_t[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, chk_yaw[s])
            entity.anim_speed(s, 1)
            entity.anim(s, 0, 1)
            entity.anim(s, 1, 0)
            animal_eat_sound(ex, ey, ez)
          end
        end

        if eating_hold == 0 then
        local resting = 0
        if rest_cmd > 0.15 and in_water == 0 and panic_on == 0 and player_near == 0 then resting = 1 end
        local pecking = 0
        if peck_cmd > 0.15 and in_water == 0 and resting == 0 and panic_on == 0 and player_near == 0 then pecking = 1 end

        chk_pecking[s] = pecking
        chk_resting[s] = resting
        chk_sprinting[s] = 0
        if sprint_cmd > 0.3 then chk_sprinting[s] = 1 end

        local drain = animal_hunger_drain("chicken") + sprint_cmd * animal_sprint_drain("chicken")
        if resting == 1 then drain = drain * 0.4 end
        chk_hunger[s] = chk_clamp(chk_hunger[s] - drain * dt, 0, 1)

        -- Natural steering and anti-linger (gradual turns, no spinning).
        local dmag = math.sqrt(mx * mx + mz * mz)
        if dmag > 1 then mx = mx / dmag mz = mz / dmag dmag = 1 end
        if resting == 0 and pecking == 0 and panic_on == 0 and in_water == 0 and grounded == 1 then
          local ldx = ex - chk_linger_x[s]
          local ldz = ez - chk_linger_z[s]
          if ldx * ldx + ldz * ldz > 3.24 then
            chk_linger_x[s] = ex
            chk_linger_z[s] = ez
            chk_linger_t[s] = 0
          else
            chk_linger_t[s] = chk_linger_t[s] + dt
            if chk_linger_t[s] > 5.0 then
              local wx2 = 0.60 + 0.30 * math.sin(chk_ai_time * 0.8 + s * 1.7)
              local wz2 = 0.45 * math.cos(chk_ai_time * 0.6 + s * 2.3)
              local wl = math.sqrt(wx2 * wx2 + wz2 * wz2)
              if wl > 0.01 then wx2 = wx2 / wl wz2 = wz2 / wl end
              mx = mx * 0.4 + wx2 * 0.7
              mz = mz * 0.4 + wz2 * 0.7
              local nl = math.sqrt(mx * mx + mz * mz)
              if nl > 0.01 then mx = mx / nl mz = mz / nl end
              dmag = 0.75
            end
          end
        else
          chk_linger_x[s] = ex
          chk_linger_z[s] = ez
          chk_linger_t[s] = 0
        end
        local sk = math.min(1, dt * 7)
        if dmag < 0.08 or resting == 1 or pecking == 1 then sk = math.min(1, dt * 12) end
        if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
        chk_steer_x[s] = chk_steer_x[s] + (mx - chk_steer_x[s]) * sk
        chk_steer_z[s] = chk_steer_z[s] + (mz - chk_steer_z[s]) * sk
        local sxv = chk_steer_x[s]
        local szv = chk_steer_z[s]
        local sm = math.sqrt(sxv * sxv + szv * szv)
        if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
        if sm < 0.05 and dmag < 0.05 then
          sxv = 0
          szv = 0
          sm = 0
          chk_steer_x[s] = 0
          chk_steer_z[s] = 0
        end
        mx = sxv
        mz = szv
        mag = sm

        local sepx = 0
        local sepz = 0
        for o = 13, 18 do
          if o ~= s and entity.alive(o) == 1 then
            local ddx = ex - entity.get(o, 0)
            local ddz = ez - entity.get(o, 2)
            local dd2 = ddx * ddx + ddz * ddz
            if dd2 < 0.9025 and dd2 > 0.0001 then
              local dd = math.sqrt(dd2)
              local push = (0.95 - dd) / 0.95
              sepx = sepx + ddx / dd * push
              sepz = sepz + ddz / dd * push
            end
          end
        end
        for o = 22, 25 do
          if entity.alive(o) == 1 then
            local ddx = ex - entity.get(o, 0)
            local ddz = ez - entity.get(o, 2)
            local dd2 = ddx * ddx + ddz * ddz
            if dd2 < 1.3225 and dd2 > 0.0001 then
              local dd = math.sqrt(dd2)
              local push = (1.15 - dd) / 1.15
              sepx = sepx + ddx / dd * push * 0.8
              sepz = sepz + ddz / dd * push * 0.8
            end
          end
        end
        for oi = 1, 3 do
          local o = sheep_slots[oi]
          if entity.alive(o) == 1 then
            local ddx = ex - entity.get(o, 0)
            local ddz = ez - entity.get(o, 2)
            local dd2 = ddx * ddx + ddz * ddz
            if dd2 < 1.3225 and dd2 > 0.0001 then
              local dd = math.sqrt(dd2)
              local push = (1.15 - dd) / 1.15
              sepx = sepx + ddx / dd * push * 0.6
              sepz = sepz + ddz / dd * push * 0.6
            end
          end
        end
        local sl = math.sqrt(sepx * sepx + sepz * sepz)
        if sl > 1.5 then
          sepx = sepx / sl * 1.5
          sepz = sepz / sl * 1.5
        end

        local moved = 0
        if resting == 0 and pecking == 0 then
          local spd = 1.45 + sprint_cmd * 1.4
          if chk_slide_t[s] > 0 then
            chk_slide_t[s] = chk_slide_t[s] - dt
            local ang = 75 * chk_slide_sign[s]
            local ca = math.cos(ang)
            local sa = math.sin(ang)
            local nmx = mx * ca - mz * sa
            local nmz = mx * sa + mz * ca
            mx = nmx
            mz = nmz
          end
          moved = spd * mag

          local blocked = entity.get(s, 7)
          local h_blocked = (blocked == 1 or blocked == 3 or blocked == 4 or blocked == 5 or blocked == 6 or blocked == 7)
          local ax = math.floor(ex + mx * 0.55)
          local az = math.floor(ez + mz * 0.55)
          local ax2 = math.floor(ex + mx * 0.90)
          local az2 = math.floor(ez + mz * 0.90)

          if in_water == 1 then
            local ahead1 = voxel.get(ax, by, az)
            local ahead2 = voxel.get(ax, by + 1, az)
            local far1 = voxel.get(ax2, by, az2)
            local far2 = voxel.get(ax2, by + 1, az2)
            local shore_near = (ahead1 ~= 0 and ahead1 ~= 6 and ahead2 == 0) or (far1 ~= 0 and far1 ~= 6 and far2 == 0)
            if shore_near or h_blocked then
              vy = 10.8
              if spd < 2.6 then spd = 2.6 end
            elseif above_b == 6 then
              vy = 4.8
            elseif ey < by + 0.85 then
              vy = 3.8
            elseif vy < 0.3 then
              vy = 1.0
            end
          else
            local ahead1 = voxel.get(ax, by, az)
            local ahead2 = voxel.get(ax, by + 1, az)
            local far1 = voxel.get(ax2, by, az2)
            local far2 = voxel.get(ax2, by + 1, az2)
            local step1 = (ahead1 ~= 0 and ahead1 ~= 6 and ahead1 ~= 10 and ahead1 ~= 11 and ahead2 == 0)
            local step2 = (far1 ~= 0 and far1 ~= 6 and far1 ~= 10 and far1 ~= 11 and far2 == 0)
            if (step1 or step2 or h_blocked) and above_b == 0 and grounded == 1 then
              vy = 10.6
              if spd < 2.4 then spd = 2.4 end
            elseif grounded == 0 then
              if spd < 2.4 then spd = 2.4 end
            elseif jump_cmd > 0.85 then
              vy = 7.2
            end

            if moved > 0.25 then
              chk_stuck[s] = chk_stuck[s] + dt
              if chk_stuck[s] >= 0.65 then
                local mdx = ex - chk_px[s]
                local mdz = ez - chk_pz[s]
                chk_px[s] = ex
                chk_pz[s] = ez
                chk_stuck[s] = 0
                if mdx * mdx + mdz * mdz < 0.025 and grounded == 1 then
                  chk_slide_t[s] = 0.45
                  chk_slide_sign[s] = -chk_slide_sign[s]
                end
              end
            else
              chk_stuck[s] = 0
              chk_px[s] = ex
              chk_pz[s] = ez
            end
          end

          local vx = mx * spd + sepx * 2.2
          local vz = mz * spd + sepz * 2.2
          entity.gravity(s, 1)
          entity.velocity(s, vx, vy, vz)
          if moved > 0.12 then
            local tyaw = math.atan2(vx, vz)
            local trate = 190 * dt
            if panic_on == 1 then trate = 230 * dt end
            chk_yaw[s] = chk_turn_toward(chk_yaw[s], tyaw, trate)
          end
          local facing = chk_yaw[s]
          if moved <= 0.12 and resting == 0 and pecking == 0 then
            facing = chk_wrap_deg(facing + math.sin(chk_ai_time * 0.7 + s * 1.9) * 15)
          end
          entity.yaw(s, facing)
          chk_spd[s] = moved
        else
          chk_spd[s] = 0
          moved = 0
          if pecking == 1 then
            if chk_hunger[s] < animal_grass_cap() then
              local hp = chk_hunger[s] + animal_grass_gain("chicken") * dt
              if hp > animal_grass_cap() then hp = animal_grass_cap() end
              chk_hunger[s] = hp
              if chk_peck_snd[s] <= 0 and d2 < 400 then
                chk_peck_snd[s] = 0.55
                chicken_peck_sound(s)
              end
            end
          end
          entity.gravity(s, 1)
          entity.velocity(s, sepx * 1.8, vy, sepz * 1.8)
          entity.yaw(s, chk_yaw[s])
        end

        if in_water == 1 or (grounded == 0 and vy < -1.0) then
          entity.anim(s, 3, 1)
        elseif pecking == 1 then
          entity.anim(s, 1, 1)
        elseif resting == 1 then
          entity.anim(s, 0, 1)
        elseif moved > 0.2 then
          entity.anim(s, 2, 1)
        else
          entity.anim(s, 0, 1)
        end
        end
      end
    end
  end
end

function on_flock()
  if not mp_world_host() then return end
  local px = player.get(0)
  local pz = player.get(2)
  local alive = 0
  local away = 0
  for s = 13, 18 do
    if entity.alive(s) == 1 then
      alive = alive + 1
      local dx = entity.get(s, 0) - px
      local dz = entity.get(s, 2) - pz
      if math.abs(dx) > 80 or math.abs(dz) > 80 or dx * dx + dz * dz > 6400 then away = away + 1 end
    end
  end
  if alive > 0 and away == alive then
    for s = 13, 18 do
      entity.remove(s)
    end
    alive = 0
  end
  if alive <= 2 then
    spawn_flock()
  end
  pig_flock_tick()
  sheep_flock_tick()
end

function hit_chicken(slot)
  if slot < 13 or slot > 18 or entity.alive(slot) ~= 1 then return end
  if mp_world_host() then
    chk_hit(slot, -1, net.me())
  else
    net.send(0, slot, 0, 0)
  end
end

function on_chicken_hit()
  if not mp_world_host() then return end
  local seat = event.who()
  local slot = event.x()
  if slot < 13 or slot > 18 or slot % 1 ~= 0 then return end
  if net.has(seat, 0) ~= 1 or entity.alive(slot) ~= 1 then return end
  local dx = net.remote(seat, 0, 0) - entity.get(slot, 0)
  local dy = net.remote(seat, 0, 1) - entity.get(slot, 1)
  local dz = net.remote(seat, 0, 2) - entity.get(slot, 2)
  if math.abs(dx) <= 6 and math.abs(dy) <= 6 and math.abs(dz) <= 6 and dx * dx + dy * dy + dz * dz <= 36 then
    chk_hit(slot, -1, seat)
  end
end

function on_chicken_drop()
  if net.state() == 2 and event.who() == net.host_seat() and event.x() == net.me() then
    add_item(27, 1)
  end
end
