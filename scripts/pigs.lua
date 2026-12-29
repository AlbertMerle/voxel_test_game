-- Pigs driven by Pinecone AI (.pcnn model slot 0, 11,246 params Q8).
-- Shared dynamic entity pool 128..163 managed by scripts/animal_manager.lua.
-- Minecraft-style behavior: stand still and rotate head independently (bone 1)
-- via entity.head(s, 1, yaw, pitch), walk faster in committed bursts to a
-- chosen waypoint, seek wild carrots when hunger <= 0.35, stay wary of players,
-- and sprint away from attacker when panicked.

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
pig_flee_x = {}
pig_flee_z = {}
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
pig_move_urge = {}
pig_move_t = {}
pig_goal_x = {}
pig_goal_z = {}
pig_look_cue = {}
pig_look_t = {}

-- Fields initialized lazily in pig_wake_slot() to keep the 16k table pool small.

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
end

function pig_wake_slot(s, x, y, z, yaw, hunger, panic_t, flee_x, flee_z)
  pig_ai_boot()
  entity.spawn(s, x, y, z, 0.7, 0.85, 1.15, 1, 1, 0.98)
  entity.model(s, 17)
  entity.solid(s, 0)
  entity.gravity(s, 1)
  entity.yaw(s, yaw)
  entity.anim(s, 1, 1)
  entity.hitbox(s, 0, 0, 0, 0.8, 0.85, 0.8)
  entity.roll(s, 0)
  pig_hunger[s] = hunger or 0.7
  pig_ai_t[s] = random.range(0.04, 0.16)
  pig_yaw[s] = yaw or 0
  pig_roll[s] = 0
  pig_roll_dir[s] = random.range(0, 1) < 0.5 and 1 or -1
  pig_rolling[s] = 0
  pig_sleeping[s] = 0
  pig_posed[s] = 0
  pig_spd[s] = 0
  pig_px[s] = x
  pig_pz[s] = z
  pig_stuck[s] = 0
  pig_slide_t[s] = 0
  pig_slide_sign[s] = 1
  pig_snd[s] = random.range(2.5, 8.0)
  pig_vocal_cd[s] = 0
  pig_water_t[s] = 0
  pig_panic_t[s] = panic_t or 0
  pig_flee_x[s] = flee_x or x
  pig_flee_z[s] = flee_z or z
  pig_shore_x[s] = 0
  pig_shore_z[s] = 0
  pig_shore_d[s] = 0
  pig_base_x[s] = x
  pig_base_y[s] = y
  pig_base_z[s] = z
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
  pig_move_urge[s] = 0
  pig_move_t[s] = random.range(3.0, 8.0)
  pig_goal_x[s] = x
  pig_goal_z[s] = z
  pig_look_cue[s] = random.range(-0.8, 0.8)
  pig_look_t[s] = random.range(1.5, 4.0)
  ai.enable(s, 2)
  ai.model(s, 0)
  ai.model_reset(s)
  pig_ai_observe(s)
  ai.infer(s, 0)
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
            if d2 < best then best = d2 bdx = dx bdz = dz bd = math.sqrt(d2) end
          end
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

