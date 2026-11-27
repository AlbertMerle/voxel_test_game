-- Footsteps, mining hits, block breaking, block placement and chicken voices.
-- Slots: 0/1 grass steps, 2 stone step, 3 stone mine, 4 wood mine,
-- 5 soft mine, 6 place, 7/10 cluck, 8 chicken hurt, 9 chicken death,
-- 11 chicken peck, 12 chicken flap, 13 sand step, 14 wood step,
-- 15 sand mine, 16 break stone, 17 break wood, 18 break dirt, 19 break sand.
step_t = 0
step_alt = 0
mine_t = 0
function step_tick(dt,x,y,z,speed,grounded,menu_open)
if menu_open ~= 0 or grounded < 0.5 or speed < 0.5 then step_t = 0 return end
step_t = step_t + dt
local gap = 0.46
if speed > 4.5 then gap = 0.34 end
if step_t < gap then return end
step_t = 0
step_alt = 1 - step_alt
local under = voxel.get(x - x % 1,y - y % 1 - 1,z - z % 1)
if under == 1 or under == 20 or under == 21 or under == 14 then
play_sound(2,0.5,0,false)
elseif under == 4 or under == 5 then
play_sound(13,0.45,0,false)
elseif under == 10 or under == 12 or under == 13 or under >= 40 then
play_sound(14,0.48,0,false)
else
play_sound(step_alt,0.44,0,false)
end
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
play_sound(3,0.5,0,false)
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
play_sound(4,0.5,0,false)
elseif id == 4 or id == 5 then
play_sound(15,0.45,0,false)
else
play_sound(5,0.45,0,false)
end
end
function break_sound(id)
if id == 1 or id == 20 or id == 21 or id == 14 then
play_sound(16,0.68,0,false)
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
play_sound(17,0.65,0,false)
elseif id == 4 or id == 5 then
play_sound(19,0.6,0,false)
else
play_sound(18,0.6,0,false)
end
end
function place_sound(id)
if id == 1 or id == 20 or id == 21 or id == 14 then
play_sound(3,0.55,0,false)
elseif id == 10 or id == 12 or id == 13 or id >= 40 then
play_sound(4,0.55,0,false)
elseif id == 4 or id == 5 then
play_sound(15,0.5,0,false)
else
play_sound(6,0.58,0,false)
end
end
function play_at(slot,x,y,z,vol,range)
local dx = x - player.get(0)
local dy = y - player.get(1)
local dz = z - player.get(2)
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
play_sound(slot,v,pan,false)
end
function chicken_voice(s,dead)
if entity.alive(s) ~= 1 then return end
local x = entity.get(s,0)
local y = entity.get(s,1) + 0.4
local z = entity.get(s,2)
if dead then
play_at(9,x,y,z,0.8,24)
else
play_at(8,x,y,z,0.75,24)
end
end
function chicken_cluck(s)
if entity.alive(s) ~= 1 then return end
local slot = 7
if random.range(0,1) < 0.45 then slot = 10 end
play_at(slot,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2),random.range(0.45,0.65),26)
end
function chicken_peck_sound(s)
if entity.alive(s) ~= 1 then return end
play_at(11,entity.get(s,0),entity.get(s,1) + 0.25,entity.get(s,2),random.range(0.35,0.5),16)
end
function chicken_flap_sound(s)
if entity.alive(s) ~= 1 then return end
play_at(12,entity.get(s,0),entity.get(s,1) + 0.5,entity.get(s,2),random.range(0.5,0.7),20)
end
