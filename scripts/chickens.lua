-- Chickens driven by Pinecone AI (.pcnn model slot 1, 11,246 params Q8).
-- Shared dynamic entity pool 128..163 managed by scripts/animal_manager.lua.
-- Minecraft-style behavior: stand still and rotate head independently (bone 1)
-- via entity.head(s, 1, yaw, pitch), walk faster in committed bursts to a
-- chosen waypoint, NO carrots — chickens peck at the ground when hunger <= 0.35
-- restoring +0.18 per timed 1.0 s peck bout (less than a carrot), stay wary of
-- players, and sprint away from attacker when panicked.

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
chk_water_t = {}
chk_panic_t = {}
chk_flee_x = {}
chk_flee_z = {}
chk_shore_x = {}
chk_shore_z = {}
chk_shore_d = {}
chk_sdx = 0
chk_sdz = 0
chk_sd = 0
chk_peck_t = {}
chk_peck_snd_t = {}
chk_steer_x = {}
chk_steer_z = {}
chk_move_urge = {}
chk_move_t = {}
chk_goal_x = {}
chk_goal_z = {}
chk_look_cue = {}
chk_look_t = {}

-- Fields initialized lazily in chicken_wake_slot() to keep the 16k table pool small.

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
end

function chicken_wake_slot(s, x, y, z, yaw, hunger, panic_t, flee_x, flee_z)
  chicken_ai_boot()
  entity.spawn(s, x, y, z, 0.375, 0.75, 0.656, 1, 1, 1)
  entity.model(s, 8)
  entity.solid(s, 0)
  entity.gravity(s, 1)
  entity.yaw(s, yaw)
  entity.anim(s, 0, 1)
  entity.hitbox(s, 0, 0, 0, 0.55, 0.75, 0.55)
  chk_hunger[s] = hunger or 0.7
  chk_ai_t[s] = random.range(0.04, 0.16)
  chk_yaw[s] = yaw or 0
  chk_pecking[s] = 0
  chk_sprinting[s] = 0
  chk_resting[s] = 0
  chk_spd[s] = 0
  chk_px[s] = x
  chk_pz[s] = z
  chk_stuck[s] = 0
  chk_slide_t[s] = 0
  chk_slide_sign[s] = 1
  chk_snd[s] = random.range(2.0, 7.0)
  chk_vocal_cd[s] = 0
  chk_flap_cd[s] = 0
  chk_water_t[s] = 0
  chk_panic_t[s] = panic_t or 0
  chk_flee_x[s] = flee_x or x
  chk_flee_z[s] = flee_z or z
  chk_shore_x[s] = 0
  chk_shore_z[s] = 0
  chk_shore_d[s] = 0
  chk_peck_t[s] = 0
  chk_peck_snd_t[s] = 0
  chk_steer_x[s] = 0
  chk_steer_z[s] = 0
  chk_move_urge[s] = 0
  chk_move_t[s] = random.range(3.0, 8.0)
  chk_goal_x[s] = x
  chk_goal_z[s] = z
  chk_look_cue[s] = random.range(-0.8, 0.8)
  chk_look_t[s] = random.range(1.5, 4.0)
  ai.enable(s, 2)
  ai.model(s, 1)
  ai.model_reset(s)
  chicken_ai_observe(s)
  ai.infer(s, 1)
end

function chk_scan_shore(x, y, z, bx, by, bz)
  local best_s = 999999
  local bsx, bsz, bs_found = 0, 0, 0
  local r = 7
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 4 then
        local above = voxel.get(tx, top + 1, tz)
        local tb = voxel.get(tx, top, tz)
        if above == 0 and tb ~= 0 and tb ~= 6 and math.abs((top + 1) - y) <= 5 then
          local dx = tx + 0.5 - x
          local dz = tz + 0.5 - z
          local d2 = dx * dx + dz * dz
          if d2 < best_s then best_s = d2 bsx = dx bsz = dz bs_found = 1 end
        end
      end
    end
  end
  if bs_found == 1 then
    chk_sdx = bsx chk_sdz = bsz chk_sd = math.sqrt(best_s)
  else
    chk_sdx = 0 chk_sdz = 0 chk_sd = 0
  end
end

