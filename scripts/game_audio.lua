-- Footsteps, mining hits, block breaking, block placement, animal voices, water and ambience.
-- Slots (32-slot AI-generated set, imports at top of voxel_world.lua):
-- 0/1/2/3 steps: grass, stone, wood, sand
-- 4/5/6 mine: dirt, stone, wood
-- 7/8/9/10 break: dirt, stone, wood, sand
-- 11 place, 12 door open, 13 door close, 14 chest open
-- 15/16/17/18 chicken cluck/hurt/death/flap
-- 19/20/21 pig oink/hurt/death
-- 22/23 water splash/swim, 24 player hurt, 25 water flow (ambience)
-- 26 rain loop, 27/28/29 wind breeze/gust/howl, 30 night crickets, 31 day birds
step_t = 0
step_idle_t = 0
step_air_t = 0
step_was_grounded = 1
step_sound_count = 0
land_sound_count = 0
swim_t = 0
was_in_water = 0
prev_player_y = nil
mine_t = 0
water_flow_on = false
water_flow_vol = 0
water_flow_target = 0
water_flow_scan_t = 0
amb_vol = {}
amb_on = {}
amb_wind_idx = 1
amb_wind_clock = 0
function play_sfx(slot, volume, pan, pitch)
 sound.pitch(slot, pitch or 1)
 play_sound(slot, volume, pan, false)
end
function water_audio_stop()
 if water_flow_on then
  stop_sound(25)
  water_flow_on = false
 end
 water_flow_vol = 0
 water_flow_target = 0
 water_flow_scan_t = 0
end
function water_flow_near()
 local bx = math.floor(player.get(0))
 local by = math.floor(player.get(1))
 local bz = math.floor(player.get(2))
 local best = 99
 for dy = -2, 2, 2 do
  for dx = -6, 6, 2 do
   for dz = -6, 6, 2 do
    if voxel.get(bx + dx, by + dy, bz + dz) == 6 then
     local d2 = dx * dx + dy * dy + dz * dz
     if d2 < best then best = d2 end
    end
   end
  end
 end
 if best >= 99 then return 0 end
 if best <= 4 then return 0.18 end
 if best <= 16 then return 0.13 end
 return 0.08
end
function water_audio_tick(dt,y,speed,in_water,fall_peak,menu_open)
local vy = prev_player_y and ((y - prev_player_y) / math.max(dt,0.001)) or 0
prev_player_y = y
if was_in_water == 0 and in_water == 1 then
if vy < -5.0 or (fall_peak - y) >= 1.2 then
local vol = math.min(1.25,math.max(0.6,0.55 + math.abs(vy) * 0.04))
play_sound(22,vol,0,false)
end
end
was_in_water = in_water
if in_water == 1 and menu_open == 0 and speed > 0.35 then
swim_t = swim_t + dt
local gap = 1.45
if speed > 4.2 then gap = 1.10 end
if swim_t >= gap then
swim_t = 0
play_sound(23,random.range(0.32,0.44),0,false)
end
else
swim_t = 0
end
if menu_open ~= 0 then
 water_flow_target = 0
else
 water_flow_scan_t = water_flow_scan_t - dt
 if water_flow_scan_t <= 0 then
  water_flow_scan_t = 0.25
  if in_water == 1 then
   water_flow_target = 0.20
  else
   water_flow_target = water_flow_near()
  end
 end
end
if water_flow_vol < water_flow_target then
 water_flow_vol = math.min(water_flow_target, water_flow_vol + dt * 0.16)
elseif water_flow_vol > water_flow_target then
 water_flow_vol = math.max(water_flow_target, water_flow_vol - dt * 0.14)
end
if water_flow_vol > 0.005 then
 if not water_flow_on then
  water_flow_on = true
  play_sound(25, water_flow_vol, 0, true)
 else
  set_sound_volume(25, water_flow_vol)
 end
elseif water_flow_on then
 stop_sound(25)
 water_flow_on = false
