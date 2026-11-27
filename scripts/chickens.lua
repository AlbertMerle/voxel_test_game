-- Packed base 6, one hit-count digit per chicken slot. Negative v lands a punch.
chk_st = {}
chk_t = {}
chk_jolt = {}
chk_snd = {}
chk_yaw = {}
chk_tyaw = {}
chk_tx = {}
chk_tz = {}
chk_px = {}
chk_pz = {}
chk_stuck = {}
chk_steer_cd = {}
for s = 13,18 do
  chk_st[s] = 0
  chk_t[s] = 0
  chk_jolt[s] = 0
  chk_snd[s] = 0
  chk_yaw[s] = 0
  chk_tyaw[s] = 0
  chk_tx[s] = 0
  chk_tz[s] = 0
  chk_px[s] = 0
  chk_pz[s] = 0
  chk_stuck[s] = 0
  chk_steer_cd[s] = 0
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

function chk_is_solid(b)
  return b ~= 0 and b ~= 6
end

function chk_find_land(s, bx, bz, by)
  local best_d2 = 999999
  local best_x = nil
  local best_z = nil
  for r = 1, 10 do
    for ox = -r, r do
      for oz = -r, r do
        if math.abs(ox) == r or math.abs(oz) == r then
          local tx = bx + ox
          local tz = bz + oz
          local top = voxel.top(tx, tz)
          if top >= 1 and top <= by then
            local b = voxel.get(tx, top, tz)
            if chk_is_solid(b) and b ~= 10 and b ~= 11 and voxel.get(tx, top + 1, tz) == 0 then
              local d2 = ox * ox + oz * oz
              if d2 < best_d2 then
                best_d2 = d2
                best_x = tx + 0.5
                best_z = tz + 0.5
              end
            end
          end
        end
      end
    end
    if best_x ~= nil then
      local dx = best_x - (bx + 0.5)
      local dz = best_z - (bz + 0.5)
      local len = math.sqrt(dx * dx + dz * dz)
      if len > 0.1 then
        -- Aim 2 blocks inland past the shore so the chicken walks clear of the water edge
        chk_tx[s] = best_x + (dx / len) * 2.0
        chk_tz[s] = best_z + (dz / len) * 2.0
      else
        chk_tx[s] = best_x
        chk_tz[s] = best_z
      end
      return 1
    end
  end
  return 0
end

function chk_dir_clear(ex, ey, ez, yaw_deg)
  local fx = math.sin(yaw_deg)
  local fz = math.cos(yaw_deg)
  local by = math.floor(ey + 0.1)
  if by < 1 then by = 1 elseif by > 117 then by = 117 end

  local ax = math.floor(ex + fx * 0.85)
  local az = math.floor(ez + fz * 0.85)
  local wx = math.floor(ex + fx * 1.25)
  local wz = math.floor(ez + fz * 1.25)

  local w_b0 = voxel.get(wx, by, wz)
  local w_b1 = voxel.get(wx, by - 1, wz)
  local w_b2 = by > 1 and voxel.get(wx, by - 2, wz) or 0
  if w_b0 == 6 or (w_b0 == 0 and (w_b1 == 6 or (w_b1 == 0 and w_b2 == 6))) then
    return false
  end

  -- Avoid >2 block drops
  if w_b0 == 0 and w_b1 == 0 and w_b2 == 0 then
    local w_b3 = by > 2 and voxel.get(wx, by - 3, wz) or 0
    if w_b3 == 0 then return false end
  end

  local a0 = voxel.get(ax, by, az)
  if a0 ~= 0 and a0 ~= 6 then
    local a1 = voxel.get(ax, by + 1, az)
    local a2 = voxel.get(ax, by + 2, az)
    local above_b = voxel.get(math.floor(ex), by + 1, math.floor(ez))
    if a0 == 10 or a0 == 11 or a1 ~= 0 or a2 ~= 0 or above_b ~= 0 then
      return false
    end
  end
  return true
end

function chk_pick_wander(s, ex, ey, ez)
  local by = math.floor(ey + 0.1)
  for _ = 1, 8 do
    local ang = random.range(0, 360)
    local dist = random.range(3.0, 8.0)
    local tx = ex + math.sin(ang) * dist
    local tz = ez + math.cos(ang) * dist
    local bx = math.floor(tx)
    local bz = math.floor(tz)
    local top = voxel.top(bx, bz)
    local b = voxel.get(bx, top, bz)
    if chk_is_solid(b) and b ~= 10 and b ~= 11 and top >= by - 2 and top <= by + 1 and voxel.get(bx, top + 1, bz) == 0 then
      chk_tx[s] = bx + 0.5
      chk_tz[s] = bz + 0.5
      chk_tyaw[s] = chk_wrap_deg(math.atan2(chk_tx[s] - ex, chk_tz[s] - ez))
      return
    end
  end
  local fallback_yaw = chk_wrap_deg(chk_yaw[s] + random.range(-120, 120))
  chk_tx[s] = ex + math.sin(fallback_yaw) * 4.0
  chk_tz[s] = ez + math.cos(fallback_yaw) * 4.0
  chk_tyaw[s] = fallback_yaw
