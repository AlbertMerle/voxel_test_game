api_version(2)
set_mode("voxel")
import_model(0,"models/player.glb")
import_model(1,"models/player_body.glb")
import_model(2,"models/torch.glb")
import_model(3,"models/pickaxe.glb")
import_model(4,"models/axe.glb")
import_model(5,"models/shovel.glb")
import_model(6,"models/sword.glb")
import_model(7,"models/furnace.glb")
import_model(8,"models/chicken.glb")
-- 16 slots: block faces first,then item icons. Tools are painted white and
-- tinted by material (wood brown,stone grey),so one icon serves both.
import_texture(0,"textures/block_stone.png")
import_texture(1,"textures/block_dirt.png")
import_texture(2,"textures/block_sand.png")
import_texture(3,"textures/block_wood.png")
import_texture(4,"textures/block_leaves.png")
import_texture(5,"textures/block_grass_top.png")
import_texture(6,"textures/block_grass_side.png")
import_texture(7,"textures/block_planks.png")
import_texture(8,"textures/block_iron_ore.png")
import_texture(9,"textures/block_coal_ore.png")
import_texture(10,"textures/icon_pickaxe.png")
import_texture(11,"textures/icon_axe.png")
import_texture(12,"textures/icon_shovel.png")
import_texture(13,"textures/icon_sword.png")
import_texture(14,"textures/icon_bars.png")
import_texture(15,"textures/icon_torch.png")
import_shader(0,"clouds/blocky.glsl")
world_blocks = 90
-- so the hotbar and the menus are never cut off.
ui = 1
function fit_ui(w,h)
local k = 1.15
local by_width = w / 700
local by_height = h / 300
if by_width < k then k = by_width end
if by_height < k then k = by_height end
if k < 0.35 then k = 0.35 end
return k
end
function relayout()
gui.place("offhand","bottom",-203*ui,10*ui) gui.size("offhand",48*ui,48*ui)
gui.place("health_bar","bottom",253*ui,10*ui) gui.size("health_bar",160*ui,16*ui)
gui.place("ch_h","center",0*ui,0*ui) gui.size("ch_h",14*ui,2*ui)
gui.place("ch_v","center",0*ui,0*ui) gui.size("ch_v",2*ui,14*ui)
gui.place("hs1","bottom",-135*ui,10*ui) gui.size("hs1",48*ui,48*ui)
gui.place("hi1","bottom",-135*ui,18*ui) gui.size("hi1",32*ui,32*ui)
gui.place("hc1","bottom",-125*ui,46*ui)
gui.place("hs2","bottom",-81*ui,10*ui) gui.size("hs2",48*ui,48*ui)
gui.place("hi2","bottom",-81*ui,18*ui) gui.size("hi2",32*ui,32*ui)
gui.place("hc2","bottom",-71*ui,46*ui)
gui.place("hs3","bottom",-27*ui,10*ui) gui.size("hs3",48*ui,48*ui)
gui.place("hi3","bottom",-27*ui,18*ui) gui.size("hi3",32*ui,32*ui)
gui.place("hc3","bottom",-17*ui,46*ui)
gui.place("hs4","bottom",27*ui,10*ui) gui.size("hs4",48*ui,48*ui)
gui.place("hi4","bottom",27*ui,18*ui) gui.size("hi4",32*ui,32*ui)
gui.place("hc4","bottom",37*ui,46*ui)
gui.place("hs5","bottom",81*ui,10*ui) gui.size("hs5",48*ui,48*ui)
gui.place("hi5","bottom",81*ui,18*ui) gui.size("hi5",32*ui,32*ui)
gui.place("hc5","bottom",91*ui,46*ui)
gui.place("hs6","bottom",135*ui,10*ui) gui.size("hs6",48*ui,48*ui)
gui.place("hi6","bottom",135*ui,18*ui) gui.size("hi6",32*ui,32*ui)
gui.place("hc6","bottom",145*ui,46*ui)
gui.place("mine_bar","bottom",0*ui,66*ui) gui.size("mine_bar",120*ui,8*ui)
gui.place("inv_bg","center",0*ui,0*ui) gui.size("inv_bg",354*ui,156*ui)
gui.place("inv_sidebar","center",-125*ui,0*ui) gui.size("inv_sidebar",104*ui,156*ui)
gui.place("tab_inventory","center",-125*ui,44*ui) gui.size("tab_inventory",96*ui,28*ui)
gui.place("inv_title","center",-167*ui,44*ui)
gui.place("tab_crafting","center",-125*ui,8*ui) gui.size("tab_crafting",96*ui,28*ui)
gui.place("tab_settings","center",-125*ui,-28*ui) gui.size("tab_settings",28*ui,28*ui)
gui.place("inv_crafting","center",-167*ui,8*ui)
gui.place("inv_cursor_h","bottom_left",0*ui,0*ui) gui.size("inv_cursor_h",11*ui,3*ui)
gui.place("inv_cursor_v","bottom_left",0*ui,0*ui) gui.size("inv_cursor_v",3*ui,11*ui)
gui.place("hold_c","bottom_left",0*ui,0*ui)
gui.place("hold_i","bottom_left",0*ui,0*ui) gui.size("hold_i",32*ui,32*ui)
gui.place("ib7","center",-34*ui,44*ui) gui.size("ib7",38*ui,38*ui)
gui.place("ii7","center",-34*ui,44*ui) gui.size("ii7",32*ui,32*ui)
gui.place("ic7","center",-29*ui,32*ui)
gui.place("ib8","center",10*ui,44*ui) gui.size("ib8",38*ui,38*ui)
gui.place("ii8","center",10*ui,44*ui) gui.size("ii8",32*ui,32*ui)
gui.place("ic8","center",15*ui,32*ui)
gui.place("ib9","center",54*ui,44*ui) gui.size("ib9",38*ui,38*ui)
gui.place("ii9","center",54*ui,44*ui) gui.size("ii9",32*ui,32*ui)
gui.place("ic9","center",59*ui,32*ui)
gui.place("ib10","center",98*ui,44*ui) gui.size("ib10",38*ui,38*ui)
gui.place("ii10","center",98*ui,44*ui) gui.size("ii10",32*ui,32*ui)
gui.place("ic10","center",103*ui,32*ui)
gui.place("ib11","center",142*ui,44*ui) gui.size("ib11",38*ui,38*ui)
gui.place("ii11","center",142*ui,44*ui) gui.size("ii11",32*ui,32*ui)
gui.place("ic11","center",147*ui,32*ui)
gui.place("ib12","center",-34*ui,0*ui) gui.size("ib12",38*ui,38*ui)
gui.place("ii12","center",-34*ui,0*ui) gui.size("ii12",32*ui,32*ui)
gui.place("ic12","center",-29*ui,-12*ui)
gui.place("ib13","center",10*ui,0*ui) gui.size("ib13",38*ui,38*ui)
gui.place("ii13","center",10*ui,0*ui) gui.size("ii13",32*ui,32*ui)
gui.place("ic13","center",15*ui,-12*ui)
gui.place("ib14","center",54*ui,0*ui) gui.size("ib14",38*ui,38*ui)
gui.place("ii14","center",54*ui,0*ui) gui.size("ii14",32*ui,32*ui)
gui.place("ic14","center",59*ui,-12*ui)
gui.place("ib15","center",98*ui,0*ui) gui.size("ib15",38*ui,38*ui)
gui.place("ii15","center",98*ui,0*ui) gui.size("ii15",32*ui,32*ui)
gui.place("ic15","center",103*ui,-12*ui)
gui.place("ib16","center",142*ui,0*ui) gui.size("ib16",38*ui,38*ui)
gui.place("ii16","center",142*ui,0*ui) gui.size("ii16",32*ui,32*ui)
gui.place("ic16","center",147*ui,-12*ui)
gui.place("ib17","center",-34*ui,-44*ui) gui.size("ib17",38*ui,38*ui)
gui.place("ii17","center",-34*ui,-44*ui) gui.size("ii17",32*ui,32*ui)
gui.place("ic17","center",-29*ui,-56*ui)
gui.place("ib18","center",10*ui,-44*ui) gui.size("ib18",38*ui,38*ui)
gui.place("ii18","center",10*ui,-44*ui) gui.size("ii18",32*ui,32*ui)
gui.place("ic18","center",15*ui,-56*ui)
gui.place("ib19","center",54*ui,-44*ui) gui.size("ib19",38*ui,38*ui)
gui.place("ii19","center",54*ui,-44*ui) gui.size("ii19",32*ui,32*ui)
gui.place("ic19","center",59*ui,-56*ui)
gui.place("ib20","center",98*ui,-44*ui) gui.size("ib20",38*ui,38*ui)
gui.place("ii20","center",98*ui,-44*ui) gui.size("ii20",32*ui,32*ui)
gui.place("ic20","center",103*ui,-56*ui)
gui.place("ib21","center",142*ui,-44*ui) gui.size("ib21",38*ui,38*ui)
gui.place("ii21","center",142*ui,-44*ui) gui.size("ii21",32*ui,32*ui)
gui.place("ic21","center",147*ui,-56*ui)
gui.place("craft_title","center",0*ui,82*ui)
gui.place("craft_hint","center",0*ui,-76*ui)
gui.place("craft_empty","center",52*ui,0*ui)
gui.place("rc1","center",-32*ui,30*ui) gui.size("rc1",48*ui,48*ui)
gui.place("ri1","center",-32*ui,30*ui) gui.size("ri1",32*ui,32*ui)
gui.place("rc2","center",24*ui,30*ui) gui.size("rc2",48*ui,48*ui)
gui.place("ri2","center",24*ui,30*ui) gui.size("ri2",32*ui,32*ui)
gui.place("rc3","center",80*ui,30*ui) gui.size("rc3",48*ui,48*ui)
gui.place("ri3","center",80*ui,30*ui) gui.size("ri3",32*ui,32*ui)
gui.place("rc4","center",136*ui,30*ui) gui.size("rc4",48*ui,48*ui)
gui.place("ri4","center",136*ui,30*ui) gui.size("ri4",32*ui,32*ui)
gui.place("rc5","center",-32*ui,-26*ui) gui.size("rc5",48*ui,48*ui)
gui.place("ri5","center",-32*ui,-26*ui) gui.size("ri5",32*ui,32*ui)
gui.place("rc6","center",24*ui,-26*ui) gui.size("rc6",48*ui,48*ui)
gui.place("ri6","center",24*ui,-26*ui) gui.size("ri6",32*ui,32*ui)
gui.place("rc7","center",80*ui,-26*ui) gui.size("rc7",48*ui,48*ui)
gui.place("ri7","center",80*ui,-26*ui) gui.size("ri7",32*ui,32*ui)
gui.place("rc8","center",136*ui,-26*ui) gui.size("rc8",48*ui,48*ui)
gui.place("ri8","center",136*ui,-26*ui) gui.size("ri8",32*ui,32*ui)
gui.place("offhand_i","bottom",-211*ui,18*ui) gui.size("offhand_i",32*ui,32*ui)
gui.place("offhand_c","bottom",-201*ui,46*ui)
gui.place("rc9","center",192*ui,30*ui) gui.size("rc9",48*ui,48*ui)
gui.place("ri9","center",192*ui,30*ui) gui.size("ri9",32*ui,32*ui)
gui.place("furn_title","center",24*ui,74*ui)
gui.place("furn_hint","center",-52*ui,-82*ui)
gui.place("fb_ore","center",-20*ui,30*ui) gui.size("fb_ore",44*ui,44*ui)
gui.place("fi_ore","center",-20*ui,30*ui) gui.size("fi_ore",32*ui,32*ui)
gui.place("fc_ore","center",-14*ui,16*ui)
gui.place("furn_bar","center",52*ui,30*ui) gui.size("furn_bar",80*ui,10*ui)
gui.place("fb_out","center",124*ui,30*ui) gui.size("fb_out",44*ui,44*ui)
gui.place("fi_out","center",124*ui,30*ui) gui.size("fi_out",32*ui,32*ui)
gui.place("fc_out","center",130*ui,16*ui)
gui.place("fb_f1","center",-20*ui,-24*ui) gui.size("fb_f1",40*ui,40*ui)
gui.place("ff1","center",-20*ui,-24*ui) gui.size("ff1",28*ui,28*ui)
gui.place("fb_f2","center",28*ui,-24*ui) gui.size("fb_f2",40*ui,40*ui)
gui.place("ff2","center",28*ui,-24*ui) gui.size("ff2",28*ui,28*ui)
gui.place("fb_f3","center",76*ui,-24*ui) gui.size("fb_f3",40*ui,40*ui)
gui.place("ff3","center",76*ui,-24*ui) gui.size("ff3",28*ui,28*ui)
gui.place("fb_f4","center",124*ui,-24*ui) gui.size("fb_f4",40*ui,40*ui)
gui.place("ff4","center",124*ui,-24*ui) gui.size("ff4",28*ui,28*ui)
gui.place("furn_heat_l","center",-62*ui,-62*ui)
gui.place("furn_heat","center",62*ui,-58*ui) gui.size("furn_heat",164*ui,8*ui)
refresh_all()
end
function sync_ui()
local next_ui = fit_ui(screen.width(),screen.height())
if next_ui ~= ui then ui = next_ui relayout() end
end
function update_fov_slider()
if not gui.is_open("inv") or inv_tab ~= 2 then fov_drag = 0 return end
if mouse.left_pressed() and gui.hover() == "fov_slider" then fov_drag = 1 end
if mouse.left_released() then fov_drag = 0 end
if fov_drag ~= 1 or not mouse.left_down() then return end
local t = (mouse.x() - screen.width() / 2 + 64*ui) / (168*ui)
if t < 0 then t = 0 end
if t > 1 then t = 1 end
var.set("fov",40 + t*80)
var.set("fov",var.get("fov"))
end
function open_crafting_table()
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
craft_category = 0
inv_tab = 1
gui.open("inv")
refresh_all()
end
function irand(a,b)
local v = random.range(0,b - a + 1)
return a + v - (v % 1)
end
-- Caves: seven tunnels dug after start,each with a walk-in mouth on grass.
function carve_step()
local done = 0
while done < 5 and cave_w <= 7 do
if cave_n <= 0 then
local x = irand(10,79)
local z = irand(10,79)
local y = voxel.top(x,z)
if y > 68 and voxel.get(x,y,z) == 2 then
cave_w = cave_w - (cave_w % 1) + 1
cave_x = x cave_y = y cave_z = z
cave_d = irand(0,3)
cave_n = 44
else
cave_w = cave_w + 0.01
end
else
local x = math.min(math.max(cave_x,7),82)
local y = cave_y
local z = math.min(math.max(cave_z,7),82)
if cave_n <= 30 and cave_n % 10 == 0 then
voxel.fill(x - 2,y,z - 2,x + 3,y + 3,z + 3,0)
elseif cave_d == 0 then voxel.fill(x,y,z,x + 3,y + 2,z + 1,0) x = x + 3
elseif cave_d == 1 then voxel.fill(x - 3,y,z,x,y + 2,z + 1,0) x = x - 3
elseif cave_d == 2 then voxel.fill(x,y,z,x + 1,y + 2,z + 3,0) z = z + 3
else voxel.fill(x,y,z - 3,x + 1,y + 2,z,0) z = z - 3 end
if cave_n > 30 then
y = y - 1
else
if irand(0,2) == 0 then cave_d = irand(0,3) end
if irand(0,3) == 0 then y = y - 1 elseif irand(0,5) == 0 then y = y + 1 end
end
if y < 8 then y = 8 end
cave_x = x cave_y = y cave_z = z
cave_n = cave_n - 1
end
done = done + 1
end
end
function water_near_player()
local x = player.get(0)
local y = player.get(1)
local z = player.get(2)
local bx = x - (x % 1)
local by = y - (y % 1)
local bz = z - (z % 1)
if by < 72 then return 1 end
if voxel.get(bx,by,bz) == 6 or voxel.get(bx,by - 1,bz) == 6 then return 1 end
if voxel.get(bx + 1,by,bz) == 6 or voxel.get(bx - 1,by,bz) == 6 then return 1 end
if voxel.get(bx,by,bz + 1) == 6 or voxel.get(bx,by,bz - 1) == 6 then return 1 end
return 0
end
function start()
ui = fit_ui(screen.width(),screen.height())
block.define(1,120,122,126,3) -- stone
block.mining(1,1,1,0,1)
block.define(2,83,156,65,3) -- grass
block.mining(2,1,3,0,1)
block.define(3,126,86,52,3) -- dirt
block.mining(3,1,3,0,1)
block.drops(2,3,1,1) -- grass drops dirt
block.define(4,219,207,142,3) -- sand
block.mining(4,0.5,3,0,1)
block.define(5,132,126,122,3) -- gravel
block.mining(5,0.6,3,0,1)
block.define(10,102,81,51,3) -- wood
block.mining(10,2,2,0,1)
-- Ores need a pickaxe to harvest (tier 1 = wood); bare hands break the block
-- and get nothing.
block.define(20,120,122,126,3) -- iron ore
block.mining(20,3,1,1,1)
block.drops(20,20,1,1)
block.define(21,120,122,126,3) -- coal ore
block.mining(21,3,1,1,1)
block.drops(21,21,1,1)
-- Torch: walk-through model block (flags 0). block.light is stored only,
-- the glow comes from light_torch_at.
block.define(22,40,32,20,0)
block.mining(22,0.05,0,0,1)
block.drops(22,22,1,1)
block.model(22,2,-1)
block.light(22,14)
block.define(11,56,130,48,1) -- leaves (see-through gaps)
block.mining(11,0.2,0,0,1)
block.define(6,55,113,190,20) -- water
block.mining(6,-1,0,0,0)
for level = 1,7 do
block.state(6,level,55,113,190,-1)
end
block.texture(1,0,0)
block.texture(2,0,1)
block.texture(2,1,5)
block.texture(2,3,6)
block.texture(3,0,1)
block.texture(4,0,2)
block.texture(5,0,0)
block.texture(10,0,3)
block.texture(11,0,4)
block.texture(20,0,8)
block.texture(21,0,9)
block.define(12,196,145,84,3) -- wooden planks
block.mining(12,1,2,0,1)
block.texture(12,0,7)
block.define(13,189,135,72,3) -- crafting table
block.mining(13,2,2,0,1)
block.texture(13,0,7)
-- Furnace: a model block; "burn" clip is its fire.
block.define(14,110,110,115,1)
block.mining(14,3,1,0,1)
block.model(14,7,-1)
world.palette(1,1)
world.palette(2,2)
world.palette(3,3)
world.palette(4,4)
world.palette(5,5)
world.palette(6,6)
world.palette(10,10)
world.palette(11,11)
world.sea_level(66)
gen.trees(1)
gen.ore(20,0,5,40,14,6) -- iron: deeper,rarer,small veins
gen.ore(21,0,8,62,20,8) -- coal: shallower,common,bigger veins
-- Engine default view (4 chunks, 3 far rings) stays inside the 200-draw / 30k-tri budget.
world.render_distance(4,3)
cave_w = 0 cave_n = 0
cave_x = 0 cave_y = 0 cave_z = 0 cave_d = 0
world.generate(5,3)
local spawn_x = world_blocks / 2
local spawn_z = world_blocks / 2
local top = voxel.top(spawn_x,spawn_z)
for x = 1,world_blocks - 2,4 do
for z = 1,world_blocks - 2,4 do
local height = voxel.top(x,z)
if height > top then spawn_x = x spawn_z = z top = height end
end
end
var.new("respawn_x",0,-100000,100000)
var.new("respawn_z",0,-100000,100000)
var.new("death_time",-1,-1,60)
var.new("fall_peak",0,-100000,100000)
var.new("was_grounded",1,0,1)
var.set("respawn_x",spawn_x + 0.5)
var.set("respawn_z",spawn_z + 0.5)
camera.look(spawn_x + 0.5,top + 3,spawn_z + 0.5,spawn_x + 6.5,top + 2,spawn_z + 6.5)
player.speed(4)
player.sprint(1.5)
player.jump(9)
player.model(0,2)
player.camera(0,0.18,0) -- first person; height nudges the eye above default
player.bob(0) -- bob moves only the camera; a attached body would look out of sync
entity.spawn(0,spawn_x + 0.5,top + 1,spawn_z + 0.5,1,1.5,0.5,1,1,1)
entity.model(0,1)
entity.solid(0,0)
body_clip = -1
entity.attach(0,-1,-1,0,0,-0.25)
-- Twelve thin,non-solid white edges for the targeted block.
for edge = 1,12 do
local w = 0.008
local h = 0.008
local d = 0.008
if edge <= 4 then w = 1.016 end
if edge >= 5 and edge <= 8 then d = 1.016 end
if edge >= 9 then h = 1.016 end
entity.spawn(edge,0,-10000,0,w,h,d,1,1,1)
entity.solid(edge,0)
end
-- Inventory counts (variables),selected hotbar slot,mining state
sel = 1
mine_id_x = -1
mine_id_y = -1
mine_id_z = -1
progress = 0
mining = 0
place_t = 0
slot_i1 = 0
var.new("n1",0,0,999)
slot_i2 = 0
var.new("n2",0,0,999)
slot_i3 = 0
var.new("n3",0,0,999)
slot_i4 = 0
var.new("n4",0,0,999)
slot_i5 = 0
var.new("n5",0,0,999)
slot_i6 = 0
var.new("n6",0,0,999)
slot_i7 = 0
var.new("n7",0,0,999)
slot_i8 = 0
var.new("n8",0,0,999)
slot_i9 = 0
var.new("n9",0,0,999)
slot_i10 = 0
var.new("n10",0,0,999)
slot_i11 = 0
var.new("n11",0,0,999)
slot_i12 = 0
var.new("n12",0,0,999)
slot_i13 = 0
var.new("n13",0,0,999)
slot_i14 = 0
var.new("n14",0,0,999)
slot_i15 = 0
var.new("n15",0,0,999)
slot_i16 = 0
var.new("n16",0,0,999)
slot_i17 = 0
var.new("n17",0,0,999)
slot_i18 = 0
var.new("n18",0,0,999)
slot_i19 = 0
var.new("n19",0,0,999)
slot_i20 = 0
var.new("n20",0,0,999)
slot_i21 = 0
var.new("n21",0,0,999)
inv_tab = 0
craft_category = 0
drag_source = 0
drag_release_pending = 0
held_item = 0
held_n = 0
var.new("held_n",0,0,999)
var.new("off_i",0,0,255)
var.new("off_n",0,0,999)
var.new("hand_i",-1,-1,255)
var.new("off_s",-1,-1,255)
var.new("lamp",0,0,3)
var.new("tnext",0,0,6)
var.new("mine",0,0,1)
var.new("water_scan_x",-5,-5,5)
var.new("water_scan_y",-5,-5,5)
var.new("water_scan_z",-5,-5,5)
var.new("health",100,0,100)
var.new("furn_ore",0,0,999)
var.new("furn_out",0,0,999)
var.new("furn_prog",0,0,6)
var.new("furn_fuel",0,0,600)
f1_x = 0 f1_y = -1 f1_z = 0 f1_fuel = 0
var.new("f1o",0,0,999) var.new("f1n",0,0,999) var.new("f1p",0,-6,6)
f2_x = 0 f2_y = -1 f2_z = 0 f2_fuel = 0
var.new("f2o",0,0,999) var.new("f2n",0,0,999) var.new("f2p",0,-6,6)
f3_x = 0 f3_y = -1 f3_z = 0 f3_fuel = 0
var.new("f3o",0,0,999) var.new("f3n",0,0,999) var.new("f3p",0,-6,6)
f4_x = 0 f4_y = -1 f4_z = 0 f4_fuel = 0
var.new("f4o",0,0,999) var.new("f4n",0,0,999) var.new("f4p",0,-6,6)
var.new("cur_f",0,0,4)
var.new("fov",70,40,120)
var.set("death_time",-1)
var.set("fall_peak",top + 1)
var.set("was_grounded",1)
gui.panel("ch_h","center",0,0,1,1)
gui.panel("ch_v","center",0,0,1,1)
gui.color("ch_h",1,1,1,0.85)
gui.color("ch_v",1,1,1,0.85)
-- Off-hand,then the six hotbar slots.
gui.panel("offhand","bottom",0,0,1,1)
gui.color("offhand",0.12,0.12,0.15,0.85)
gui.image("offhand_i","bottom",0,0,1,1,0)
gui.text("offhand_c","bottom",0,0,(ui),"")
gui.bind("offhand_c","off_n")
gui.bar("health_bar","bottom",0,0,1,1,"health")
gui.color("health_bar",0.9,0.04,0.06,1)
-- Hotbar (always visible): 6 slots,frame lights up when selected
gui.panel("hs1","bottom",0,0,1,1)
gui.color("hs1",0.12,0.12,0.15,0.85)
gui.image("hi1","bottom",0,0,1,1,0)
gui.text("hc1","bottom",0,0,(ui),"")
gui.bind("hc1","n1")
gui.panel("hs2","bottom",0,0,1,1)
gui.color("hs2",0.12,0.12,0.15,0.85)
gui.image("hi2","bottom",0,0,1,1,0)
gui.text("hc2","bottom",0,0,(ui),"")
gui.bind("hc2","n2")
gui.panel("hs3","bottom",0,0,1,1)
gui.color("hs3",0.12,0.12,0.15,0.85)
gui.image("hi3","bottom",0,0,1,1,0)
gui.text("hc3","bottom",0,0,(ui),"")
gui.bind("hc3","n3")
gui.panel("hs4","bottom",0,0,1,1)
gui.color("hs4",0.12,0.12,0.15,0.85)
gui.image("hi4","bottom",0,0,1,1,0)
gui.text("hc4","bottom",0,0,(ui),"")
gui.bind("hc4","n4")
gui.panel("hs5","bottom",0,0,1,1)
gui.color("hs5",0.12,0.12,0.15,0.85)
gui.image("hi5","bottom",0,0,1,1,0)
gui.text("hc5","bottom",0,0,(ui),"")
gui.bind("hc5","n5")
gui.panel("hs6","bottom",0,0,1,1)
gui.color("hs6",0.12,0.12,0.15,0.85)
gui.image("hi6","bottom",0,0,1,1,0)
gui.text("hc6","bottom",0,0,(ui),"")
gui.bind("hc6","n6")
gui.bar("mine_bar","bottom",0,0,1,1,"mine")
gui.show("mine_bar",0)
gui.menu("inv",true)
gui.panel("inv_bg","center",0,0,1,1)
gui.color("inv_bg",0.06,0.06,0.08,0.94)
gui.panel("inv_sidebar","center",0,0,1,1)
gui.color("inv_sidebar",0.09,0.09,0.12,1)
gui.button("tab_inventory","center",0,0,1,1,"","tab")
gui.text("inv_title","center",0,0,(ui),"Inventory")
gui.button("tab_crafting","center",0,0,1,1,"","tab")
gui.text("inv_crafting","center",0,0,(ui),"Crafting")
gui.button("tab_settings","center",0,0,1,1,"","tab")
gui.texture("tab_settings",11)
gui.bar("fov_bar","center",20,8,168,14,"fov")
gui.color("fov_bar",0.28,0.28,0.34,1)
gui.button("fov_slider","center",20,8,168,22,"","noop")
gui.color("fov_slider",0.2,0.2,0.25,0.35)
gui.show("fov_bar",0)
gui.show("fov_slider",0)
gui.panel("inv_cursor_h","bottom_left",0,0,1,1)
gui.panel("inv_cursor_v","bottom_left",0,0,1,1)
gui.color("inv_cursor_h",1,1,1,1)
gui.color("inv_cursor_v",1,1,1,1)
gui.layer("inv_cursor_h",12)
gui.layer("inv_cursor_v",12)
gui.text("hold_c","bottom_left",0,0,(ui),"")
gui.bind("hold_c","held_n")
gui.show("hold_c",0)
gui.image("hold_i","bottom_left",0,0,1,1,10)
gui.layer("hold_i",10)
gui.layer("hold_c",11)
gui.show("hold_i",0)
gui.button("ib7","center",0,0,1,1,"","noop")
gui.color("ib7",0.2,0.2,0.25,1)
gui.image("ii7","center",0,0,1,1,0)
gui.text("ic7","center",0,0,(ui),"")
gui.bind("ic7","n7")
gui.button("ib8","center",0,0,1,1,"","noop")
gui.color("ib8",0.2,0.2,0.25,1)
gui.image("ii8","center",0,0,1,1,0)
gui.text("ic8","center",0,0,(ui),"")
gui.bind("ic8","n8")
gui.button("ib9","center",0,0,1,1,"","noop")
gui.color("ib9",0.2,0.2,0.25,1)
gui.image("ii9","center",0,0,1,1,0)
gui.text("ic9","center",0,0,(ui),"")
gui.bind("ic9","n9")
gui.button("ib10","center",0,0,1,1,"","noop")
gui.color("ib10",0.2,0.2,0.25,1)
gui.image("ii10","center",0,0,1,1,0)
gui.text("ic10","center",0,0,(ui),"")
gui.bind("ic10","n10")
gui.button("ib11","center",0,0,1,1,"","noop")
gui.color("ib11",0.2,0.2,0.25,1)
gui.image("ii11","center",0,0,1,1,0)
gui.text("ic11","center",0,0,(ui),"")
gui.bind("ic11","n11")
gui.button("ib12","center",0,0,1,1,"","noop")
gui.color("ib12",0.2,0.2,0.25,1)
gui.image("ii12","center",0,0,1,1,0)
gui.text("ic12","center",0,0,(ui),"")
gui.bind("ic12","n12")
gui.button("ib13","center",0,0,1,1,"","noop")
gui.color("ib13",0.2,0.2,0.25,1)
gui.image("ii13","center",0,0,1,1,0)
gui.text("ic13","center",0,0,(ui),"")
gui.bind("ic13","n13")
gui.button("ib14","center",0,0,1,1,"","noop")
gui.color("ib14",0.2,0.2,0.25,1)
gui.image("ii14","center",0,0,1,1,0)
gui.text("ic14","center",0,0,(ui),"")
gui.bind("ic14","n14")
gui.button("ib15","center",0,0,1,1,"","noop")
gui.color("ib15",0.2,0.2,0.25,1)
gui.image("ii15","center",0,0,1,1,0)
gui.text("ic15","center",0,0,(ui),"")
gui.bind("ic15","n15")
gui.button("ib16","center",0,0,1,1,"","noop")
gui.color("ib16",0.2,0.2,0.25,1)
gui.image("ii16","center",0,0,1,1,0)
gui.text("ic16","center",0,0,(ui),"")
gui.bind("ic16","n16")
gui.button("ib17","center",0,0,1,1,"","noop")
gui.color("ib17",0.2,0.2,0.25,1)
gui.image("ii17","center",0,0,1,1,0)
gui.text("ic17","center",0,0,(ui),"")
gui.bind("ic17","n17")
gui.button("ib18","center",0,0,1,1,"","noop")
gui.color("ib18",0.2,0.2,0.25,1)
gui.image("ii18","center",0,0,1,1,0)
gui.text("ic18","center",0,0,(ui),"")
gui.bind("ic18","n18")
gui.button("ib19","center",0,0,1,1,"","noop")
gui.color("ib19",0.2,0.2,0.25,1)
gui.image("ii19","center",0,0,1,1,0)
gui.text("ic19","center",0,0,(ui),"")
gui.bind("ic19","n19")
gui.button("ib20","center",0,0,1,1,"","noop")
gui.color("ib20",0.2,0.2,0.25,1)
gui.image("ii20","center",0,0,1,1,0)
gui.text("ic20","center",0,0,(ui),"")
gui.bind("ic20","n20")
gui.button("ib21","center",0,0,1,1,"","noop")
gui.color("ib21",0.2,0.2,0.25,1)
gui.image("ii21","center",0,0,1,1,0)
gui.text("ic21","center",0,0,(ui),"")
gui.bind("ic21","n21")
-- Crafting: eight cells,each shown only while it can be made right now.
gui.text("craft_title","center",0,0,(ui),"Crafting")
gui.text("craft_hint","center",0,0,(ui),"Only what you can make is shown")
gui.text("craft_empty","center",0,0,(ui),"Collect materials to unlock recipes")
gui.button("rc1","center",0,0,1,1,"","craft")
gui.image("ri1","center",0,0,1,1,7)
gui.button("rc2","center",0,0,1,1,"","craft")
gui.image("ri2","center",0,0,1,1,7)
gui.button("rc3","center",0,0,1,1,"","craft")
gui.image("ri3","center",0,0,1,1,14)
gui.button("rc4","center",0,0,1,1,"","craft")
gui.image("ri4","center",0,0,1,1,15)
gui.button("rc5","center",0,0,1,1,"","craft")
gui.image("ri5","center",0,0,1,1,10)
gui.button("rc6","center",0,0,1,1,"","craft")
gui.image("ri6","center",0,0,1,1,11)
gui.button("rc7","center",0,0,1,1,"","craft")
gui.image("ri7","center",0,0,1,1,12)
gui.button("rc8","center",0,0,1,1,"","craft")
gui.image("ri8","center",0,0,1,1,13)
gui.button("rc9","center",0,0,1,1,"","craft")
gui.image("ri9","center",0,0,1,1,0)
gui.color("ri9",0.62,0.52,0.46,1)
gui.color("ri3",0.62,0.45,0.28,1)
gui.text("furn_title","center",0,0,(ui),"Furnace")
gui.text("furn_hint","center",0,0,(ui),"Click to load. Shift-click loads all.")
gui.button("fb_ore","center",0,0,1,1,"","furn")
gui.color("fb_ore",0.2,0.2,0.25,1)
gui.image("fi_ore","center",0,0,1,1,8)
gui.text("fc_ore","center",0,0,(ui),"")
gui.bind("fc_ore","furn_ore")
gui.bar("furn_bar","center",0,0,1,1,"furn_prog")
gui.color("furn_bar",0.95,0.95,0.95,1)
gui.button("fb_out","center",0,0,1,1,"","furn")
gui.color("fb_out",0.2,0.2,0.25,1)
gui.image("fi_out","center",0,0,1,1,14)
gui.text("fc_out","center",0,0,(ui),"")
gui.bind("fc_out","furn_out")
gui.button("fb_f1","center",0,0,1,1,"","furn")
gui.color("fb_f1",0.2,0.2,0.25,1)
gui.image("ff1","center",0,0,1,1,9)
gui.button("fb_f2","center",0,0,1,1,"","furn")
gui.color("fb_f2",0.2,0.2,0.25,1)
gui.image("ff2","center",0,0,1,1,3)
gui.button("fb_f3","center",0,0,1,1,"","furn")
gui.color("fb_f3",0.2,0.2,0.25,1)
gui.image("ff3","center",0,0,1,1,7)
gui.button("fb_f4","center",0,0,1,1,"","furn")
gui.color("fb_f4",0.2,0.2,0.25,1)
gui.image("ff4","center",0,0,1,1,14)
gui.text("furn_heat_l","center",0,0,(ui),"Fuel")
gui.bar("furn_heat","center",0,0,1,1,"furn_fuel")
gui.color("furn_heat",0.95,0.5,0.12,1)
gui.hud()
gui.close("inv")
gui.panel("death_black","center",0,0,screen.width(),screen.height())
gui.color("death_black",0,0,0,0)
gui.layer("death_black",1000)
gui.text("death_title","center",-72,-18,3,"You Died")
gui.color("death_title",1,1,1,0)
gui.layer("death_title",1001)
gui.show("death_black",0)
gui.show("death_title",0)
relayout()
event.key("tab","toggle_inv")
event.key("wheel_up","next_item")
event.key("wheel_down","prev_item")
event.key("F","offhand")
event.every(2,"flock")
refresh_all()
sky.hour(9)
sky.speed(1) -- one full in-game day (24h) = 10 real minutes (engine default day_length 600s at speed 1)
sky.clouds(1)
-- thick and thin parts; update_clouds lets coverage fall to a clear sky.
cloud_clock = 0
cloud_tick = 0
sky.cloud_noise(0,11,2,3,0.72,1,0.15)
sky.cloud_shader(0,0)
sky.cloud_param(0,0,8) -- cells across one pattern repeat
sky.cloud_param(0,1,3) -- density steps: thin,mid,thick
sky.cloud_softness(0,0.05)
sky.cloud_wind(0,1.5,35)
sky.cloud_show(1,0) -- the high wisps stay off; they read as specks,not blocks
update_clouds(0)
light.palette(0,0.52,0.72,0.95)
light.palette(1,0.95,0.55,0.35)
light.palette(2,0.04,0.05,0.14)
light.ambient(0.42,0.08,0.12)
light.sun_strength(0.85)
end
function item_block(i)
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
return 0 -- sticks,coal,ingots and tools cannot be placed as blocks
end
-- Item -> texture slot. Block items show their own block face; tools use the
-- white icons and are tinted by material in item_red/green/blue.
function item_texture(i)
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
if i == 16 or i == 20 or i == 26 then return 13 end
if i==21 then return 14 end
if i==22 then return 0 end
return 10
end
-- 21 ingot,22 furnace,23..26 iron tools
function is_tool(i)
if i >= 23 and i <= 26 then return true end
return i >= 10 and i <= 20 and i ~= 11 and i ~= 12 and i ~= 13
end
function tint(c,i)
if i == 21 or i >= 23 then return 0.88 + c*0.03 end
if i==22 then return 0.62 - c*0.08 end
if i==8 then return 0.62 - c*0.17 end
if is_tool(i) then if i >= 17 then return 0.62 + c*0.025 end return 0.62 - c*0.17 end
return 1
end
function block_item(id)
if id == 1 then return 1 end
if id == 3 then return 2 end
if id == 4 then return 3 end
if id == 5 then return 4 end
if id == 10 then return 5 end
if id == 11 then return 6 end
if id == 12 then return 7 end
if id == 13 then return 9 end
if id == 14 then return 22 end
if id == 20 then return 13 end
if id == 22 then return 12 end
return 0
end
-- Hold point on the arm bone (3 right,2 left) so items swing with the arm.
function show_hand(slot,item,bone)
if item <= 0 then entity.remove(slot) return end
local m = -1
local h = 0.34
if item == 10 then m = 3 h = 0.9 end
if item == 17 then m = 3 h = 0.85 end
if item == 14 then m = 4 h = 0.85 end
if item == 18 then m = 4 h = 0.8 end
if item == 15 then m = 5 h = 0.9 end
if item == 19 then m = 5 h = 0.85 end
if item == 16 then m = 6 h = 0.9 end
if item == 20 then m = 6 h = 0.85 end
if item == 12 then m = 2 h = 0.62 end
if item == 23 then m = 3 h = 0.9 end
if item == 24 then m = 4 h = 0.85 end
if item == 25 then m = 5 h = 0.9 end
if item == 26 then m = 6 h = 0.9 end
if item == 22 then m = 7 end
if m < 0 and item_block(item) == 0 then entity.remove(slot) return end
entity.spawn(slot,0,0,0,h,h,h,1,1,1)
entity.solid(slot,0)
entity.color(slot,tint(0,item),tint(1,item),tint(2,item))
if item == 22 then entity.color(slot,1,1,1) end
if m >= 0 then entity.model(slot,m) else entity.model(slot,-1) entity.texture(slot,item_texture(item)) end
entity.attach(slot,-1,bone,0,-0.75 + h*0.2,0.1)
entity.attach_turn(slot,0,0,0)
end
-- A held torch lights the world from the hand; main hand wins.
function update_hands()
local main = 0
if sget(1,sel) > 0 then main = sget(0,sel) end
if main ~= var.get("hand_i") then var.set("hand_i",main) show_hand(20,main,3) end
if var.get("off_i") ~= var.get("off_s") then var.set("off_s",var.get("off_i")) show_hand(21,var.get("off_i"),2) end
local bone = 0
if sget(0,sel) == 12 and sget(1,sel) > 0 then bone = 3 end
if var.get("off_i") == 12 then bone = 2 end
if bone == 0 then if var.get("lamp") > 0 then particle.clear(0) var.set("lamp",0) end return end
if var.get("lamp") == bone then return end
var.set("lamp",bone)
particle.place(0,0,0,0)
particle.rate(0,10)
particle.life(0,0.3)
particle.size(0,0.1,0)
particle.velocity(0,0,0.25,0,0)
particle.color(0,1,0.72,0.32,0.9)
particle.texture(0,-1)
particle.light(0,9,1.3)
particle.attach_player(0,bone,0,-0.18,0.17)
end
-- Placed torches: six recycled emitters,a tiny holder entity per lamp.
function light_torch_at(x,y,z)
var.set("tnext",var.get("tnext") + 1)
if var.get("tnext") > 6 then var.set("tnext",1) end
local e = var.get("tnext")
entity.spawn(24 + e,x,y,z,0.02,0.02,0.02,0.35,0.26,0.14)
entity.solid(24 + e,0)
particle.place(e,x + 0.5,y + 0.62,z + 0.5)
particle.rate(e,7)
particle.life(e,0.3)
particle.size(e,0.08,0)
particle.velocity(e,0,0.2,0,0)
particle.color(e,1,0.72,0.32,0.9)
particle.texture(e,-1)
particle.light(e,8,1.2)
end
function drop_torch_light(x,y,z)
local i = 1
while i <= 6 do
local ex = entity.get(24 + i,0)
local ey = entity.get(24 + i,1)
local ez = entity.get(24 + i,2)
if ex > x - 0.6 and ex < x + 1.6 and ey > y - 0.6 and ey < y + 1.6 and ez > z - 0.6 and ez < z + 1.6 then particle.clear(i) entity.remove(24 + i) end
i = i + 1
end
end
function on_offhand()
if var.get("death_time") >= 0 then return end
if held_item > 0 then cancel_drag() end
if var.get("off_i") == 0 then
if sget(1,sel) > 0 then var.set("off_i",sget(0,sel)) var.set("off_n",sget(1,sel)) sset(0,sel,0) sset(1,sel,0) end
else
put_stack(var.get("off_i"),var.get("off_n"))
var.set("off_i",0)
var.set("off_n",0)
end
refresh_all()
end
-- Slots 1..21. k 0 = item,1 = count (counts are the variables n1..n21).
function sget(k,s)
if k==0 then
if s==1 then return slot_i1 end
if s==2 then return slot_i2 end
if s==3 then return slot_i3 end
if s==4 then return slot_i4 end
if s==5 then return slot_i5 end
if s==6 then return slot_i6 end
if s==7 then return slot_i7 end
if s==8 then return slot_i8 end
if s==9 then return slot_i9 end
if s==10 then return slot_i10 end
if s==11 then return slot_i11 end
if s==12 then return slot_i12 end
if s==13 then return slot_i13 end
if s==14 then return slot_i14 end
if s==15 then return slot_i15 end
if s==16 then return slot_i16 end
if s==17 then return slot_i17 end
if s==18 then return slot_i18 end
if s==19 then return slot_i19 end
if s==20 then return slot_i20 end
if s==21 then return slot_i21 end
else
if s==1 then return var.get("n1") end
if s==2 then return var.get("n2") end
if s==3 then return var.get("n3") end
if s==4 then return var.get("n4") end
if s==5 then return var.get("n5") end
if s==6 then return var.get("n6") end
if s==7 then return var.get("n7") end
if s==8 then return var.get("n8") end
if s==9 then return var.get("n9") end
if s==10 then return var.get("n10") end
if s==11 then return var.get("n11") end
if s==12 then return var.get("n12") end
if s==13 then return var.get("n13") end
if s==14 then return var.get("n14") end
if s==15 then return var.get("n15") end
if s==16 then return var.get("n16") end
if s==17 then return var.get("n17") end
if s==18 then return var.get("n18") end
if s==19 then return var.get("n19") end
if s==20 then return var.get("n20") end
if s==21 then return var.get("n21") end
end
return 0
end
function sset(k,s,v)
if k==0 then
if s==1 then slot_i1 = v end
if s==2 then slot_i2 = v end
if s==3 then slot_i3 = v end
if s==4 then slot_i4 = v end
if s==5 then slot_i5 = v end
if s==6 then slot_i6 = v end
if s==7 then slot_i7 = v end
if s==8 then slot_i8 = v end
if s==9 then slot_i9 = v end
if s==10 then slot_i10 = v end
if s==11 then slot_i11 = v end
if s==12 then slot_i12 = v end
if s==13 then slot_i13 = v end
if s==14 then slot_i14 = v end
if s==15 then slot_i15 = v end
if s==16 then slot_i16 = v end
if s==17 then slot_i17 = v end
if s==18 then slot_i18 = v end
if s==19 then slot_i19 = v end
if s==20 then slot_i20 = v end
if s==21 then slot_i21 = v end
else
if s==1 then var.set("n1",v) end
if s==2 then var.set("n2",v) end
if s==3 then var.set("n3",v) end
if s==4 then var.set("n4",v) end
if s==5 then var.set("n5",v) end
if s==6 then var.set("n6",v) end
if s==7 then var.set("n7",v) end
if s==8 then var.set("n8",v) end
if s==9 then var.set("n9",v) end
if s==10 then var.set("n10",v) end
if s==11 then var.set("n11",v) end
if s==12 then var.set("n12",v) end
if s==13 then var.set("n13",v) end
if s==14 then var.set("n14",v) end
if s==15 then var.set("n15",v) end
if s==16 then var.set("n16",v) end
if s==17 then var.set("n17",v) end
if s==18 then var.set("n18",v) end
if s==19 then var.set("n19",v) end
if s==20 then var.set("n20",v) end
if s==21 then var.set("n21",v) end
end
end
function refresh_all()
local inv = 0
if inv_tab == 0 then inv = 1 end
local on = 0
on = 0
if slot_i1 > 0 then on = 1 gui.texture("hi1",item_texture(slot_i1)) gui.color("hi1",tint(0,slot_i1),tint(1,slot_i1),tint(2,slot_i1),1) end
gui.show("hi1",on) gui.show("hc1",on)
if sel == 1 then gui.color("hs1",0.95,0.95,0.95,1) else gui.color("hs1",0.12,0.12,0.15,0.85) end
on = 0
if slot_i2 > 0 then on = 1 gui.texture("hi2",item_texture(slot_i2)) gui.color("hi2",tint(0,slot_i2),tint(1,slot_i2),tint(2,slot_i2),1) end
gui.show("hi2",on) gui.show("hc2",on)
if sel == 2 then gui.color("hs2",0.95,0.95,0.95,1) else gui.color("hs2",0.12,0.12,0.15,0.85) end
on = 0
if slot_i3 > 0 then on = 1 gui.texture("hi3",item_texture(slot_i3)) gui.color("hi3",tint(0,slot_i3),tint(1,slot_i3),tint(2,slot_i3),1) end
gui.show("hi3",on) gui.show("hc3",on)
if sel == 3 then gui.color("hs3",0.95,0.95,0.95,1) else gui.color("hs3",0.12,0.12,0.15,0.85) end
on = 0
if slot_i4 > 0 then on = 1 gui.texture("hi4",item_texture(slot_i4)) gui.color("hi4",tint(0,slot_i4),tint(1,slot_i4),tint(2,slot_i4),1) end
gui.show("hi4",on) gui.show("hc4",on)
if sel == 4 then gui.color("hs4",0.95,0.95,0.95,1) else gui.color("hs4",0.12,0.12,0.15,0.85) end
on = 0
if slot_i5 > 0 then on = 1 gui.texture("hi5",item_texture(slot_i5)) gui.color("hi5",tint(0,slot_i5),tint(1,slot_i5),tint(2,slot_i5),1) end
gui.show("hi5",on) gui.show("hc5",on)
if sel == 5 then gui.color("hs5",0.95,0.95,0.95,1) else gui.color("hs5",0.12,0.12,0.15,0.85) end
on = 0
if slot_i6 > 0 then on = 1 gui.texture("hi6",item_texture(slot_i6)) gui.color("hi6",tint(0,slot_i6),tint(1,slot_i6),tint(2,slot_i6),1) end
gui.show("hi6",on) gui.show("hc6",on)
if sel == 6 then gui.color("hs6",0.95,0.95,0.95,1) else gui.color("hs6",0.12,0.12,0.15,0.85) end
gui.color("tab_inventory",0.12,0.12,0.16,1)
gui.color("tab_crafting",0.12,0.12,0.16,1)
if inv_tab == 0 then gui.color("tab_inventory",0.25,0.25,0.32,1) end
if inv_tab == 1 then gui.color("tab_crafting",0.25,0.25,0.32,1) end
gui.show("ib7",inv)
on = 0
if inv == 1 and slot_i7 > 0 then on = 1 gui.texture("ii7",item_texture(slot_i7)) gui.color("ii7",tint(0,slot_i7),tint(1,slot_i7),tint(2,slot_i7),1) end
gui.show("ii7",on) gui.show("ic7",on)
gui.show("ib8",inv)
on = 0
if inv == 1 and slot_i8 > 0 then on = 1 gui.texture("ii8",item_texture(slot_i8)) gui.color("ii8",tint(0,slot_i8),tint(1,slot_i8),tint(2,slot_i8),1) end
gui.show("ii8",on) gui.show("ic8",on)
gui.show("ib9",inv)
on = 0
if inv == 1 and slot_i9 > 0 then on = 1 gui.texture("ii9",item_texture(slot_i9)) gui.color("ii9",tint(0,slot_i9),tint(1,slot_i9),tint(2,slot_i9),1) end
gui.show("ii9",on) gui.show("ic9",on)
gui.show("ib10",inv)
on = 0
if inv == 1 and slot_i10 > 0 then on = 1 gui.texture("ii10",item_texture(slot_i10)) gui.color("ii10",tint(0,slot_i10),tint(1,slot_i10),tint(2,slot_i10),1) end
gui.show("ii10",on) gui.show("ic10",on)
gui.show("ib11",inv)
on = 0
if inv == 1 and slot_i11 > 0 then on = 1 gui.texture("ii11",item_texture(slot_i11)) gui.color("ii11",tint(0,slot_i11),tint(1,slot_i11),tint(2,slot_i11),1) end
gui.show("ii11",on) gui.show("ic11",on)
gui.show("ib12",inv)
on = 0
if inv == 1 and slot_i12 > 0 then on = 1 gui.texture("ii12",item_texture(slot_i12)) gui.color("ii12",tint(0,slot_i12),tint(1,slot_i12),tint(2,slot_i12),1) end
gui.show("ii12",on) gui.show("ic12",on)
gui.show("ib13",inv)
on = 0
if inv == 1 and slot_i13 > 0 then on = 1 gui.texture("ii13",item_texture(slot_i13)) gui.color("ii13",tint(0,slot_i13),tint(1,slot_i13),tint(2,slot_i13),1) end
gui.show("ii13",on) gui.show("ic13",on)
gui.show("ib14",inv)
on = 0
if inv == 1 and slot_i14 > 0 then on = 1 gui.texture("ii14",item_texture(slot_i14)) gui.color("ii14",tint(0,slot_i14),tint(1,slot_i14),tint(2,slot_i14),1) end
gui.show("ii14",on) gui.show("ic14",on)
gui.show("ib15",inv)
on = 0
if inv == 1 and slot_i15 > 0 then on = 1 gui.texture("ii15",item_texture(slot_i15)) gui.color("ii15",tint(0,slot_i15),tint(1,slot_i15),tint(2,slot_i15),1) end
gui.show("ii15",on) gui.show("ic15",on)
gui.show("ib16",inv)
on = 0
if inv == 1 and slot_i16 > 0 then on = 1 gui.texture("ii16",item_texture(slot_i16)) gui.color("ii16",tint(0,slot_i16),tint(1,slot_i16),tint(2,slot_i16),1) end
gui.show("ii16",on) gui.show("ic16",on)
gui.show("ib17",inv)
on = 0
if inv == 1 and slot_i17 > 0 then on = 1 gui.texture("ii17",item_texture(slot_i17)) gui.color("ii17",tint(0,slot_i17),tint(1,slot_i17),tint(2,slot_i17),1) end
gui.show("ii17",on) gui.show("ic17",on)
gui.show("ib18",inv)
on = 0
if inv == 1 and slot_i18 > 0 then on = 1 gui.texture("ii18",item_texture(slot_i18)) gui.color("ii18",tint(0,slot_i18),tint(1,slot_i18),tint(2,slot_i18),1) end
gui.show("ii18",on) gui.show("ic18",on)
gui.show("ib19",inv)
on = 0
if inv == 1 and slot_i19 > 0 then on = 1 gui.texture("ii19",item_texture(slot_i19)) gui.color("ii19",tint(0,slot_i19),tint(1,slot_i19),tint(2,slot_i19),1) end
gui.show("ii19",on) gui.show("ic19",on)
gui.show("ib20",inv)
on = 0
if inv == 1 and slot_i20 > 0 then on = 1 gui.texture("ii20",item_texture(slot_i20)) gui.color("ii20",tint(0,slot_i20),tint(1,slot_i20),tint(2,slot_i20),1) end
gui.show("ii20",on) gui.show("ic20",on)
gui.show("ib21",inv)
on = 0
if inv == 1 and slot_i21 > 0 then on = 1 gui.texture("ii21",item_texture(slot_i21)) gui.color("ii21",tint(0,slot_i21),tint(1,slot_i21),tint(2,slot_i21),1) end
gui.show("ii21",on) gui.show("ic21",on)
refresh_crafting()
refresh_furnace()
if inv_tab == 2 then gui.show("fov_bar",1) gui.show("fov_slider",1) gui.color("tab_settings",0.25,0.25,0.32,1) gui.color("fov_bar",0.35,0.55,0.95,1) else gui.show("fov_bar",0) gui.show("fov_slider",0) gui.color("tab_settings",0.12,0.12,0.16,1) end
var.set("held_n",held_n)
if var.get("off_i") > 0 then gui.texture("offhand_i",item_texture(var.get("off_i"))) gui.color("offhand_i",tint(0,var.get("off_i")),tint(1,var.get("off_i")),tint(2,var.get("off_i")),1) gui.show("offhand_i",1) gui.show("offhand_c",1) else gui.show("offhand_i",0) gui.show("offhand_c",0) end
if held_item > 0 then gui.texture("hold_i",item_texture(held_item)) gui.color("hold_i",tint(0,held_item),tint(1,held_item),tint(2,held_item),1) gui.show("hold_i",1) gui.show("hold_c",1) else gui.show("hold_i",0) gui.show("hold_c",0) end
end
function put_stack(item,n)
for s = 1,21 do
if n > 0 and sget(0,s) == item and sget(1,s) < 999 then local room = 999 - sget(1,s) local give = math.min(room,n) sset(1,s,sget(1,s) + give) n = n - give end
end
for s = 1,21 do
if n > 0 and sget(0,s) == 0 then local give = math.min(999,n) sset(0,s,item) sset(1,s,give) n = n - give end
end
return n
end
function add_item(item,n)
put_stack(item,n)
refresh_all()
end
function use_selected()
local c = sget(1,sel) - 1
sset(1,sel,c)
if c <= 0 then sset(0,sel,0) sset(1,sel,0) end
refresh_all()
end
function cancel_drag()
if held_item > 0 then sset(0,drag_source,held_item) sset(1,drag_source,sget(1,drag_source) + held_n) end
held_item = 0
held_n = 0
drag_source = 0
refresh_all()
end
function slot_under_pointer()
local x = mouse.x() - screen.width() / 2
local y = mouse.y()
if y >= 10*ui and y <= 58*ui then
for s = 1,6 do
local left = (-159 + (s - 1)*54)*ui
if x >= left and x <= left + 48*ui then return s end
end
end
local id = gui.hover()
if id == "ib7" then return 7 end
if id == "ib8" then return 8 end
if id == "ib9" then return 9 end
if id == "ib10" then return 10 end
if id == "ib11" then return 11 end
if id == "ib12" then return 12 end
if id == "ib13" then return 13 end
if id == "ib14" then return 14 end
if id == "ib15" then return 15 end
if id == "ib16" then return 16 end
if id == "ib17" then return 17 end
if id == "ib18" then return 18 end
if id == "ib19" then return 19 end
if id == "ib20" then return 20 end
if id == "ib21" then return 21 end
return 0
end
function click_slot(s)
if held_item == 0 then
if sget(1,s) > 0 then drag_source = s held_item = sget(0,s) held_n = sget(1,s) sset(0,s,0) sset(1,s,0) end
elseif sget(0,s) == 0 then
sset(0,s,held_item)
sset(1,s,held_n)
held_item = 0
held_n = 0
drag_source = 0
elseif sget(0,s) == held_item then
local moved = math.min(999 - sget(1,s),held_n)
sset(1,s,sget(1,s) + moved)
held_n = held_n - moved
if held_n == 0 then held_item = 0 drag_source = 0 end
else
local item = sget(0,s)
local count = sget(1,s)
sset(0,s,held_item)
sset(1,s,held_n)
held_item = item
held_n = count
end
refresh_all()
end
function update_inventory()
if not gui.is_open("inv") then
drag_release_pending = 0
if held_item > 0 then cancel_drag() end
return
end
local pointer_x = mouse.x()
local pointer_y = mouse.y()
gui.place("inv_cursor_h","bottom_left",pointer_x - 5,pointer_y - 1)
gui.place("inv_cursor_v","bottom_left",pointer_x - 1,pointer_y - 5)
if mouse.left_pressed() then
drag_release_pending = 0
local s = slot_under_pointer()
if s > 0 then
if held_item == 0 and sget(1,s) > 0 then drag_release_pending = 1 end
click_slot(s)
elseif held_item > 0 then
cancel_drag()
end
end
if mouse.left_released() and drag_release_pending == 1 then
drag_release_pending = 0
local s = slot_under_pointer()
if s==0 then
cancel_drag()
elseif s ~= drag_source then
click_slot(s)
end
end
if held_item > 0 then gui.place("hold_i","bottom_left",pointer_x - 16,pointer_y - 16) gui.place("hold_c","bottom_left",pointer_x + 12,pointer_y - 16) end
end
function on_next_item()
progress = 0
if var.get("death_time") >= 0 then return end
sel = sel + 1
if sel > 6 then sel = 1 end
refresh_all()
end
function on_prev_item()
progress = 0
if var.get("death_time") >= 0 then return end
sel = sel - 1
if sel < 1 then sel = 6 end
refresh_all()
end
function on_toggle_inv()
if var.get("death_time") >= 0 then return end
if held_item > 0 then cancel_drag() end
if inv_tab == 3 then inv_tab = 0 refresh_all() end
gui.toggle("inv")
end
function on_tab()
local id = gui.hover()
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
if id == "tab_inventory" then inv_tab = 0 end
if id == "tab_crafting" then inv_tab = 1 end
if id == "tab_settings" then inv_tab = 2 var.set("fov",var.get("fov")) end
refresh_all()
end
-- Slot buttons and FOV slider need an event name; clicks use the polled pointer.
function on_noop() end
-- Crafting uses the same inventory stacks as mining and drag-and-drop.
function item_count(item)
local n = 0
for s = 1,21 do
if sget(0,s) == item then n = n + sget(1,s) end
end
return n
end
function recipe_ready(ingredient,amount,output,count,ingredient2,amount2)
if item_count(ingredient) < amount then return 0 end
if amount2 > 0 and item_count(ingredient2) < amount2 then return 0 end
local left = amount
local left2 = amount2
local room = 0
for s = 1,21 do
local item = sget(0,s)
local n = sget(1,s)
if item == ingredient and left > 0 then local take = math.min(n,left) n = n - take left = left - take end
if item == ingredient2 and left2 > 0 then local take = math.min(n,left2) n = n - take left2 = left2 - take end
if n == 0 then
room = room + 999
elseif item == output then
room = room + 999 - n
end
end
if room < count then return 0 end
return 1
end
function craft_recipe(ingredient,amount,output,count,ingredient2,amount2)
if held_item > 0 then cancel_drag() end
if recipe_ready(ingredient,amount,output,count,ingredient2,amount2) == 0 then return end
local left = amount
for s = 1,21 do
if sget(0,s) == ingredient and left > 0 then
local take = math.min(sget(1,s),left)
sset(1,s,sget(1,s) - take)
left = left - take
if sget(1,s) == 0 then sset(0,s,0) end
end
end
local left2 = amount2
for s = 1,21 do
if sget(0,s) == ingredient2 and left2 > 0 then
local take = math.min(sget(1,s),left2)
sset(1,s,sget(1,s) - take)
left2 = left2 - take
if sget(1,s) == 0 then sset(0,s,0) end
end
end
put_stack(output,count)
refresh_all()
end
function refresh_crafting()
local crafting = 0
local sidebar_x = -125
if inv_tab == 1 then
crafting = 1
sidebar_x = -210
gui.size("inv_bg",524*ui,180*ui)
gui.size("inv_sidebar",104*ui,180*ui)
else
gui.size("inv_bg",354*ui,156*ui)
gui.size("inv_sidebar",104*ui,156*ui)
end
gui.place("inv_sidebar","center",sidebar_x*ui,0)
gui.place("tab_inventory","center",sidebar_x*ui,44*ui)
gui.place("inv_title","center",(sidebar_x - 42)*ui,44*ui)
gui.place("tab_crafting","center",sidebar_x*ui,8*ui)
gui.place("inv_crafting","center",(sidebar_x - 42)*ui,8*ui)
gui.place("tab_settings","center",sidebar_x*ui,-28*ui)
gui.show("craft_title",crafting)
gui.show("craft_hint",crafting)
-- A cell is visible only when its recipe can be made with what is carried.
local n = 0
local a = recipe_ready(5,1,7,8,0,0)
gui.show("rc1",crafting*a) gui.show("ri1",crafting*a) n = n + a
a = recipe_ready(5,2,9,1,0,0)
gui.show("rc2",crafting*a) gui.show("ri2",crafting*a) n = n + a
a = recipe_ready(7,1,8,4,0,0)
gui.show("rc3",crafting*a) gui.show("ri3",crafting*a) n = n + a
a = recipe_ready(11,1,12,4,8,1)
gui.show("rc4",crafting*a) gui.show("ri4",crafting*a) n = n + a
local sp = recipe_ready(1,3,17,1,8,2)
local wp = recipe_ready(7,2,10,1,8,2)
local i5 = recipe_ready(21,3,23,1,8,2)
if i5 == 1 or sp == 1 or wp == 1 then a = 1 else a = 0 end
gui.show("rc5",crafting*a) gui.show("ri5",crafting*a) n = n + a
if i5 == 1 then gui.color("ri5",0.88,0.9,0.95,1) elseif sp == 1 then gui.color("ri5",0.62,0.64,0.67,1) else gui.color("ri5",0.62,0.45,0.28,1) end
local sa = recipe_ready(1,3,18,1,8,2)
local wa = recipe_ready(7,2,14,1,8,2)
local i6 = recipe_ready(21,3,24,1,8,2)
if i6 == 1 or sa == 1 or wa == 1 then a = 1 else a = 0 end
gui.show("rc6",crafting*a) gui.show("ri6",crafting*a) n = n + a
if i6 == 1 then gui.color("ri6",0.88,0.9,0.95,1) elseif sa == 1 then gui.color("ri6",0.62,0.64,0.67,1) else gui.color("ri6",0.62,0.45,0.28,1) end
local ss = recipe_ready(1,3,19,1,8,2)
local ws = recipe_ready(7,2,15,1,8,2)
local i7 = recipe_ready(21,3,25,1,8,2)
if i7 == 1 or ss == 1 or ws == 1 then a = 1 else a = 0 end
gui.show("rc7",crafting*a) gui.show("ri7",crafting*a) n = n + a
if i7 == 1 then gui.color("ri7",0.88,0.9,0.95,1) elseif ss == 1 then gui.color("ri7",0.62,0.64,0.67,1) else gui.color("ri7",0.62,0.45,0.28,1) end
local sw = recipe_ready(1,2,20,1,8,1)
local ww = recipe_ready(7,2,16,1,8,1)
local i8 = recipe_ready(21,2,26,1,8,1)
if i8 == 1 or sw == 1 or ww == 1 then a = 1 else a = 0 end
gui.show("rc8",crafting*a) gui.show("ri8",crafting*a) n = n + a
if i8 == 1 then gui.color("ri8",0.88,0.9,0.95,1) elseif sw == 1 then gui.color("ri8",0.62,0.64,0.67,1) else gui.color("ri8",0.62,0.45,0.28,1) end
a = recipe_ready(1,8,22,1,0,0)
gui.show("rc9",crafting*a) gui.show("ri9",crafting*a) n = n + a
gui.show("craft_empty",crafting)
if n > 0 then gui.show("craft_empty",0) end
end
-- Every recipe cell. Tools: iron,else stone,else wood.
function on_craft()
if inv_tab ~= 1 then return end
local id = gui.hover()
if id == "rc1" then craft_recipe(5,1,7,8,0,0) end
if id == "rc2" then craft_recipe(5,2,9,1,0,0) end
if id == "rc3" then craft_recipe(7,1,8,4,0,0) end
if id == "rc4" then craft_recipe(11,1,12,4,8,1) end
if id == "rc9" then craft_recipe(1,8,22,1,0,0) end
local t = -1
if id == "rc5" then t = 0 end
if id == "rc6" then t = 1 end
if id == "rc7" then t = 2 end
if id == "rc8" then
if recipe_ready(21,2,26,1,8,1) == 1 then craft_recipe(21,2,26,1,8,1) elseif recipe_ready(1,2,20,1,8,1) == 1 then craft_recipe(1,2,20,1,8,1) else craft_recipe(7,2,16,1,8,1) end
end
if t >= 0 then
local wood = 10
if t > 0 then wood = 13 + t end
if recipe_ready(21,3,23 + t,1,8,2) == 1 then craft_recipe(21,3,23 + t,1,8,2) elseif recipe_ready(1,3,17 + t,1,8,2) == 1 then craft_recipe(1,3,17 + t,1,8,2) else craft_recipe(7,2,wood,1,8,2) end
end
end
-- Furnaces (4). Fields: 1 x,2 y (-1 unused),3 z,4 fuel s,5 ore,6 ingots,
-- 7 progress s (negative = stopped part-way). One ingot takes 6 s.
function fget(i,k)
if i==1 then
if k==1 then return f1_x end
if k==2 then return f1_y end
if k==3 then return f1_z end
if k==4 then return f1_fuel end
if k==5 then return var.get("f1o") end
if k==6 then return var.get("f1n") end
if k==7 then return var.get("f1p") end
end
if i==2 then
if k==1 then return f2_x end
if k==2 then return f2_y end
if k==3 then return f2_z end
if k==4 then return f2_fuel end
if k==5 then return var.get("f2o") end
if k==6 then return var.get("f2n") end
if k==7 then return var.get("f2p") end
end
if i==3 then
if k==1 then return f3_x end
if k==2 then return f3_y end
if k==3 then return f3_z end
if k==4 then return f3_fuel end
if k==5 then return var.get("f3o") end
if k==6 then return var.get("f3n") end
if k==7 then return var.get("f3p") end
end
if i==4 then
if k==1 then return f4_x end
if k==2 then return f4_y end
if k==3 then return f4_z end
if k==4 then return f4_fuel end
if k==5 then return var.get("f4o") end
if k==6 then return var.get("f4n") end
if k==7 then return var.get("f4p") end
end
return 0
end
function fset(i,k,v)
if i==1 then
if k==1 then f1_x = v end
if k==2 then f1_y = v end
if k==3 then f1_z = v end
if k==4 then f1_fuel = v end
if k==5 then var.set("f1o",v) end
if k==6 then var.set("f1n",v) end
if k==7 then var.set("f1p",v) end
end
if i==2 then
if k==1 then f2_x = v end
if k==2 then f2_y = v end
if k==3 then f2_z = v end
if k==4 then f2_fuel = v end
if k==5 then var.set("f2o",v) end
if k==6 then var.set("f2n",v) end
if k==7 then var.set("f2p",v) end
end
if i==3 then
if k==1 then f3_x = v end
if k==2 then f3_y = v end
if k==3 then f3_z = v end
if k==4 then f3_fuel = v end
if k==5 then var.set("f3o",v) end
if k==6 then var.set("f3n",v) end
if k==7 then var.set("f3p",v) end
end
if i==4 then
if k==1 then f4_x = v end
if k==2 then f4_y = v end
if k==3 then f4_z = v end
if k==4 then f4_fuel = v end
if k==5 then var.set("f4o",v) end
if k==6 then var.set("f4n",v) end
if k==7 then var.set("f4p",v) end
end
end
-- furnace_find(0,-1,0) is an unused row.
function furnace_find(x,y,z)
for i = 1,4 do
if fget(i,1) == x and fget(i,2) == y and fget(i,3) == z then return i end
end
return 0
end
function furnace_add(x,y,z)
local i = furnace_find(0,-1,0)
if i==0 then return 0 end
fset(i,1,x) fset(i,2,y) fset(i,3,z)
fset(i,4,0) fset(i,5,0) fset(i,6,0) fset(i,7,0)
return i
end
function furnace_remove(x,y,z)
local i = furnace_find(x,y,z)
if i==0 then return end
if fget(i,5) > 0 then put_stack(13,fget(i,5)) end
if fget(i,6) > 0 then put_stack(21,fget(i,6)) end
fset(i,1,0) fset(i,2,-1) fset(i,3,0)
refresh_all()
end
function open_furnace(x,y,z)
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
local i = furnace_find(x,y,z)
if i==0 then i = furnace_add(x,y,z) end
if i==0 then return end
var.set("cur_f",i)
inv_tab = 3
gui.open("inv")
refresh_all()
end
function take_items(item,n)
for s = 1,21 do
if n > 0 and sget(0,s) == item then
local take = math.min(sget(1,s),n)
sset(1,s,sget(1,s) - take)
n = n - take
if sget(1,s) == 0 then sset(0,s,0) end
end
end
end
function update_furnaces(dt)
for i = 1,4 do
if fget(i,2) >= 0 then
local ore = fget(i,5)
local prog = fget(i,7)
if ore > 0 and fget(i,4) > 0 and fget(i,6) < 999 then
if prog <= 0 then prog = -prog block.anim(fget(i,1),fget(i,2),fget(i,3),0,1) end
prog = prog + dt
fset(i,4,math.max(fget(i,4) - dt,0))
if prog >= 6 then
prog = 0
ore = ore - 1
fset(i,5,ore)
fset(i,6,fget(i,6) + 1)
if ore == 0 or fget(i,6) >= 999 then block.anim(fget(i,1),fget(i,2),fget(i,3),-1,0) end
end
elseif prog > 0 then
prog = -prog
if ore == 0 then prog = 0 end
block.anim(fget(i,1),fget(i,2),fget(i,3),-1,0)
end
fset(i,7,prog)
end
end
local f = var.get("cur_f")
if inv_tab == 3 and f > 0 then
var.set("furn_ore",fget(f,5))
var.set("furn_out",fget(f,6))
var.set("furn_prog",math.abs(fget(f,7)))
var.set("furn_fuel",fget(f,4))
end
end
function refresh_furnace()
local on = 0
if inv_tab == 3 then on = 1 end
gui.show("furn_title",on) gui.show("furn_hint",on)
gui.show("fb_ore",on) gui.show("fi_ore",on) gui.show("fc_ore",on)
gui.show("furn_bar",on)
gui.show("fb_out",on) gui.show("fi_out",on) gui.show("fc_out",on)
gui.show("fb_f1",on) gui.show("ff1",on)
gui.show("fb_f2",on) gui.show("ff2",on)
gui.show("fb_f3",on) gui.show("ff3",on)
gui.show("fb_f4",on) gui.show("ff4",on)
gui.show("furn_heat_l",on) gui.show("furn_heat",on)
if on == 0 then return end
gui.size("inv_bg",354*ui,180*ui)
gui.size("inv_sidebar",104*ui,180*ui)
gui.color("fi_out",0.88,0.91,0.94,1)
gui.color("ff1",1,1,1,0.25 + 0.75*math.min(item_count(11),1))
gui.color("ff2",1,1,1,0.25 + 0.75*math.min(item_count(5),1))
gui.color("ff3",1,1,1,0.25 + 0.75*math.min(item_count(7),1))
gui.color("ff4",0.62,0.45,0.28,0.25 + 0.75*math.min(item_count(8),1))
end
-- Every furnace button: click moves one,shift-click all.
function on_furn()
local f = var.get("cur_f")
if inv_tab ~= 3 or f == 0 then return end
local id = gui.hover()
local item = 0
local seconds = 1
if id == "fb_f1" then item = 11 seconds = 48 end
if id == "fb_f2" then item = 5 seconds = 12 end
if id == "fb_f3" then item = 7 seconds = 9 end
if id == "fb_f4" then item = 8 seconds = 3 end
if id == "fb_ore" then item = 13 end
if id == "fb_out" and fget(f,6) > 0 then fset(f,6,put_stack(21,fget(f,6))) end
if item > 0 then
local have = item_count(item)
local n = math.min(have,1)
if key_down("shift") then n = have end
if item == 13 then
local ore = fget(f,5)
if have == 0 then
if ore > 0 then fset(f,5,put_stack(13,ore)) end
else
n = math.min(n,999 - ore)
take_items(13,n)
fset(f,5,ore + n)
end
else
local room = (600 - fget(f,4)) / seconds
n = math.min(n,room - (room % 1))
if n > 0 then take_items(item,n) fset(f,4,fget(f,4) + n*seconds) end
end
end
refresh_all()
end
-- Chickens: one flock of 2..6 in entity slots 13..18. clips: 0 idle,1 peck,2 walk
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
while made < want and tries < 16 do
local x = cx + irand(-3,3)
local z = cz + irand(-3,3)
local top = voxel.top(x,z)
if voxel.get(x,top,z) == 2 then
local s = 13 + made
entity.spawn(s,x + 0.5,top + 1,z + 0.5,0.375,0.75,0.656,1,1,1)
entity.model(s,8)
entity.solid(s,0)
entity.gravity(s,1)
entity.yaw(s,random.range(0,360))
entity.anim(s,0,1)
made = made + 1
end
tries = tries + 1
end
if made == 1 then entity.remove(13) end
end
function on_flock()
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
local r = random.range(0,1)
if r < 0.25 then
local heading = random.range(0,360)
entity.behavior(s,9,heading,1.1,0)
entity.yaw(s,heading)
entity.anim(s,2,1)
elseif r < 0.4 then
entity.behavior(s,0,0,0,0)
entity.anim(s,0,1)
elseif r < 0.5 then
entity.behavior(s,0,0,0,0)
entity.anim(s,1,1)
end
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
function update_clouds(dt)
cloud_clock = cloud_clock + dt
cloud_tick = cloud_tick + dt
if dt > 0 and cloud_tick < 0.25 then return end
cloud_tick = 0
local slow = math.sin(cloud_clock*1.5 + 40)
local mid = math.sin(cloud_clock*4.2 + 15)
local cover = 0.34 + (slow*0.72 + mid*0.28)*0.42
if cover < 0 then cover = 0 end
if cover > 0.66 then cover = 0.66 end
sky.cloud_layer(0,210,160,cover,0.95) -- raised from 168: the blocky layer sits higher in the air
end
function update_block_outline(reach,menu_open)
if menu_open ~= 0 or voxel.target(reach,0) == 0 then
for edge = 1,12 do
entity.place(edge,0,-10000,0)
end
return
end
local x = voxel.target(reach,1)
local y = voxel.target(reach,2)
local z = voxel.target(reach,3)
entity.place(1,x + 0.5,y - 0.008,z - 0.004)
entity.place(2,x + 0.5,y - 0.008,z + 1.004)
entity.place(3,x + 0.5,y + 1,z - 0.004)
entity.place(4,x + 0.5,y + 1,z + 1.004)
entity.place(5,x - 0.004,y - 0.008,z + 0.5)
entity.place(6,x + 1.004,y - 0.008,z + 0.5)
entity.place(7,x - 0.004,y + 1,z + 0.5)
entity.place(8,x + 1.004,y + 1,z + 0.5)
entity.place(9,x - 0.004,y - 0.008,z - 0.004)
entity.place(10,x + 1.004,y - 0.008,z - 0.004)
entity.place(11,x - 0.004,y - 0.008,z + 1.004)
entity.place(12,x + 1.004,y - 0.008,z + 1.004)
end
-- Only supported water spreads sideways. Falling columns feed from above.
function water_neighbor_level(x,y,z)
if voxel.get(x,y,z) ~= 6 then return 8 end
if voxel.get(x,y - 1,z) == 0 then return 8 end
return voxel.state(x,y,z) + 1
end
function flow_water_cell(x,y,z)
if y < 0 or y > 119 then return end
local id = voxel.get(x,y,z)
if id ~= 0 and id ~= 6 then return end
local old = 0
if id == 6 then
old = voxel.state(x,y,z)
if old == 0 then return end
end
local level = 8
if voxel.get(x,y + 1,z) == 6 then level = 1 else level = math.min(level,water_neighbor_level(x - 1,y,z)) level = math.min(level,water_neighbor_level(x + 1,y,z)) level = math.min(level,water_neighbor_level(x,y,z - 1)) level = math.min(level,water_neighbor_level(x,y,z + 1)) end
if level <= 7 then
if id == 0 or old ~= level then voxel.put(x,y,z,6,level) end
elseif id == 6 then
voxel.put(x,y,z,0,0)
end
end
function update_water()
-- Bounded work: 24 cells per update in an 11-cube around the player.
local cx = player.get(0)
local cy = player.get(1)
local cz = player.get(2)
local sx = var.get("water_scan_x")
local sy = var.get("water_scan_y")
local sz = var.get("water_scan_z")
for cell = 1,24 do
flow_water_cell(cx + sx,cy + sy,cz + sz)
sy = sy - 1
if sy < -5 then
sy = 5
sx = sx + 1
if sx > 5 then
sx = -5
sz = sz + 1
if sz > 5 then sz = -5 end
end
end
end
var.set("water_scan_x",sx)
var.set("water_scan_y",sy)
var.set("water_scan_z",sz)
end
function damage_player(amount)
if var.get("death_time") < 0 and amount > 0 then var.add("health",-amount) end
end
function begin_death()
var.set("death_time",0)
if held_item > 0 then cancel_drag() end
gui.close("inv")
player.freeze(1)
progress = 0
gui.show("mine_bar",0)
gui.show("ch_h",0)
gui.show("ch_v",0)
update_block_outline(5,1)
local x = player.get(0)
local y = player.get(1)
local z = player.get(2)
local yaw = player.get(9)
-- First-person collapse: the eye drops to the ground and looks downward.
camera.move(x,y + 0.22,z,x + math.sin(yaw),y - 0.15,z + math.cos(yaw),0.9)
entity.detach(0)
entity.place(0,0,-10000,0)
gui.show("death_black",1)
gui.show("death_title",1)
end
function update_health(dt)
gui.size("death_black",screen.width() + 4,screen.height() + 4)
if var.get("death_time") < 0 then
local y = player.get(1)
local grounded = player.get(8)
if grounded < 0.5 then
var.set("fall_peak",math.max(var.get("fall_peak"),y))
else
if var.get("was_grounded") < 0.5 then
local fallen = var.get("fall_peak") - y
if fallen >= 4 then
damage_player(5 + (fallen - 4)*2) -- 4 blocks cost 5%,then 2% per extra block
end
end
var.set("fall_peak",y)
end
var.set("was_grounded",grounded)
if y < -40 then damage_player(100) end
if var.get("health") <= 0 then begin_death() end
end
if var.get("death_time") < 0 then return 0 end
local previous = var.get("death_time")
var.set("death_time",var.get("death_time") + dt)
local black = math.min(math.max((var.get("death_time") - 0.4) / 2,0),1)
local title = math.min(math.max((var.get("death_time") - 1) / 1.4,0),1)
if previous < 3.8 and var.get("death_time") >= 3.8 then
-- Reposition the Voxel controller while the screen is fully black.
local top = voxel.top(var.get("respawn_x"),var.get("respawn_z"))
camera.look(var.get("respawn_x"),top + 3,var.get("respawn_z"),var.get("respawn_x") + 6,top + 2,var.get("respawn_z") + 6)
camera.release(0)
var.set("health",100)
var.set("fall_peak",top + 1)
var.set("was_grounded",1)
body_clip = -1
end
if var.get("death_time") >= 3.8 then black = math.max(0,1 - (var.get("death_time") - 3.8) / 1.8) title = math.max(0,1 - (var.get("death_time") - 3.8) / 0.6) end
gui.color("death_black",0,0,0,black)
gui.color("death_title",1,1,1,title)
if var.get("death_time") >= 5.6 then var.set("death_time",-1) player.freeze(0) entity.attach(0,-1,-1,0,0,-0.25) gui.show("death_black",0) gui.show("death_title",0) gui.show("ch_h",1) gui.show("ch_v",1) end
return 1
end
function update(dt)
sync_ui()
update_clouds(dt)
if water_near_player() == 1 then update_water() end
update_furnaces(dt)
if cave_w <= 7 then carve_step() end
if update_health(dt) == 1 then return end
update_inventory()
update_hands()
update_fov_slider()
local x = player.get(0)
local y = player.get(1)
local z = player.get(2)
local speed = player.get(7)
local grounded = player.get(8)
local menu_open = 0
if gui.is_open("inv") then menu_open = 1 end
-- Mining: hold left click on the block under the crosshair
local reach = 5
update_block_outline(reach,menu_open)
local hit = voxel.target(reach,0)
mining = 0
if menu_open == 0 and hit == 1 and key_down("left_click") then
local bx = voxel.target(reach,1)
local by = voxel.target(reach,2)
local bz = voxel.target(reach,3)
if bx ~= mine_id_x or by ~= mine_id_y or bz ~= mine_id_z then mine_id_x = bx mine_id_y = by mine_id_z = bz progress = 0 player.play(3,1) end
local id = voxel.get(bx,by,bz)
local tool = 0
local tier = 0
local hi = sget(0,sel)
if sget(1,sel) > 0 and is_tool(hi) then
if hi == 10 or hi == 17 or hi == 23 then tool = 1 end
if hi == 14 or hi == 18 or hi == 24 then tool = 2 end
if hi == 15 or hi == 19 or hi == 25 then tool = 3 end
if hi == 16 or hi == 20 or hi == 26 then tool = 6 end
if hi >= 23 then tier = 3 elseif hi >= 17 then tier = 2 else tier = 1 end
end
local need = block.mine_time(id,tool,tier)
if need >= 0 then
mining = 1
progress = progress + dt
var.set("mine",math.min(progress / math.max(need,0.05),1))
if progress >= need then
if block.harvest(id,tool,tier) == 1 then
local drop = id
if id == 2 then drop = 3 end
local item = block_item(drop)
if id == 21 then item = 11 end
if item > 0 then add_item(item,1) end
end
voxel.put(bx,by,bz,0,0)
if id == 22 then drop_torch_light(bx,by,bz) end
if id == 14 then furnace_remove(bx,by,bz) end
progress = 0
end
end
else
progress = 0
end
gui.show("mine_bar",mining)
if place_t > 0 then place_t = place_t - dt end
if menu_open == 0 and hit == 1 and key_pressed("right_click") then
local tx = voxel.target(reach,1)
local ty = voxel.target(reach,2)
local tz = voxel.target(reach,3)
if voxel.get(tx,ty,tz) == 13 then
open_crafting_table()
elseif voxel.get(tx,ty,tz) == 14 then
open_furnace(tx,ty,tz)
elseif sget(1,sel) > 0 and item_block(sget(0,sel)) > 0 then
local px = voxel.target(reach,4)
local py = voxel.target(reach,5)
local pz = voxel.target(reach,6)
local blocked = 0
if px < x + 0.35 and px + 1 > x - 0.35 and pz < z + 0.35 and pz + 1 > z - 0.35 and py < y + 1.8 and py + 1 > y then blocked = 1 end
if item_block(sget(0,sel)) == 14 and furnace_find(0,-1,0) == 0 then blocked = 1 end
if blocked == 0 then local pb = item_block(sget(0,sel)) voxel.put(px,py,pz,pb,0) if pb == 22 then light_torch_at(px,py,pz) end if pb == 14 then furnace_add(px,py,pz) end use_selected() place_t = 0.3 body_clip = -1 player.play(4,1) end
end
end
-- clips: 0 fall,1 idle,2 jump,3 mine,4 place,5 walk
local clip = 1
local once = 0
if mining == 1 then
clip = 3
elseif place_t > 0 then
clip = 4
elseif grounded < 0.5 then
clip = 0
elseif body_clip == 5 then
if speed > 0.12 then clip = 5 end
elseif speed > 0.45 then
clip = 5
end
if clip ~= body_clip then
body_clip = clip
if clip == 4 then once = 0 else once = 1 end
entity.anim(0,clip,once)
end
end