end
end
-- Pick the footstep sound slot for the block under (x, y, z). Feet y is the
-- top surface, so sample slightly below it; this avoids float-edge misses when
-- y is 75.999 instead of 76.0 (the old y - y%1 - 1 sampled one block too low).
function ground_step_slot(x, y, z)
local bx = math.floor(x)
local bz = math.floor(z)
local by = math.floor(y - 0.06)
local under = voxel.get(bx,by,bz)
if under == 0 or under == 6 then
by = math.floor(y - 0.25)
under = voxel.get(bx,by,bz)
end
if under == 1 or under == 20 or under == 21 or under == 14 then
return 1
elseif under == 10 or under == 12 or under == 13 or under >= 40 then
return 2
elseif under == 4 or under == 5 then
return 3
end
return 0
end
function play_step_block(x,y,z,vol,pitch)
local slot = ground_step_slot(x,y,z)
play_sfx(slot,vol,0,pitch)
end
function step_tick(dt,x,y,z,speed,grounded,menu_open)
if menu_open ~= 0 or was_in_water == 1 then
step_t = 0
step_idle_t = 0
step_air_t = 0
step_was_grounded = 0
return
end
-- Airborne: remember air time so landing can play a sound; keep step_t frozen
-- (not reset) so ordinary walking steps are not skipped after small hops.
if grounded < 0.5 then
step_air_t = step_air_t + dt
if step_t > 0.55 then step_t = 0.55 end
step_idle_t = 0
step_was_grounded = 0
return
end
-- Just landed after being airborne (threshold ignores 1-frame grounded flicker).
if step_air_t >= 0.06 then
step_air_t = 0
step_was_grounded = 1
step_t = 0
step_idle_t = 0
land_sound_count = land_sound_count + 1
play_step_block(x,y,z,0.58,random.range(0.90,1.02))
return
end
step_air_t = 0
step_was_grounded = 1
-- Walking / sprinting / crouching: distance-timed step cadence, with overflow
-- kept so every step plays even across uneven frame times.
if speed < 0.35 then
step_idle_t = step_idle_t + dt
if step_idle_t > 0.14 then step_t = 0 end
return
end
step_idle_t = 0
local gap = 1.85 / math.max(speed,0.5)
if gap > 0.55 then gap = 0.55 end
if gap < 0.30 then gap = 0.30 end
step_t = step_t + dt
if step_t < gap then return end
step_t = step_t - gap
if step_t > gap then step_t = 0 end
step_sound_count = step_sound_count + 1
play_step_block(x,y,z,0.50,random.range(0.94,1.06))
end
function mine_tick(dt)
if mine_t > 0 then mine_t = mine_t - dt end
end
function mine_stop()
mine_t = 0
end
function mine_hit_sound(id)
if mine_t > 0 then return end
mine_t = 0.22
if id == 1 or id == 20 or id == 21 or id == 14 then
play_sfx(5,0.5,0,1.0)
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
play_sfx(6,0.5,0,1.0)
elseif id == 4 or id == 5 then
play_sfx(4,0.45,0,1.12)
else
play_sfx(4,0.45,0,0.95)
end
end
function break_sound(id)
if id == 1 or id == 20 or id == 21 or id == 14 then
play_sfx(8,0.68,0,1.0)
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
play_sfx(9,0.65,0,1.0)
elseif id == 4 or id == 5 then
play_sfx(10,0.6,0,1.0)
else
play_sfx(7,0.6,0,1.0)
end
end
function place_sound(id)
local pitch = 1.0
if id == 1 or id == 20 or id == 21 or id == 14 then
pitch = 1.08
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
pitch = 0.94
end
play_sfx(11,0.55,0,pitch)
end
function play_at(slot,x,y,z,vol,range,pitch)
local dx = x - player.get(0)
local dy = y - player.get(1)
local dz = z - player.get(2)
if math.abs(dx) > range or math.abs(dy) > range or math.abs(dz) > range then return end
local d = math.sqrt(dx*dx + dy*dy + dz*dz)
local v = vol
if d > 0.01 then
local fall = 1 - d / range
if fall < 0 then fall = 0 end
v = vol * fall
end
local pan = 0
if d > 0.01 then
pan = (dx*math.cos(player.get(9)) - dz*math.sin(player.get(9))) / d
if pan < -1 then pan = -1 end
if pan > 1 then pan = 1 end
end
sound.pitch(slot, pitch or 1)
play_sound(slot,v,pan,false)
end
function chicken_voice(s,dead)
if entity.alive(s) ~= 1 then return end
local x = entity.get(s,0)
local y = entity.get(s,1) + 0.4
local z = entity.get(s,2)
if dead then
play_at(17,x,y,z,0.8,24,1.0)
else
play_at(16,x,y,z,0.75,24,1.0)
end
end
function chicken_cluck(s)
if entity.alive(s) ~= 1 then return end
play_at(15,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2),random.range(0.45,0.65),26,random.range(0.92,1.10))
end
function chicken_peck_sound(s)
if entity.alive(s) ~= 1 then return end
play_at(15,entity.get(s,0),entity.get(s,1) + 0.25,entity.get(s,2),0.35,16,1.55)
end
-- Grass walking/rustle sound used when any animal bends down and eats a plant.
function animal_eat_sound(x,y,z)
play_at(0,x,y + 0.1,z,random.range(0.38,0.52),16,random.range(0.82,1.14))
end
function chicken_flap_sound(s)
if entity.alive(s) ~= 1 then return end
play_at(18,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2),random.range(0.5,0.7),20,random.range(0.95,1.05))
end
function pig_voice(s,dead)
if entity.alive(s) ~= 1 then return end
local x = entity.get(s,0)
local y = entity.get(s,1) + 0.5
local z = entity.get(s,2)
if dead then
play_at(21,x,y,z,0.8,24,1.0)
else
play_at(20,x,y,z,0.75,24,1.0)
end
end
function pig_oink(s)
if entity.alive(s) ~= 1 then return end
play_at(19,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2),random.range(0.45,0.65),26,random.range(0.88,1.12))
end
function ambient_loop(slot, target, dt)
 local v = amb_vol[slot] or 0
 if v < target then
  v = v + dt * 0.14
  if v > target then v = target end
 elseif v > target then
  v = v - dt * 0.14
  if v < target then v = target end
 end
 amb_vol[slot] = v
 if v > 0.003 then
  if not amb_on[slot] then
   amb_on[slot] = 1
   play_sound(slot, v, 0, true)
  else
   set_sound_volume(slot, v)
  end
 elseif amb_on[slot] then
  stop_sound(slot)
  amb_on[slot] = nil
  amb_vol[slot] = 0
 end
