-- Pigs driven by Pinecone AI (.pcnn model slot 0). Every pig shares the one
-- loaded 505,440-parameter model; each entity slot has its own recurrent state.
-- The 59 observations (pig_brain.pcnn) and 8 action channels match
-- scripts/training/train_pig_ai.lua.
-- obs[1] is hunger/satiety 0..1 where 1 = FULL (100), 0 = starving; eating wild
-- carrots raises it (+0.65), grazing tops up to 0.65, activity lowers it.
-- Pigs enter a timed 1.1 s head-down eating state at an edible plant (scripts/
-- plants.lua), play grass rustle sounds, then remove the plant and add hunger.
-- Steering is smoothed and turn rate limited, with an anti-linger drift east,
-- so pigs move naturally instead of spinning or staying in one spot.

pig_hp = 0
pig_flt = 0
pig_ai_ready = false
pig_ai_time = 0
pig_ai_t = {}
pig_hunger = {}
pig_yaw = {}
pig_roll = {}
pig_roll_dir = {}
pig_rolling = {}
pig_sleeping = {}
pig_posed = {}
pig_spd = {}
pig_px = {}
pig_pz = {}
pig_stuck = {}
pig_slide_t = {}
pig_slide_sign = {}
pig_snd = {}
pig_vocal_cd = {}
pig_water_t = {}
pig_panic_t = {}
pig_shore_x = {}
pig_shore_z = {}
pig_shore_d = {}
pig_sh_dx = 0
pig_sh_dz = 0
pig_sh_d = 0
pig_base_x = {}
pig_base_y = {}
pig_base_z = {}
pig_sw_dx = 0
pig_sw_dz = 0
pig_sw_d = 24
pig_eat_t = {}
pig_eat_x = {}
pig_eat_y = {}
pig_eat_z = {}
pig_eat_snd_t = {}
pig_plant_x = {}
pig_plant_y = {}
pig_plant_z = {}
pig_plant_pid = {}
pig_steer_x = {}
pig_steer_z = {}
pig_linger_x = {}
pig_linger_z = {}
pig_linger_t = {}

for s = 22, 25 do
  pig_ai_t[s] = 0
  pig_hunger[s] = 0.7
  pig_yaw[s] = 0
  pig_roll[s] = 0
  pig_roll_dir[s] = 1
  pig_rolling[s] = 0
  pig_sleeping[s] = 0
  pig_posed[s] = 0
  pig_spd[s] = 0
  pig_px[s] = 0
  pig_pz[s] = 0
  pig_stuck[s] = 0
  pig_slide_t[s] = 0
  pig_slide_sign[s] = 1
  pig_snd[s] = 4
  pig_vocal_cd[s] = 0
  pig_water_t[s] = 0
  pig_panic_t[s] = 0
  pig_shore_x[s] = 0
  pig_shore_z[s] = 0
  pig_shore_d[s] = 0
  pig_base_x[s] = 0
  pig_base_y[s] = 0
  pig_base_z[s] = 0
  pig_eat_t[s] = 0
  pig_eat_x[s] = 0
  pig_eat_y[s] = 0
  pig_eat_z[s] = 0
  pig_eat_snd_t[s] = 0
  pig_plant_x[s] = 0
  pig_plant_y[s] = 0
  pig_plant_z[s] = 0
  pig_plant_pid[s] = 0
  pig_steer_x[s] = 0
  pig_steer_z[s] = 0
  pig_linger_x[s] = 0
  pig_linger_z[s] = 0
  pig_linger_t[s] = 0
end

function pig_clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function pig_wrap_deg(a)
  a = a % 360
  if a < 0 then a = a + 360 end
  return a
end

function pig_turn_toward(cur, target, max_step)
  local diff = ((target - cur + 540) % 360) - 180
  if diff > max_step then diff = max_step
  elseif diff < -max_step then diff = -max_step end
  return pig_wrap_deg(cur + diff)
end

function pig_ai_boot()
  if pig_ai_ready then return end
  pig_ai_ready = true
  for s = 22, 25 do
    ai.enable(s, 2)
    ai.model(s, 0)
    ai.model_reset(s)
  end
end

