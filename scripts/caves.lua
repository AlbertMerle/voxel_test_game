-- Caves: the Alpha "MapGenCaves" worm carver Rustcraft ships (worldgen/caves.rs):
function cave_begin()
local t = 0
while t < 20 do
t = t + 1
local x = irand(14,75)
local z = irand(14,75)
local top = voxel.top(x,z)
if top > 30 then
cave_x = x cave_z = z cave_yaw = irand(0,359) cave_f = 0
if irand(0,5) == 0 then cave_f = 2 end
if cave_made < 9 and irand(0,2) == 0 then
cave_f = cave_f + 1 cave_y = top cave_pitch = -46 - irand(0,22) cave_len = irand(46,74)
else
cave_y = irand(16,math.max(17,top - 11)) cave_pitch = irand(-15,9) cave_len = irand(36,88)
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
if cave_x < 8 then cave_x = 8 end
if cave_x > 81 then cave_x = 81 end
if cave_z < 8 then cave_z = 8 end
if cave_z > 81 then cave_z = 81 end
if cave_y < 8 then cave_y = 8 end
if cave_y > 82 then cave_y = 82 end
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
if cave_f % 2 == 0 or cave_step > 7 then roof = voxel.top(xi,zi) - 3 end
if y1 > roof then y1 = roof end
local y0 = yi - vy
if y0 < 3 then y0 = 3 end
if y1 < y0 then y1 = y0 end
local id = voxel.get(xi,yi,zi)
if (id >= 1 and id <= 5) or id == 20 or id == 21 then
if voxel.get(xi,y1 + 1,zi) ~= 6 then voxel.fill(xi - hx,y0,zi - hx,xi + hx,y1,zi + hx,0) end
end
cave_step = cave_step + 1
if cave_step > cave_len then cave_step = 0 end
end