end
function ambient_stop()
 for slot = 27, 31 do
  if amb_on[slot] then
   stop_sound(slot)
   amb_on[slot] = nil
  end
  amb_vol[slot] = 0
 end
 amb_wind_idx = 1
 amb_wind_clock = 0
end
function ambient_tick(dt, menu_open)
 if menu_open ~= 0 then return end
 local tod = var.get("tod")
 local day = 0
 if tod >= 7 and tod <= 17.5 then
  day = 1
 elseif tod >= 5 and tod < 7 then
  day = (tod - 5) / 2
 elseif tod > 17.5 and tod < 19.5 then
  day = 1 - (tod - 17.5) / 2
 end
 if day < 0 then day = 0 end
 if day > 1 then day = 1 end
 local rain = weather_rain or 0
 if rain < 0 then rain = 0 end
 if rain > 1 then rain = 1 end
 local birds = day * 0.15 * (1 - math.min(0.85, rain * 0.9))
 local crickets = (1 - day) * 0.12 * (1 - math.min(0.8, rain * 0.7))
 ambient_loop(31, birds, dt)
 ambient_loop(30, crickets, dt)
 amb_wind_clock = amb_wind_clock + dt
 if amb_wind_clock >= 24 then
  amb_wind_clock = amb_wind_clock - 24
  amb_wind_idx = (amb_wind_idx % 3) + 1
 end
 local wind = 0.12 + 0.07 * rain
 if amb_wind_idx == 1 then
  ambient_loop(27, wind, dt)
  ambient_loop(28, 0, dt)
  ambient_loop(29, 0, dt)
 elseif amb_wind_idx == 2 then
  ambient_loop(27, 0, dt)
  ambient_loop(28, wind, dt)
  ambient_loop(29, 0, dt)
 else
  ambient_loop(27, 0, dt)
  ambient_loop(28, 0, dt)
  ambient_loop(29, wind * 0.9, dt)
 end
end