function pig_scan_water_target(x, y, z, bx, by, bz, deep_here)
  local best = 999999
  local bdx = 0
  local bdz = 0
  local bd = 24
  local lbest = 999999
  local ldx = 0
  local ldz = 0
  local ld = 0
  local r = 8
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 4 then
        local wy = top + 1
        if wy >= by - 4 and wy <= by + 4 then
          local id = voxel.get(tx, wy, tz)
          local tb = voxel.get(tx, top, tz)
          local ok = 0
          if id == 6 then
            if voxel.get(tx, wy + 1, tz) ~= 6 then ok = 1 end
          elseif deep_here == 1 and id == 0 then
            if tb ~= 0 and tb ~= 6 then ok = 1 end
          end
          if ok == 1 then
            local dx = tx + 0.5 - x
            local dz = tz + 0.5 - z
            local d2 = dx * dx + dz * dz
            if d2 < best then
              best = d2
              bdx = dx
              bdz = dz
              bd = math.sqrt(d2)
            end
          end
          if id == 0 and tb ~= 0 and tb ~= 6 then
            local lx = tx + 0.5 - x
            local lz = tz + 0.5 - z
            local ld2 = lx * lx + lz * lz
            if ld2 < lbest then
              lbest = ld2
              ldx = lx
              ldz = lz
              ld = math.sqrt(ld2)
            end
          end
        end
      end
    end
  end
  pig_sw_dx = bdx
  pig_sw_dz = bdz
  pig_sw_d = bd
  if lbest < 999999 then
    pig_sh_dx = ldx
    pig_sh_dz = ldz
    pig_sh_d = ld
  else
    pig_sh_dx = 0
    pig_sh_dz = 0
    pig_sh_d = 0
  end
end

