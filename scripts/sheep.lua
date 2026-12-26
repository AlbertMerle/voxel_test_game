-- Sheep driven by Pinecone AI (.pcnn model slot 2). Simple flocking grazers:
-- they eat wild carrots (head-down eating clip 0 for 1.6 s), graze grass,
-- sleep together at night, avoid deep water and keep personal space.
-- Observations match the shared 59-value pig layout (scripts/pigs.lua and
-- scripts/training/train_sheep_ai.lua); action 3 (roll) is unused for sheep.
-- Hunger is satiety 0..1 (1 = full / 100), see scripts/plants.lua. Sheep eat
-- wild carrots with their own 1.6 s three-bob head-down clip (model clip 0),
-- graze grass to 0.65, never roll/wallow in water, and spawn on free entity
-- slots 19, 30 and 31 (sheep_slots) up to a flock of 2-3.

sheep_hp = 0
shp_flt = 0
shp_ai_ready = false
shp_time = 0
shp_ai_t = {}
shp_hunger = {}
shp_yaw = {}
shp_sleeping = {}
shp_spd = {}
shp_px = {}
shp_pz = {}
shp_stuck = {}
shp_slide_t = {}
shp_slide_sign = {}
shp_snd = {}
shp_vocal_cd = {}
shp_water_t = {}
shp_panic_t = {}
shp_shore_x = {}
shp_shore_z = {}
shp_shore_d = {}
shp_eat_t = {}
shp_eat_x = {}
shp_eat_y = {}
shp_eat_z = {}
shp_eat_snd_t = {}
shp_plant_x = {}
shp_plant_y = {}
shp_plant_z = {}
shp_plant_pid = {}
shp_steer_x = {}
shp_steer_z = {}
shp_linger_x = {}
shp_linger_z = {}
shp_linger_t = {}
shp_sw_dx = 0
shp_sw_dz = 0
shp_sw_d = 24
shp_sh_dx = 0
shp_sh_dz = 0
shp_sh_d = 0

sheep_slots = {19, 30, 31}

function sheep_slot_valid(s)
  return s == 19 or s == 30 or s == 31
end

function sheep_slot_index(s)
  if s == 19 then return 0 end
  if s == 30 then return 1 end
  return 2
end

for si = 1, 3 do
  s = sheep_slots[si]
  shp_ai_t[s] = 0
  shp_hunger[s] = 0.7
  shp_yaw[s] = 0
  shp_sleeping[s] = 0
  shp_spd[s] = 0
  shp_px[s] = 0
  shp_pz[s] = 0
  shp_stuck[s] = 0
  shp_slide_t[s] = 0
  shp_slide_sign[s] = 1
  shp_snd[s] = 4
  shp_vocal_cd[s] = 0
  shp_water_t[s] = 0
  shp_panic_t[s] = 0
  shp_shore_x[s] = 0
  shp_shore_z[s] = 0
  shp_shore_d[s] = 0
  shp_eat_t[s] = 0
  shp_eat_x[s] = 0
  shp_eat_y[s] = 0
  shp_eat_z[s] = 0
  shp_eat_snd_t[s] = 0
  shp_plant_x[s] = 0
  shp_plant_y[s] = 0
  shp_plant_z[s] = 0
  shp_plant_pid[s] = PLANT_NONE
  shp_steer_x[s] = 0
  shp_steer_z[s] = 0
  shp_linger_x[s] = 0
  shp_linger_z[s] = 0
  shp_linger_t[s] = 0
end

function shp_clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function shp_wrap_deg(a)
  a = a % 360
  if a < 0 then a = a + 360 end
  return a
end

function shp_turn_toward(cur, target, max_step)
  local diff = ((target - cur + 540) % 360) - 180
  if diff > max_step then diff = max_step
  elseif diff < -max_step then diff = -max_step end
  return shp_wrap_deg(cur + diff)
end

function sheep_ai_boot()
  if shp_ai_ready then return end
  shp_ai_ready = true
  for si = 1, 3 do
    local s = sheep_slots[si]
    ai.enable(s, 2)
    ai.model(s, 2)
    ai.model_reset(s)
  end
end

function shp_scan_water_target(x, y, z, bx, by, bz, deep_here)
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
  shp_sw_dx = bdx
  shp_sw_dz = bdz
  shp_sw_d = bd
  if lbest < 999999 then
    shp_sh_dx = ldx
    shp_sh_dz = ldz
    shp_sh_d = ld
  else
    shp_sh_dx = 0
    shp_sh_dz = 0
    shp_sh_d = 0
  end