function pig_update_goals(s, x, z, dt)
  pig_look_t[s] = pig_look_t[s] - dt
  if pig_look_t[s] <= 0 then
    pig_look_t[s] = random.range(1.5, 4.0)
    if random.range(0, 1) < 0.25 then
      pig_look_cue[s] = 0
    else
      pig_look_cue[s] = random.range(-1, 1)
    end
  end
  pig_move_t[s] = pig_move_t[s] - dt
  if pig_move_urge[s] == 1 then
    local gdx = pig_goal_x[s] - x
    local gdz = pig_goal_z[s] - z
    if pig_move_t[s] <= 0 or gdx * gdx + gdz * gdz < 2.25 then
      pig_move_urge[s] = 0
      pig_move_t[s] = random.range(4.0, 9.5)
    end
  else
    if pig_move_t[s] <= 0 then
      if random.range(0, 1) < 0.35 then
        local ang = random.range(0, 6.28318)
        local dist = random.range(5, 14)
        pig_goal_x[s] = x + math.sin(ang) * dist
        pig_goal_z[s] = z + math.cos(ang) * dist
        pig_move_urge[s] = 1
        pig_move_t[s] = random.range(2.5, 5.5)
      else
        pig_move_t[s] = random.range(3.0, 7.0)
      end
    end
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
  local in_water = (cur_b == 6 or above_b == 6) and 1 or 0
  local shallow_here = 0
  local deep_here = 0
  if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then
    shallow_here = 1
  elseif in_water == 1 then
    deep_here = 1
  end
  local on_grass = 1 - in_water
  if in_water == 1 then
    pig_scan_water_target(x, y, z, bx, by, bz, 1)
  else
    pig_sw_dx = 0 pig_sw_dz = 0 pig_sw_d = 24
    pig_sh_dx = 0 pig_sh_dz = 0 pig_sh_d = 0
  end

  local cn = 0
  if pig_hunger[s] <= ANIMAL_HUNGRY_THRESH then
    plant_find_near("pig", x, y, z, 28)
    cn = plant_n
  end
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

  local hcx, hcz, hc = 0, 0, 0
  local close_n, mid_n, crowd_n = 0, 0, 0
  local ndx, ndz, nd = 0, 0, 999
  for o = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if o ~= s and animal_slot_species[o] == ANIMAL_SP_PIG and entity.alive(o) == 1 then
      local ox = entity.get(o, 0)
      local oz = entity.get(o, 2)
      local dx = ox - x
      local dz = oz - z
      local d = math.sqrt(dx * dx + dz * dz)
      if d < nd then nd = d ndx = dx ndz = dz end
      if d <= 4 then close_n = close_n + 1 end
      if d <= 10 then mid_n = mid_n + 1 end
      if d <= 1.5 then crowd_n = crowd_n + 1 end
      hcx = hcx + ox
      hcz = hcz + oz
      hc = hc + 1
    end
  end
  local hdx, hdz, hd = 0, 0, 1
  if hc > 0 then
    hdx = hcx / hc - x
    hdz = hcz / hc - z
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
  local sleepy = pig_clamp(tc * 0.5 + 0.5, 0, 1)
  local night = (tod >= 19 or tod < 5) and 1 or 0
  local night_close = (night == 1 and hc > 0 and nd < 5) and 1 or 0
  local near_carrot = (cn > 0 and plant_nd[1] <= 2.56 and pig_hunger[s] <= ANIMAL_HUNGRY_THRESH) and 1 or 0

  local wt = pig_water_t[s]
  local panic = pig_clamp(pig_panic_t[s] / 5, 0, 1)
  local panic_flag = (pig_panic_t[s] > 0.05) and 1 or 0
  local player_close = pig_clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = (hc > 0) and pig_clamp((2.0 - nd) / 2.0, 0, 1) or 0
  local water_sleep_risk = 0
  if in_water == 1 then water_sleep_risk = math.max(sleepy, night) end
  local shx, shz, shd = 0, 0, 0
  if in_water == 1 then
    shx = pig_clamp(pig_sh_dx / 24, -1, 1)
    shz = pig_clamp(pig_sh_dz / 24, -1, 1)
    shd = pig_clamp(pig_sh_d / 24, 0, 1)
    pig_shore_x[s] = pig_sh_dx
    pig_shore_z[s] = pig_sh_dz
    pig_shore_d[s] = pig_sh_d
  else
    pig_shore_x[s] = 0 pig_shore_z[s] = 0 pig_shore_d[s] = 0
  end

  local gdx, gdz = 0, 0
  if pig_move_urge[s] == 1 then
    local tx = pig_goal_x[s] - x
    local tz = pig_goal_z[s] - z
    local tl = math.sqrt(tx * tx + tz * tz)
    if tl > 0.05 then gdx = tx / tl gdz = tz / tl end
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
  ai.observe(s, ch, pig_clamp(pig_spd[s] / 4.2, 0, 1)) ch = ch + 1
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
  ai.observe(s, ch, pig_clamp(pig_sw_dx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pig_sw_dz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(pig_sw_d / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(ndx / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, pig_clamp(ndz / 16, -1, 1)) ch = ch + 1
  ai.observe(s, ch, hc > 0 and pig_clamp(nd / 16, 0, 1) or 0.0625) ch = ch + 1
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
  ai.observe(s, ch, pig_move_urge[s]) ch = ch + 1
  ai.observe(s, ch, pig_look_cue[s]) ch = ch + 1
  ai.observe(s, ch, gdx) ch = ch + 1
  ai.observe(s, ch, gdz) ch = ch + 1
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

function pig_apply_pose(s, ex, ey, ez, sleeping, rolling, dt, shallow_here)
  local target_roll = 0
  if sleeping == 1 then target_roll = 90 * pig_roll_dir[s]
  elseif rolling == 1 then target_roll = 180 * pig_roll_dir[s] end
  local prev = pig_roll[s]
  if pig_posed[s] == 0 and target_roll ~= 0 then
    pig_posed[s] = 1
    pig_base_x[s] = ex pig_base_y[s] = ey pig_base_z[s] = ez
    pig_stuck[s] = 0 pig_slide_t[s] = 0
  end
  if pig_posed[s] == 0 and target_roll == 0 then return 0 end
  local rate = (sleeping == 1) and 170 or 300
  local step = rate * dt
  local diff = target_roll - prev
  local cur = (math.abs(diff) <= step) and target_roll or (prev + (diff > 0 and step or -step))
  pig_roll[s] = cur
  if target_roll == 0 and math.abs(cur) < 0.5 then
    pig_roll[s] = 0 pig_posed[s] = 0
    entity.roll(s, 0) entity.gravity(s, 1)
    entity.place(s, pig_base_x[s], pig_base_y[s], pig_base_z[s])
    return 0
  end
  entity.gravity(s, 0) entity.velocity(s, 0, 0, 0)
  local half_h = 0.425
  local lift_y = pig_base_y[s] + half_h * (1 - math.cos(cur))
  local side = -half_h * math.sin(cur)
  local rx = math.cos(pig_yaw[s])
  local rz = -math.sin(pig_yaw[s])
  entity.roll(s, cur)
  entity.place(s, pig_base_x[s] + rx * side, lift_y, pig_base_z[s] + rz * side)
  if rolling == 1 and shallow_here == 1 then entity.anim(s, 2, 1) else entity.anim(s, 1, 1) end
  return 1
end

function pig_tick(dt)
  pig_ai_boot()
  pig_ai_time = pig_ai_time + dt
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_slot_species[s] == ANIMAL_SP_PIG and entity.alive(s) == 1 then
      if pig_panic_t[s] > 0 then
        pig_panic_t[s] = pig_panic_t[s] - dt
        if pig_panic_t[s] < 0 then pig_panic_t[s] = 0 end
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
        if in_water == 1 then pig_water_t[s] = pig_water_t[s] + dt else pig_water_t[s] = 0 end
        local grounded = ((entity.get(s, 6) or 0) > 0.5) and 1 or 0
        local vy = entity.get(s, 4)
        animal_nearest_player(ex, ey, ez)
        local pdx = ap_dx local pdz = ap_dz local pdh = ap_d

        pig_snd[s] = pig_snd[s] - dt
        if pig_snd[s] <= 0 then
          pig_snd[s] = random.range(5.0, 12.0)
          if (not net.is_server()) and pdh < 28 and random.range(0, 1) < 0.65 then pig_oink(s) end
        end
        if pig_vocal_cd[s] > 0 then pig_vocal_cd[s] = pig_vocal_cd[s] - dt end

        pig_update_goals(s, ex, ez, dt)
        pig_ai_t[s] = pig_ai_t[s] - dt
        if pig_ai_t[s] <= 0 then
          pig_ai_t[s] = 0.20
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
        local tgt_hyaw = pig_clamp(ai.action(s, 8), -1, 1) * 70
        local tgt_hpitch = pig_clamp(ai.action(s, 9), -1, 1) * 35

        if vocal_cmd > 0.65 and pig_vocal_cd[s] <= 0 and (not net.is_server()) and pdh < 28 then
          pig_vocal_cd[s] = 4.5
          pig_oink(s)
        end

        local panic_on = (pig_panic_t[s] > 0.05) and 1 or 0
        local player_near = (pdh < 4.8) and 1 or 0

        -- Timed wild carrot eating state (only when hungry <= 0.35 or already eating).
        local eating_hold = 0
        if pig_eat_t[s] > 0 then
          eating_hold = 1
          if panic_on == 1 or in_water == 1 then
            pig_eat_t[s] = 0
            entity.anim(s, 1, 1)
          else
            pig_eat_t[s] = pig_eat_t[s] - dt
            pig_eat_snd_t[s] = pig_eat_snd_t[s] - dt
            if pig_eat_snd_t[s] <= 0 then
              pig_eat_snd_t[s] = 0.45
              if not net.is_server() then animal_eat_sound(ex, ey, ez) end
            end
            pig_spd[s] = 0 pig_rolling[s] = 0 pig_sleeping[s] = 0
            pig_steer_x[s] = 0 pig_steer_z[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -32
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, pig_yaw[s])
            entity.anim(s, 0, 0)
            if pig_eat_t[s] <= 0 then
              local epid = plant_eat_at(pig_eat_x[s], pig_eat_y[s], pig_eat_z[s])
              if epid ~= PLANT_NONE then
                plant_eat_pig = plant_eat_pig + 1
                pig_hunger[s] = pig_clamp(pig_hunger[s] + plant_gain("pig", epid), 0, 1)
                if (not net.is_server()) and random.range(0, 1) < 0.35 then pig_oink(s) end
              end
              pig_eat_t[s] = 0
              entity.anim(s, 1, 1)
            end
          end
        elseif panic_on == 0 and in_water == 0 and grounded == 1 and eat_cmd > 0.15 and pig_hunger[s] <= ANIMAL_HUNGRY_THRESH and pig_plant_pid[s] ~= PLANT_NONE then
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
            pig_steer_x[s] = 0 pig_steer_z[s] = 0 pig_spd[s] = 0
            pig_rolling[s] = 0 pig_sleeping[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -32
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, pig_yaw[s])
            entity.anim(s, 0, 0)
            if not net.is_server() then animal_eat_sound(ex, ey, ez) end
          end
        end

        local moved = 0
        if eating_hold == 0 then
          local sleeping = 0
          if in_water == 0 and panic_on == 0 and player_near == 0 then
            if sleep_cmd > 0.35 then sleeping = 1
            elseif pig_sleeping[s] == 1 and sleep_cmd > 0.18 then sleeping = 1 end
          end
          local rolling = 0
          if sleeping == 0 and shallow_here == 1 and in_water == 1 and pig_water_t[s] <= 1.2 and panic_on == 0 then
            if roll_cmd > 0.5 then rolling = 1
            elseif pig_rolling[s] == 1 and roll_cmd > 0.15 then rolling = 1 end
          end

          -- Alerted panic: sprint directly away from the attacker's position.
          if panic_on == 1 then
            local fx = ex - pig_flee_x[s]
            local fz = ez - pig_flee_z[s]
            local fl = math.sqrt(fx * fx + fz * fz)
            if fl > 0.05 then mx = fx / fl mz = fz / fl mag = 1 end
            if sprint < 0.9 then sprint = 0.9 end
          elseif player_near == 1 and pdh > 0.05 then
            -- Gently back away from close player (opposite pdx, pdz).
            local ux = -pdx / pdh
            local uz = -pdz / pdh
            mx = ux * 0.95
            mz = uz * 0.95
            mag = 0.95
          end

          if in_water == 1 and pig_water_t[s] > 1.8 then
            local shl = math.sqrt(pig_shore_x[s] * pig_shore_x[s] + pig_shore_z[s] * pig_shore_z[s])
            if shl > 0.01 then
              mx = pig_shore_x[s] / shl
              mz = pig_shore_z[s] / shl
              mag = 1
              if sprint < 0.6 then sprint = 0.6 end
            end
          end

          -- Deadzone small AI jitter so standing animals stay completely still.
          if mag < 0.22 and panic_on == 0 and in_water == 0 then
            mx = 0 mz = 0 mag = 0
          end
          local sk = math.min(1, dt * ((mag < 0.08 or sleeping == 1 or rolling == 1) and 14 or 8))
          if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
          pig_steer_x[s] = pig_steer_x[s] + (mx - pig_steer_x[s]) * sk
          pig_steer_z[s] = pig_steer_z[s] + (mz - pig_steer_z[s]) * sk
          local sxv = pig_steer_x[s]
          local szv = pig_steer_z[s]
          local sm = math.sqrt(sxv * sxv + szv * szv)
          if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
          if sm < 0.10 and mag < 0.10 then
            sxv = 0 szv = 0 sm = 0
            pig_steer_x[s] = 0 pig_steer_z[s] = 0
          end
          mx = sxv mz = szv mag = sm

          local posed = pig_apply_pose(s, ex, ey, ez, sleeping, rolling, dt, shallow_here)
          pig_rolling[s] = rolling
          pig_sleeping[s] = sleeping
          if posed == 1 then
            pig_spd[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -12
          else
            if sleeping == 0 and rolling == 0 then
              local spd = 2.15 + sprint * 2.05
              if pig_slide_t[s] > 0 then
                pig_slide_t[s] = pig_slide_t[s] - dt
                local ang = 75 * pig_slide_sign[s]
                local ca = math.cos(ang)
                local sa = math.sin(ang)
                local nmx = mx * ca - mz * sa
                local nmz = mx * sa + mz * ca
                mx = nmx mz = nmz
              end
              moved = spd * mag

              if graze_cmd > 0.2 and in_water == 0 and grounded == 1 and moved < 0.25 and pig_hunger[s] < animal_grass_cap() and (below_b == 2 or below_b == 23) then
                local hp = pig_hunger[s] + animal_grass_gain("pig") * dt
                if hp > animal_grass_cap() then hp = animal_grass_cap() end
                pig_hunger[s] = hp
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
                  pig_stuck[s] = pig_stuck[s] + dt
                  if pig_stuck[s] >= 0.55 then
                    local mdx = ex - pig_px[s]
                    local mdz = ez - pig_pz[s]
                    pig_px[s] = ex pig_pz[s] = ez pig_stuck[s] = 0
                    if mdx * mdx + mdz * mdz < 0.04 and grounded == 1 then
                      pig_slide_t[s] = 0.45
                      pig_slide_sign[s] = -pig_slide_sign[s]
                    end
                  end
                end
              else
                pig_stuck[s] = 0 pig_px[s] = ex pig_pz[s] = ez
              end

              local vx2 = mx * spd
              local vz2 = mz * spd
              entity.gravity(s, 1)
              entity.velocity(s, vx2, vy, vz2)
              -- Only rotate body when actually walking (no idle spinning or wobble).
              if moved > 0.20 then
                local tyaw = math.atan2(vx2, vz2)
                local trate = (panic_on == 1) and (240 * dt) or (165 * dt)
                pig_yaw[s] = pig_turn_toward(pig_yaw[s], tyaw, trate)
              end
              entity.yaw(s, pig_yaw[s])
              pig_spd[s] = moved

              if in_water == 1 or (grounded == 0 and vy < -1.0) then
                entity.anim(s, 2, 1)
              elseif graze_cmd > 0.2 and moved < 0.25 and (below_b == 2 or below_b == 23) then
                entity.anim(s, 0, 1)
              elseif moved > 0.22 then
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

          -- Movement costs significantly more hunger than standing still.
          local drain = animal_hunger_drain("pig") + pig_clamp(moved / 2.15, 0, 1) * animal_walk_drain("pig") + sprint * animal_sprint_drain("pig")
          if sleeping == 1 then drain = drain * 0.4 end
          pig_hunger[s] = pig_clamp(pig_hunger[s] - drain * dt, 0, 1)
        end

        -- Smooth independent head rotation (bone 1).
        local hk = math.min(1, dt * 6.5)
        animal_head_yaw[s] = animal_head_yaw[s] + (tgt_hyaw - animal_head_yaw[s]) * hk
        animal_head_pitch[s] = animal_head_pitch[s] + (tgt_hpitch - animal_head_pitch[s]) * hk
        entity.head(s, 1, animal_head_yaw[s], animal_head_pitch[s])
      end
    end
  end
end