function chk_update_goals(s, x, z, dt)
  chk_look_t[s] = chk_look_t[s] - dt
  if chk_look_t[s] <= 0 then
    chk_look_t[s] = random.range(1.5, 4.0)
    if random.range(0, 1) < 0.25 then chk_look_cue[s] = 0
    else chk_look_cue[s] = random.range(-1, 1) end
  end
  chk_move_t[s] = chk_move_t[s] - dt
  if chk_move_urge[s] == 1 then
    local gdx = chk_goal_x[s] - x
    local gdz = chk_goal_z[s] - z
    if chk_move_t[s] <= 0 or gdx * gdx + gdz * gdz < 2.25 then
      chk_move_urge[s] = 0
      chk_move_t[s] = random.range(4.0, 9.5)
    end
  else
    if chk_move_t[s] <= 0 then
      if random.range(0, 1) < 0.35 then
        local ang = random.range(0, 6.28318)
        local dist = random.range(5, 13)
        chk_goal_x[s] = x + math.sin(ang) * dist
        chk_goal_z[s] = z + math.cos(ang) * dist
        chk_move_urge[s] = 1
        chk_move_t[s] = random.range(2.5, 5.5)
      else
        chk_move_t[s] = random.range(3.0, 7.0)
      end
    end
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
  local in_water = (cur_b == 6 or above_b == 6) and 1 or 0
  local shallow, deep = 0, 0
  if cur_b == 6 and above_b ~= 6 and below_b ~= 0 and below_b ~= 6 then shallow = 1
  elseif in_water == 1 then deep = 1 end
  local on_grass = 1 - in_water
  if in_water == 1 then chk_scan_shore(x, y, z, bx, by, bz)
  else chk_sdx = 0 chk_sdz = 0 chk_sd = 0 end
  chk_shore_x[s] = chk_sdx chk_shore_z[s] = chk_sdz chk_shore_d[s] = chk_sd

  local d1, d2, d3 = 999, 999, 999
  local x1, z1, x2, z2, x3, z3 = 0, 0, 0, 0, 0, 0
  local hcx, hcz, hc = 0, 0, 0
  local close_n, mid_n, crowd_n = 0, 0, 0
  for o = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if o ~= s and animal_slot_species[o] == ANIMAL_SP_CHICKEN and entity.alive(o) == 1 then
      local ox = entity.get(o, 0)
      local oz = entity.get(o, 2)
      local dx = ox - x
      local dz = oz - z
      local dd = math.sqrt(dx * dx + dz * dz)
      if dd <= 4 then close_n = close_n + 1 end
      if dd <= 10 then mid_n = mid_n + 1 end
      if dd <= 1.5 then crowd_n = crowd_n + 1 end
      hcx = hcx + ox hcz = hcz + oz hc = hc + 1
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
  local hdx, hdz, hd = 0, 0, 1
  if hc > 0 then
    hdx = hcx / hc - x hdz = hcz / hc - z
    hd = math.sqrt(hdx * hdx + hdz * hdz)
  end

  animal_nearest_player(x, y, z)
  local pdx = ap_dx local pdz = ap_dz local pd = ap_d local pspeed = ap_speed
  local threat = (pd < 7 and pspeed > 4.5) and 1 or 0
  local alert = chk_clamp(1 - pd / 10, 0, 1) * chk_clamp(pspeed / 4, 0, 1)
  local tod = var.get("tod")
  local ts = math.sin(tod * 15)
  local tc = math.cos(tod * 15)
  local night = (tod >= 19 or tod < 5) and 1 or 0
  local night_close = (night == 1 and d1 < 5) and 1 or 0

  local wt = chk_water_t[s]
  local panic = chk_clamp(chk_panic_t[s] / 5, 0, 1)
  local panic_flag = (chk_panic_t[s] > 0.05) and 1 or 0
  local player_close = chk_clamp((5.5 - pd) / 5.5, 0, 1)
  local space_press = (d1 < 999) and chk_clamp((2.0 - d1) / 2.0, 0, 1) or 0
  local water_sleep_risk = (in_water == 1) and night or 0
  local shx, shz, shd = 0, 0, 0
  if in_water == 1 then
    shx = chk_clamp(chk_sdx / 24, -1, 1)
    shz = chk_clamp(chk_sdz / 24, -1, 1)
    shd = chk_clamp(chk_sd / 24, 0, 1)
  end

  local gdx, gdz = 0, 0
  if chk_move_urge[s] == 1 then
    local tx = chk_goal_x[s] - x
    local tz = chk_goal_z[s] - z
    local tl = math.sqrt(tx * tx + tz * tz)
    if tl > 0.05 then gdx = tx / tl gdz = tz / tl end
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
  ai.observe(s, ch, chk_clamp(chk_spd[s] / 4.3, 0, 1)) ch = ch + 1
  ai.observe(s, ch, deep) ch = ch + 1
  if d1 < 999 then
    ai.observe(s, ch, chk_clamp(x1 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(z1 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(d1 / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 1) ch = ch + 1
  end
  if d2 < 999 then
    ai.observe(s, ch, chk_clamp(x2 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(z2 / 16, -1, 1)) ch = ch + 1
    ai.observe(s, ch, chk_clamp(d2 / 16, 0, 1)) ch = ch + 1
  else
    ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 1) ch = ch + 1
  end
  ai.observe(s, ch, chk_clamp(hdx / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(hdz / 24, -1, 1)) ch = ch + 1
  ai.observe(s, ch, chk_clamp(hd / 24, 0, 1)) ch = ch + 1
  ai.observe(s, ch, close_n / 5) ch = ch + 1
  ai.observe(s, ch, mid_n / 5) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  ai.observe(s, ch, shx) ch = ch + 1
  ai.observe(s, ch, shz) ch = ch + 1
  ai.observe(s, ch, shd) ch = ch + 1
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
    ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 0) ch = ch + 1 ai.observe(s, ch, 1) ch = ch + 1
  end
  ai.observe(s, ch, chk_pecking[s]) ch = ch + 1
  ai.observe(s, ch, chk_sprinting[s]) ch = ch + 1
  ai.observe(s, ch, chk_resting[s]) ch = ch + 1
  ai.observe(s, ch, night_close) ch = ch + 1
  -- Chickens ignore carrots: obs[40..43] zeroed.
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, 0) ch = ch + 1
  ai.observe(s, ch, chk_move_urge[s]) ch = ch + 1
  ai.observe(s, ch, chk_look_cue[s]) ch = ch + 1
  ai.observe(s, ch, gdx) ch = ch + 1
  ai.observe(s, ch, gdz) ch = ch + 1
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

function chicken_tick(dt)
  chicken_ai_boot()
  chk_ai_time = chk_ai_time + dt
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_slot_species[s] == ANIMAL_SP_CHICKEN and entity.alive(s) == 1 then
      if chk_panic_t[s] > 0 then
        chk_panic_t[s] = chk_panic_t[s] - dt
        if chk_panic_t[s] < 0 then chk_panic_t[s] = 0 end
      end
      local ex = entity.get(s, 0)
      local ey = entity.get(s, 1)
      local ez = entity.get(s, 2)
      if ey < world_min_y - 20 then
        animal_hibernate_slot(s)
      else
        animal_nearest_player(ex, ey, ez)
        local pdx = ap_dx local pdz = ap_dz local pdh = ap_d
        local bx = math.floor(ex)
        local by = math.floor(ey + 0.1)
        local bz = math.floor(ez)
        if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 3 then by = world_max_y - 3 end
        local cur_b = voxel.get(bx, by, bz)
        local above_b = voxel.get(bx, by + 1, bz)
        local below_b = by > world_min_y and voxel.get(bx, by - 1, bz) or 1
        local in_water = (cur_b == 6 or above_b == 6) and 1 or 0
        if in_water == 1 then chk_water_t[s] = chk_water_t[s] + dt else chk_water_t[s] = 0 end
        local grounded = ((entity.get(s, 6) or 0) > 0.5) and 1 or 0
        local vy = entity.get(s, 4)

        chk_snd[s] = chk_snd[s] - dt
        if chk_snd[s] <= 0 then
          chk_snd[s] = random.range(4.5, 11.0)
          if (not net.is_server()) and pdh < 28 and random.range(0, 1) < 0.65 then chicken_cluck(s) end
        end
        if chk_vocal_cd[s] > 0 then chk_vocal_cd[s] = chk_vocal_cd[s] - dt end
        if chk_flap_cd[s] > 0 then chk_flap_cd[s] = chk_flap_cd[s] - dt end

        chk_update_goals(s, ex, ez, dt)
        chk_ai_t[s] = chk_ai_t[s] - dt
        if chk_ai_t[s] <= 0 then
          chk_ai_t[s] = 0.20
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
        local tgt_hyaw = chk_clamp(ai.action(s, 8), -1, 1) * 70
        local tgt_hpitch = chk_clamp(ai.action(s, 9), -1, 1) * 35

        if vocal_cmd > 0.65 and chk_vocal_cd[s] <= 0 and (not net.is_server()) and pdh < 28 then
          chk_vocal_cd[s] = 4.0
          chicken_cluck(s)
        end
        if flap_cmd > 0.6 and chk_flap_cd[s] <= 0 and (not net.is_server()) and pdh < 26 then
          chk_flap_cd[s] = 0.9
          chicken_flap_sound(s)
        end

        local panic_on = (chk_panic_t[s] > 0.05) and 1 or 0
        local player_near = (pdh < 4.8) and 1 or 0

        -- Ground-peck eating state (NO carrots; restores +0.18 up to 0.75).
        local peck_hold = 0
        if chk_peck_t[s] > 0 then
          peck_hold = 1
          if panic_on == 1 or in_water == 1 then
            chk_peck_t[s] = 0
            entity.anim(s, 0, 1)
          else
            chk_peck_t[s] = chk_peck_t[s] - dt
            chk_peck_snd_t[s] = chk_peck_snd_t[s] - dt
            if chk_peck_snd_t[s] <= 0 then
              chk_peck_snd_t[s] = 0.45
              if (not net.is_server()) and pdh < 20 then chicken_peck_sound(s) end
            end
            chk_spd[s] = 0 chk_pecking[s] = 1 chk_resting[s] = 0 chk_sprinting[s] = 0
            chk_steer_x[s] = 0 chk_steer_z[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -34
            entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
            entity.yaw(s, chk_yaw[s])
            entity.anim(s, 1, 0)
            if chk_peck_t[s] <= 0 then
              local cap = animal_chicken_peck_cap()
              if chk_hunger[s] < cap then
                chk_hunger[s] = chk_clamp(chk_hunger[s] + animal_chicken_peck_gain(), 0, cap)
              end
              chk_peck_t[s] = 0
              entity.anim(s, 0, 1)
            end
          end
        elseif panic_on == 0 and in_water == 0 and grounded == 1 and rest_cmd <= 0.2 and peck_cmd > 0.2 and chk_hunger[s] <= ANIMAL_HUNGRY_THRESH and (below_b == 2 or below_b == 23 or below_b == 3 or below_b == 4) then
          peck_hold = 1
          chk_peck_t[s] = plant_eat_duration("chicken")
          chk_peck_snd_t[s] = 0.35
          chk_spd[s] = 0 chk_pecking[s] = 1 chk_resting[s] = 0 chk_sprinting[s] = 0
          chk_steer_x[s] = 0 chk_steer_z[s] = 0
          tgt_hyaw = 0 tgt_hpitch = -34
          entity.gravity(s, 1) entity.velocity(s, 0, 0, 0)
          entity.yaw(s, chk_yaw[s])
          entity.anim(s, 1, 0)
          if (not net.is_server()) and pdh < 20 then chicken_peck_sound(s) end
        end

        local moved = 0
        if peck_hold == 0 then
          local resting = (rest_cmd > 0.25 and in_water == 0 and panic_on == 0 and player_near == 0) and 1 or 0
          chk_pecking[s] = 0
          chk_resting[s] = resting
          chk_sprinting[s] = (sprint_cmd > 0.3) and 1 or 0

          if panic_on == 1 then
            local fx = ex - chk_flee_x[s]
            local fz = ez - chk_flee_z[s]
            local fl = math.sqrt(fx * fx + fz * fz)
            if fl > 0.05 then mx = fx / fl mz = fz / fl mag = 1 end
            if sprint_cmd < 0.9 then sprint_cmd = 0.9 end
          elseif player_near == 1 and pdh > 0.05 then
            mx = -pdx / pdh * 0.95
            mz = -pdz / pdh * 0.95
            mag = 0.95
          end

          if in_water == 1 and chk_water_t[s] > 1.0 then
            local shl = math.sqrt(chk_shore_x[s] * chk_shore_x[s] + chk_shore_z[s] * chk_shore_z[s])
            if shl > 0.01 then
              mx = chk_shore_x[s] / shl
              mz = chk_shore_z[s] / shl
              mag = 1
              if sprint_cmd < 0.7 then sprint_cmd = 0.7 end
            end
          end

          if mag < 0.22 and panic_on == 0 and in_water == 0 then
            mx = 0 mz = 0 mag = 0
          end
          local sk = math.min(1, dt * ((mag < 0.08 or resting == 1) and 14 or 8))
          if panic_on == 1 or in_water == 1 then sk = math.min(1, dt * 15) end
          chk_steer_x[s] = chk_steer_x[s] + (mx - chk_steer_x[s]) * sk
          chk_steer_z[s] = chk_steer_z[s] + (mz - chk_steer_z[s]) * sk
          local sxv = chk_steer_x[s]
          local szv = chk_steer_z[s]
          local sm = math.sqrt(sxv * sxv + szv * szv)
          if sm > 1 then sxv = sxv / sm szv = szv / sm sm = 1 end
          if sm < 0.10 and mag < 0.10 then
            sxv = 0 szv = 0 sm = 0
            chk_steer_x[s] = 0 chk_steer_z[s] = 0
          end
          mx = sxv mz = szv mag = sm

          if resting == 0 then
            local spd = 2.25 + sprint_cmd * 2.05
            if chk_slide_t[s] > 0 then
              chk_slide_t[s] = chk_slide_t[s] - dt
              local ang = 75 * chk_slide_sign[s]
              local ca = math.cos(ang)
              local sa = math.sin(ang)
              local nmx = mx * ca - mz * sa
              local nmz = mx * sa + mz * ca
              mx = nmx mz = nmz
            end
            moved = spd * mag

            if moved > 0.20 then
              local blocked = entity.get(s, 7)
              local h_blocked = (blocked == 1 or blocked == 3 or blocked == 4 or blocked == 5 or blocked == 6 or blocked == 7)
              local ax = math.floor(ex + mx * 0.55)
              local az = math.floor(ez + mz * 0.55)
              local ax2 = math.floor(ex + mx * 0.90)
              local az2 = math.floor(ez + mz * 0.90)
              if in_water == 1 then
                local ahead1 = voxel.get(ax, by, az)
                local ahead2 = voxel.get(ax, by + 1, az)
                if (ahead1 ~= 0 and ahead1 ~= 6 and ahead2 == 0) or h_blocked then
                  vy = 10.8 if spd < 2.7 then spd = 2.7 end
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
                if (step1 or step2 or h_blocked) and above_b == 0 and grounded == 1 then
                  vy = 10.6 if spd < 2.5 then spd = 2.5 end
                elseif grounded == 1 and jump_cmd > 0.9 then
                  vy = 7.2
                end
                chk_stuck[s] = chk_stuck[s] + dt
                if chk_stuck[s] >= 0.65 then
                  local mdx = ex - chk_px[s]
                  local mdz = ez - chk_pz[s]
                  chk_px[s] = ex chk_pz[s] = ez chk_stuck[s] = 0
                  if mdx * mdx + mdz * mdz < 0.03 and grounded == 1 then
                    chk_slide_t[s] = 0.45
                    chk_slide_sign[s] = -chk_slide_sign[s]
                  end
                end
              end
            else
              chk_stuck[s] = 0 chk_px[s] = ex chk_pz[s] = ez
            end

            local vx = mx * spd
            local vz = mz * spd
            entity.gravity(s, 1)
            entity.velocity(s, vx, vy, vz)
            if moved > 0.20 then
              local tyaw = math.atan2(vx, vz)
              local trate = (panic_on == 1) and (250 * dt) or (195 * dt)
              chk_yaw[s] = chk_turn_toward(chk_yaw[s], tyaw, trate)
            end
            entity.yaw(s, chk_yaw[s])
            chk_spd[s] = moved

            if in_water == 1 or (grounded == 0 and vy < -1.0) then
              entity.anim(s, 3, 1)
            elseif moved > 0.22 then
              entity.anim(s, 2, 1)
            else
              entity.anim(s, 0, 1)
            end
          else
            chk_spd[s] = 0
            tgt_hyaw = 0 tgt_hpitch = -12
            entity.gravity(s, 1) entity.velocity(s, 0, vy, 0)
            entity.yaw(s, chk_yaw[s])
            entity.anim(s, 0, 1)
          end

          local drain = animal_hunger_drain("chicken") + chk_clamp(moved / 2.25, 0, 1) * animal_walk_drain("chicken") + sprint_cmd * animal_sprint_drain("chicken")
          if resting == 1 then drain = drain * 0.4 end
          chk_hunger[s] = chk_clamp(chk_hunger[s] - drain * dt, 0, 1)
        end

        local hk = math.min(1, dt * 6.5)
        animal_head_yaw[s] = animal_head_yaw[s] + (tgt_hyaw - animal_head_yaw[s]) * hk
        animal_head_pitch[s] = animal_head_pitch[s] + (tgt_hpitch - animal_head_pitch[s]) * hk
        entity.head(s, 1, animal_head_yaw[s], animal_head_pitch[s])
      end
    end
  end
end

function on_flock()
  animal_manager_stream_tick()
end
