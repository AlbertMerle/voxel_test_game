-- Sheep driven by Pinecone AI (.pcnn model slot 2, 11,246 params Q8).
-- Shared dynamic entity pool 128..163 managed by scripts/animal_manager.lua.
-- Minecraft-style behavior: stand still and rotate head independently (bone 1)
-- via entity.head(s, 1, yaw, pitch), walk faster in committed bursts to a
-- chosen waypoint, seek wild carrots when hunger <= 0.35, stay wary of players,
-- never roll in water, and sprint away from attacker when panicked.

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
shp_flee_x = {}
shp_flee_z = {}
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
shp_move_urge = {}
shp_move_t = {}
shp_goal_x = {}
shp_goal_z = {}
shp_look_cue = {}
shp_look_t = {}
shp_sh_dx = 0
shp_sh_dz = 0
shp_sh_d = 0

-- Fields initialized lazily in sheep_wake_slot() to keep the 16k table pool small.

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
end

function sheep_voice(s, dead)
  if net.is_server() or entity.alive(s) ~= 1 then return end
  local x = entity.get(s, 0)
  local y = entity.get(s, 1) + 0.5
  local z = entity.get(s, 2)
  if dead then play_at(21, x, y, z, 0.8, 24, 1.35)
  else play_at(20, x, y, z, 0.7, 24, 1.35) end
end

function sheep_wake_slot(s, x, y, z, yaw, hunger, panic_t, flee_x, flee_z)
  sheep_ai_boot()
  entity.spawn(s, x, y, z, 0.76, 0.95, 1.05, 1, 1, 1)
  entity.model(s, 23)
  entity.solid(s, 0)
  entity.gravity(s, 1)
  entity.yaw(s, yaw)
  entity.anim(s, 1, 1)
  entity.hitbox(s, 0, 0, 0, 0.72, 0.95, 1.0)
  entity.roll(s, 0)
  shp_hunger[s] = hunger or 0.7
  shp_ai_t[s] = random.range(0.04, 0.16)
  shp_yaw[s] = yaw or 0
  shp_sleeping[s] = 0
  shp_spd[s] = 0
  shp_px[s] = x
  shp_pz[s] = z
  shp_stuck[s] = 0
  shp_slide_t[s] = 0
  shp_slide_sign[s] = 1
  shp_snd[s] = random.range(3.5, 9.0)
  shp_vocal_cd[s] = 0
  shp_water_t[s] = 0
  shp_panic_t[s] = panic_t or 0
  shp_flee_x[s] = flee_x or x
  shp_flee_z[s] = flee_z or z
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
  shp_move_urge[s] = 0
  shp_move_t[s] = random.range(3.0, 8.0)
  shp_goal_x[s] = x
  shp_goal_z[s] = z
  shp_look_cue[s] = random.range(-0.8, 0.8)
  shp_look_t[s] = random.range(1.5, 4.0)
  ai.enable(s, 2)
  ai.model(s, 2)
  ai.model_reset(s)
  sheep_ai_observe(s)
  ai.infer(s, 2)
end

function shp_scan_shore(x, y, z, bx, by, bz)
  local lbest = 999999
  local ldx, ldz, ld = 0, 0, 0
  local r = 8
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 4 then
        local wy = top + 1
        if wy >= by - 4 and wy <= by + 4 then
          local id = voxel.get(tx, wy, tz)
          local tb = voxel.get(tx, top, tz)
          if id == 0 and tb ~= 0 and tb ~= 6 then
            local lx = tx + 0.5 - x
            local lz = tz + 0.5 - z
            local ld2 = lx * lx + lz * lz
            if ld2 < lbest then lbest = ld2 ldx = lx ldz = lz ld = math.sqrt(ld2) end
          end
        end
      end
    end
  end
  if lbest < 999999 then
    shp_sh_dx = ldx shp_sh_dz = ldz shp_sh_d = ld
  else
    shp_sh_dx = 0 shp_sh_dz = 0 shp_sh_d = 0
  end
end

