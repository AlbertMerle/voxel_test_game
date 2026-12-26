-- Caves: the Alpha "MapGenCaves" worm carver Rustcraft ships (worldgen/caves.rs):
function cave_begin()
local t = 0
cave_ox = math.floor(player.get(0))
cave_oz = math.floor(player.get(2))
while t < 20 do
t = t + 1
local x = cave_ox + irand(-34,34)
local z = cave_oz + irand(-34,34)
if x < -900000 then x = -900000 end
if x > 900000 then x = 900000 end
if z < -900000 then z = -900000 end
if z > 900000 then z = 900000 end
local top = world_top_at(x,z)
if top > 30 then
cave_x = x cave_z = z cave_yaw = irand(0,359) cave_f = 0
local cmin = cave_floor_y
if cmin == nil then cmin = 3 end
if cmin > top - 12 then cmin = top - 12 end
local floor_guard = (world_min_y or 0) + 1
if cmin < floor_guard then cmin = floor_guard end
if cmin > top - 1 then cmin = top - 1 end
cave_floor = cmin
cave_top = top
if irand(0,5) == 0 then cave_f = 2 end
if cave_made < 9 and irand(0,2) == 0 then
cave_f = cave_f + 1 cave_y = top cave_pitch = -46 - irand(0,22) cave_len = irand(46,74)
else
local ylo = 16
if cmin > 12 then ylo = cmin + 4 end
if tt_gen_active and cmin < 12 then ylo = cmin + 8 end
if ylo > top - 11 then ylo = top - 11 end
if ylo < cmin + 1 then ylo = cmin + 1 end
if ylo > top - 11 then ylo = top - 11 end
cave_y = irand(ylo, math.max(ylo, top - 11)) cave_pitch = irand(-15,9) cave_len = irand(36,88)
end
cave_r = 1.3 + random.range(0,1) * 1.8
if irand(0,4) == 0 then cave_r = cave_r + 1.2 end
cave_step = 1 cave_made = cave_made + 1
return
end
end
cave_made = 34
end
function cave_advance()
local cmin = cave_floor
if cmin == nil then cmin = 3 end
local ctop = cave_top or 82
cave_yaw = cave_yaw + math.sin(cave_step * 0.14) * 7
local k = 9
if cave_f >= 2 then k = 5 cave_pitch = cave_pitch * 0.94 else cave_pitch = cave_pitch * 0.72 end
cave_pitch = cave_pitch + (random.range(0,1) - random.range(0,1)) * random.range(0,1) * k
if cave_pitch > 30 then cave_pitch = 30 end
if cave_pitch < -72 then cave_pitch = -72 end
local cp = math.cos(cave_pitch)
cave_x = cave_x + math.cos(cave_yaw) * cp
cave_y = cave_y + math.sin(cave_pitch)
cave_z = cave_z + math.sin(cave_yaw) * cp
local cox = cave_ox or 45
local coz = cave_oz or 45
if cave_x < cox - 40 then cave_x = cox - 40 end
if cave_x > cox + 40 then cave_x = cox + 40 end
if cave_z < coz - 40 then cave_z = coz - 40 end
if cave_z > coz + 40 then cave_z = coz + 40 end
if cave_y < cmin then cave_y = cmin end
if cave_y > ctop then cave_y = ctop end
local w = 1.4 + math.sin(180 * cave_step / cave_len) * cave_r
local h = w * 0.66
local hx = w - (w % 1)
local vy = h - (h % 1)
if hx < 1 then hx = 1 end
if vy < 1 then vy = 1 end
local xi = cave_x - (cave_x % 1)
local yi = cave_y - (cave_y % 1)
local zi = cave_z - (cave_z % 1)
local y1 = yi + vy
local roof = 84
if ctop - 34 > roof then roof = ctop - 34 end
if roof > ctop - 3 then roof = ctop - 3 end
if cave_f % 2 == 0 or cave_step > 7 then roof = world_top_at(xi,zi) - 3 end
if y1 > roof then y1 = roof end
local y0 = yi - vy
if y0 < cmin then y0 = cmin end
if y1 < y0 then y1 = y0 end
local id = voxel.get(xi,yi,zi)
if (id >= 1 and id <= 5) or id == 8 or id == 20 or id == 21 then
if voxel.get(xi,y1 + 1,zi) ~= 6 then voxel.fill(xi - hx,y0,zi - hx,xi + hx,y1,zi + hx,0) end
end
cave_step = cave_step + 1
if cave_step > cave_len then cave_step = 0 end
end