end

function chk_startle(s)
  if entity.alive(s) ~= 1 then return end
  local dx = entity.get(s,0) - player.get(0)
  local dz = entity.get(s,2) - player.get(2)
  local away_yaw = chk_wrap_deg(math.atan2(dx, dz) + random.range(-30, 30))
  chk_st[s] = 3
  chk_t[s] = random.range(1.4, 2.2)
  chk_jolt[s] = 0.25
  chk_tyaw[s] = away_yaw
  chk_yaw[s] = away_yaw
  chk_stuck[s] = 0
  entity.yaw(s, away_yaw)
  entity.behavior(s, 0, 0, 0, 0)
  entity.anim(s, 2, 1)
  chicken_flap_sound(s)
end

function chk_hit(s,v,attacker)
local i = s - 13
local d = 1
while i > 0 do d = d * 6 i = i - 1 end
local q = chk_hp / d
local old = (q - (q % 1)) % 6
if v < 0 then
if mp.in_game then chk_hp = net.get(0) old = math.floor(chk_hp / d) % 6 end
v = old + 1
if v < 5 then
entity.color(s,1,0.15,0.15)
chk_flt = 0.12
chk_startle(s)
end
end
if v > 5 then v = 5 end
if v > old then chicken_voice(s,v >= 5) end
chk_hp = chk_hp + (v - old) * d
if mp.in_game and v > old then net.set(0,chk_hp) end
if v >= 5 then
particle.place(12,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2))
particle.life(12,1.3)
particle.size(12,0.12,0.5)
particle.velocity(12,0,1.1,0,0.55)
particle.color(12,0.92,0.96,1,0.85)
particle.texture(12,-1)
particle.burst(12,12)
if not mp.in_game or attacker == net.me() then add_item(27,1)
else net.send(1,attacker,0,0) end
entity.remove(s)
end
end

function spawn_flock()
local dx = irand(-36,36)
local dz = irand(-36,36)
local far = dx*dx + dz*dz
if far < 324 or far > 1296 then return end
local px = player.get(0)
local pz = player.get(2)
local cx = px - (px % 1) + dx
local cz = pz - (pz % 1) + dz
if cx < 4 or cx > 85 or cz < 4 or cz > 85 then return end
if voxel.get(cx,voxel.top(cx,cz),cz) ~= 2 then return end
local want = irand(2,6)
local made = 0
local tries = 0
if mp.in_game then chk_hp = 0 net.set(0,0) end
while made < want and tries < 16 do
local x = cx + irand(-3,3)
local z = cz + irand(-3,3)
local top = voxel.top(x,z)
if voxel.get(x,top,z) == 2 then
local s = 13 + made
local yaw = random.range(0,360)
entity.spawn(s,x + 0.5,top + 1,z + 0.5,0.375,0.75,0.656,1,1,1)
entity.model(s,8)
entity.solid(s,0)
entity.gravity(s,1)
entity.yaw(s,yaw)
entity.anim(s,0,1)
entity.hitbox(s,0,0,0,0.55,0.75,0.55)
chk_st[s] = 0
chk_t[s] = random.range(0.5, 2.0)
chk_jolt[s] = random.range(0.8, 2.0)
chk_snd[s] = random.range(1.0, 4.0)
chk_yaw[s] = yaw
chk_tyaw[s] = yaw
chk_tx[s] = x + 0.5
chk_tz[s] = z + 0.5
chk_px[s] = x + 0.5
chk_pz[s] = z + 0.5
chk_stuck[s] = 0
chk_steer_cd[s] = 0
chk_hit(s,0)
made = made + 1
end
tries = tries + 1
end
if made == 1 then entity.remove(13) end
end