function shp_update_goals(s, x, z, dt)
  shp_look_t[s] = shp_look_t[s] - dt
  if shp_look_t[s] <= 0 then
    shp_look_t[s] = random.range(1.5, 4.0)
    if random.range(0, 1) < 0.25 then shp_look_cue[s] = 0
    else shp_look_cue[s] = random.range(-1, 1) end
  end
  shp_move_t[s] = shp_move_t[s] - dt
  if shp_move_urge[s] == 1 then
    local gdx = shp_goal_x[s] - x
    local gdz = shp_goal_z[s] - z
    if shp_move_t[s] <= 0 or gdx * gdx + gdz * gdz < 2.25 then
      shp_move_urge[s] = 0
      shp_move_t[s] = random.range(4.0, 9.5)
    end
  else
    if shp_move_t[s] <= 0 then
      if random.range(0, 1) < 0.35 then
        local ang = random.range(0, 6.28318)
        local dist = random.range(5, 14)
        shp_goal_x[s] = x + math.sin(ang) * dist
        shp_goal_z[s] = z + math.cos(ang) * dist
        shp_move_urge[s] = 1
        shp_move_t[s] = random.range(2.5, 5.5)
      else
        shp_move_t[s] = random.range(3.0, 7.0)
      end
    end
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
  local in_water = (cur_b == 6 or above_b == 6) and 1 or 0
  local shallow_here = 0
  local deep_here = 0
  if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
    shallow_here = 1
  elseif in_water == 1 then
    deep_here = 1
  end
  local on_grass = 1 - in_water
  if in_water == 1 then shp_scan_shore(x, y, z, bx, by, bz)
  else shp_sh_dx = 0 shp_sh_dz = 0 shp_sh_d = 0 end

  local cn = 0
  if shp_hunger[s] <= ANIMAL_HUNGRY_THRESH then
    plant_find_near("sheep", x, y, z, 28)
    cn = plant_n
  end
  if cn > 0 then
    shp_plant_x[s] = plant_nx[1]
    shp_plant_y[s] = plant_ny[1]
    shp_plant_z[s] = plant_nz[1]
    shp_plant_pid[s] = plant_npid[1]
  else
    shp_plant_x[s] = 0 shp_plant_y[s] = 0 shp_plant_z[s] = 0 shp_plant_pid[s] = PLANT_NONE
  end

  local hcx, hcz, hc = 0, 0, 0
  local close_n, mid_n, crowd_n = 0, 0, 0
  local ndx, ndz, nd = 0, 0, 999
  for o = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if o ~= s and animal_slot_species[o] == ANIMAL_SP_SHEEP and entity.alive(o) == 1 then
      local ox = entity.get(o, 0)
      local oz = entity.get(o, 2)
      local dx = ox - x
      local dz = oz - z
      local d = math.sqrt(dx * dx + dz * dz)
      if d < nd then nd = d ndx = dx ndz = dz end
      if d <= 4 then close_n = close_n + 1 end
      if d <= 10 then mid_n = mid_n + 1 end
      if d <= 1.5 then crowd_n = crowd_n + 1 end
      hcx = hcx + ox hcz = hcz + oz hc = hc + 1
    end
  end
  local hdx, hdz, hd = 0, 0, 1
  if hc > 0 then
    hdx = hcx / hc - x hdz = hcz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  else
    nd = 1 ndx = 0 ndz = 0
  end

  animal_nearest_player(x, y, z)
  local pdx = ap_dx local pdz = ap_dz local pd = ap_d local pspeed = ap_speed
  local threat = (pd < 7 and pspeed > 4.5) and 1 or 0
  local tod = var.get("tod")
  local ts = math.sin(tod * 15)
  local tc = math.cos(tod * 15)
  local sleepy = shp_clamp(tc * 0.5 + 0.5, 0, 1)
  local night = (tod >= 19 or tod < 5) and 1 or 0
  local night_close = (night == 1 and hc > 0 and nd < 5) and 1 or 0
  local near_plant = (cn > 0 and plant_nd[1] <= 2.56 and shp_hunger[s] <= ANIMAL_HUNGRY_THRESH) and 1 or 0

  local wt = shp_water_t[s]
  local panic = shp_clamp(shp_panic_t[s] / 5, 0, 1)
  local panic_flag = (shp_panic_t[s] > 0.05) and 1 or 0
  local player_close = shp_clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = (hc > 0) and shp_clamp((2.0 - nd) / 2.0, 0, 1) or 0
  local water_sleep_risk = (in_water == 1) and math.max(sleepy, night) or 0
  local shx, shz, shd = 0, 0, 0
  if in_water == 1 then
    shx = shp_clamp(shp_sh_dx / 24, -1, 1)
    shz = shp_clamp(shp_sh_dz / 24, -1, 1)
    shd = shp_clamp(shp_sh_d / 24, 0, 1)
    shp_shore_x[s] = shp_sh_dx shp_shore_z[s] = shp_sh_dz shp_shore_d[s] = shp_sh_d
  else
    shp_shore_x[s] = 0 shp_shore_z[s] = 0 shp_shore_d[s] = 0
  end

  local gdx, gdz = 0, 0
  if shp_move_urge[s] == 1 then
    local tx = shp_goal_x[s] - x
    local tz = shp_goal_z[s] - z
    local tl = math.sqrt(tx * tx + tz * tz)
    if tl > 0.05 then gdx = tx / tl gdz = tz / tl end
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
  ai.observe(s, ch, shp_clamp(shp_spd[s] / 3.9, 0, 1)) ch = ch + 1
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
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 1) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(ndx / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, shp_clamp(ndz / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, hc > 0 and shp_clamp(nd / 16, 0, 1) or 0.0625) ch = ch + 1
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
  ai.observe(s, ch, shp_move_urge[s]) ch = ch + 1
  ai.observe(s, ch, shp_look_cue[s]) ch = ch + 1
  ai.observe(s, ch, gdx) ch = ch + 1
  ai.observe(s, ch, gdz) ch = ch + 1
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

function sheep_tick(dt)
  sheep_ai_boot()
  shp_time = shp_time + dt
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_slot_species[s] == ANIMAL_SP_SHEEP and entity.alive(s) == 1 then
      if shp_panic_t[s] > 0 then
        shp_panic_t[s] = shp_panic_t[s] - dt
        if shp_panic_t[s] < 0 then shp_panic_t[s] = 0 end
      end
      local ex = entity.get(s, 0)
      local ey = entity.get(s, 1)
      local ez = entity.get(s, 2)
      if ey < world_min_y - 20 then
        animal_hibernate_slot(s)
      else
        local bx = math.floor(ex)
        local by = math.floor(ey + 0.1)
        local bz = math.floor(ez)
        if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
        local cur_b = voxel.get(bx, by, bz)
        local above_b = voxel.get(bx, by + 1, bz)
        local below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
        local in_water = (cur_b == 6 or above_b == 6) and 1 or 0
        local shallow_here = 0
        if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then shallow_here = 1 end
        if in_water == 1 then shp_water_t[s] = shp_water_t[s] + dt else shp_water_t[s] = 0 end
        local grounded = ((entity.get(s, 6) or 0) > 0.5) and 1 or 0
        local vy = entity.get(s, 4)
        animal_nearest_player(ex, ey, ez)
        local pdx = ap_dx local pdz = ap_dz local pdh = ap_d

        shp_snd[s] = shp_snd[s] - dt
        if shp_snd[s] <= 0 then
          shp_snd[s] = random.range(6.0, 12.0)
          if (not net.is_server()) and pdh < 26 and shp_vocal_cd[s] <= 0 then
            shp_vocal_cd[s] = 4.5
            play_at(19, ex, ey + 0.5, ez, 0.35, 22, random.range(1.35, 1.55))
          end
        end
        if shp_vocal_cd[s] > 0 then shp_vocal_cd[s] = shp_vocal_cd[s] - dt end

        shp_update_goals(s, ex, ez, dt)
        shp_ai_t[s] = shp_ai_t[s] - dt
        if shp_ai_t[s] <= 0 then
          shp_ai_t[s] = 0.20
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
        local tgt_hyaw = shp_clamp(ai.action(s, 8), -1, 1) * 70
        local tgt_hpitch = shp_clamp(ai.action(s, 9), -1, 1) * 35

        if vocal_cmd > 0.65 and shp_vocal_cd[s] <= 0 and (not net.is_server()) and pdh < 26 then
          shp_vocal_cd[s] = 4.5
          play_at(19, ex, ey + 0.5, ez, 0.4, 24, random.range(1.35, 1.55))
        end

        local panic_on = (shp_panic_t[s] > 0.05) and 1 or 0
        local player_near = (pdh < 4.8) and 1 or 0

        local eating_hold = 0
        if shp_eat_t[s] > 0 then
          eating_hold = 1
          if panic_on == 1 or in_water == 1 then
            shp_eat_t[s] = 0
            entity.anim(s, 1, 1)
          else
            shp_eat_t[s] = shp_eat_t[s] - dt
            shp_eat_snd_t[s] = shp_eat_snd_t[s] - dt
            if shp_eat_snd_t[s] <= 0 then
              shp_eat_snd_t[s] = 0.45
              if not net.is_server() then animal_eat_sound(ex, ey, ez) end
            end
            shp_spd[s] = 0 shp_sleeping[s] = 0
            shp_steer_x[s] = 0 shp_steer_z[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -32
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
            entity.anim(s, 0, 0)
            if shp_eat_t[s] <= 0 then
              local epid = plant_eat_at(shp_eat_x[s], shp_eat_y[s], shp_eat_z[s])
              if epid ~= PLANT_NONE then
                plant_eat_sheep = plant_eat_sheep + 1
                shp_hunger[s] = shp_clamp(shp_hunger[s] + plant_gain("sheep", epid), 0, 1)
              end
              shp_eat_t[s] = 0
              entity.anim(s, 1, 1)
            end
          end
        elseif panic_on == 0 and in_water == 0 and grounded == 1 and eat_cmd > 0.15 and shp_hunger[s] <= ANIMAL_HUNGRY_THRESH and shp_plant_pid[s] ~= PLANT_NONE then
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
            shp_steer_x[s] = 0 shp_steer_z[s] = 0 shp_spd[s] = 0 shp_sleeping[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -32
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
            entity.anim(s, 0, 0)
            if not net.is_server() then animal_eat_sound(ex, ey, ez) end
          end
        end

        local moved = 0
        if eating_hold == 0 then
          local sleeping = 0
          if in_water == 0 and panic_on == 0 and player_near == 0 then
            if sleep_cmd > 0.35 then sleeping = 1
            elseif shp_sleeping[s] == 1 and sleep_cmd > 0.18 then sleeping = 1 end
          end

          if panic_on == 1 then
            local fx = ex - shp_flee_x[s]
            local fz = ez - shp_flee_z[s]
            local fl = math.sqrt(fx * fx + fz * fz)
            if fl > 0.05 then mx = fx / fl mz = fz / fl mag = 1 end
            if sprint < 0.9 then sprint = 0.9 end
          elseif player_near == 1 and pdh > 0.05 then
            mx = -pdx / pdh * 0.95
            mz = -pdz / pdh * 0.95
            mag = 0.95
          end

          if in_water == 1 and shp_water_t[s] > 1.2 then
            local shl = math.sqrt(shp_shore_x[s] * shp_shore_x[s] + shp_shore_z[s] * shp_shore_z[s])
            if shl > 0.01 then
              mx = shp_shore_x[s] / shl
              mz = shp_shore_z[s] / shl
              mag = 1
              if sprint < 0.65 then sprint = 0.65 end
            end
          end

          if mag < 0.22 and panic_on == 0 and in_water == 0 then
            mx = 0 mz = 0 mag = 0
          end
          local sk = math.min(1, dt * ((mag < 0.08 or sleeping == 1) and 14 or 8))
          if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
          shp_steer_x[s] = shp_steer_x[s] + (mx - shp_steer_x[s]) * sk
          shp_steer_z[s] = shp_steer_z[s] + (mz - shp_steer_z[s]) * sk
          local sxv = shp_steer_x[s]
          local szv = shp_steer_z[s]
          local sm = math.sqrt(sxv * sxv + szv * szv)
          if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
          if sm < 0.10 and mag < 0.10 then
            sxv = 0 szv = 0 sm = 0
            shp_steer_x[s] = 0 shp_steer_z[s] = 0
          end
          mx = sxv mz = szv mag = sm

          shp_sleeping[s] = sleeping
          if sleeping == 1 then
            shp_spd[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -12
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, shp_yaw[s])
            entity.anim(s, 1, 1)
          else
            local spd = 2.05 + sprint * 1.85
            if shp_slide_t[s] > 0 then
              shp_slide_t[s] = shp_slide_t[s] - dt
              local ang = 75 * shp_slide_sign[s]
              local ca = math.cos(ang)
              local sa = math.sin(ang)
              local nmx = mx * ca - mz * sa
              local nmz = mx * sa + mz * ca
              mx = nmx mz = nmz
            end
            moved = spd * mag

            if graze_cmd > 0.2 and in_water == 0 and grounded == 1 and moved < 0.25 and shp_hunger[s] < animal_grass_cap() and (below_b == 2 or below_b == 23) then
              local hp = shp_hunger[s] + animal_grass_gain("sheep") * dt
              if hp > animal_grass_cap() then hp = animal_grass_cap() end
              shp_hunger[s] = hp
              tgt_hpitch = -28
            end

            if moved > 0.20 then
              local blocked = entity.get(s, 7)
              local h_blocked = (blocked == 1 or blocked == 3 or blocked == 4 or blocked == 5 or blocked == 6 or blocked == 7)
              local ax = math.floor(ex + mx * 0.65)
              local az = math.floor(ez + mz * 0.65)
              local ax2 = math.floor(ex + mx * 1.0)
              local az2 = math.floor(ez + mz * 1.0)
              if in_water == 1 and shallow_here == 0 then
                local ahead1 = voxel.get(ax, by, az)
                local ahead2 = voxel.get(ax, by + 1, az)
                if (ahead1 ~= 0 and ahead1 ~= 6 and ahead2 == 0) or h_blocked then
                  vy = 10.8 if spd < 2.6 then spd = 2.6 end
                elseif above_b == 6 then vy = 4.8
                elseif ey < by + 0.85 then vy = 3.8
                elseif vy < 0.3 then vy = 1.0 end
              else
                local ahead1 = voxel.get(ax, by, az)
                local ahead2 = voxel.get(ax, by + 1, az)
                local far1 = voxel.get(ax2, by, az2)
                local far2 = voxel.get(ax2, by + 1, az2)
                local step1 = (ahead1 ~= 0 and ahead1 ~= 6 and ahead1 ~= 10 and ahead1 ~= 11 and ahead2 == 0)
                local step2 = (far1 ~= 0 and far1 ~= 6 and far1 ~= 10 and far1 ~= 11 and far2 == 0)
                if (step1 or step2 or h_blocked) and above_b == 0 and (grounded == 1 or shallow_here == 1) then
                  vy = 10.6 if spd < 2.5 then spd = 2.5 end
                end
                shp_stuck[s] = shp_stuck[s] + dt
                if shp_stuck[s] >= 0.55 then
                  local mdx = ex - shp_px[s]
                  local mdz = ez - shp_pz[s]
                  shp_px[s] = ex shp_pz[s] = ez shp_stuck[s] = 0
                  if mdx * mdx + mdz * mdz < 0.04 and grounded == 1 then
                    shp_slide_t[s] = 0.45
                    shp_slide_sign[s] = -shp_slide_sign[s]
                  end
                end
              end
            else
              shp_stuck[s] = 0 shp_px[s] = ex shp_pz[s] = ez
            end

            local vx2 = mx * spd
            local vz2 = mz * spd
            entity.gravity(s, 1)
            entity.velocity(s, vx2, vy, vz2)
            if moved > 0.20 then
              local tyaw = math.atan2(vx2, vz2)
              local trate = (panic_on == 1) and (230 * dt) or (160 * dt)
              shp_yaw[s] = shp_turn_toward(shp_yaw[s], tyaw, trate)
            end
            entity.yaw(s, shp_yaw[s])
            shp_spd[s] = moved

            if in_water == 1 or (grounded == 0 and vy < -1.0) then
              entity.anim(s, 2, 1)
            elseif graze_cmd > 0.2 and moved < 0.25 and (below_b == 2 or below_b == 23) and grounded == 1 then
              entity.anim(s, 0, 1)
            elseif moved > 0.22 then
              entity.anim(s, 2, 1)
            else
              entity.anim(s, 1, 1)
            end
          end

          local drain = animal_hunger_drain("sheep") + shp_clamp(moved / 2.05, 0, 1) * animal_walk_drain("sheep") + sprint * animal_sprint_drain("sheep")
          if sleeping == 1 then drain = drain * 0.4 end
          shp_hunger[s] = shp_clamp(shp_hunger[s] - drain * dt, 0, 1)
        end

        local hk = math.min(1, dt * 6.5)
        animal_head_yaw[s] = animal_head_yaw[s] + (tgt_hyaw - animal_head_yaw[s]) * hk
        animal_head_pitch[s] = animal_head_pitch[s] + (tgt_hpitch - animal_head_pitch[s]) * hk
        entity.head(s, 1, animal_head_yaw[s], animal_head_pitch[s])
      end
    end
  end
end