function pig_ai_observe(s)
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
  local shallow_here = 0
  local deep_here = 0
  if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
    shallow_here = 1
  elseif in_water == 1 then
    deep_here = 1
  end
  local on_grass = 1 - in_water
  if shallow_here == 1 then
    pig_scan_water_target(x, y, z, bx, by, bz, deep_here)
    pig_sw_dx = 0
    pig_sw_dz = 0
    pig_sw_d = 0
  elseif in_water == 1 and above_b == 6 then
    -- feet in air under water surface: treat as deep even without below check
    deep_here = 1
    pig_scan_water_target(x, y, z, bx, by, bz, 1)
  else
    pig_scan_water_target(x, y, z, bx, by, bz, deep_here)
  end

  plant_find_near("pig", x, y, z, 32)
  local cn = plant_n
  if cn > 0 then
    pig_plant_x[s] = plant_nx[1]
    pig_plant_y[s] = plant_ny[1]
    pig_plant_z[s] = plant_nz[1]
    pig_plant_pid[s] = plant_npid[1]
  else
    pig_plant_x[s] = 0
    pig_plant_y[s] = 0
    pig_plant_z[s] = 0
    pig_plant_pid[s] = PLANT_NONE
  end

  local hcx = 0
  local hcz = 0
  local hc = 0
  local close_n = 0
  local mid_n = 0
  local crowd_n = 0
  local ndx = 0
  local ndz = 0
  local nd = 999
  for o = 22, 25 do
    if o ~= s and entity.alive(o) == 1 then
      local ox = entity.get(o, 0)
      local oz = entity.get(o, 2)
      local dx = ox - x
      local dz = oz - z
      local d2 = dx * dx + dz * dz
      local d = math.sqrt(d2)
      if d < nd then nd = d ndx = dx ndz = dz end
      if d <= 4 then close_n = close_n + 1 end
      if d <= 10 then mid_n = mid_n + 1 end
      if d <= 1.5 then crowd_n = crowd_n + 1 end
      hcx = hcx + ox
      hcz = hcz + oz
      hc = hc + 1
    end
  end
  local hdx = 0
  local hdz = 0
  local hd = 1
  if hc > 0 then
    hdx = hcx / hc - x
    hdz = hcz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  else
    nd = 1
    ndx = 0
    ndz = 0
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

  local tod = var.get("tod")
  local ts = math.sin(tod * 15)
  local tc = math.cos(tod * 15)
  local sleepy = pig_clamp(tc * 0.5 + 0.5, 0, 1)
  local night = 0
  if tod >= 19 or tod < 5 then night = 1 end
  local night_close = 0
  if night == 1 and hc > 0 and nd < 5 then night_close = 1 end
  local near_carrot = 0
  if cn > 0 and plant_nd[1] <= 2.56 and pig_hunger[s] < 0.80 then near_carrot = 1 end

  local wt = pig_water_t[s]
  local panic = pig_clamp(pig_panic_t[s] / 5, 0, 1)
  local panic_flag = 0
  if pig_panic_t[s] > 0.05 then panic_flag = 1 end
  local player_close = pig_clamp((3.2 - pd) / 3.2, 0, 1)
  local space_press = 0
  if hc > 0 then space_press = pig_clamp((2.0 - nd) / 2.0, 0, 1) end
  local water_sleep_risk = 0
  if in_water == 1 then
    local drv = sleepy
    if night > drv then drv = night end
    water_sleep_risk = drv
  end
  local shx = 0
  local shz = 0
  local shd = 0
  if in_water == 1 then
    shx = pig_clamp(pig_sh_dx / 24, -1, 1)
    shz = pig_clamp(pig_sh_dz / 24, -1, 1)
    shd = pig_clamp(pig_sh_d / 24, 0, 1)
    pig_shore_x[s] = pig_sh_dx
    pig_shore_z[s] = pig_sh_dz
    pig_shore_d[s] = pig_sh_d
  else
    pig_shore_x[s] = 0
    pig_shore_z[s] = 0
    pig_shore_d[s] = 0
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, pig_hunger[s]) ch = ch + 1
  ai.observe(s, ch, sleepy) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, in_water) ch = ch + 1
  ai.observe(s, ch, shallow_here) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pig_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep_here) ch = ch + 1
  for k = 1, 4 do
    if k <= cn then
      local dx = plant_nx[k] + 0.5 - x
      local dz = plant_nz[k] + 0.5 - z
      local d = math.sqrt(plant_nd[k])
      ai.observe(s, ch, pig_clamp(dx / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, pig_clamp(dz / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, pig_clamp(d / 24, 0, 1)) ch = ch + 1
    else
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 1) ch = ch + 1
    end
  end
  local sdx = pig_sw_dx
  local sdz = pig_sw_dz
  local sd = pig_sw_d
  if shallow_here == 1 then
    sdx = 0
    sdz = 0
    sd = 0
  elseif sd < 24 then
    local su = sd
    if su < 0.01 then su = 1 end
    sdx = sdx / su * 15
    sdz = sdz / su * 15
    sd = 15
  end
  ai.observe(s, ch, pig_clamp(sdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(sdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(sd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(ndx / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(ndz / 16, -1, 1)) ch = ch + 1
  if hc > 0 then
    ai.observe(s, ch, pig_clamp(nd / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0.0625) ch = ch + 1
  end
  ai.observe(s, ch, close_n / 3) ch = ch + 1
  ai.observe(s, ch, mid_n / 3) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  ai.observe(s, ch, pig_rolling[s]) ch = ch + 1
  ai.observe(s, ch, pig_sleeping[s]) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  ai.observe(s, ch, near_carrot) ch = ch + 1
  local ph = pig_ai_time * 55 + s * 137
  local ph2 = pig_ai_time * 0.35 + s * 53
  ai.observe(s, ch, math.sin(ph)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph)) ch = ch + 1
  ai.observe(s, ch, math.sin(ph2)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph2)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(wt / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp((wt - 1.2) / 3, 0, 1)) ch = ch + 1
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

function pig_clear_slot(s)
  local i = s - 22
  local d = 1
  while i > 0 do d = d * 9 i = i - 1 end
  local q = pig_hp / d
  local old = (q - (q % 1)) % 9
  pig_hp = pig_hp - old * d
  if mp.in_game then net.set(3, pig_hp) end
end

function pig_hit(s, v, attacker)
  local i = s - 22
  local d = 1
  while i > 0 do d = d * 9 i = i - 1 end
  local q = pig_hp / d
  local old = (q - (q % 1)) % 9
  if v < 0 then
    if mp.in_game then pig_hp = net.get(3) old = math.floor(pig_hp / d) % 9 end
    v = old + 1
    if v < 8 then
      entity.color(s, 1, 0.15, 0.15)
      pig_flt = 0.14
    end
  end
  if v > 8 then v = 8 end
  if v > old then
    pig_voice(s, v >= 8)
    raise_animal_panic(entity.get(s, 0), entity.get(s, 1), entity.get(s, 2))
  end
  pig_hp = pig_hp + (v - old) * d
  if mp.in_game and v > old then net.set(3, pig_hp) end
  if v >= 8 then
    particle.place(13, entity.get(s, 0), entity.get(s, 1) + 0.5, entity.get(s, 2))
    particle.life(13, 1.3)
    particle.size(13, 0.14, 0.55)
    particle.velocity(13, 0, 1.1, 0, 0.6)
    particle.color(13, 0.96, 0.72, 0.78, 0.85)
    particle.texture(13, -1)
    particle.burst(13, 14)
    if not mp.in_game or attacker == net.me() then add_item(27, 2)
    else net.send(5, attacker, 0, 0) end
    entity.remove(s)
  end
end

function raise_animal_panic(x, y, z)
  for ps = 22, 25 do
    if entity.alive(ps) == 1 then
      local dx = entity.get(ps, 0) - x
      local dz = entity.get(ps, 2) - z
      if dx * dx + dz * dz <= 144 then pig_panic_t[ps] = 5.5 end
    end
  end
  for cs = 13, 18 do
    if entity.alive(cs) == 1 then
      local dx = entity.get(cs, 0) - x
      local dz = entity.get(cs, 2) - z
      if dx * dx + dz * dz <= 144 then chk_panic_t[cs] = 5.5 end
    end
  end
  for oi = 1, 3 do
    local ss = sheep_slots[oi]
    if entity.alive(ss) == 1 then
      local dx = entity.get(ss, 0) - x
      local dz = entity.get(ss, 2) - z
      if dx * dx + dz * dz <= 144 then shp_panic_t[ss] = 5.5 end
    end
  end
end

function spawn_pig_sounder()
  pig_ai_boot()
  local dx = irand(-28, 28)
  local dz = irand(-28, 28)
  local far = dx * dx + dz * dz
  if far < 100 or far > 784 then return end
  local px = player.get(0)
  local pz = player.get(2)
  local cx = px - (px % 1) + dx
  local cz = pz - (pz % 1) + dz
  for cs = 13, 18 do
    if entity.alive(cs) == 1 then
      local ddx = entity.get(cs, 0) - cx
      local ddz = entity.get(cs, 2) - cz
      if ddx * ddx + ddz * ddz < 256 then return end
    end
  end
  if voxel.get(cx, world_top_at(cx, cz), cz) ~= 2 then return end
  local want = irand(2, 4)
  local made = 0
  local tries = 0
  local first_slot = 0
  local s = 22
  while s <= 25 and entity.alive(s) == 1 do s = s + 1 end
  while made < want and tries < 16 and s <= 25 do
    local x = cx + irand(-3, 3)
    local z = cz + irand(-3, 3)
    local top = world_top_at(x, z)
    if voxel.get(x, top, z) == 2 then
      local yaw = random.range(0, 360)
      entity.spawn(s, x + 0.5, top + 1, z + 0.5, 0.7, 0.85, 1.15, 1, 1, 0.98)
      entity.model(s, 17)
      entity.solid(s, 0)
      entity.gravity(s, 1)
      entity.yaw(s, yaw)
      entity.anim(s, 1, 1)
      entity.hitbox(s, 0, 0, 0, 0.8, 0.85, 0.8)
      entity.roll(s, 0)
      pig_hunger[s] = random.range(0.55, 0.85)
      pig_ai_t[s] = random.range(0.04, 0.14)
      pig_yaw[s] = yaw
      pig_roll[s] = 0
      pig_roll_dir[s] = random.range(0, 1) < 0.5 and 1 or -1
      pig_rolling[s] = 0
      pig_sleeping[s] = 0
      pig_posed[s] = 0
      pig_spd[s] = 0
      pig_px[s] = x + 0.5
      pig_pz[s] = z + 0.5
      pig_stuck[s] = 0
      pig_slide_t[s] = 0
      pig_slide_sign[s] = 1
      pig_snd[s] = random.range(1.5, 5.0)
      pig_vocal_cd[s] = 0
      pig_water_t[s] = 0
      pig_panic_t[s] = 0
      pig_shore_x[s] = 0
      pig_shore_z[s] = 0
      pig_shore_d[s] = 0
      pig_base_x[s] = x + 0.5
      pig_base_y[s] = top + 1
      pig_base_z[s] = z + 0.5
      pig_eat_t[s] = 0
      pig_eat_x[s] = 0
      pig_eat_y[s] = 0
      pig_eat_z[s] = 0
      pig_eat_snd_t[s] = 0
      pig_plant_x[s] = 0
      pig_plant_y[s] = 0
      pig_plant_z[s] = 0
      pig_plant_pid[s] = PLANT_NONE
      pig_steer_x[s] = 0
      pig_steer_z[s] = 0
      pig_linger_x[s] = x + 0.5
      pig_linger_z[s] = z + 0.5
      pig_linger_t[s] = 0
      ai.model_reset(s)
      pig_ai_observe(s)
      ai.infer(s, 0)
      pig_clear_slot(s)
      pig_hit(s, 0)
      if first_slot == 0 then first_slot = s end
      made = made + 1
      s = s + 1
      while s <= 25 and entity.alive(s) == 1 do s = s + 1 end
    end
    tries = tries + 1
  end
  if made == 1 then entity.remove(first_slot) end
end

function pig_apply_pose(s, ex, ey, ez, sleeping, rolling, dt, shallow_here)
  local target_roll = 0
  if sleeping == 1 then
    target_roll = 90 * pig_roll_dir[s]
  elseif rolling == 1 then
    target_roll = 180 * pig_roll_dir[s]
  end
  local prev = pig_roll[s]
  if pig_posed[s] == 0 and target_roll ~= 0 then
    pig_posed[s] = 1
    pig_base_x[s] = ex
    pig_base_y[s] = ey
    pig_base_z[s] = ez
    pig_stuck[s] = 0
    pig_slide_t[s] = 0
  end
  if pig_posed[s] == 0 and target_roll == 0 then
    return 0
  end
  local rate = 300
  if sleeping == 1 then rate = 170 end
  local step = rate * dt
  local diff = target_roll - prev
  local cur = prev
  if math.abs(diff) <= step then
    cur = target_roll
  elseif diff > 0 then
    cur = prev + step
  else
    cur = prev - step
  end
  pig_roll[s] = cur
  if target_roll == 0 and math.abs(cur) < 0.5 then
    pig_roll[s] = 0
    pig_posed[s] = 0
    entity.roll(s, 0)
    entity.gravity(s, 1)
    entity.place(s, pig_base_x[s], pig_base_y[s], pig_base_z[s])
    return 0
  end
  entity.gravity(s, 0)
  entity.velocity(s, 0, 0, 0)
  local draw_roll = cur
  if sleeping == 1 and math.abs(cur) > 80 then
    draw_roll = cur + math.sin(pig_ai_time * 150 + s * 43) * 1.2
  end
  local half_h = 0.425
  local lift_y = pig_base_y[s] + half_h * (1 - math.cos(draw_roll))
  local side = -half_h * math.sin(draw_roll)
  local rx = math.cos(pig_yaw[s])
  local rz = -math.sin(pig_yaw[s])
  entity.roll(s, draw_roll)
  entity.place(s, pig_base_x[s] + rx * side, lift_y, pig_base_z[s] + rz * side)
  if rolling == 1 and shallow_here == 1 then
    entity.anim(s, 2, 1)
  else
    entity.anim(s, 1, 1)
  end
  return 1
end

function pig_tick(dt)
  if not mp_world_host() then return end
  pig_ai_boot()
  pig_ai_time = pig_ai_time + dt
  if pig_flt > 0 then
    pig_flt = pig_flt - dt
    if pig_flt <= 0 then
      pig_flt = 0
      for s = 22, 25 do
        if entity.alive(s) == 1 then entity.color(s, 1, 1, 1) end
      end
    end
  end
  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)
  local pspeed = player.get(7)
  local tod = var.get("tod")
  local tod_delta = dt * 0.04

  for s = 22, 25 do
    if entity.alive(s) == 1 then
      if pig_panic_t[s] > 0 then
        pig_panic_t[s] = pig_panic_t[s] - dt
        if pig_panic_t[s] < 0 then pig_panic_t[s] = 0 end
      end
      local ex = entity.get(s, 0)
      local ey = entity.get(s, 1)
      local ez = entity.get(s, 2)
      if ey < world_min_y - 20 then
        entity.remove(s)
      else
        local bx = math.floor(ex)
        local by = math.floor(ey + 0.1)
        local bz = math.floor(ez)
        if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
        local cur_b = voxel.get(bx, by, bz)
        local above_b = voxel.get(bx, by + 1, bz)
        local below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
        local in_water = 0
        if cur_b == 6 or above_b == 6 then in_water = 1 end
        local shallow_here = 0
        local deep_here = 0
        if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
          shallow_here = 1
        elseif in_water == 1 then
          deep_here = 1
        end
        if in_water == 1 then
          pig_water_t[s] = pig_water_t[s] + dt
        else
          pig_water_t[s] = 0
        end
        local grounded_raw = entity.get(s, 6)
        local grounded = 0
        if grounded_raw and grounded_raw > 0.5 then grounded = 1 end
        local vx = entity.get(s, 3)
        local vy = entity.get(s, 4)
        local vz = entity.get(s, 5)

        local dx = ex - px
        local dy = ey - py
        local dz = ez - pz
        local d2 = 9999
        if math.abs(dx) <= 30 and math.abs(dy) <= 30 and math.abs(dz) <= 30 then
          d2 = dx * dx + dy * dy + dz * dz
        end

        pig_snd[s] = pig_snd[s] - dt
        if pig_snd[s] <= 0 then
          pig_snd[s] = random.range(4.0, 10.5)
          if d2 < 784 and random.range(0, 1) < 0.72 then pig_oink(s) end
        end
        if pig_vocal_cd[s] > 0 then pig_vocal_cd[s] = pig_vocal_cd[s] - dt end

        pig_ai_t[s] = pig_ai_t[s] - dt
        if pig_ai_t[s] <= 0 then
          pig_ai_t[s] = 0.16
          pig_ai_observe(s)
          ai.infer(s, 0)
        end

        local mx = pig_clamp(ai.action(s, 0), -1, 1)
        local mz = pig_clamp(ai.action(s, 1), -1, 1)
        local mag = math.sqrt(mx * mx + mz * mz)
        if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
        local sprint = pig_clamp(ai.action(s, 2), 0, 1)
        local roll_cmd = pig_clamp(ai.action(s, 3), -1, 1)
        local eat_cmd = ai.action(s, 4)
        local sleep_cmd = ai.action(s, 5)
        local graze_cmd = ai.action(s, 6)
        local vocal_cmd = ai.action(s, 7)

        if vocal_cmd > 0.6 and pig_vocal_cd[s] <= 0 and d2 < 900 then
          pig_vocal_cd[s] = 3.5
          pig_oink(s)
        end

        local panic_on = 0
        if pig_panic_t[s] > 0.05 then panic_on = 1 end
        local pdh = math.sqrt(dx * dx + dz * dz)
        local player_near = 0
        if pdh < 2.9 then player_near = 1 end

        -- Plant eating state: bend head down and bob (graze clip 0, 1.1 s),
        -- play grass rustle sounds, then remove the plant and restore hunger.
        local eating_hold = 0
        if pig_eat_t[s] > 0 then
          eating_hold = 1
          if panic_on == 1 or player_near == 1 or in_water == 1 then
            pig_eat_t[s] = 0
            entity.anim_speed(s, 1)
            entity.anim(s, 1, 1)
          else
            pig_eat_t[s] = pig_eat_t[s] - dt
            pig_eat_snd_t[s] = pig_eat_snd_t[s] - dt
            if pig_eat_snd_t[s] <= 0 then
              pig_eat_snd_t[s] = 0.45
              animal_eat_sound(ex, ey, ez)
            end
            pig_spd[s] = 0
            pig_rolling[s] = 0
            pig_sleeping[s] = 0
            pig_steer_x[s] = 0
            pig_steer_z[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, pig_yaw[s])
            entity.anim_speed(s, 1)
            entity.anim(s, 0, 0)
            if pig_eat_t[s] <= 0 then
              local epid = plant_eat_at(pig_eat_x[s], pig_eat_y[s], pig_eat_z[s])
              if epid ~= PLANT_NONE then
                plant_eat_pig = plant_eat_pig + 1
                pig_hunger[s] = pig_clamp(pig_hunger[s] + plant_gain("pig", epid), 0, 1)
                if random.range(0, 1) < 0.35 then pig_oink(s) end
              end
              pig_eat_t[s] = 0
              entity.anim_speed(s, 1)
              entity.anim(s, 1, 1)
            end
          end
        elseif panic_on == 0 and player_near == 0 and in_water == 0 and grounded == 1 and eat_cmd > 0.15 and pig_plant_pid[s] ~= PLANT_NONE then
          local epx = pig_plant_x[s] + 0.5 - ex
          local epz = pig_plant_z[s] + 0.5 - ez
          if epx * epx + epz * epz <= 2.56 then
            eating_hold = 1
            pig_eat_t[s] = plant_eat_duration("pig")
            pig_eat_x[s] = pig_plant_x[s]
            pig_eat_y[s] = pig_plant_y[s]
            pig_eat_z[s] = pig_plant_z[s]
            pig_eat_snd_t[s] = 0.45
            pig_yaw[s] = math.atan2(epx, epz)
            pig_steer_x[s] = 0
            pig_steer_z[s] = 0
            pig_spd[s] = 0
            pig_rolling[s] = 0
            pig_sleeping[s] = 0
            pig_linger_x[s] = ex
            pig_linger_z[s] = ez
            pig_linger_t[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, pig_yaw[s])
            entity.anim_speed(s, 1)
            entity.anim(s, 1, 1)
            entity.anim(s, 0, 0)
            animal_eat_sound(ex, ey, ez)
          end
        end

        if eating_hold == 0 then
        local sleeping = 0
        if in_water == 0 and panic_on == 0 and player_near == 0 then
          if sleep_cmd > 0.30 then sleeping = 1
          elseif pig_sleeping[s] == 1 and sleep_cmd > 0.15 then sleeping = 1 end
        end
        local rolling = 0
        if sleeping == 0 and shallow_here == 1 and in_water == 1 and pig_water_t[s] <= 1.2 and panic_on == 0 then
          if roll_cmd > 0.5 then rolling = 1
          elseif pig_rolling[s] == 1 and roll_cmd > 0.1 then rolling = 1 end
        end

        if panic_on == 1 then
          local hdist = math.sqrt(dx * dx + dz * dz)
          if sprint < 0.85 then sprint = 0.85 end
          if hdist > 0.01 then
            local ux = dx / hdist
            local uz = dz / hdist
            if mag < 0.1 or (mx * ux + mz * uz) < 0.15 then
              mx = ux
              mz = uz
              mag = 1
            end
          end
        end
        if panic_on == 0 and player_near == 1 and pdh > 0.01 then
          local ux = dx / pdh
          local uz = dz / pdh
          if mag < 0.65 or (mx * ux + mz * uz) < 0.25 then
            mx = ux * 0.9
            mz = uz * 0.9
            mag = 0.9
          end
        end
        if in_water == 1 and pig_water_t[s] > 2.0 then
          local shl = math.sqrt(pig_shore_x[s] * pig_shore_x[s] + pig_shore_z[s] * pig_shore_z[s])
          if shl > 0.01 then
            local ux = pig_shore_x[s] / shl
            local uz = pig_shore_z[s] / shl
            local w = 0.75
            if panic_on == 1 then w = 0.4 end
            local nx = mx * (1 - w) + ux * w
            local nz = mz * (1 - w) + uz * w
            local nl = math.sqrt(nx * nx + nz * nz)
            if nl > 0.001 then
              mx = nx / nl
              mz = nz / nl
              mag = 1
            end
            if sprint < 0.5 then sprint = 0.5 end
          end
        end

        -- Natural steering: smooth the AI's desired direction and limit turn
        -- rate so animals turn gradually instead of spinning in place.
        local dmag = math.sqrt(mx * mx + mz * mz)
        if dmag > 1 then mx = mx / dmag mz = mz / dmag dmag = 1 end
        -- Anti-linger safety: awake animals that stay in one small area start
        -- drifting toward fresh ground (biased east/+X where food lies).
        if sleeping == 0 and rolling == 0 and panic_on == 0 and in_water == 0 and grounded == 1 then
          local ldx = ex - pig_linger_x[s]
          local ldz = ez - pig_linger_z[s]
          if ldx * ldx + ldz * ldz > 4.84 then
            pig_linger_x[s] = ex
            pig_linger_z[s] = ez
            pig_linger_t[s] = 0
          else
            pig_linger_t[s] = pig_linger_t[s] + dt
            if pig_linger_t[s] > 5.0 then
              local wx2 = 0.60 + 0.30 * math.sin(pig_ai_time * 0.8 + s * 1.7)
              local wz2 = 0.45 * math.cos(pig_ai_time * 0.6 + s * 2.3)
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
          pig_linger_x[s] = ex
          pig_linger_z[s] = ez
          pig_linger_t[s] = 0
        end
        local sk = math.min(1, dt * 7)
        if dmag < 0.08 or sleeping == 1 or rolling == 1 then sk = math.min(1, dt * 12) end
        if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
        pig_steer_x[s] = pig_steer_x[s] + (mx - pig_steer_x[s]) * sk
        pig_steer_z[s] = pig_steer_z[s] + (mz - pig_steer_z[s]) * sk
        local sxv = pig_steer_x[s]
        local szv = pig_steer_z[s]
        local sm = math.sqrt(sxv * sxv + szv * szv)
        if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
        if sm < 0.05 and dmag < 0.05 then
          sxv = 0
          szv = 0
          sm = 0
          pig_steer_x[s] = 0
          pig_steer_z[s] = 0
        end
        mx = sxv
        mz = szv
        mag = sm

        local drain = animal_hunger_drain("pig") + sprint * animal_sprint_drain("pig")
        if sleeping == 1 then drain = drain * 0.4 end
        pig_hunger[s] = pig_clamp(pig_hunger[s] - drain * dt, 0, 1)

        local posed = pig_apply_pose(s, ex, ey, ez, sleeping, rolling, dt, shallow_here)
        pig_rolling[s] = rolling
        pig_sleeping[s] = sleeping
        if posed == 1 then
          pig_spd[s] = 0
          pig_vocal_cd[s] = pig_vocal_cd[s]
        else
          if pig_posed[s] == 1 then
            -- just returned upright at base
            ex = entity.get(s, 0)
            ey = entity.get(s, 1)
            ez = entity.get(s, 2)
            bx = math.floor(ex)
            by = math.floor(ey + 0.1)
            bz = math.floor(ez)
            if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
            cur_b = voxel.get(bx, by, bz)
            above_b = voxel.get(bx, by + 1, bz)
            below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
            in_water = 0
            if cur_b == 6 or above_b == 6 then in_water = 1 end
            shallow_here = 0
            deep_here = 0
            if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
              shallow_here = 1
            elseif in_water == 1 then
              deep_here = 1
            end
          end

          local bounce = 0
          if sleeping == 0 and rolling == 0 then
            local spd = 1.35 + sprint * 1.4
            if pig_slide_t[s] > 0 then
              pig_slide_t[s] = pig_slide_t[s] - dt
              local ang = 75 * pig_slide_sign[s]
              local ca = math.cos(ang)
              local sa = math.sin(ang)
              local nmx = mx * ca - mz * sa
              local nmz = mx * sa + mz * ca
              mx = nmx
              mz = nmz
            end
            local moved = spd * mag

            if sleeping == 0 and rolling == 0 and graze_cmd > 0.15 and in_water == 0 and grounded == 1 and moved < 0.5 and pig_hunger[s] < animal_grass_cap() and below_b == 2 then
              local hp = pig_hunger[s] + animal_grass_gain("pig") * dt
              if hp > animal_grass_cap() then hp = animal_grass_cap() end
              pig_hunger[s] = hp
            end

            local blocked = entity.get(s, 7)
            local h_blocked = (blocked == 1 or blocked == 3 or blocked == 4 or blocked == 5 or blocked == 6 or blocked == 7)
            local ax = math.floor(ex + mx * 0.65)
            local az = math.floor(ez + mz * 0.65)
            local ax2 = math.floor(ex + mx * 1.0)
            local az2 = math.floor(ez + mz * 1.0)
            if in_water == 1 and shallow_here == 0 then
              local ahead1 = voxel.get(ax, by, az)
              local ahead2 = voxel.get(ax, by + 1, az)
              local far1 = voxel.get(ax2, by, az2)
              local far2 = voxel.get(ax2, by + 1, az2)
              local shore_near = (ahead1 ~= 0 and ahead1 ~= 6 and ahead2 == 0) or (far1 ~= 0 and far1 ~= 6 and far2 == 0)
              if shore_near or h_blocked then
                vy = 10.8
                if spd < 2.5 then spd = 2.5 end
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
              if (step1 or step2 or h_blocked) and above_b == 0 and (grounded == 1 or shallow_here == 1) then
                vy = 10.6
                if spd < 2.3 then spd = 2.3 end
              elseif grounded == 0 then
                if spd < 2.3 then spd = 2.3 end
              end

              if moved > 0.25 then
                pig_stuck[s] = pig_stuck[s] + dt
                if pig_stuck[s] >= 0.55 then
                  local mdx = ex - pig_px[s]
                  local mdz = ez - pig_pz[s]
                  pig_px[s] = ex
                  pig_pz[s] = ez
                  pig_stuck[s] = 0
                  if mdx * mdx + mdz * mdz < 0.04 and grounded == 1 then
                    pig_slide_t[s] = 0.45
                    pig_slide_sign[s] = -pig_slide_sign[s]
                  end
                end
              else
                pig_stuck[s] = 0
                pig_px[s] = ex
                pig_pz[s] = ez
              end
            end

            local sepx = 0
            local sepz = 0
            for o = 22, 25 do
              if o ~= s and entity.alive(o) == 1 then
                local ddx = ex - entity.get(o, 0)
                local ddz = ez - entity.get(o, 2)
                local dd2 = ddx * ddx + ddz * ddz
                if dd2 < 1.8225 and dd2 > 0.0001 then
                  local dd = math.sqrt(dd2)
                  local push = (1.35 - dd) / 1.35
                  sepx = sepx + ddx / dd * push
                  sepz = sepz + ddz / dd * push
                end
              end
            end
            for o = 13, 18 do
              if entity.alive(o) == 1 then
                local ddx = ex - entity.get(o, 0)
                local ddz = ez - entity.get(o, 2)
                local dd2 = ddx * ddx + ddz * ddz
                if dd2 < 1.1025 and dd2 > 0.0001 then
                  local dd = math.sqrt(dd2)
                  local push = (1.05 - dd) / 1.05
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
                  sepx = sepx + ddx / dd * push * 0.8
                  sepz = sepz + ddz / dd * push * 0.8
                end
              end
            end
            local sl = math.sqrt(sepx * sepx + sepz * sepz)
            if sl > 1.5 then
              sepx = sepx / sl * 1.5
              sepz = sepz / sl * 1.5
            end
            local vx2 = mx * spd + sepx * 2.4
            local vz2 = mz * spd + sepz * 2.4
            entity.gravity(s, 1)
            entity.velocity(s, vx2, vy, vz2)
            if moved > 0.12 then
              local tyaw = math.atan2(vx2, vz2)
              local trate = 150 * dt
              if panic_on == 1 then trate = 220 * dt end
              pig_yaw[s] = pig_turn_toward(pig_yaw[s], tyaw, trate)
            end
            local facing = pig_yaw[s]
            if moved <= 0.12 and sleeping == 0 and rolling == 0 then
              facing = pig_wrap_deg(facing + math.sin(pig_ai_time * 0.7 + s * 1.9) * 16)
            end
            entity.yaw(s, facing)
            pig_spd[s] = moved

            if in_water == 1 or (grounded == 0 and vy < -1.0) then
              entity.anim(s, 2, 1)
            elseif graze_cmd > 0.15 and moved < 0.5 and below_b == 2 then
              entity.anim(s, 0, 1)
            elseif moved > 0.25 then
              entity.anim(s, 3, 1)
            else
              entity.anim(s, 1, 1)
            end
          else
            pig_spd[s] = 0
            entity.velocity(s, 0, 0, 0)
            entity.anim(s, 1, 1)
          end
        end
        end
      end
    end
  end
end

function pig_flock_tick()
  if not mp_world_host() then return end
  local px = player.get(0)
  local pz = player.get(2)
  local alive = 0
  local away = 0
  for s = 22, 25 do
    if entity.alive(s) == 1 then
      alive = alive + 1
      local dx = entity.get(s, 0) - px
      local dz = entity.get(s, 2) - pz
      if math.abs(dx) > 80 or math.abs(dz) > 80 or dx * dx + dz * dz > 6400 then away = away + 1 end
    end
  end
  if alive > 0 and away == alive then
    for s = 22, 25 do
      entity.remove(s)
    end
    alive = 0
  end
  if alive <= 1 then
    spawn_pig_sounder()
  end
end

function hit_pig(slot)
  if slot < 22 or slot > 25 or entity.alive(slot) ~= 1 then return end
  if mp_world_host() then
    pig_hit(slot, -1, net.me())
  else
    net.send(4, slot, 0, 0)
  end
end

function on_pig_hit()
  if not mp_world_host() then return end
  local seat = event.who()
  local slot = event.x()
  if slot < 22 or slot > 25 or slot % 1 ~= 0 then return end
  if net.has(seat, 0) ~= 1 or entity.alive(slot) ~= 1 then return end
  local dx = net.remote(seat, 0, 0) - entity.get(slot, 0)
  local dy = net.remote(seat, 0, 1) - entity.get(slot, 1)
  local dz = net.remote(seat, 0, 2) - entity.get(slot, 2)
  if math.abs(dx) <= 6 and math.abs(dy) <= 6 and math.abs(dz) <= 6 and dx * dx + dy * dy + dz * dz <= 36 then
    pig_hit(slot, -1, seat)
  end
end

function on_pig_drop()
  if net.state() == 2 and event.who() == net.host_seat() and event.x() == net.me() then
    add_item(27, 2)
  end
end
