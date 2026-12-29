function ib(i)
if i==1 then return 1 end
if i==2 then return 3 end
if i==3 then return 4 end
if i==4 then return 5 end
if i==5 then return 10 end
if i==6 then return 11 end
if i==7 then return 12 end
if i==9 then return 13 end
if i==12 then return 22 end
if i==13 then return 20 end
if i==22 then return 14 end
if i==29 then return 40 end
if i==30 then return 44 end
if i==31 then return 42 end
if i==32 then return 15 end
if i==33 then return 16 end
return 0 
end
function itx(i)
if i==1 then return 0 end
if i==2 then return 1 end
if i==3 then return 2 end
if i==4 then return 0 end
if i==5 then return 3 end
if i==6 then return 4 end
if i==7 then return 7 end
if i==8 then return 14 end
if i==9 then return 7 end
if i==11 then return 9 end
if i==12 then return 15 end
if i==13 then return 8 end
if i == 14 or i == 18 or i == 24 then return 11 end
if i == 15 or i == 19 or i == 25 then return 12 end
if i == 16 or i == 20 or i == 26 then return 10 end
if i==21 then return 14 end
if i==22 then return 0 end
if i==27 or i==28 then return 14 end
if i>=29 and i<=31 then return 7 end
if i==32 then return 4 end
if i==33 then return 7 end
return 10
end
function tint(c,i)
if i==27 then if c==0 then return 1 end return 0.55 end
if i==28 then if c==0 then return 0.72 end if c==1 then return 0.42 end return 0.22 end
if i == 21 or i >= 23 then return 0.88 + c*0.03 end
if i==22 then return 0.62 - c*0.08 end
if i==8 then return 0.62 - c*0.17 end
if (i >= 10 and i <= 26 and i ~= 11 and i ~= 12 and i ~= 13 and i ~= 21 and i ~= 22) then if i >= 17 then return 0.62 + c*0.025 end return 0.62 - c*0.17 end
return 1
end
function block_item(id)
if id == 48 or id == 49 then return 34 end
if id == 1 then return 1 end
if id == 3 then return 2 end
if id == 4 then return 3 end
if id == 5 then return 4 end
if id == 10 then return 5 end
if id == 11 then return 6 end
if id == 12 then return 7 end
if id == 13 then return 9 end
if id == 14 then return 22 end
if id == 15 then return 32 end
if id == 17 then return 5 end
if id == 16 then return 33 end
if id == 20 then return 13 end
if id == 22 then return 12 end
if id == 40 or id == 41 then return 29 end
if id == 42 or id == 43 then return 31 end
if id >= 44 and id <= 47 then return 30 end
return 0
end
-- Doors, fence gates and fences. Block models live in models/*.glb; the
-- variants are chosen by placement and by fence_touch after edits.
function is_fence(id)
return id == 42 or id == 43 or id == 44 or id == 45 or id == 46 or id == 47
end
function fence_kind(x,y,z)
local ax = 0
local az = 0
if is_fence(voxel.get(x - 1,y,z)) or is_fence(voxel.get(x + 1,y,z)) then ax = 1 end
if is_fence(voxel.get(x,y,z - 1)) or is_fence(voxel.get(x,y,z + 1)) then az = 1 end
if ax == 1 and az == 1 then return 47 end
if ax == 1 then return 45 end
if az == 1 then return 46 end
return 44
end
function fence_fix(x,y,z)
local id = voxel.get(x,y,z)
if id ~= 44 and id ~= 45 and id ~= 46 and id ~= 47 then return end
local k = fence_kind(x,y,z)
if k ~= id then voxel.put(x,y,z,k,0) end
end
function fence_touch(x,y,z)
fence_fix(x,y,z)
fence_fix(x - 1,y,z)
fence_fix(x + 1,y,z)
fence_fix(x,y,z - 1)
fence_fix(x,y,z + 1)
end
function place_id(item,px,py,pz)
if item == 29 then
if math.abs(math.sin(player.get(9))) > math.abs(math.cos(player.get(9))) then return 41 end
return 40
end
if item == 31 then
if math.abs(math.sin(player.get(9))) > math.abs(math.cos(player.get(9))) then return 43 end
return 42
end
if item == 30 then return fence_kind(px,py,pz) end
return ib(item)
end
function door_toggle(x,y,z)
local id = voxel.get(x,y,z)
if id ~= 40 and id ~= 41 then return end
if voxel.get(x,y - 1,z) == id then y = y - 1 end
local st = 1 - voxel.state(x,y,z)
voxel.put(x,y,z,id,st)
block.anim(x,y,z,st,0)
if st == 1 then
play_at(12,x+0.5,y+0.6,z+0.5,0.65,24,0.98)
else
play_at(13,x+0.5,y+0.6,z+0.5,0.65,24,0.98)
end
if mp.in_game then net.send(3,x,y,z) end
end
function nearest_door()
local px = player.get(0)
local py = player.get(1)
local pz = player.get(2)
local yaw = player.get(9)
local bx = px - px % 1
local by = py - py % 1
local bz = pz - pz % 1
local best = 0
local bestd = 100000
local bestx = 0
local besty = 0
local bestz = 0
local x = bx - 4
while x <= bx + 4 do
local y = by - 1
while y <= by + 2 do
local z = bz - 4
while z <= bz + 4 do
local id = voxel.get(x,y,z)
if (id == 40 or id == 41 or id == 42 or id == 43) and voxel.get(x,y - 1,z) ~= id then
local dx = x + 0.5 - px
local dz = z + 0.5 - pz
local dy = y + 0.5 - py
local d = dx*dx + dy*dy + dz*dz
local front = dx*math.sin(yaw) + dz*math.cos(yaw)
if front > -0.3 and d < bestd then bestd = d best = id bestx = x besty = y bestz = z end
end
z = z + 1
end
y = y + 1
end
x = x + 1
end
if best == 0 then return end
if best == 40 or best == 41 then door_toggle(bestx,besty,bestz) else gate_toggle(bestx,besty,bestz) end
end
function on_door()
if mp.disconnected then return end
nearest_door()
end
function gate_toggle(x,y,z)
local id = voxel.get(x,y,z)
if id ~= 42 and id ~= 43 then return end
local st = 1 - voxel.state(x,y,z)
voxel.put(x,y,z,id,st)
block.anim(x,y,z,st,0)
if st == 1 then
play_at(12,x+0.5,y+0.6,z+0.5,0.58,24,1.12)
else
play_at(13,x+0.5,y+0.6,z+0.5,0.58,24,0.90)
end
if mp.in_game then net.send(3,x,y,z) end
end
function on_swap_offhand()
if var.get("dth") >= 0 then return end
if held_item > 0 then cancel_drag() end
local oi = var.get("off_i")
local on = var.get("off_n")
local si = sg(0,sel)
local sn = sg(1,sel)
var.set("off_i",si)
var.set("off_n",sn)
sw(0,sel,oi)
sw(1,sel,on)
ra()
end
function blocks_start()
-- Doors, fence gates and fences are block models (tools/model_specs).
-- 40/41 door in an east-west / north-south wall, 42/43 gate, 44..47 fence variants.
block.define(40,176,121,63,1)
block.mining(40,1.5,2,0,1)
block.state(40,1,176,121,63,0)
block.model(40,9,-1)
block.define(41,176,121,63,1)
block.mining(41,1.5,2,0,1)
block.state(41,1,176,121,63,0)
block.model(41,10,-1)
block.define(42,166,112,58,1)
block.mining(42,1.5,2,0,1)
block.state(42,1,166,112,58,0)
block.model(42,11,-1)
block.define(43,166,112,58,1)
block.mining(43,1.5,2,0,1)
block.state(43,1,166,112,58,0)
block.model(43,12,-1)
block.define(44,158,112,60,1)
block.mining(44,1.2,2,0,1)
block.model(44,13,-1)
block.define(45,158,112,60,1)
block.mining(45,1.2,2,0,1)
block.model(45,14,-1)
block.define(46,158,112,60,1)
block.mining(46,1.2,2,0,1)
block.model(46,15,-1)
block.define(47,158,112,60,1)
block.mining(47,1.2,2,0,1)
block.model(47,16,-1)
block.on(10,"broken","log_broken")
block.on(11,"neighbor","leaf_neighbor")
block.on(11,"tick","leaf_tick")
block.on(17,"broken","log_broken")
block.on(18,"neighbor","leaf_neighbor")
block.on(18,"tick","leaf_tick")
end
function is_log_block(b)
return b == 10 or b == 17
end
function is_leaf_block(b)
return b == 11 or b == 18
end
function leaf_has_log(sx,sy,sz)
local qx = {sx} local qy = {sy} local qz = {sz}
local vis = {}
vis[6 + 6*16 + 6*256] = 1
local head = 1
local dx = {1,-1,0,0,0,0}
local dy = {0,0,1,-1,0,0}
local dz = {0,0,0,0,1,-1}
local hi_y = world_max_y or 119
while head <= #qx and head <= 200 do
local cx = qx[head] local cy = qy[head] local cz = qz[head]
head = head + 1
for d = 1,6 do
local nx = cx + dx[d] local ny = cy + dy[d] local nz = cz + dz[d]
if ny >= 0 and ny <= hi_y and math.abs(nx - sx) <= 5 and math.abs(ny - sy) <= 5 and math.abs(nz - sz) <= 5 then
local b = voxel.get(nx,ny,nz)
if is_log_block(b) then return true end
if is_leaf_block(b) then
local k = (nx - sx + 6) + (ny - sy + 6)*16 + (nz - sz + 6)*256
if vis[k] == nil then
vis[k] = 1
qx[#qx + 1] = nx qy[#qy + 1] = ny qz[#qz + 1] = nz
end
end
end
end
end
return false
end
function leaf_schedule_around(cx,cy,cz)
if not mp_world_host() then return end
local hi_y = world_max_y or 119
for ox = -1,1 do
for oy = -1,1 do
for oz = -1,1 do
if ox ~= 0 or oy ~= 0 or oz ~= 0 then
local nx = cx + ox local ny = cy + oy local nz = cz + oz
if ny >= 0 and ny <= hi_y and is_leaf_block(voxel.get(nx,ny,nz)) and not leaf_has_log(nx,ny,nz) then
block.schedule(nx,ny,nz,random.range(3.0,5.0))
end
end
end
end
end
end
function on_log_broken()
leaf_schedule_around(event.x(),event.y(),event.z())
end
function on_leaf_neighbor()
if not mp_world_host() then return end
local x = event.x() local y = event.y() local z = event.z()
if is_leaf_block(voxel.get(x,y,z)) and not leaf_has_log(x,y,z) then
block.schedule(x,y,z,random.range(3.0,5.0))
end
end
function on_leaf_tick()
if not mp_world_host() then return end
local x = event.x() local y = event.y() local z = event.z()
if is_leaf_block(voxel.get(x,y,z)) and not leaf_has_log(x,y,z) then
voxel.put(x,y,z,0,0)
leaf_schedule_around(x,y,z)
end
end