end

function sheep_ai_observe(s)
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
  shp_scan_water_target(x, y, z, bx, by, bz, deep_here)

  plant_find_near("sheep", x, y, z, 32)
  local cn = plant_n
  if cn > 0 then
    shp_plant_x[s] = plant_nx[1]
    shp_plant_y[s] = plant_ny[1]
    shp_plant_z[s] = plant_nz[1]
    shp_plant_pid[s] = plant_npid[1]
  else
    shp_plant_x[s] = 0
    shp_plant_y[s] = 0
    shp_plant_z[s] = 0
    shp_plant_pid[s] = PLANT_NONE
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
  for oi = 1, 3 do
              local o = sheep_slots[oi]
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
  local sleepy = shp_clamp(tc * 0.5 + 0.5, 0, 1)
  local night = 0
  if tod >= 19 or tod < 5 then night = 1 end
  local night_close = 0
  if night == 1 and hc > 0 and nd < 5 then night_close = 1 end
  local near_plant = 0
  if cn > 0 and plant_nd[1] <= 2.56 and shp_hunger[s] < 0.80 then near_plant = 1 end

  local wt = shp_water_t[s]
  local panic = shp_clamp(shp_panic_t[s] / 5, 0, 1)
  local panic_flag = 0
  if shp_panic_t[s] > 0.05 then panic_flag = 1 end
  local player_close = shp_clamp((3.2 - pd) / 3.2, 0, 1)
  local space_press = 0
  if hc > 0 then space_press = shp_clamp((2.0 - nd) / 2.0, 0, 1) end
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
    shx = shp_clamp(shp_sh_dx / 24, -1, 1)
    shz = shp_clamp(shp_sh_dz / 24, -1, 1)
    shd = shp_clamp(shp_sh_d / 24, 0, 1)
    shp_shore_x[s] = shp_sh_dx
    shp_shore_z[s] = shp_sh_dz
    shp_shore_d[s] = shp_sh_d
  else
    shp_shore_x[s] = 0
    shp_shore_z[s] = 0
    shp_shore_d[s] = 0
  end

  local ch = 0
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, shp_hunger[s]) ch = ch + 1
  ai.observe(s, ch, sleepy) ch = ch + 1
  ai.observe(s, ch, night) ch = ch + 1
  ai.observe(s, ch, ts) ch = ch + 1
  ai.observe(s, ch, tc) ch = ch + 1
  ai.observe(s, ch, on_grass) ch = ch + 1
  ai.observe(s, ch, in_water) ch = ch + 1
  ai.observe(s, ch, shallow_here) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, shp_clamp(shp_spd[s] / 4, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep_here) ch = ch + 1
  for k = 1, 4 do
    if k <= cn then
      local dx = plant_nx[k] + 0.5 - x
      local dz = plant_nz[k] + 0.5 - z
      local d = math.sqrt(plant_nd[k])
      ai.observe(s, ch, shp_clamp(dx / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, shp_clamp(dz / 24, -1, 1)) ch = ch + 1
      ai.observe(s, ch, shp_clamp(d / 24, 0, 1)) ch = ch + 1
    else
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 0) ch = ch + 1
      ai.observe(s, ch, 1) ch = ch + 1
    end
  end
  local sdx = shp_sw_dx
  local sdz = shp_sw_dz
  local sd = shp_sw_d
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
  ai.observe(s, ch, shp_clamp(sdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(sdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(sd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(ndx / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(ndz / 16, -1, 1)) ch = ch + 1
  if hc > 0 then
    ai.observe(s, ch, shp_clamp(nd / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0.0625) ch = ch + 1
  end
  ai.observe(s, ch, close_n / 3) ch = ch + 1
  ai.observe(s, ch, mid_n / 3) ch = ch + 1
  ai.observe(s, ch, shp_clamp(pdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(pdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(pd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(pspeed / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, threat) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, shp_sleeping[s]) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  ai.observe(s, ch, near_plant) ch = ch + 1
  local ph = shp_time * 55 + s * 137
  local ph2 = shp_time * 0.35 + s * 53
  ai.observe(s, ch, math.sin(ph)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph)) ch = ch + 1
  ai.observe(s, ch, math.sin(ph2)) ch = ch + 1
  ai.observe(s, ch, math.cos(ph2)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(wt / 8, 0, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp((wt - 1.2) / 3, 0, 1)) ch = ch + 1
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

function shp_clear_slot(s)
  local i = sheep_slot_index(s)
  local d = 1
  while i > 0 do d = d * 9 i = i - 1 end
  local q = sheep_hp / d
  local old = (q - (q % 1)) % 9
  sheep_hp = sheep_hp - old * d
end

function sheep_voice(s, dead)
  if entity.alive(s) ~= 1 then return end
  local x = entity.get(s, 0)
  local y = entity.get(s, 1) + 0.5
  local z = entity.get(s, 2)
  if dead then
    play_at(21, x, y, z, 0.8, 24, 1.35)
  else
    play_at(20, x, y, z, 0.7, 24, 1.35)
  end
end

function shp_hit(s, v, attacker)
  local i = sheep_slot_index(s)
  local d = 1
  while i > 0 do d = d * 9 i = i - 1 end
  local q = sheep_hp / d
  local old = (q - (q % 1)) % 9
  if v < 0 then
    v = old + 1
    if v < 8 then
      entity.color(s, 1, 0.25, 0.25)
      shp_flt = 0.14
      shp_panic_t[s] = 5.5
    end
  end
  if v > 8 then v = 8 end
  if v > old then
    sheep_voice(s, v >= 8)
    raise_animal_panic(entity.get(s, 0), entity.get(s, 1), entity.get(s, 2))
  end
  sheep_hp = sheep_hp + (v - old) * d
  if v >= 8 then
    particle.place(13, entity.get(s, 0), entity.get(s, 1) + 0.5, entity.get(s, 2))
    particle.life(13, 1.3)
    particle.size(13, 0.14, 0.55)
    particle.velocity(13, 0, 1.1, 0, 0.6)
    particle.color(13, 0.95, 0.94, 0.90, 0.85)
    particle.texture(13, -1)
    particle.burst(13, 14)
    if not mp.in_game or attacker == net.me() then add_item(27, 2) end
    entity.remove(s)
  end
end

function spawn_sheep_flock()
  sheep_ai_boot()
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
  for cs = 13, 18 do
    if entity.alive(cs) == 1 then
      local ddx = entity.get(cs, 0) - cx
      local ddz = entity.get(cs, 2) - cz
      if ddx * ddx + ddz * ddz < 256 then return end
    end
  end
  if voxel.get(cx, world_top_at(cx, cz), cz) ~= 2 then return end
  local want = irand(2, 3)
  local made = 0
  local tries = 0
  local first_slot = 0
  local si = 1
  while made < want and tries < 16 and si <= 3 do
    local s = sheep_slots[si]
    if entity.alive(s) == 0 then
      local x = cx + irand(-3, 3)
      local z = cz + irand(-3, 3)
      local top = world_top_at(x, z)
      if voxel.get(x, top, z) == 2 and voxel.get(x, top + 1, z) == 0 then
        local yaw = random.range(0, 360)
        entity.spawn(s, x + 0.5, top + 1, z + 0.5, 0.76, 0.95, 1.05, 1, 1, 1)
        entity.model(s, 23)
        entity.solid(s, 0)
        entity.gravity(s, 1)
        entity.yaw(s, yaw)
        entity.anim(s, 1, 1)
        entity.hitbox(s, 0, 0, 0, 0.72, 0.95, 1.0)
        entity.roll(s, 0)
        shp_hunger[s] = random.range(0.55, 0.85)
        shp_ai_t[s] = random.range(0.04, 0.14)
        shp_yaw[s] = yaw
        shp_sleeping[s] = 0
        shp_spd[s] = 0
        shp_px[s] = x + 0.5
        shp_pz[s] = z + 0.5
        shp_stuck[s] = 0
        shp_slide_t[s] = 0
        shp_slide_sign[s] = 1
        shp_snd[s] = random.range(3.0, 7.0)
        shp_vocal_cd[s] = 0
        shp_water_t[s] = 0
        shp_panic_t[s] = 0
        shp_shore_x[s] = 0
        shp_shore_z[s] = 0
        shp_shore_d[s] = 0
        shp_eat_t[s] = 0
        shp_eat_x[s] = 0
        shp_eat_y[s] = 0
        shp_eat_z[s] = 0
        shp_eat_snd_t[s] = 0
        shp_plant_x[s] = 0
        shp_plant_y[s] = 0
        shp_plant_z[s] = 0
        shp_plant_pid[s] = PLANT_NONE
        shp_steer_x[s] = 0
        shp_steer_z[s] = 0
        shp_linger_x[s] = x + 0.5
        shp_linger_z[s] = z + 0.5
        shp_linger_t[s] = 0
        ai.model_reset(s)
        sheep_ai_observe(s)
        ai.infer(s, 2)
        shp_clear_slot(s)
        shp_hit(s, 0)
        if first_slot == 0 then first_slot = s end
        made = made + 1
        si = si + 1
      end
    else
      si = si + 1
    end
    tries = tries + 1
  end
  if made == 1 then entity.remove(first_slot) end
end

function sheep_tick(dt)
  if not mp_world_host() then return end
  sheep_ai_boot()
  shp_time = shp_time + dt
  if shp_flt > 0 then
    shp_flt = shp_flt - dt
    if shp_flt <= 0 then
      shp_flt = 0
      for si = 1, 3 do
    local s = sheep_slots[si]
        if entity.alive(s) == 1 then entity.color(s, 1, 1, 1) end
      end
    end
  end
  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)

  for si = 1, 3 do
    local s = sheep_slots[si]
    if entity.alive(s) == 1 then
      if shp_panic_t[s] > 0 then
        shp_panic_t[s] = shp_panic_t[s] - dt
        if shp_panic_t[s] < 0 then shp_panic_t[s] = 0 end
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
          shp_water_t[s] = shp_water_t[s] + dt
        else
          shp_water_t[s] = 0
        end
        local grounded_raw = entity.get(s, 6)
        local grounded = 0
        if grounded_raw and grounded_raw > 0.5 then grounded = 1 end
        local vy = entity.get(s, 4)
        local dx = ex - px
        local dy = ey - py
        local dz = ez - pz
        local d2 = 9999
        if math.abs(dx) <= 30 and math.abs(dy) <= 30 and math.abs(dz) <= 30 then
          d2 = dx * dx + dy * dy + dz * dz
        end

        shp_snd[s] = shp_snd[s] - dt
        if shp_snd[s] <= 0 then
          shp_snd[s] = random.range(5.0, 11.0)
          if d2 < 700 and shp_vocal_cd[s] <= 0 then
            shp_vocal_cd[s] = 4.0
            play_at(19, ex, ey + 0.5, ez, 0.35, 22, random.range(1.35, 1.55))
          end
        end
        if shp_vocal_cd[s] > 0 then shp_vocal_cd[s] = shp_vocal_cd[s] - dt end

        shp_ai_t[s] = shp_ai_t[s] - dt
        if shp_ai_t[s] <= 0 then
          shp_ai_t[s] = 0.16
          sheep_ai_observe(s)
          ai.infer(s, 2)
        end

        local mx = shp_clamp(ai.action(s, 0), -1, 1)
        local mz = shp_clamp(ai.action(s, 1), -1, 1)
        local mag = math.sqrt(mx * mx + mz * mz)
        if mag > 1 then mx = mx / mag mz = mz / mag mag = 1 end
        local sprint = shp_clamp(ai.action(s, 2), 0, 1)
        local eat_cmd = ai.action(s, 4)
        local sleep_cmd = ai.action(s, 5)
        local graze_cmd = ai.action(s, 6)
        local vocal_cmd = ai.action(s, 7)

        if vocal_cmd > 0.6 and shp_vocal_cd[s] <= 0 and d2 < 900 then
          shp_vocal_cd[s] = 4.0
          play_at(19, ex, ey + 0.5, ez, 0.4, 24, random.range(1.35, 1.55))
        end

        local panic_on = 0
        if shp_panic_t[s] > 0.05 then panic_on = 1 end
        local pdh = math.sqrt(dx * dx + dz * dz)
        local player_near = 0
        if pdh < 2.9 then player_near = 1 end

        local eating_hold = 0
        if shp_eat_t[s] > 0 then
          eating_hold = 1
          if panic_on == 1 or player_near == 1 or in_water == 1 then
            shp_eat_t[s] = 0
            entity.anim_speed(s, 1)
            entity.anim(s, 1, 1)
          else
            shp_eat_t[s] = shp_eat_t[s] - dt
            shp_eat_snd_t[s] = shp_eat_snd_t[s] - dt
            if shp_eat_snd_t[s] <= 0 then
              shp_eat_snd_t[s] = 0.45
              animal_eat_sound(ex, ey, ez)
            end
            shp_spd[s] = 0
            shp_sleeping[s] = 0
            shp_steer_x[s] = 0
            shp_steer_z[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
            entity.anim_speed(s, 1)
            entity.anim(s, 0, 0)
            if shp_eat_t[s] <= 0 then
              local epid = plant_eat_at(shp_eat_x[s], shp_eat_y[s], shp_eat_z[s])
              if epid ~= PLANT_NONE then
                plant_eat_sheep = plant_eat_sheep + 1
                shp_hunger[s] = shp_clamp(shp_hunger[s] + plant_gain("sheep", epid), 0, 1)
              end
              shp_eat_t[s] = 0
              entity.anim_speed(s, 1)
              entity.anim(s, 1, 1)
            end
          end
        elseif panic_on == 0 and player_near == 0 and in_water == 0 and grounded == 1 and eat_cmd > 0.15 and shp_hunger[s] < 0.82 and shp_plant_pid[s] ~= PLANT_NONE then
          local epx = shp_plant_x[s] + 0.5 - ex
          local epz = shp_plant_z[s] + 0.5 - ez
          if epx * epx + epz * epz <= 2.56 then
            eating_hold = 1
            shp_eat_t[s] = plant_eat_duration("sheep")
            shp_eat_x[s] = shp_plant_x[s]
            shp_eat_y[s] = shp_plant_y[s]
            shp_eat_z[s] = shp_plant_z[s]
            shp_eat_snd_t[s] = 0.45
            shp_yaw[s] = math.atan2(epx, epz)
            shp_steer_x[s] = 0
            shp_steer_z[s] = 0
            shp_spd[s] = 0
            shp_sleeping[s] = 0
            shp_linger_x[s] = ex
            shp_linger_z[s] = ez
            shp_linger_t[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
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
            elseif shp_sleeping[s] == 1 and sleep_cmd > 0.15 then sleeping = 1 end
          end

          if panic_on == 1 then
            if sprint < 0.85 then sprint = 0.85 end
            if pdh > 0.01 then
              local ux = dx / pdh
              local uz = dz / pdh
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
          if in_water == 1 and shp_water_t[s] > 1.5 then
            local shl = math.sqrt(shp_shore_x[s] * shp_shore_x[s] + shp_shore_z[s] * shp_shore_z[s])
            if shl > 0.01 then
              local ux = shp_shore_x[s] / shl
              local uz = shp_shore_z[s] / shl
              local w = 0.78
              if panic_on == 1 then w = 0.4 end
              local nx = mx * (1 - w) + ux * w
              local nz = mz * (1 - w) + uz * w
              local nl = math.sqrt(nx * nx + nz * nz)
              if nl > 0.001 then
                mx = nx / nl
                mz = nz / nl
                mag = 1
              end
              if sprint < 0.55 then sprint = 0.55 end
            end
          end

          local dmag = math.sqrt(mx * mx + mz * mz)
          if dmag > 1 then mx = mx / dmag mz = mz / dmag dmag = 1 end
          if sleeping == 0 and panic_on == 0 and in_water == 0 and grounded == 1 then
            local ldx = ex - shp_linger_x[s]
            local ldz = ez - shp_linger_z[s]
            if ldx * ldx + ldz * ldz > 4.84 then
              shp_linger_x[s] = ex
              shp_linger_z[s] = ez
              shp_linger_t[s] = 0
            else
              shp_linger_t[s] = shp_linger_t[s] + dt
              if shp_linger_t[s] > 5.0 then
                local wx2 = 0.60 + 0.30 * math.sin(shp_time * 0.8 + s * 1.7)
                local wz2 = 0.45 * math.cos(shp_time * 0.6 + s * 2.3)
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
            shp_linger_x[s] = ex
            shp_linger_z[s] = ez
            shp_linger_t[s] = 0
          end
          local sk = math.min(1, dt * 7)
          if dmag < 0.08 or sleeping == 1 then sk = math.min(1, dt * 12) end
          if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
          shp_steer_x[s] = shp_steer_x[s] + (mx - shp_steer_x[s]) * sk
          shp_steer_z[s] = shp_steer_z[s] + (mz - shp_steer_z[s]) * sk
          local sxv = shp_steer_x[s]
          local szv = shp_steer_z[s]
          local sm = math.sqrt(sxv * sxv + szv * szv)
          if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
          if sm < 0.05 and dmag < 0.05 then
            sxv = 0
            szv = 0
            sm = 0
            shp_steer_x[s] = 0
            shp_steer_z[s] = 0
          end
          mx = sxv
          mz = szv
          mag = sm

          local drain = animal_hunger_drain("sheep") + sprint * animal_sprint_drain("sheep")
          if sleeping == 1 then drain = drain * 0.4 end
          shp_hunger[s] = shp_clamp(shp_hunger[s] - drain * dt, 0, 1)

          shp_sleeping[s] = sleeping
          if sleeping == 1 then
            shp_spd[s] = 0
            entity.gravity(s, 1)
            entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
            entity.anim(s, 1, 1)
          else
            local spd = 1.3 + sprint * 1.3
            if shp_slide_t[s] > 0 then
              shp_slide_t[s] = shp_slide_t[s] - dt
              local ang = 75 * shp_slide_sign[s]
              local ca = math.cos(ang)
              local sa = math.sin(ang)
              local nmx = mx * ca - mz * sa
              local nmz = mx * sa + mz * ca
              mx = nmx
              mz = nmz
            end
            local moved = spd * mag

            if graze_cmd > 0.15 and in_water == 0 and grounded == 1 and moved < 0.5 and shp_hunger[s] < animal_grass_cap() and below_b == 2 then
              local hp = shp_hunger[s] + animal_grass_gain("sheep") * dt
              if hp > animal_grass_cap() then hp = animal_grass_cap() end
              shp_hunger[s] = hp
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
                shp_stuck[s] = shp_stuck[s] + dt
                if shp_stuck[s] >= 0.55 then
                  local mdx = ex - shp_px[s]
                  local mdz = ez - shp_pz[s]
                  shp_px[s] = ex
                  shp_pz[s] = ez
                  shp_stuck[s] = 0
                  if mdx * mdx + mdz * mdz < 0.04 and grounded == 1 then
                    shp_slide_t[s] = 0.45
                    shp_slide_sign[s] = -shp_slide_sign[s]
                  end
                end
              else
                shp_stuck[s] = 0
                shp_px[s] = ex
                shp_pz[s] = ez
              end
            end

            local sepx = 0
            local sepz = 0
            for oi = 1, 3 do
              local o = sheep_slots[oi]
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
              shp_yaw[s] = shp_turn_toward(shp_yaw[s], tyaw, trate)
            end
            local facing = shp_yaw[s]
            if moved <= 0.12 then
              facing = shp_wrap_deg(facing + math.sin(shp_time * 0.7 + s * 1.9) * 16)
            end
            entity.yaw(s, facing)
            shp_spd[s] = moved

            if in_water == 1 or (grounded == 0 and vy < -1.0) then
              entity.anim(s, 2, 1)
            elseif graze_cmd > 0.15 and moved < 0.5 and below_b == 2 and grounded == 1 then
              entity.anim(s, 0, 1)
            elseif moved > 0.2 then
              entity.anim(s, 2, 1)
            else
              entity.anim(s, 1, 1)
            end
          end
        end
      end
    end
  end
end

function sheep_flock_tick()
  if not mp_world_host() then return end
  local px = player.get(0)
  local pz = player.get(2)
  local alive = 0
  local away = 0
  for si = 1, 3 do
    local s = sheep_slots[si]
    if entity.alive(s) == 1 then
      alive = alive + 1
      local dx = entity.get(s, 0) - px
      local dz = entity.get(s, 2) - pz
      if math.abs(dx) > 80 or math.abs(dz) > 80 or dx * dx + dz * dz > 6400 then away = away + 1 end
    end
  end
  if alive > 0 and away == alive then
    for si = 1, 3 do
    local s = sheep_slots[si]
      entity.remove(s)
    end
    alive = 0
  end
  if alive <= 1 then
    spawn_sheep_flock()
  end
end

function hit_sheep(slot)
  if not sheep_slot_valid(slot) or entity.alive(slot) ~= 1 then return end
  if mp_world_host() then
    shp_hit(slot, -1, net.me())
  end
end

function on_sheep_hit()
  if not mp_world_host() then return end
  local seat = event.who()
  local slot = event.x()
  if not sheep_slot_valid(slot) or slot % 1 ~= 0 then return end
  if net.has(seat, 0) ~= 1 or entity.alive(slot) ~= 1 then return end
  local dx = net.remote(seat, 0, 0) - entity.get(slot, 0)
  local dy = net.remote(seat, 0, 1) - entity.get(slot, 1)
  local dz = net.remote(seat, 0, 2) - entity.get(slot, 2)
  if math.abs(dx) <= 6 and math.abs(dy) <= 6 and math.abs(dz) <= 6 and dx * dx + dy * dy + dz * dz <= 36 then
    shp_hit(slot, -1, seat)
  end
end