function chicken_tick(dt)
  if not mp_world_host() then return end
  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)
  local pspeed = player.get(7)
  for s = 13,18 do
    if entity.alive(s) == 1 then
      local ex = entity.get(s,0)
      local ey = entity.get(s,1)
      local ez = entity.get(s,2)
      local dx = ex - px
      local dy = ey - py
      local dz = ez - pz
      local d2 = dx*dx + dy*dy + dz*dz

      -- Startle if player sprints right up to a calm chicken
      if chk_st[s] ~= 3 and d2 < 5.5 and pspeed > 3.2 then
        chk_startle(s)
        chicken_cluck(s)
      end

      chk_t[s] = chk_t[s] - dt
      chk_jolt[s] = chk_jolt[s] - dt
      chk_snd[s] = chk_snd[s] - dt
      if chk_steer_cd[s] > 0 then chk_steer_cd[s] = chk_steer_cd[s] - dt end

      -- Ambient clucking
      if chk_snd[s] <= 0 then
        chk_snd[s] = random.range(3.5, 9.5)
        if d2 < 784 and random.range(0,1) < 0.75 then
          chicken_cluck(s)
        end
      end

      local bx = math.floor(ex)
      local by = math.floor(ey + 0.1)
      local bz = math.floor(ez)
      if by < 1 then by = 1 elseif by > 117 then by = 117 end

      local cur_b = voxel.get(bx, by, bz)
      local above_b = voxel.get(bx, by + 1, bz)
      local in_water = (cur_b == 6 or above_b == 6)
      local vy = entity.get(s, 4)
      local grounded = entity.get(s, 6)

      if in_water then
        entity.gravity(s, 1)
        if chk_st[s] ~= 1 and chk_st[s] ~= 3 then
          chk_st[s] = 1
          chk_t[s] = random.range(2.0, 3.2)
          chk_steer_cd[s] = 0
        end
        if chk_steer_cd[s] <= 0 then
          chk_steer_cd[s] = 0.6
          if chk_find_land(s, bx, bz, by) == 1 then
            chk_tyaw[s] = chk_wrap_deg(math.atan2(chk_tx[s] - ex, chk_tz[s] - ez))
          end
        end
      else
        entity.gravity(s, 1)
      end

      -- Gentle idle look-around or flee direction update
      if chk_jolt[s] <= 0 then
        if chk_st[s] == 0 then
          chk_jolt[s] = random.range(1.2, 2.8)
          chk_tyaw[s] = chk_wrap_deg(chk_yaw[s] + random.range(-55, 55))
        elseif chk_st[s] == 3 then
          chk_jolt[s] = 0.35
          chk_tyaw[s] = chk_wrap_deg(math.atan2(dx, dz) + random.range(-25, 25))
          if random.range(0,1) < 0.45 then chicken_flap_sound(s) end
        else
          chk_jolt[s] = 0.6
        end
      end

      -- State transitions: 0 idle, 1 walk, 2 peck, 3 flee
      if not in_water and chk_t[s] <= 0 then
        local r = random.range(0, 1)
        if chk_st[s] == 3 or r < 0.45 then
          chk_st[s] = 1
          chk_t[s] = random.range(1.8, 3.6)
          chk_jolt[s] = 0.6
          chk_stuck[s] = 0
          chk_px[s] = ex
          chk_pz[s] = ez
          chk_pick_wander(s, ex, ey, ez)
          entity.behavior(s, 0, 0, 0, 0)
          if random.range(0,1) < 0.28 then chicken_cluck(s) end
        elseif r < 0.72 then
          chk_st[s] = 2
          chk_t[s] = random.range(1.2, 2.2)
          chk_jolt[s] = 1.0
          entity.behavior(s, 0, 0, 0, 0)
          entity.velocity(s, 0, vy, 0)
          if d2 < 256 then chicken_peck_sound(s) end
        else
          chk_st[s] = 0
          chk_t[s] = random.range(1.2, 2.8)
          chk_jolt[s] = random.range(0.8, 1.8)
          entity.behavior(s, 0, 0, 0, 0)
          entity.velocity(s, 0, vy, 0)
        end
      end

      if chk_st[s] == 1 or chk_st[s] == 3 then
        local spd = chk_st[s] == 3 and 2.8 or 1.45
        if in_water then spd = chk_st[s] == 3 and 2.1 or 1.55 end

        if not in_water and chk_st[s] == 1 then
          local tdx = chk_tx[s] - ex
          local tdz = chk_tz[s] - ez
          if tdx * tdx + tdz * tdz < 0.36 then
            chk_st[s] = random.range(0, 1) < 0.5 and 2 or 0
            chk_t[s] = random.range(1.2, 2.4)
            entity.velocity(s, 0, vy, 0)
          else
            chk_tyaw[s] = chk_wrap_deg(math.atan2(tdx, tdz))
          end
        end

        if chk_st[s] == 1 or chk_st[s] == 3 then
          local turn_rate = (chk_st[s] == 3 or in_water) and 420 or 260
          chk_yaw[s] = chk_turn_toward(chk_yaw[s], chk_tyaw[s], turn_rate * dt)

          -- Do not steer away mid-jump or during steer cooldown (prevents spinning at water edges)
          if not in_water and grounded == 1 and chk_steer_cd[s] <= 0 and not chk_dir_clear(ex, ey, ez, chk_yaw[s]) then
            local offsets = {45, -45, 90, -90, 135, -135, 180}
            for oi = 1, 7 do
              local cand = chk_wrap_deg(chk_yaw[s] + offsets[oi])
              if chk_dir_clear(ex, ey, ez, cand) then
                chk_tyaw[s] = cand
                chk_steer_cd[s] = 0.55
                chk_tx[s] = ex + math.sin(cand) * 5.0
                chk_tz[s] = ez + math.cos(cand) * 5.0
                break
              end
            end
          end

          local fx = math.sin(chk_yaw[s])
          local fz = math.cos(chk_yaw[s])
          local ax = math.floor(ex + fx * 0.55)
          local az = math.floor(ez + fz * 0.55)
          local ax2 = math.floor(ex + fx * 0.90)
          local az2 = math.floor(ez + fz * 0.90)
          local blocked = entity.get(s, 7)
          local h_blocked = (blocked == 1 or blocked == 3 or blocked == 4 or blocked == 5 or blocked == 6 or blocked == 7)

          if in_water then
            -- Hold jump in water so chickens swim at the surface and leap ~1.5+ blocks onto shore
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
            -- 1-block step-up jump on land (~1.55-1.65 block height at g=32 so they easily clear 1-block ledges)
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
              -- Keep forward momentum while clearing the jump
              if spd < 2.4 then spd = 2.4 end
            end

            -- Unstick if blocked for >0.65s
            chk_stuck[s] = chk_stuck[s] + dt
            if chk_stuck[s] >= 0.65 then
              local mdx = ex - chk_px[s]
              local mdz = ez - chk_pz[s]
              chk_px[s] = ex
              chk_pz[s] = ez
              chk_stuck[s] = 0
              if mdx * mdx + mdz * mdz < 0.025 then
                if chk_st[s] == 3 then
                  chk_tyaw[s] = chk_wrap_deg(chk_yaw[s] + random.range(90, 180))
                else
                  chk_pick_wander(s, ex, ey, ez)
                end
              end
            end
          end

          local vx = fx * spd
          local vz = fz * spd
          entity.velocity(s, vx, vy, vz)
          entity.yaw(s, chk_wrap_deg(math.atan2(vx, vz)))
        end
      else
        chk_yaw[s] = chk_turn_toward(chk_yaw[s], chk_tyaw[s], 160 * dt)
        entity.yaw(s, chk_yaw[s])
      end

      -- Keep animation synced to actual state
      if in_water or (grounded == 0 and vy < -1.0) then
        entity.anim(s, 3, 1)
      elseif chk_st[s] == 1 or chk_st[s] == 3 then
        entity.anim(s, 2, 1)
      elseif chk_st[s] == 2 then
        entity.anim(s, 1, 1)
      else
        entity.anim(s, 0, 1)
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
for s = 13,18 do
if entity.alive(s) == 1 then
alive = alive + 1
local dx = entity.get(s,0) - px
local dz = entity.get(s,2) - pz
if dx*dx + dz*dz > 6400 then away = away + 1 end
end
end
if alive > 0 and away == alive then
for s = 13,18 do
entity.remove(s)
end
elseif alive == 0 then
spawn_flock()
end
end

function hit_chicken(slot)
 if slot<13 or slot>18 or entity.alive(slot)~=1 then return end
 if mp_world_host() then
  chk_hit(slot,-1,net.me())
 else
  net.send(0,slot,0,0)
 end
end

function on_chicken_hit()
 if not mp_world_host() then return end
 local seat=event.who()
 local slot=event.x()
 if slot<13 or slot>18 or slot%1~=0 then return end
 if net.has(seat,0)~=1 or entity.alive(slot)~=1 then return end
 -- Allow for the delayed pose and the difference between eye and feet height.
 local dx=net.remote(seat,0,0)-entity.get(slot,0)
 local dy=net.remote(seat,0,1)-entity.get(slot,1)
 local dz=net.remote(seat,0,2)-entity.get(slot,2)
 if dx*dx+dy*dy+dz*dz<=36 then chk_hit(slot,-1,seat) end
end

function on_chicken_drop()
 if net.state()==2 and event.who()==net.host_seat() and event.x()==net.me() then
  add_item(27,1)
 end
end
