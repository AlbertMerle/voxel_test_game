api_version(2)
set_mode("voxel")
use_multiplayer()
use_voice_chat()
import_script("main_menu.lua")
import_script("multiplayer_menu.lua")
import_script("inventory_pixels.lua")
import_script("inventory_ui.lua")
import_script("chat_ui.lua")
import_script("blocks.lua")
import_script("names.lua")
import_script("game_audio.lua")
import_script("chickens.lua")
import_script("pigs.lua")
import_script("caves.lua")
import_script("weather.lua")
import_script("desert.lua")
import_script("chests.lua")
import_script("wild_carrot.lua")
import_model(0,"models/player.glb")
import_model(1,"models/player_body.glb")
import_model(2,"models/torch.glb")
import_model(3,"models/pickaxe.glb")
import_model(4,"models/axe.glb")
import_model(5,"models/shovel.glb")
import_model(6,"models/sword.glb")
import_model(7,"models/furnace.glb")
import_model(8,"models/chicken.glb")
import_model(9,"models/door_x.glb")
import_model(10,"models/door_z.glb")
import_model(11,"models/gate_x.glb")
import_model(12,"models/gate_z.glb")
import_model(13,"models/fence_post.glb")
import_model(14,"models/fence_x.glb")
import_model(15,"models/fence_z.glb")
import_model(16,"models/fence_cross.glb")
import_model(17,"models/pig.glb")
import_model(18,"models/cactus.glb")
import_model(19,"models/chest.glb")
import_model(20,"models/wild_carrot_sprout.glb")
import_model(21,"models/wild_carrot.glb")
import_model(22,"models/wild_carrot_item.glb")
import_ai_model(0,"models/pig_brain.pcnn")
import_ai_model(1,"models/chicken_brain.pcnn")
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
import_texture(10,"textures/block_gravel.png")
import_texture(11,"textures/block_log_end.png")
import_texture(12,"textures/block_crafting_table_top.png")
import_texture(13,"textures/block_crafting_table_side.png")
import_texture(14,"textures/icon_bars.png")
import_texture(15,"textures/menu_panorama.png")
import_shader(0,"clouds/blocky.glsl")
import_audio(0,"sounds/step_grass.wav","effect")
import_audio(1,"sounds/step_stone.wav","effect")
import_audio(2,"sounds/step_wood.wav","effect")
import_audio(3,"sounds/step_sand.wav","effect")
import_audio(4,"sounds/mine_dirt.wav","effect")
import_audio(5,"sounds/mine_stone.wav","effect")
import_audio(6,"sounds/mine_wood.wav","effect")
import_audio(7,"sounds/break_dirt.wav","effect")
import_audio(8,"sounds/break_stone.wav","effect")
import_audio(9,"sounds/break_wood.wav","effect")
import_audio(10,"sounds/break_sand.wav","effect")
import_audio(11,"sounds/place_block.wav","effect")
import_audio(12,"sounds/door_open.wav","effect")
import_audio(13,"sounds/door_close.wav","effect")
import_audio(14,"sounds/chest_open.wav","effect")
import_audio(15,"sounds/chicken_cluck.wav","effect")
import_audio(16,"sounds/chicken_hurt.wav","effect")
import_audio(17,"sounds/chicken_death.wav","effect")
import_audio(18,"sounds/chicken_flap.wav","effect")
import_audio(19,"sounds/pig_oink.wav","effect")
import_audio(20,"sounds/pig_hurt.wav","effect")
import_audio(21,"sounds/pig_death.wav","effect")
import_audio(22,"sounds/water_splash.wav","effect")
import_audio(23,"sounds/water_swim.wav","effect")
import_audio(24,"sounds/player_bone_crack.wav","effect")
import_audio(25,"sounds/water_flow.wav","ambience")
import_audio(26,"sounds/rain_loop.wav","ambience")
import_audio(27,"sounds/wind_breeze.wav","ambience")
import_audio(28,"sounds/wind_gust.wav","ambience")
import_audio(29,"sounds/wind_howl.wav","ambience")
import_audio(30,"sounds/night_crickets.wav","ambience")
import_audio(31,"sounds/day_birds.wav","ambience")
world_blocks = 90
u = 1
tu = 1
iu = 1
itu = 1
function fit_ui(w,h)
local k = math.min(w / 680, h / 380)
if k < 0.75 then k = 0.75 end
if k > 3.5 then k = 3.5 end
tu = k
iu = k
itu = k
return k
end
function relayout()
gui.place("offhand","bottom",-203*u,10*u) gui.size("offhand",48*u,48*u)
gui.place("health_bar","bottom",253*u,10*u) gui.size("health_bar",160*u,16*u)
gui.place("ch_h","center",0*u,0*u) gui.size("ch_h",14*u,2*u)
gui.place("ch_v","center",0*u,0*u) gui.size("ch_v",2*u,14*u)
gui.place("hs1","bottom",-135*u,10*u) gui.size("hs1",48*u,48*u)
gui.place("hi1","bottom",-135*u,18*u) gui.size("hi1",32*u,32*u)
gui.place("hc1","bottom",-131*u,14*u)
gui.place("hs2","bottom",-81*u,10*u) gui.size("hs2",48*u,48*u)
gui.place("hi2","bottom",-81*u,18*u) gui.size("hi2",32*u,32*u)
gui.place("hc2","bottom",-77*u,14*u)
gui.place("hs3","bottom",-27*u,10*u) gui.size("hs3",48*u,48*u)
gui.place("hi3","bottom",-27*u,18*u) gui.size("hi3",32*u,32*u)
gui.place("hc3","bottom",-23*u,14*u)
gui.place("hs4","bottom",27*u,10*u) gui.size("hs4",48*u,48*u)
gui.place("hi4","bottom",27*u,18*u) gui.size("hi4",32*u,32*u)
gui.place("hc4","bottom",31*u,14*u)
gui.place("hs5","bottom",81*u,10*u) gui.size("hs5",48*u,48*u)
gui.place("hi5","bottom",81*u,18*u) gui.size("hi5",32*u,32*u)
gui.place("hc5","bottom",85*u,14*u)
gui.place("hs6","bottom",135*u,10*u) gui.size("hs6",48*u,48*u)
gui.place("hi6","bottom",135*u,18*u) gui.size("hi6",32*u,32*u)
gui.place("hc6","bottom",139*u,14*u)
gui.place("mine_bar","bottom",0*u,66*u) gui.size("mine_bar",120*u,8*u)
gui.place("inv_bg","center",0*iu,0*iu) gui.size("inv_bg",560*iu,320*iu)
gui.place("inv_sidebar","center",-222*iu,0*iu) gui.size("inv_sidebar",116*iu,320*iu)
gui.place("tab_inventory","center",-222*iu,70*iu) gui.size("tab_inventory",100*iu,34*iu)
gui.place("inv_title","center",-222*iu,70*iu)
gui.place("tab_crafting","center",-222*iu,26*iu) gui.size("tab_crafting",100*iu,34*iu)
gui.place("tab_settings","center",-222*iu,-18*iu) gui.size("tab_settings",100*iu,34*iu)
gui.place("inv_crafting","center",-222*iu,26*iu)
gui.place("inv_cursor_h","bottom_left",0*u,0*u) gui.size("inv_cursor_h",11*u,3*u)
gui.place("inv_cursor_v","bottom_left",0*u,0*u) gui.size("inv_cursor_v",3*u,11*u)
gui.place("hold_c","bottom_left",0*u,0*u)
gui.place("hold_i","bottom_left",0*u,0*u) gui.size("hold_i",42*iu,42*iu)
gui.place("ib7","center",-90*iu,74*iu) gui.size("ib7",64*iu,64*iu)
gui.place("ii7","center",-90*iu,74*iu) gui.size("ii7",50*iu,50*iu)
gui.place("ic7","center",-94*iu,50*iu)
gui.place("ib8","center",-16*iu,74*iu) gui.size("ib8",64*iu,64*iu)
gui.place("ii8","center",-16*iu,74*iu) gui.size("ii8",50*iu,50*iu)
gui.place("ic8","center",-20*iu,50*iu)
gui.place("ib9","center",58*iu,74*iu) gui.size("ib9",64*iu,64*iu)
gui.place("ii9","center",58*iu,74*iu) gui.size("ii9",50*iu,50*iu)
gui.place("ic9","center",54*iu,50*iu)
gui.place("ib10","center",132*iu,74*iu) gui.size("ib10",64*iu,64*iu)
gui.place("ii10","center",132*iu,74*iu) gui.size("ii10",50*iu,50*iu)
gui.place("ic10","center",128*iu,50*iu)
gui.place("ib11","center",206*iu,74*iu) gui.size("ib11",64*iu,64*iu)
gui.place("ii11","center",206*iu,74*iu) gui.size("ii11",50*iu,50*iu)
gui.place("ic11","center",202*iu,50*iu)
gui.place("ib12","center",-90*iu,2*iu) gui.size("ib12",64*iu,64*iu)
gui.place("ii12","center",-90*iu,2*iu) gui.size("ii12",50*iu,50*iu)
gui.place("ic12","center",-94*iu,-22*iu)
gui.place("ib13","center",-16*iu,2*iu) gui.size("ib13",64*iu,64*iu)
gui.place("ii13","center",-16*iu,2*iu) gui.size("ii13",50*iu,50*iu)
gui.place("ic13","center",-20*iu,-22*iu)
gui.place("ib14","center",58*iu,2*iu) gui.size("ib14",64*iu,64*iu)
gui.place("ii14","center",58*iu,2*iu) gui.size("ii14",50*iu,50*iu)
gui.place("ic14","center",54*iu,-22*iu)
gui.place("ib15","center",132*iu,2*iu) gui.size("ib15",64*iu,64*iu)
gui.place("ii15","center",132*iu,2*iu) gui.size("ii15",50*iu,50*iu)
gui.place("ic15","center",128*iu,-22*iu)
gui.place("ib16","center",206*iu,2*iu) gui.size("ib16",64*iu,64*iu)
gui.place("ii16","center",206*iu,2*iu) gui.size("ii16",50*iu,50*iu)
gui.place("ic16","center",202*iu,-22*iu)
gui.place("ib17","center",-90*iu,-70*iu) gui.size("ib17",64*iu,64*iu)
gui.place("ii17","center",-90*iu,-70*iu) gui.size("ii17",50*iu,50*iu)
gui.place("ic17","center",-94*iu,-94*iu)
gui.place("ib18","center",-16*iu,-70*iu) gui.size("ib18",64*iu,64*iu)
gui.place("ii18","center",-16*iu,-70*iu) gui.size("ii18",50*iu,50*iu)
gui.place("ic18","center",-20*iu,-94*iu)
gui.place("ib19","center",58*iu,-70*iu) gui.size("ib19",64*iu,64*iu)
gui.place("ii19","center",58*iu,-70*iu) gui.size("ii19",50*iu,50*iu)
gui.place("ic19","center",54*iu,-94*iu)
gui.place("ib20","center",132*iu,-70*iu) gui.size("ib20",64*iu,64*iu)
gui.place("ii20","center",132*iu,-70*iu) gui.size("ii20",50*iu,50*iu)
gui.place("ic20","center",128*iu,-94*iu)
gui.place("ib21","center",206*iu,-70*iu) gui.size("ib21",64*iu,64*iu)
gui.place("ii21","center",206*iu,-70*iu) gui.size("ii21",50*iu,50*iu)
gui.place("ic21","center",202*iu,-94*iu)
gui.place("craft_title","center",ctx(58,8),134*iu)
gui.place("craft_hint","center",ctx(58,26),-102*iu)
gui.place("craft_empty","center",ctx(58,35),-10*iu)
gui.place("craft_cat0","center",-90*iu,96*iu) gui.size("craft_cat0",102*iu,28*iu)
gui.place("craft_cat1","center",22*iu,96*iu) gui.size("craft_cat1",102*iu,28*iu)
gui.place("craft_cat2","center",134*iu,96*iu) gui.size("craft_cat2",102*iu,28*iu)
gui.place("offhand_i","bottom",-203*u,18*u) gui.size("offhand_i",32*u,32*u)
gui.place("offhand_c","bottom",-201*u,14*u)
gui.place("furn_title","center",ctx(58,7),124*iu)
gui.place("furn_hint","center",ctx(58,37),-102*iu)
gui.place("fb_ore","center",-30*iu,44*iu) gui.size("fb_ore",60*iu,60*iu)
gui.place("fi_ore","center",-30*iu,44*iu) gui.size("fi_ore",44*iu,44*iu)
gui.place("fc_ore","center",-22*iu,22*iu)
gui.place("furn_bar","center",58*iu,44*iu) gui.size("furn_bar",104*iu,14*iu)
gui.place("fb_out","center",146*iu,44*iu) gui.size("fb_out",60*iu,60*iu)
gui.place("fi_out","center",146*iu,44*iu) gui.size("fi_out",44*iu,44*iu)
gui.place("fc_out","center",154*iu,22*iu)
gui.place("fb_f1","center",-30*iu,-24*iu) gui.size("fb_f1",60*iu,60*iu)
gui.place("ff1","center",-30*iu,-24*iu) gui.size("ff1",40*iu,40*iu)
gui.place("fb_f2","center",28*iu,-28*iu) gui.size("fb_f2",52*iu,52*iu)
gui.place("ff2","center",28*iu,-28*iu) gui.size("ff2",36*iu,36*iu)
gui.place("fb_f3","center",88*iu,-28*iu) gui.size("fb_f3",52*iu,52*iu)
gui.place("ff3","center",88*iu,-28*iu) gui.size("ff3",36*iu,36*iu)
gui.place("fb_f4","center",148*iu,-28*iu) gui.size("fb_f4",52*iu,52*iu)
gui.place("ff4","center",148*iu,-28*iu) gui.size("ff4",36*iu,36*iu)
gui.place("furn_heat_l","center",22*iu,-24*iu)
gui.place("furn_heat","center",106*iu,-20*iu) gui.size("furn_heat",136*iu,12*iu)
gui.place("fov_bar","center",58*iu,76*iu) gui.size("fov_bar",240*iu,16*iu)
gui.place("fov_slider","center",58*iu,76*iu) gui.size("fov_slider",240*iu,24*iu)
gui.place("lmin_bar","center",58*iu,24*iu) gui.size("lmin_bar",240*iu,16*iu)
gui.place("lmin_slider","center",58*iu,24*iu) gui.size("lmin_slider",240*iu,24*iu)
gui.place("lmax_bar","center",58*iu,-28*iu) gui.size("lmax_bar",240*iu,16*iu)
gui.place("lmax_slider","center",58*iu,-28*iu) gui.size("lmax_slider",240*iu,24*iu)
gui.text_scale("offhand_c",tu) gui.text_scale("hold_c",tu)
gui.text_scale("inv_title",tu) gui.text_scale("inv_crafting",tu)
gui.text_scale("settings_label",tu) gui.text_scale("leave_save_label",tu)
gui.text_scale("craft_title",tu) gui.text_scale("craft_hint",tu) gui.text_scale("craft_empty",tu)
gui.text_scale("furn_title",tu) gui.text_scale("furn_hint",tu)
gui.text_scale("fc_ore",tu) gui.text_scale("fc_out",tu) gui.text_scale("furn_heat_l",tu)
gui.text_scale("hc1",tu) gui.text_scale("hc2",tu) gui.text_scale("hc3",tu)
gui.text_scale("hc4",tu) gui.text_scale("hc5",tu) gui.text_scale("hc6",tu)
gui.place("pause_dim","center",0,0) gui.size("pause_dim",screen.width() + 4,screen.height() + 4)
gui.place("pause_box","center",0,0) gui.size("pause_box",300*iu,250*iu)
gui.place("pause_title","center",ctx(0,10) - 5*tu,86*iu) gui.text_scale("pause_title",tu*1.5)
gui.place("pause_status","center",ctx(0,14),52*iu) gui.text_scale("pause_status",tu)
gui.place("pause_resume","center",0,22*iu) gui.size("pause_resume",220*iu,32*iu) gui.text_scale("pause_resume",tu)
gui.place("pause_save","center",0,-18*iu) gui.size("pause_save",220*iu,32*iu) gui.text_scale("pause_save",tu)
gui.place("pause_menu_btn","center",0,-58*iu) gui.size("pause_menu_btn",220*iu,32*iu) gui.text_scale("pause_menu_btn",tu)
gui.place("pause_exit_btn","center",0,-98*iu) gui.size("pause_exit_btn",220*iu,32*iu) gui.text_scale("pause_exit_btn",tu)
gui.text_scale("ic7",tu) gui.text_scale("ic8",tu) gui.text_scale("ic9",tu)
gui.text_scale("ic10",tu) gui.text_scale("ic11",tu) gui.text_scale("ic12",tu)
gui.text_scale("ic13",tu) gui.text_scale("ic14",tu) gui.text_scale("ic15",tu)
gui.text_scale("ic16",tu) gui.text_scale("ic17",tu) gui.text_scale("ic18",tu)
gui.text_scale("ic19",tu) gui.text_scale("ic20",tu) gui.text_scale("ic21",tu)
ra()
chat_relayout()
chest_relayout()
end
function sync_terrain_lod()
local sh=screen.height()
local tier=3
if sh<360 then tier=1 elseif sh<520 then tier=2 end
if menu_ui.lod_tier==tier then return end
menu_ui.lod_tier=tier
config.set("particles.max",24)
config.set("lights.max",2)
config.set("lod.far_ring",1)
config.set("lod.governor",1)
config.set("lod.shrink_above",0.80)
config.set("lod.grow_below",0.68)
config.set("lod.grow_hold",3.0)
if tier==1 then
world.render_distance(4,1)
config.set("fog.start",48) config.set("fog.end",128)
elseif tier==2 then
world.render_distance(4,2)
config.set("fog.start",60) config.set("fog.end",168)
else
world.render_distance(4,2)
config.set("fog.start",60) config.set("fog.end",168)
end
end
function sync_ui()
local pi=iu
local nu=fit_ui(screen.width(),screen.height())
if nu~=u or iu~=pi then u=nu relayout() end
sync_terrain_lod()
end
function open_crafting_table()
close_chest(false)
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
craft_category = 0
inv_tab = 1
at_table = 1
gui.open("inv")
ra()
end
function irand(a,b)
local v = random.range(0,b - a + 1)
return a + v - (v % 1)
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
function boot_world()
u = fit_ui(screen.width(),screen.height())
if not menu_ui.world_defs_built then
menu_ui.world_defs_built = true
block.define(1,120,122,126,3)
block.mining(1,1,1,0,1)
block.define(2,83,156,65,3)
block.mining(2,1,3,0,1)
block.define(3,126,86,52,3)
block.mining(3,1,3,0,1)
block.drops(2,3,1,1)
block.define(4,219,207,142,3)
block.mining(4,0.5,3,0,1)
block.define(5,132,126,122,3)
block.mining(5,0.6,3,0,1)
block.define(10,102,81,51,3)
block.mining(10,2,2,0,1)
block.define(20,120,122,126,3)
block.mining(20,3,1,1,1)
block.drops(20,20,1,1)
block.define(21,120,122,126,3)
block.mining(21,3,1,1,1)
block.drops(21,21,1,1)
block.define(22,40,32,20,0)
block.mining(22,0.05,0,0,1)
block.drops(22,22,1,1)
block.model(22,2,-1)
block.light(22,14)
block.define(11,56,130,48,3)
block.mining(11,0.2,0,0,1)
block.define(6,55,113,190,20)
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
block.texture(5,0,10)
block.texture(10,0,3)
block.texture(10,1,11)
block.texture(10,2,11)
block.texture(11,0,4)
block.texture(20,0,8)
block.texture(21,0,9)
block.define(12,196,145,84,3)
block.mining(12,1,2,0,1)
block.texture(12,0,7)
block.define(13,189,135,72,3)
block.mining(13,2,2,0,1)
block.texture(13,0,7)
block.texture(13,1,12)
block.texture(13,3,13)
block.define(14,110,110,115,1)
block.mining(14,3,1,0,1)
block.model(14,7,-1)
block.define(15,46,138,56,3)
block.mining(15,0.4,0,0,1)
block.drops(15,15,1,1)
block.model(15,18,-1)
block.define(16,139,90,43,3)
block.mining(16,1.5,2,0,1)
block.model(16,19,-1)
wild_carrot_defs()
blocks_start()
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
gen.biome_size(120)
gen.tree_density(18,"forest")
gen.tree_density(18,"rainforest")
gen.tree_density(10,"taiga")
gen.tree_density(0,"plains")
gen.tree_density(0,"tundra")
gen.tree_density(0,"desert")
gen.ore(20,0,5,40,14,6)
gen.ore(21,0,8,62,20,8)
end
if menu_ui.generated_seed ~= menu_ui.seed then
random.seed(menu_ui.seed)
world.generate(menu_ui.seed,3)
menu_ui.generated_seed = menu_ui.seed
end
config.set("lod.far_ring",1)
config.set("lod.governor",1)
config.set("lod.shrink_above",0.80)
config.set("lod.grow_below",0.68)
config.set("lod.grow_hold",3.0)
config.set("camera.near",0.08)
config.set("fog.ease",1.5)
menu_ui.lod_tier = nil
sync_terrain_lod()
chk_hp = 0 chk_flt = 0
for s = 13,18 do chk_hit(s,0) end
pig_hp = 0 pig_flt = 0
for s = 22,25 do pig_hit(s,0) end
-- Solo cave carving writes directly into terrain. A server room keeps its existing edits.
cave_made = mp.in_game and 34 or 0 cave_step = 0 cave_len = 0 cave_r = 2
cave_x = 0 cave_y = 0 cave_z = 0 cave_yaw = 0 cave_pitch = 0 cave_flag = 0
local spawn_x = world_blocks / 2
local spawn_z = world_blocks / 2
local top = voxel.top(spawn_x,spawn_z)
for x = 1,world_blocks - 2,4 do
for z = 1,world_blocks - 2,4 do
local height = voxel.top(x,z)
if height > top then spawn_x = x spawn_z = z top = height end
end
end
var.new("rgx",0,-100000,100000)
var.new("rgz",0,-100000,100000)
var.new("dth",-1,-1,60)
var.new("fpk",0,-100000,100000)
var.new("wg",1,0,1)
var.set("rgx",spawn_x + 0.5)
var.set("rgz",spawn_z + 0.5)
camera.look(spawn_x + 0.5,top + 3,spawn_z + 0.5,spawn_x + 6.5,top + 2,spawn_z + 6.5)
player.speed(4)
player.sprint(1)
move_mode = 0
player.jump(9)
player.model(0,2)
player.camera(0,0.28,0.14)
player.bob(0)
entity.spawn(0,spawn_x + 0.5,top + 1,spawn_z + 0.5,1,1.5,0.5,1,1,1)
entity.model(0,1)
entity.solid(0,0)
body_clip = -1
entity.attach(0,-1,-1,0,-0.22,-0.30)
-- Keep the first-person body and hands out of the shared world actor slots.
if mp.in_game then net.own(1,0) end
if not mp.in_game then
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
end
sel = 1
mine_id_x = -1
mine_id_y = -1
mine_id_z = -1
void_recover = 0
cp_slot = 0
cp_t = 0
mp.mine_block = -1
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
var.new("wsx",-5,-5,5)
var.new("wsy",-5,-5,5)
var.new("wsz",-5,-5,5)
var.new("health",100,0,100)
var.new("furn_ore",0,0,1999)
var.new("furn_out",0,0,999)
var.new("furn_prog",0,0,6)
var.new("furn_fuel",0,0,600)
furnace_positions = {{0,-1,0},{0,-1,0},{0,-1,0},{0,-1,0}}
f1_fuel = 0
var.new("f1o",0,0,999) var.new("f1n",0,0,999) var.new("f1p",0,-6,6)
f2_fuel = 0
var.new("f2o",0,0,999) var.new("f2n",0,0,999) var.new("f2p",0,-6,6)
f3_fuel = 0
var.new("f3o",0,0,999) var.new("f3n",0,0,999) var.new("f3p",0,-6,6)
f4_fuel = 0
var.new("f4o",0,0,999) var.new("f4n",0,0,999) var.new("f4p",0,-6,6)
var.new("cur_f",0,0,4)
var.new("fov",82,50,105)
player.fov(var.get("fov"))
var.new("lmin",0.06,0.04,0.5)
if var.get("lmin")<0.04 then var.set("lmin",0.06) end
var.new("lmax",1.0,0.5,1.5)
light.range(var.get("lmin"),var.get("lmax"))
var.new("tod",9,0,24)
var.set("dth",-1)
var.set("fpk",top + 1)
var.set("wg",1)
if not menu_ui.world_ui_built then
menu_ui.world_ui_built = true
gui.panel("ch_h","center",0,0,1,1)
gui.panel("ch_v","center",0,0,1,1)
gui.color("ch_h",1,1,1,0.85)
gui.color("ch_v",1,1,1,0.85)
gui.panel("offhand","bottom",0,0,1,1)
gui.color("offhand",0.12,0.12,0.15,0.85)
gui.image("offhand_i","bottom",0,0,1,1,0)
gui.text("offhand_c","bottom",0,0,(tu),"")
gui.bind("offhand_c","off_n")
gui.bar("health_bar","bottom",0,0,1,1,"health")
gui.color("health_bar",0.9,0.04,0.06,1)
gui.panel("hs1","bottom",0,0,1,1)
gui.color("hs1",0.12,0.12,0.15,0.85)
gui.image("hi1","bottom",0,0,1,1,0)
gui.text("hc1","bottom",0,0,(tu),"")
gui.bind("hc1","n1") gui.layer("hc1",2)
gui.panel("hs2","bottom",0,0,1,1)
gui.color("hs2",0.12,0.12,0.15,0.85)
gui.image("hi2","bottom",0,0,1,1,0)
gui.text("hc2","bottom",0,0,(tu),"")
gui.bind("hc2","n2") gui.layer("hc2",2)
gui.panel("hs3","bottom",0,0,1,1)
gui.color("hs3",0.12,0.12,0.15,0.85)
gui.image("hi3","bottom",0,0,1,1,0)
gui.text("hc3","bottom",0,0,(tu),"")
gui.bind("hc3","n3") gui.layer("hc3",2)
gui.panel("hs4","bottom",0,0,1,1)
gui.color("hs4",0.12,0.12,0.15,0.85)
gui.image("hi4","bottom",0,0,1,1,0)
gui.text("hc4","bottom",0,0,(tu),"")
gui.bind("hc4","n4") gui.layer("hc4",2)
gui.panel("hs5","bottom",0,0,1,1)
gui.color("hs5",0.12,0.12,0.15,0.85)
gui.image("hi5","bottom",0,0,1,1,0)
gui.text("hc5","bottom",0,0,(tu),"")
gui.bind("hc5","n5") gui.layer("hc5",2)
gui.panel("hs6","bottom",0,0,1,1)
gui.color("hs6",0.12,0.12,0.15,0.85)
gui.image("hi6","bottom",0,0,1,1,0)
gui.text("hc6","bottom",0,0,(tu),"")
gui.bind("hc6","n6") gui.layer("hc6",2)
gui.bar("mine_bar","bottom",0,0,1,1,"mine")
gui.show("mine_bar",0)
gui.menu("inv",true)
gui.panel("inv_bg","center",0,0,1,1)
gui.color("inv_bg",0.06,0.06,0.08,0.94)
gui.panel("inv_sidebar","center",0,0,1,1)
gui.color("inv_sidebar",0.09,0.09,0.12,1)
gui.button("tab_inventory","center",0,0,1,1,"","tab")
gui.text("inv_title","center",0,0,(tu),"Inventory")
gui.button("tab_crafting","center",0,0,1,1,"","tab")
gui.text("inv_crafting","center",0,0,(tu),"Crafting")
gui.button("tab_settings","center",0,0,1,1,"","tab")
gui.button("leave_save_btn","center",0,0,1,1,"","leave_save")
gui.color("leave_save_btn",0,0,0,0)
gui.text("leave_save_label","center",0,0,(tu),"Leave & Save World")
gui.layer("leave_save_label",2)
gui.bar("fov_bar","center",20,8,168,14,"fov")
gui.color("fov_bar",0.28,0.28,0.34,1)
gui.button("fov_slider","center",20,8,168,22,"","noop")
gui.color("fov_slider",0.2,0.2,0.25,0.35)
gui.show("fov_bar",0)
gui.show("fov_slider",0)
gui.bar("lmin_bar","center",20,-44,168,14,"lmin")
gui.color("lmin_bar",0.28,0.28,0.34,1)
gui.button("lmin_slider","center",20,-44,168,22,"","noop")
gui.color("lmin_slider",0.2,0.2,0.25,0.35)
gui.show("lmin_bar",0)
gui.show("lmin_slider",0)
gui.bar("lmax_bar","center",20,-96,168,14,"lmax")
gui.color("lmax_bar",0.28,0.28,0.34,1)
gui.button("lmax_slider","center",20,-96,168,22,"","noop")
gui.color("lmax_slider",0.2,0.2,0.25,0.35)
gui.show("lmax_bar",0)
gui.show("lmax_slider",0)
gui.panel("inv_cursor_h","bottom_left",0,0,1,1)
gui.panel("inv_cursor_v","bottom_left",0,0,1,1)
gui.color("inv_cursor_h",1,1,1,1)
gui.color("inv_cursor_v",1,1,1,1)
gui.layer("inv_cursor_h",12)
gui.layer("inv_cursor_v",12)
gui.text("hold_c","bottom_left",0,0,(tu),"")
gui.bind("hold_c","held_n")
gui.show("hold_c",0)
gui.image("hold_i","bottom_left",0,0,1,1,10)
gui.layer("hold_i",10)
gui.layer("hold_c",11)
gui.show("hold_i",0)
gui.button("ib7","center",0,0,1,1,"","noop")
gui.color("ib7",0,0,0,0)
gui.image("ii7","center",0,0,1,1,0)
gui.text("ic7","center",0,0,(tu),"")
gui.bind("ic7","n7") gui.layer("ic7",2)
gui.button("ib8","center",0,0,1,1,"","noop")
gui.color("ib8",0,0,0,0)
gui.image("ii8","center",0,0,1,1,0)
gui.text("ic8","center",0,0,(tu),"")
gui.bind("ic8","n8") gui.layer("ic8",2)
gui.button("ib9","center",0,0,1,1,"","noop")
gui.color("ib9",0,0,0,0)
gui.image("ii9","center",0,0,1,1,0)
gui.text("ic9","center",0,0,(tu),"")
gui.bind("ic9","n9") gui.layer("ic9",2)
gui.button("ib10","center",0,0,1,1,"","noop")
gui.color("ib10",0,0,0,0)
gui.image("ii10","center",0,0,1,1,0)
gui.text("ic10","center",0,0,(tu),"")
gui.bind("ic10","n10") gui.layer("ic10",2)
gui.button("ib11","center",0,0,1,1,"","noop")
gui.color("ib11",0,0,0,0)
gui.image("ii11","center",0,0,1,1,0)
gui.text("ic11","center",0,0,(tu),"")
gui.bind("ic11","n11") gui.layer("ic11",2)
gui.button("ib12","center",0,0,1,1,"","noop")
gui.color("ib12",0,0,0,0)
gui.image("ii12","center",0,0,1,1,0)
gui.text("ic12","center",0,0,(tu),"")
gui.bind("ic12","n12") gui.layer("ic12",2)
gui.button("ib13","center",0,0,1,1,"","noop")
gui.color("ib13",0,0,0,0)
gui.image("ii13","center",0,0,1,1,0)
gui.text("ic13","center",0,0,(tu),"")
gui.bind("ic13","n13") gui.layer("ic13",2)
gui.button("ib14","center",0,0,1,1,"","noop")
gui.color("ib14",0,0,0,0)
gui.image("ii14","center",0,0,1,1,0)
gui.text("ic14","center",0,0,(tu),"")
gui.bind("ic14","n14") gui.layer("ic14",2)
gui.button("ib15","center",0,0,1,1,"","noop")
gui.color("ib15",0,0,0,0)
gui.image("ii15","center",0,0,1,1,0)
gui.text("ic15","center",0,0,(tu),"")
gui.bind("ic15","n15") gui.layer("ic15",2)
gui.button("ib16","center",0,0,1,1,"","noop")
gui.color("ib16",0,0,0,0)
gui.image("ii16","center",0,0,1,1,0)
gui.text("ic16","center",0,0,(tu),"")
gui.bind("ic16","n16") gui.layer("ic16",2)
gui.button("ib17","center",0,0,1,1,"","noop")
gui.color("ib17",0,0,0,0)
gui.image("ii17","center",0,0,1,1,0)
gui.text("ic17","center",0,0,(tu),"")
gui.bind("ic17","n17") gui.layer("ic17",2)
gui.button("ib18","center",0,0,1,1,"","noop")
gui.color("ib18",0,0,0,0)
gui.image("ii18","center",0,0,1,1,0)
gui.text("ic18","center",0,0,(tu),"")
gui.bind("ic18","n18") gui.layer("ic18",2)
gui.button("ib19","center",0,0,1,1,"","noop")
gui.color("ib19",0,0,0,0)
gui.image("ii19","center",0,0,1,1,0)
gui.text("ic19","center",0,0,(tu),"")
gui.bind("ic19","n19") gui.layer("ic19",2)
gui.button("ib20","center",0,0,1,1,"","noop")
gui.color("ib20",0,0,0,0)
gui.image("ii20","center",0,0,1,1,0)
gui.text("ic20","center",0,0,(tu),"")
gui.bind("ic20","n20") gui.layer("ic20",2)
gui.button("ib21","center",0,0,1,1,"","noop")
gui.color("ib21",0,0,0,0)
gui.image("ii21","center",0,0,1,1,0)
gui.text("ic21","center",0,0,(tu),"")
gui.bind("ic21","n21") gui.layer("ic21",2)
gui.text("craft_title","center",0,0,(tu),"Crafting")
gui.text("craft_hint","center",0,0,(tu),"Click a recipe to craft it")
gui.text("craft_empty","center",0,0,(tu),"Collect materials to unlock recipes")
gui.button("rc1","center",0,0,1,1,"","craft")
gui.color("rc1",0,0,0,0)
gui.button("rc2","center",0,0,1,1,"","craft")
gui.color("rc2",0,0,0,0)
gui.button("rc3","center",0,0,1,1,"","craft")
gui.color("rc3",0,0,0,0)
gui.button("rc4","center",0,0,1,1,"","craft")
gui.color("rc4",0,0,0,0)
gui.button("rc5","center",0,0,1,1,"","craft")
gui.color("rc5",0,0,0,0)
gui.button("rc6","center",0,0,1,1,"","craft")
gui.color("rc6",0,0,0,0)
gui.button("rc7","center",0,0,1,1,"","craft")
gui.color("rc7",0,0,0,0)
gui.button("rc8","center",0,0,1,1,"","craft")
gui.color("rc8",0,0,0,0)
gui.button("rc9","center",0,0,1,1,"","craft")
gui.color("rc9",0,0,0,0)
gui.button("rc10","center",0,0,1,1,"","craft")
gui.color("rc10",0,0,0,0)
gui.button("rc11","center",0,0,1,1,"","craft")
gui.color("rc11",0,0,0,0)
gui.button("rc12","center",0,0,1,1,"","craft")
gui.color("rc12",0,0,0,0)
gui.button("rc13","center",0,0,1,1,"","craft")
gui.color("rc13",0,0,0,0)
gui.button("craft_cat0","center",0,0,1,1,"","craft_cat")
gui.color("craft_cat0",0,0,0,0)
gui.button("craft_cat1","center",0,0,1,1,"","craft_cat")
gui.color("craft_cat1",0,0,0,0)
gui.button("craft_cat2","center",0,0,1,1,"","craft_cat")
gui.color("craft_cat2",0,0,0,0)
gui.text("furn_title","center",0,0,(tu),"Furnace")
gui.text("furn_hint","center",0,0,(tu),"Click to load. Shift-click loads all.")
gui.button("fb_ore","center",0,0,1,1,"","furn")
gui.color("fb_ore",0,0,0,0)
gui.image("fi_ore","center",0,0,1,1,8)
gui.text("fc_ore","center",0,0,(tu),"")
gui.bind("fc_ore","furn_ore")
gui.bar("furn_bar","center",0,0,1,1,"furn_prog")
gui.color("furn_bar",0.95,0.95,0.95,1)
gui.button("fb_out","center",0,0,1,1,"","furn")
gui.color("fb_out",0,0,0,0)
gui.image("fi_out","center",0,0,1,1,14)
gui.text("fc_out","center",0,0,(tu),"")
gui.bind("fc_out","furn_out")
gui.button("fb_f1","center",0,0,1,1,"","furn")
gui.color("fb_f1",0,0,0,0)
gui.image("ff1","center",0,0,1,1,9)
gui.button("fb_f2","center",0,0,1,1,"","furn")
gui.color("fb_f2",0,0,0,0)
gui.image("ff2","center",0,0,1,1,3)
gui.button("fb_f3","center",0,0,1,1,"","furn")
gui.color("fb_f3",0,0,0,0)
gui.image("ff3","center",0,0,1,1,7)
gui.button("fb_f4","center",0,0,1,1,"","furn")
gui.color("fb_f4",0,0,0,0)
gui.image("ff4","center",0,0,1,1,14)
gui.text("furn_heat_l","center",0,0,(tu),"Fuel")
gui.bar("furn_heat","center",0,0,1,1,"furn_fuel")
gui.color("furn_heat",0.95,0.5,0.12,1)
chest_ui_built = 0
chest_ui_start()
gui.hud()
gui.close("inv")
gui.menu("inv",true)
inventory_ui_start()
gui.hud()
chat_built = 0
chat_ui_start()
gui.panel("pause_dim","center",0,0,1,1) gui.color("pause_dim",0,0,0,0.55) gui.layer("pause_dim",20)
gui.panel("pause_box","center",0,0,1,1) gui.color("pause_box",0.11,0.14,0.17,0.96) gui.layer("pause_box",21)
gui.text("pause_title","center",0,0,(tu*1.5),"Voxel Game") gui.color("pause_title",0.98,0.92,0.72,1) gui.layer("pause_title",22)
gui.text("pause_status","center",0,0,(tu),"") gui.color("pause_status",0.62,0.88,0.68,1) gui.layer("pause_status",22)
gui.button("pause_resume","center",0,0,1,1,"Resume Game","pause_resume") gui.color("pause_resume",0.22,0.34,0.28,1) gui.layer("pause_resume",22)
gui.button("pause_save","center",0,0,1,1,"Save World","pause_save") gui.color("pause_save",0.18,0.25,0.31,1) gui.layer("pause_save",22)
gui.button("pause_menu_btn","center",0,0,1,1,"Save & Main Menu","pause_quit_menu") gui.color("pause_menu_btn",0.22,0.24,0.28,1) gui.layer("pause_menu_btn",22)
gui.button("pause_exit_btn","center",0,0,1,1,"Save & Quit Game","pause_quit_app") gui.color("pause_exit_btn",0.35,0.18,0.18,1) gui.layer("pause_exit_btn",22)
show_pause_menu(0)
gui.close("inv")
gui.panel("death_black","center",0,0,screen.width(),screen.height())
gui.color("death_black",0,0,0,0)
gui.layer("death_black",1000)
gui.text("death_title","center",-72,-18,3,"You Died")
gui.color("death_title",1,1,1,0)
gui.layer("death_title",1001)
gui.show("death_black",0)
gui.show("death_title",0)
else
show_world_hud(1)
gui.close("inv")
close_hotbar_picker()
end
relayout()
chat_reset()
desert_reset()
wild_carrot_reset()
chest_reset()
reset_death_state()
void_recover = 0
cp_slot = 0
if menu_ui.slot >= 1 and menu_ui.slot <= 6 then cp_slot = menu_ui.slot + 6 end
cp_t = 5.0
was_in_water = 0
water_audio_stop()
prev_player_y = nil
water_fall_cap = -1
config.set("player.max_fall",0)
event.key("tab","toggle_inv")
event.key("up","chat_toggle")
event.key("wheel_up","prev_item")
event.key("wheel_down","next_item")
event.key("F","offhand")
event.key("R","swap_offhand")
event.key("left","prev_item")
event.key("right","next_item")
event.key("E","door")
event.every(0.5,"flock")
ra()
sky.hour(9)
sky.speed(1)
sky.skybox(-2)
sky.clouds(1)
cloud_clock = 0
cloud_tick = 0
sky.cloud_noise(0,11,2,3,0.72,1,0.15)
sky.cloud_shader(0,0)
sky.cloud_param(0,0,8)
sky.cloud_param(0,1,3)
sky.cloud_softness(0,0.05)
sky.cloud_wind(0,1.5,35)
sky.cloud_show(1,0)
update_clouds(0)
light.palette(0,0.52,0.72,0.95)
light.palette(1,0.95,0.55,0.35)
light.palette(2,0.04,0.06,0.14)
light.ambient(0.75,0.12,0.08)
light.sun_strength(0.85)
shadow.enable(0)
light.range(var.get("lmin"),var.get("lmax"))
weather_init()
menu_ui.leaving_save = nil
menu_ui.quit_after_save = nil
menu_ui.sync_after_load = false
menu_ui.loaded_world = false
if not mp.in_game and menu_ui.slot >= 1 and menu_ui.slot <= 6 then
config.set("save.tables",1)
menu_ui.seeds = {seed1,seed2,seed3,seed4,seed5,seed6}
local has_world = save.exists(1, menu_ui.slot)
local has_player = save.exists(0, menu_ui.slot)
if has_world == 1 then save.read(1, menu_ui.slot) cave_made = 34 end
if has_player == 1 then save.read(0, menu_ui.slot) end
if has_world == 1 or has_player == 1 then
menu_ui.sync_after_load = true
menu_ui.loaded_world = (has_world == 1)
end
elseif mp.in_game and mp.address then
menu_ui.seeds = {seed1,seed2,seed3,seed4,seed5,seed6}
local mp_slot = mp_server_slot(mp.address)
if save.exists(0, mp_slot) == 1 then
save.read(0, mp_slot)
menu_ui.sync_after_load = true
end
end
end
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
if item == 34 then m = 22 h = 0.42 end
if m < 0 and ib(item) == 0 then entity.remove(slot) return end
entity.spawn(slot,0,0,0,h,h,h,1,1,1)
entity.solid(slot,0)
entity.color(slot,tint(0,item),tint(1,item),tint(2,item))
if item == 22 then entity.color(slot,1,1,1) end
if m >= 0 then entity.model(slot,m) else entity.model(slot,-1) entity.texture(slot,itx(item)) end
if m >= 3 and m <= 6 then
entity.attach(slot,0,bone,0,-0.72,0.08)
entity.attach_turn(slot,65,0,0)
elseif m >= 0 then
entity.attach(slot,0,bone,0,-0.72,0.08)
entity.attach_turn(slot,0,0,0)
else
entity.attach(slot,0,bone,0,-0.72 - h*0.5,0.06)
entity.attach_turn(slot,0,0,0)
end
if mp.in_game then net.own(slot - 18,slot) end
end
function update_hands()
local main = 0
if sg(1,sel) > 0 then main = sg(0,sel) end
if main ~= var.get("hand_i") then var.set("hand_i",main) show_hand(20,main,3) end
if var.get("off_i") ~= var.get("off_s") then var.set("off_s",var.get("off_i")) show_hand(21,var.get("off_i"),2) end
local bone = 0
if sg(0,sel) == 12 and sg(1,sel) > 0 then bone = 3 end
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
particle.attach_bone(0,0,bone,0,-0.18,0.17)
end
function light_torch_at(x,y,z)
var.set("tnext",var.get("tnext") + 1)
if var.get("tnext") > 6 then var.set("tnext",1) end
local e = var.get("tnext")
mp.torches[e]={x=x,y=y,z=z}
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
for i, torch in pairs(mp.torches) do
if torch.x == x and torch.y == y and torch.z == z then
particle.clear(i)
mp.torches[i]=nil
end
end
end
function on_offhand()
if var.get("dth") >= 0 then return end
if held_item > 0 then cancel_drag() end
if var.get("off_i") == 0 then
if sg(1,sel) > 0 then var.set("off_i",sg(0,sel)) var.set("off_n",sg(1,sel)) sw(0,sel,0) sw(1,sel,0) end
else
ps(var.get("off_i"),var.get("off_n"))
var.set("off_i",0)
var.set("off_n",0)
end
ra()
end
function sg(k,s)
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
function sw(k,s,v)
sw_raw(k,s,v)
chest_write_slot(k,s,v)
end
function sw_raw(k,s,v)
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
function ra()
local inv = 0
if inv_tab == 0 or inv_tab == 4 then inv = 1 end
if chest_ui_built == 1 then
local ch_on = (inv_tab == 4) and 1 or 0
gui.show("chest_header",ch_on)
gui.show("chest_page_btn",ch_on)
end
local on = 0
on = 0
if slot_i1 > 0 then on = 1 gui.texture("hi1",itx(slot_i1)) gui.color("hi1",tint(0,slot_i1),tint(1,slot_i1),tint(2,slot_i1),1) end
gui.show("hi1",on*(1-inventory_has_icon(slot_i1))) gui.show("hc1",on)
gui.color("hs1",0,0,0,0)
on = 0
if slot_i2 > 0 then on = 1 gui.texture("hi2",itx(slot_i2)) gui.color("hi2",tint(0,slot_i2),tint(1,slot_i2),tint(2,slot_i2),1) end
gui.show("hi2",on*(1-inventory_has_icon(slot_i2))) gui.show("hc2",on)
gui.color("hs2",0,0,0,0)
on = 0
if slot_i3 > 0 then on = 1 gui.texture("hi3",itx(slot_i3)) gui.color("hi3",tint(0,slot_i3),tint(1,slot_i3),tint(2,slot_i3),1) end
gui.show("hi3",on*(1-inventory_has_icon(slot_i3))) gui.show("hc3",on)
gui.color("hs3",0,0,0,0)
on = 0
if slot_i4 > 0 then on = 1 gui.texture("hi4",itx(slot_i4)) gui.color("hi4",tint(0,slot_i4),tint(1,slot_i4),tint(2,slot_i4),1) end
gui.show("hi4",on*(1-inventory_has_icon(slot_i4))) gui.show("hc4",on)
gui.color("hs4",0,0,0,0)
on = 0
if slot_i5 > 0 then on = 1 gui.texture("hi5",itx(slot_i5)) gui.color("hi5",tint(0,slot_i5),tint(1,slot_i5),tint(2,slot_i5),1) end
gui.show("hi5",on*(1-inventory_has_icon(slot_i5))) gui.show("hc5",on)
gui.color("hs5",0,0,0,0)
on = 0
if slot_i6 > 0 then on = 1 gui.texture("hi6",itx(slot_i6)) gui.color("hi6",tint(0,slot_i6),tint(1,slot_i6),tint(2,slot_i6),1) end
gui.show("hi6",on*(1-inventory_has_icon(slot_i6))) gui.show("hc6",on)
gui.color("hs6",0,0,0,0)
gui.color("tab_inventory",0.14,0.19,0.23,1)
gui.color("tab_crafting",0.14,0.19,0.23,1)
if inv_tab == 0 then gui.color("tab_inventory",0.25,0.39,0.34,1) end
if inv_tab == 1 then gui.color("tab_crafting",0.25,0.39,0.34,1) end
gui.show("ib7",inv)
on = 0
if inv == 1 and slot_i7 > 0 then on = 1 gui.texture("ii7",itx(slot_i7)) gui.color("ii7",tint(0,slot_i7),tint(1,slot_i7),tint(2,slot_i7),1) end
gui.show("ii7",on*(1-inventory_has_icon(slot_i7))) gui.show("ic7",on)
gui.show("ib8",inv)
on = 0
if inv == 1 and slot_i8 > 0 then on = 1 gui.texture("ii8",itx(slot_i8)) gui.color("ii8",tint(0,slot_i8),tint(1,slot_i8),tint(2,slot_i8),1) end
gui.show("ii8",on*(1-inventory_has_icon(slot_i8))) gui.show("ic8",on)
gui.show("ib9",inv)
on = 0
if inv == 1 and slot_i9 > 0 then on = 1 gui.texture("ii9",itx(slot_i9)) gui.color("ii9",tint(0,slot_i9),tint(1,slot_i9),tint(2,slot_i9),1) end
gui.show("ii9",on*(1-inventory_has_icon(slot_i9))) gui.show("ic9",on)
gui.show("ib10",inv)
on = 0
if inv == 1 and slot_i10 > 0 then on = 1 gui.texture("ii10",itx(slot_i10)) gui.color("ii10",tint(0,slot_i10),tint(1,slot_i10),tint(2,slot_i10),1) end
gui.show("ii10",on*(1-inventory_has_icon(slot_i10))) gui.show("ic10",on)
gui.show("ib11",inv)
on = 0
if inv == 1 and slot_i11 > 0 then on = 1 gui.texture("ii11",itx(slot_i11)) gui.color("ii11",tint(0,slot_i11),tint(1,slot_i11),tint(2,slot_i11),1) end
gui.show("ii11",on*(1-inventory_has_icon(slot_i11))) gui.show("ic11",on)
gui.show("ib12",inv)
on = 0
if inv == 1 and slot_i12 > 0 then on = 1 gui.texture("ii12",itx(slot_i12)) gui.color("ii12",tint(0,slot_i12),tint(1,slot_i12),tint(2,slot_i12),1) end
gui.show("ii12",on*(1-inventory_has_icon(slot_i12))) gui.show("ic12",on)
gui.show("ib13",inv)
on = 0
if inv == 1 and slot_i13 > 0 then on = 1 gui.texture("ii13",itx(slot_i13)) gui.color("ii13",tint(0,slot_i13),tint(1,slot_i13),tint(2,slot_i13),1) end
gui.show("ii13",on*(1-inventory_has_icon(slot_i13))) gui.show("ic13",on)
gui.show("ib14",inv)
on = 0
if inv == 1 and slot_i14 > 0 then on = 1 gui.texture("ii14",itx(slot_i14)) gui.color("ii14",tint(0,slot_i14),tint(1,slot_i14),tint(2,slot_i14),1) end
gui.show("ii14",on*(1-inventory_has_icon(slot_i14))) gui.show("ic14",on)
gui.show("ib15",inv)
on = 0
if inv == 1 and slot_i15 > 0 then on = 1 gui.texture("ii15",itx(slot_i15)) gui.color("ii15",tint(0,slot_i15),tint(1,slot_i15),tint(2,slot_i15),1) end
gui.show("ii15",on*(1-inventory_has_icon(slot_i15))) gui.show("ic15",on)
gui.show("ib16",inv)
on = 0
if inv == 1 and slot_i16 > 0 then on = 1 gui.texture("ii16",itx(slot_i16)) gui.color("ii16",tint(0,slot_i16),tint(1,slot_i16),tint(2,slot_i16),1) end
gui.show("ii16",on*(1-inventory_has_icon(slot_i16))) gui.show("ic16",on)
gui.show("ib17",inv)
on = 0
if inv == 1 and slot_i17 > 0 then on = 1 gui.texture("ii17",itx(slot_i17)) gui.color("ii17",tint(0,slot_i17),tint(1,slot_i17),tint(2,slot_i17),1) end
gui.show("ii17",on*(1-inventory_has_icon(slot_i17))) gui.show("ic17",on)
gui.show("ib18",inv)
on = 0
if inv == 1 and slot_i18 > 0 then on = 1 gui.texture("ii18",itx(slot_i18)) gui.color("ii18",tint(0,slot_i18),tint(1,slot_i18),tint(2,slot_i18),1) end
gui.show("ii18",on*(1-inventory_has_icon(slot_i18))) gui.show("ic18",on)
gui.show("ib19",inv)
on = 0
if inv == 1 and slot_i19 > 0 then on = 1 gui.texture("ii19",itx(slot_i19)) gui.color("ii19",tint(0,slot_i19),tint(1,slot_i19),tint(2,slot_i19),1) end
gui.show("ii19",on*(1-inventory_has_icon(slot_i19))) gui.show("ic19",on)
gui.show("ib20",inv)
on = 0
if inv == 1 and slot_i20 > 0 then on = 1 gui.texture("ii20",itx(slot_i20)) gui.color("ii20",tint(0,slot_i20),tint(1,slot_i20),tint(2,slot_i20),1) end
gui.show("ii20",on*(1-inventory_has_icon(slot_i20))) gui.show("ic20",on)
gui.show("ib21",inv)
on = 0
if inv == 1 and slot_i21 > 0 then on = 1 gui.texture("ii21",itx(slot_i21)) gui.color("ii21",tint(0,slot_i21),tint(1,slot_i21),tint(2,slot_i21),1) end
gui.show("ii21",on*(1-inventory_has_icon(slot_i21))) gui.show("ic21",on)
rc()
rf()
if inv_tab == 2 then
gui.show("fov_bar",1) gui.show("fov_slider",1) gui.color("fov_bar",0.35,0.55,0.95,1)
gui.show("lmin_bar",1) gui.show("lmin_slider",1) gui.color("lmin_bar",0.45,0.72,0.55,1)
gui.show("lmax_bar",1) gui.show("lmax_slider",1) gui.color("lmax_bar",0.85,0.72,0.35,1)
gui.color("settings_tab",0.25,0.39,0.34,1)
else
gui.show("fov_bar",0) gui.show("fov_slider",0)
gui.show("lmin_bar",0) gui.show("lmin_slider",0)
gui.show("lmax_bar",0) gui.show("lmax_slider",0)
gui.color("settings_tab",0.14,0.19,0.23,1)
end
var.set("held_n",held_n)
if var.get("off_i") > 0 then gui.texture("offhand_i",itx(var.get("off_i"))) gui.color("offhand_i",tint(0,var.get("off_i")),tint(1,var.get("off_i")),tint(2,var.get("off_i")),1) gui.show("offhand_i",1-inventory_has_icon(var.get("off_i"))) gui.show("offhand_c",1) else gui.show("offhand_i",0) gui.show("offhand_c",0) end
if held_item > 0 then gui.texture("hold_i",itx(held_item)) gui.color("hold_i",tint(0,held_item),tint(1,held_item),tint(2,held_item),1) gui.show("hold_i",1-inventory_has_icon(held_item)) gui.show("hold_c",1) else gui.show("hold_i",0) gui.show("hold_c",0) end
end
function ps(item,n)
for s = 1,21 do
if n > 0 and sg(0,s) == item and sg(1,s) < 999 then local room = 999 - sg(1,s) local give = math.min(room,n) sw(1,s,sg(1,s) + give) n = n - give end
end
for s = 1,21 do
if n > 0 and sg(0,s) == 0 then local give = math.min(999,n) sw(0,s,item) sw(1,s,give) n = n - give end
end
return n
end
function add_item(item,n)
ps(item,n)
ra()
end
function use_selected()
local c = sg(1,sel) - 1
sw(1,sel,c)
if c <= 0 then sw(0,sel,0) sw(1,sel,0) end
ra()
end
function cancel_drag()
if held_item > 0 then sw(0,drag_source,held_item) sw(1,drag_source,sg(1,drag_source) + held_n) end
held_item = 0
held_n = 0
drag_source = 0
ra()
end
function slot_under_pointer()
local hotbar_slot = hotbar_slot_under_pointer()
if hotbar_slot > 0 then return hotbar_slot end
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
if sg(1,s) > 0 then drag_source = s held_item = sg(0,s) held_n = sg(1,s) sw(0,s,0) sw(1,s,0) end
elseif sg(0,s) == 0 then
sw(0,s,held_item)
sw(1,s,held_n)
held_item = 0
held_n = 0
drag_source = 0
elseif sg(0,s) == held_item then
local moved = math.min(999 - sg(1,s),held_n)
sw(1,s,sg(1,s) + moved)
held_n = held_n - moved
if held_n == 0 then held_item = 0 drag_source = 0 end
else
local item = sg(0,s)
local count = sg(1,s)
sw(0,s,held_item)
sw(1,s,held_n)
held_item = item
held_n = count
end
ra()
end
function update_inventory()
if not gui.is_open("inv") then
drag_release_pending = 0
if held_item > 0 then cancel_drag() end
return
end
local pointer_x = mouse.x()
local pointer_y = mouse.y()
gui.place("inv_cursor_h","bottom_left",pointer_x - 5*u,pointer_y - 1*u)
gui.place("inv_cursor_v","bottom_left",pointer_x - 1*u,pointer_y - 5*u)
if mouse.left_pressed() then
drag_release_pending = 0
local s = slot_under_pointer()
if s > 0 then
if held_item == 0 and sg(1,s) > 0 then drag_release_pending = 1 end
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
if held_item > 0 then gui.place("hold_i","bottom_left",pointer_x - 16*iu,pointer_y - 16*iu) gui.place("hold_c","bottom_left",pointer_x + 12*iu,pointer_y - 16*iu) end
end
function select_hotbar(slot)
progress = 0
if var.get("dth") >= 0 then return end
sel = slot
ra()
end
function on_next_item()
select_hotbar(sel % 6 + 1)
end
function on_prev_item()
select_hotbar((sel + 4) % 6 + 1)
end
function on_toggle_inv()
if chat_open == 1 then return end
close_chest(false)
at_table = 0 ra()
if var.get("dth") >= 0 then return end
close_hotbar_picker()
if held_item > 0 then cancel_drag() end
if inv_tab == 3 then inv_tab = 0 ra() end
gui.toggle("inv")
end
function on_tab()
local id = gui.hover()
close_chest(false)
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
if id == "tab_inventory" then inv_tab = 0 end
if id == "tab_crafting" then inv_tab = 1 end
if id == "tab_settings" then inv_tab = 2 var.set("fov",var.get("fov")) end
ra()
end
function on_noop() end
function ic(item)
local n = 0
for s = 1,21 do
if sg(0,s) == item then n = n + sg(1,s) end
end
return n
end
function recipe_ready(ingredient,amount,output,count,ingredient2,amount2)
if ic(ingredient) < amount then return 0 end
if amount2 > 0 and ic(ingredient2) < amount2 then return 0 end
local left = amount
local left2 = amount2
local room = 0
for s = 1,21 do
local item = sg(0,s)
local n = sg(1,s)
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
if sg(0,s) == ingredient and left > 0 then
local take = math.min(sg(1,s),left)
sw(1,s,sg(1,s) - take)
left = left - take
if sg(1,s) == 0 then sw(0,s,0) end
end
end
local left2 = amount2
for s = 1,21 do
if sg(0,s) == ingredient2 and left2 > 0 then
local take = math.min(sg(1,s),left2)
sw(1,s,sg(1,s) - take)
left2 = left2 - take
if sg(1,s) == 0 then sw(0,s,0) end
end
end
ps(output,count)
ra()
end
function rc()
local crafting = 0
local sidebar_x = -222
if inv_tab == 1 then crafting = 1 end
gui.size("inv_bg",560*iu,320*iu)
gui.size("inv_sidebar",116*iu,320*iu)
gui.place("inv_sidebar","center",sidebar_x*iu,0)
gui.place("tab_inventory","center",sidebar_x*iu,70*iu)
gui.place("inv_title","center",ctx(sidebar_x,9),70*iu-5*tu)
gui.place("tab_crafting","center",sidebar_x*iu,26*iu)
gui.place("inv_crafting","center",ctx(sidebar_x,8),26*iu-5*tu)
gui.place("tab_settings","center",sidebar_x*iu,-18*iu)
gui.place("settings_tab","center",sidebar_x*iu,-18*iu) gui.size("settings_tab",100*iu,34*iu)
gui.place("settings_label","center",ctx(sidebar_x,8),-18*iu-5*tu)
gui.place("leave_save_btn","center",58*iu,-134*iu) gui.size("leave_save_btn",240*iu,30*iu)
gui.place("leave_save_label","center",ctx(58,18),-134*iu-5*tu)
gui.show("craft_title",crafting)
gui.show("craft_hint",crafting)
gui.show("craft_cat0",crafting)
gui.show("craft_cat1",crafting)
gui.show("craft_cat2",crafting)
local n = 0
local a = recipe_ready(5,1,7,8,0,0)
inv_recipe[1]=a inv_out[1]=7
a = recipe_ready(5,2,9,1,0,0)
inv_recipe[2]=a inv_out[2]=9
a = recipe_ready(7,1,8,4,0,0)
inv_recipe[3]=a inv_out[3]=8
a = recipe_ready(11,1,12,4,8,1)
inv_recipe[4]=a inv_out[4]=12
local sp = recipe_ready(1,3,17,1,8,2)
local wp = recipe_ready(7,2,10,1,8,2)
local i5 = recipe_ready(21,3,23,1,8,2)
if i5 == 1 or sp == 1 or wp == 1 then a = 1 else a = 0 end
inv_recipe[5]=a inv_out[5]=10
if i5 == 1 then inv_out[5]=23 elseif sp == 1 then inv_out[5]=17 end
local sa = recipe_ready(1,3,18,1,8,2)
local wa = recipe_ready(7,2,14,1,8,2)
local i6 = recipe_ready(21,3,24,1,8,2)
if i6 == 1 or sa == 1 or wa == 1 then a = 1 else a = 0 end
inv_recipe[6]=a inv_out[6]=14
if i6 == 1 then inv_out[6]=24 elseif sa == 1 then inv_out[6]=18 end
local ss = recipe_ready(1,3,19,1,8,2)
local ws = recipe_ready(7,2,15,1,8,2)
local i7 = recipe_ready(21,3,25,1,8,2)
if i7 == 1 or ss == 1 or ws == 1 then a = 1 else a = 0 end
inv_recipe[7]=a inv_out[7]=15
if i7 == 1 then inv_out[7]=25 elseif ss == 1 then inv_out[7]=19 end
local sw = recipe_ready(1,2,20,1,8,1)
local ww = recipe_ready(7,2,16,1,8,1)
local i8 = recipe_ready(21,2,26,1,8,1)
if i8 == 1 or sw == 1 or ww == 1 then a = 1 else a = 0 end
inv_recipe[8]=a inv_out[8]=16
if i8 == 1 then inv_out[8]=26 elseif sw == 1 then inv_out[8]=20 end
a = recipe_ready(1,8,22,1,0,0)
inv_recipe[9]=a inv_out[9]=22
a = recipe_ready(7,6,29,3,0,0)
inv_recipe[10]=a inv_out[10]=29
a = recipe_ready(7,4,30,3,8,2)
inv_recipe[11]=a inv_out[11]=30
a = recipe_ready(7,2,31,1,8,4)
inv_recipe[12]=a inv_out[12]=31
a = recipe_ready(7,8,33,1,0,0)
inv_recipe[13]=a inv_out[13]=33
craft_gate()
local c0 = (crafting == 1 and craft_category == 0) and 1 or 0
local c1 = (crafting == 1 and craft_category == 1) and 1 or 0
local c2 = (crafting == 1 and craft_category == 2) and 1 or 0
gui.place("rc1","center",-106*iu,28*iu) gui.size("rc1",58*iu,58*iu) gui.show("rc1",c0*inv_recipe[1])
gui.place("rc3","center",-38*iu,28*iu) gui.size("rc3",58*iu,58*iu) gui.show("rc3",c0*inv_recipe[3])
gui.place("rc4","center",30*iu,28*iu) gui.size("rc4",58*iu,58*iu) gui.show("rc4",c0*inv_recipe[4])
gui.place("rc2","center",-106*iu,-40*iu) gui.size("rc2",58*iu,58*iu) gui.show("rc2",c0*inv_recipe[2])
gui.place("rc9","center",-38*iu,-40*iu) gui.size("rc9",58*iu,58*iu) gui.show("rc9",c0*inv_recipe[9])
gui.place("rc13","center",30*iu,-40*iu) gui.size("rc13",58*iu,58*iu) gui.show("rc13",c0*inv_recipe[13])
gui.place("rc10","center",-106*iu,28*iu) gui.size("rc10",58*iu,58*iu) gui.show("rc10",c1*inv_recipe[10])
gui.place("rc11","center",-38*iu,28*iu) gui.size("rc11",58*iu,58*iu) gui.show("rc11",c1*inv_recipe[11])
gui.place("rc12","center",30*iu,28*iu) gui.size("rc12",58*iu,58*iu) gui.show("rc12",c1*inv_recipe[12])
gui.place("rc5","center",-106*iu,28*iu) gui.size("rc5",58*iu,58*iu) gui.show("rc5",c2*inv_recipe[5])
gui.place("rc6","center",-38*iu,28*iu) gui.size("rc6",58*iu,58*iu) gui.show("rc6",c2*inv_recipe[6])
gui.place("rc7","center",30*iu,28*iu) gui.size("rc7",58*iu,58*iu) gui.show("rc7",c2*inv_recipe[7])
gui.place("rc8","center",-106*iu,-40*iu) gui.size("rc8",58*iu,58*iu) gui.show("rc8",c2*inv_recipe[8])
gui.show("craft_empty",0)
end
function on_craft_cat()
if inv_tab ~= 1 then return end
local id = gui.hover()
if id == "craft_cat0" then craft_category = 0
elseif id == "craft_cat1" then craft_category = 1
elseif id == "craft_cat2" then craft_category = 2 end
ra()
end
function on_craft()
if inv_tab ~= 1 then return end
local id = gui.hover()
if craft_locked(id) then return end
if id == "rc1" then craft_recipe(5,1,7,8,0,0) end
if id == "rc2" then craft_recipe(5,2,9,1,0,0) end
if id == "rc3" then craft_recipe(7,1,8,4,0,0) end
if id == "rc4" then craft_recipe(11,1,12,4,8,1) end
if id == "rc10" then craft_recipe(7,6,29,3,0,0) end
if id == "rc11" then craft_recipe(7,4,30,3,8,2) end
if id == "rc12" then craft_recipe(7,2,31,1,8,4) end
if id == "rc9" then craft_recipe(1,8,22,1,0,0) end
if id == "rc13" then craft_recipe(7,8,33,1,0,0) end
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
function fget(i,k)
if k <= 3 then return furnace_positions[i][k] end
if i==1 then
if k==4 then return f1_fuel end
if k==5 then return var.get("f1o") end
if k==6 then return var.get("f1n") end
if k==7 then return var.get("f1p") end
end
if i==2 then
if k==4 then return f2_fuel end
if k==5 then return var.get("f2o") end
if k==6 then return var.get("f2n") end
if k==7 then return var.get("f2p") end
end
if i==3 then
if k==4 then return f3_fuel end
if k==5 then return var.get("f3o") end
if k==6 then return var.get("f3n") end
if k==7 then return var.get("f3p") end
end
if i==4 then
if k==4 then return f4_fuel end
if k==5 then return var.get("f4o") end
if k==6 then return var.get("f4n") end
if k==7 then return var.get("f4p") end
end
return 0
end
function fset(i,k,v)
if k <= 3 then
furnace_positions[i][k] = v
return
end
if i==1 then
if k==4 then f1_fuel = v end
if k==5 then var.set("f1o",v) end
if k==6 then var.set("f1n",v) end
if k==7 then var.set("f1p",v) end
end
if i==2 then
if k==4 then f2_fuel = v end
if k==5 then var.set("f2o",v) end
if k==6 then var.set("f2n",v) end
if k==7 then var.set("f2p",v) end
end
if i==3 then
if k==4 then f3_fuel = v end
if k==5 then var.set("f3o",v) end
if k==6 then var.set("f3n",v) end
if k==7 then var.set("f3p",v) end
end
if i==4 then
if k==4 then f4_fuel = v end
if k==5 then var.set("f4o",v) end
if k==6 then var.set("f4n",v) end
if k==7 then var.set("f4p",v) end
end
end
function ffd(x,y,z)
for i = 1,4 do
if fget(i,1) == x and fget(i,2) == y and fget(i,3) == z then return i end
end
return 0
end
function furnace_add(x,y,z)
local i = ffd(0,-1,0)
if i==0 then return 0 end
fset(i,1,x) fset(i,2,y) fset(i,3,z)
fset(i,4,0) fset(i,5,0) fset(i,6,0) fset(i,7,0)
return i
end
function furnace_remove(x,y,z)
local i = ffd(x,y,z)
if i==0 then return end
local raw = fget(i,5)
local kind = raw % 2
ps(13 + kind*14,math.floor(raw / 2))
ps(21 + kind*7,fget(i,6))
if var.get("cur_f") == i then
var.set("cur_f",0)
if inv_tab == 3 then inv_tab = 0 end
end
fset(i,1,0) fset(i,2,-1) fset(i,3,0)
ra()
end
function open_furnace(x,y,z)
close_chest(false)
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
local i = ffd(x,y,z)
if i==0 then i = furnace_add(x,y,z) end
if i==0 then return end
var.set("cur_f",i)
inv_tab = 3
gui.open("inv")
ra()
end
function tks(item,n)
for s = 1,21 do
if n > 0 and sg(0,s) == item then
local take = math.min(sg(1,s),n)
sw(1,s,sg(1,s) - take)
n = n - take
if sg(1,s) == 0 then sw(0,s,0) end
end
end
end
function update_furnaces(dt)
for i = 1,4 do
local x = fget(i,1)
local y = fget(i,2)
local z = fget(i,3)
if y >= 0 and voxel.get(x,y,z) ~= 14 then
furnace_remove(x,y,z)
elseif y >= 0 then
local raw = fget(i,5)
local t = raw % 2
local ore = (raw - t) / 2
local prog = fget(i,7)
if ore > 0 and fget(i,4) > 0 and fget(i,6) < 999 then
if prog <= 0 then prog = -prog block.anim(x,y,z,0,1) end
prog = prog + dt
fset(i,4,math.max(fget(i,4) - dt,0))
if prog >= 6 then
prog = 0
ore = ore - 1
fset(i,5,ore*2 + t)
fset(i,6,fget(i,6) + 1)
if ore == 0 or fget(i,6) >= 999 then block.anim(x,y,z,-1,0) end
end
elseif prog > 0 then
prog = -prog
if ore == 0 then prog = 0 end
block.anim(x,y,z,-1,0)
end
fset(i,7,prog)
end
end
local f = var.get("cur_f")
if inv_tab == 3 and f > 0 then
var.set("furn_ore",(fget(f,5) - fget(f,5) % 2) / 2)
var.set("furn_out",fget(f,6))
var.set("furn_prog",math.abs(fget(f,7)))
var.set("furn_fuel",fget(f,4))
end
end
function rf()
local on = 0
if inv_tab == 3 then on = 1 end
gui.show("furn_title",on) gui.show("furn_hint",on)
gui.show("fb_ore",on) gui.show("fi_ore",0) gui.show("fc_ore",on)
gui.show("furn_bar",on)
gui.show("fb_out",on) gui.show("fi_out",on) gui.show("fc_out",on)
gui.show("fb_f1",on) gui.show("ff1",on)
gui.show("fb_f2",0) gui.show("ff2",0)
gui.show("fb_f3",0) gui.show("ff3",0)
gui.show("fb_f4",0) gui.show("ff4",0)
gui.show("furn_heat_l",on) gui.show("furn_heat",on)
if on == 0 then return end
gui.size("inv_bg",400*u,242*u)
gui.size("inv_sidebar",104*u,242*u)
gui.color("fi_out",0.88,0.91,0.94,1)
local has_fuel = math.min(ic(11) + ic(5) + ic(7) + ic(8),1)
gui.color("ff1",1,1,1,0.25 + 0.75*has_fuel)
end
function on_furn()
local f = var.get("cur_f")
if inv_tab ~= 3 or f == 0 then return end
local x = fget(f,1)
local y = fget(f,2)
local z = fget(f,3)
if voxel.get(x,y,z) ~= 14 then furnace_remove(x,y,z) return end
local id = gui.hover()
local item = 0
local seconds = 1
if id == "fb_f1" then
seconds = 6
if ic(11) > 0 then item = 11
elseif ic(5) > 0 then item = 5
elseif ic(7) > 0 then item = 7
elseif ic(8) > 0 then item = 8 end
end
if id == "fb_ore" then
item = 13
if ic(13) == 0 and ic(27) > 0 then item = 27 end
end
if id == "fb_out" and fget(f,6) > 0 then
if fget(f,5) % 2 == 1 then fset(f,6,ps(28,fget(f,6))) else fset(f,6,ps(21,fget(f,6))) end
end
if item > 0 then
local have = ic(item)
local n = math.min(have,1)
if key_down("shift") then n = have end
if item == 13 or item == 27 then
local raw = fget(f,5)
local t = raw % 2
local ore = (raw - t) / 2
local nt = 0
if item == 27 then nt = 1 end
if nt == t or fget(f,6) == 0 then
if have == 0 then
if ore > 0 then fset(f,5,ps(13 + nt*14,ore)) end
else
n = math.min(n,999 - ore)
tks(item,n)
fset(f,5,(ore + n)*2 + nt)
end
end
else
local room = (600 - fget(f,4)) / seconds
n = math.min(n,room - (room % 1))
if n > 0 then tks(item,n) fset(f,4,fget(f,4) + n*seconds) end
end
end
ra()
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
weather_cloud_cover = cover
end
function update_block_outline(reach,menu_open)
if mp.in_game then return end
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
local cx = player.get(0)
local cy = player.get(1)
local cz = player.get(2)
local sx = var.get("wsx")
local sy = var.get("wsy")
local sz = var.get("wsz")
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
var.set("wsx",sx)
var.set("wsy",sy)
var.set("wsz",sz)
end
function reset_death_state()
var.set("dth",-1)
if var.get("health") <= 0 then var.set("health",100) end
gui.show("death_black",0)
gui.show("death_title",0)
gui.color("death_black",0,0,0,0)
gui.color("death_title",1,1,1,0)
end
function damage_player(amount)
if var.get("dth") < 0 and amount > 0 then
var.add("health",-amount)
play_sfx(24, 0.32, 0, 1.0)
end
end
function begin_death()
close_chest(true)
var.set("dth",0)
play_sfx(24, 0.38, 0, 0.78)
if held_item > 0 then cancel_drag() end
gui.close("inv")
close_hotbar_picker()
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
camera.move(x,y + 0.22,z,x + math.sin(yaw),y - 0.15,z + math.cos(yaw),0.9)
entity.detach(0)
entity.place(0,0,-10000,0)
gui.show("death_black",1)
gui.show("death_title",1)
end
function player_in_water()
local bx = math.floor(player.get(0))
local y = player.get(1)
local bz = math.floor(player.get(2))
if voxel.get(bx,math.floor(y + 0.1),bz) == 6 or voxel.get(bx,math.floor(y + 0.9),bz) == 6 then return 1 end
return 0
end
function update_health(dt)
gui.size("death_black",screen.width() + 4,screen.height() + 4)
if var.get("dth") < 0 then
local y = player.get(1)
local grounded = player.get(8)
local in_w = player_in_water()
if in_w == 1 then
var.set("fpk",y)
if water_fall_cap ~= 1 then water_fall_cap = 1 config.set("player.max_fall",2.2) end
else
if water_fall_cap ~= 0 then water_fall_cap = 0 config.set("player.max_fall",0) end
if grounded < 0.5 then
var.set("fpk",math.max(var.get("fpk"),y))
else
if var.get("wg") < 0.5 then
local fallen = var.get("fpk") - y
if fallen >= 4 then
damage_player(5 + (fallen - 4)*2)
end
end
var.set("fpk",y)
end
end
var.set("wg",grounded)
if y < -40 or y > 256 then void_recover = 1 damage_player(100) end
if var.get("health") <= 0 then begin_death() end
end
if var.get("dth") < 0 then return 0 end
local previous = var.get("dth")
var.set("dth",var.get("dth") + dt)
local black = math.min(math.max((var.get("dth") - 0.4) / 2,0),1)
local title = math.min(math.max((var.get("dth") - 1) / 1.4,0),1)
if previous < 3.8 and var.get("dth") >= 3.8 then
local top = voxel.top(var.get("rgx"),var.get("rgz"))
camera.look(var.get("rgx"),top + 3,var.get("rgz"),var.get("rgx") + 6,top + 2,var.get("rgz") + 6)
camera.release(0)
var.set("health",100)
var.set("fpk",top + 1)
var.set("wg",1)
body_clip = -1
end
if var.get("dth") >= 3.8 then black = math.max(0,1 - (var.get("dth") - 3.8) / 1.8) title = math.max(0,1 - (var.get("dth") - 3.8) / 0.6) end
gui.color("death_black",0,0,0,black)
gui.color("death_title",1,1,1,title)
if var.get("dth") >= 5.6 then
var.set("dth",-1)
player.freeze(0)
entity.attach(0,-1,-1,0,-0.22,-0.30)
gui.show("death_black",0)
gui.show("death_title",0)
gui.show("ch_h",1)
gui.show("ch_v",1)
if void_recover == 1 then
void_recover = 0
if cp_slot > 0 and save.exists(0,cp_slot) == 1 then
save.read(0,cp_slot)
elseif menu_ui.slot >= 1 and menu_ui.slot <= 6 and save.exists(0,menu_ui.slot) == 1 then
save.read(0,menu_ui.slot)
end
end
end
return 1
end
function update(dt)
if not hotbar_touch then hotbar_touch = input_device()=="touch" end
if gui.is_open("title") and not gui.is_open("world_slots") and not menu_ui.leaving_save and ((menu_ui.phase ~= 1 and menu_ui.phase ~= 5) or menu_ui.slot ~= 0) then
menu_ui = {phase=1,slot=0,seed=(menu_ui and menu_ui.seed or 1),w=0,h=0,focus=0,title_focus=1}
mp = {page=1,selected=0,remotes={},torches={}}
refresh_world_labels()
end
if menu_ui.phase~=4 then menu_tick() return end
local chk_px = player.get(0)
local chk_py = player.get(1)
local chk_pz = player.get(2)
if chk_py < -40 or chk_py > 256 or chk_px < -100 or chk_px > world_blocks + 100 or chk_pz < -100 or chk_pz > world_blocks + 100 then
local rx = math.min(math.max(chk_px, 2), world_blocks - 2)
local rz = math.min(math.max(chk_pz, 2), world_blocks - 2)
local top = voxel.top(rx, rz)
camera.look(rx, top + 3, rz, rx + 6, top + 2, rz + 6)
camera.release(0)
var.set("fpk", top + 1)
var.set("wg", 1)
end
if menu_ui.leaving_save and gui.is_open("title") then
if menu_ui.leaving_save == 1 and save.ok() == 0 then
menu_ui.leaving_save = 2
return
end
if mp.in_game then
for i = 1,16 do mp_tag_hide(i) end
mp.tags = {}
net.leave()
mp.in_game = false
end
if menu_ui.quit_after_save then
app.quit()
else
return_to_menu()
end
return
end
if menu_ui.leaving_save then
menu_ui.leaving_save = nil
menu_ui.quit_after_save = nil
end
if menu_ui.sync_after_load or entity.alive(0) == 0 then
menu_ui.sync_after_load = false
menu_ui.phase = 4
reset_death_state()
player.freeze(0)
void_recover = 0
cp_slot = 0
if menu_ui.slot >= 1 and menu_ui.slot <= 6 then cp_slot = menu_ui.slot + 6 end
cp_t = 5.0
if chests == nil then chests = {} end
if cactus_list == nil then cactus_list = {} end
if desert_chunks == nil then desert_chunks = {} end
if menu_ui.loaded_world or entity.alive(0) == 0 then
menu_ui.loaded_world = false
cave_made = 34
if not desert_chunks._init then
desert_mark_loaded_area(player.get(0),player.get(2),4)
end
end
local px = player.get(0)
local py = player.get(1)
local pz = player.get(2)
if py < -20 or py > 256 or px < 0 or px > world_blocks or pz < 0 or pz > world_blocks then
local rx = math.min(math.max(px, 2), world_blocks - 2)
local rz = math.min(math.max(pz, 2), world_blocks - 2)
local top = voxel.top(rx, rz)
camera.look(rx, top + 3, rz, rx + 6, top + 2, rz + 6)
camera.release(0)
var.set("fpk", top + 1)
var.set("wg", 1)
end
if not mp.in_game then sky.hour(var.get("tod")) end
weather_init()
if menu_ui.seeds ~= nil then
seed1 = menu_ui.seeds[1] seed2 = menu_ui.seeds[2] seed3 = menu_ui.seeds[3]
seed4 = menu_ui.seeds[4] seed5 = menu_ui.seeds[5] seed6 = menu_ui.seeds[6]
end
entity.remove(19)
entity.remove(20)
var.set("hand_i",-1)
var.set("off_s",-1)
if entity.alive(0) == 0 then
entity.spawn(0,player.get(0),player.get(1),player.get(2),1,1.5,0.5,1,1,1)
entity.model(0,1)
entity.solid(0,0)
end
entity.attach(0,-1,-1,0,-0.22,-0.30)
player.fov(var.get("fov"))
body_clip = -1
furnace_unpack_globals()
inv_tab = 0
at_table = 0
gui.close("inv")
relayout()
ra()
end
if pause_save_pending == 1 then
pause_save_pending = 0
if save.ok() == 1 then gui.say("pause_status","World saved!") else gui.say("pause_status","Save failed.") end
end
if key_pressed("escape") or pad_pressed("menu") then
if pause_open then
on_pause_resume()
elseif chat_open == 1 then
chat_close()
elseif gui.is_open("inv") then
close_chest(false)
if held_item > 0 then cancel_drag() end
drag_release_pending = 0
gui.close("inv")
elseif gui.is_open("hotbar_pick") then
close_hotbar_picker()
else
open_pause_menu()
end
return
end
if mp.in_game and not mp_update_world() then return end
if pause_open then sync_ui() return end
local tod_h = var.get("tod") + dt * 0.04
if tod_h >= 24 then tod_h = tod_h - 24 cactus_day = cactus_day + 1 end
var.set("tod",tod_h)
sync_ui()
update_clouds(dt)
weather_update(dt)
if water_near_player() == 1 then update_water() end
update_furnaces(dt)
if cave_made < 34 and water_near_player() == 0 then
local left = 5
while left > 0 and cave_made < 34 do
if cave_step <= 0 then cave_begin() else cave_advance() left = left - 1 end
end
end
local fall_pk = var.get("fpk")
if update_health(dt) == 1 then return end
if cp_slot > 0 and not mp.in_game and player.get(8) >= 0.5 and player.get(1) > 0 and player.get(1) < 119 then
cp_t = cp_t + dt
if cp_t >= 5 then
cp_t = 0
save.write(0,cp_slot)
end
end
local picking = update_hotbar_picker()
update_inventory()
if var.get("dth") < 0 and (entity.alive(0) == 0 or entity.attached(0) ~= -1) then
if entity.alive(0) == 0 then
entity.spawn(0,player.get(0),player.get(1),player.get(2),1,1.5,0.5,1,1,1)
end
entity.model(0,1)
entity.solid(0,0)
entity.attach(0,-1,-1,0,-0.22,-0.30)
body_clip = -1
end
update_hands()
local tod = var.get("tod")
local pl = 1.0
if tod < 5 or tod >= 19 then pl = 0.72
elseif tod < 7 then pl = 0.72 + (tod - 5) * 0.14
elseif tod >= 17 then pl = 1.0 - (tod - 17) * 0.14 end
local px_i = math.floor(player.get(0)) local pz_i = math.floor(player.get(2))
if player.get(1) + 1.5 < voxel.top(px_i,pz_i) and pl > 0.55 then pl = 0.55 end
local hi = var.get("hand_i") local oi = var.get("off_s")
if (hi == 12 or oi == 12) and pl < 0.88 then pl = 0.88 end
if entity.alive(0) == 1 then entity.color(0,pl,pl,pl) end
if entity.alive(20) == 1 and hi > 0 and hi ~= 12 then entity.color(20,tint(0,hi)*pl,tint(1,hi)*pl,tint(2,hi)*pl) end
if entity.alive(21) == 1 and oi > 0 and oi ~= 12 then entity.color(21,tint(0,oi)*pl,tint(1,oi)*pl,tint(2,oi)*pl) end
update_fov_slider()
local x = player.get(0)
local y = player.get(1)
local z = player.get(2)
local speed = player.get(7)
local grounded = player.get(8)
desert_tick(x,z)
wild_carrot_tick(x,z)
if chat_open == 1 and key_pressed("ctrl") then chat_close() end
local menu_open = 0
if gui.is_open("inv") or picking or chat_open == 1 then menu_open = 1 end
local next_mode = 0
if menu_open == 0 then
if key_down("shift") then
next_mode = 2
if grounded >= 0.5 then
local fwd = (key_down("w") and 1 or 0) - (key_down("s") and 1 or 0)
local str = (key_down("d") and 1 or 0) - (key_down("a") and 1 or 0)
if fwd == 0 and str == 0 and pad_connected() then
str = pad_axis("left_x")
fwd = pad_axis("left_y")
end
local yaw = player.get(9)
local wx = fwd * math.sin(yaw) + str * math.cos(yaw)
local wz = fwd * math.cos(yaw) - str * math.sin(yaw)
local wl = math.sqrt(wx * wx + wz * wz)
if wl > 0.05 then
wx = wx / wl
wz = wz / wl
local bx = math.floor(x)
local bz = math.floor(z)
local uy = math.floor(y + 0.1) - 1
local nx = math.floor(x + wx * 0.34)
local nz = math.floor(z + wz * 0.34)
if nx ~= bx or nz ~= bz then
local nb = voxel.get(nx,uy,nz)
if nb == 0 or nb == 6 then next_mode = 3 end
end
end
end
elseif key_down("ctrl") then
next_mode = 1
end
end
if next_mode ~= move_mode then
move_mode = next_mode
if next_mode == 3 then
player.speed(0)
config.set("player.eye",1.35)
elseif next_mode == 2 then
player.speed(1.2)
config.set("player.eye",1.35)
elseif next_mode == 1 then
player.speed(6)
config.set("player.eye",0)
else
player.speed(4)
config.set("player.eye",0)
end
end
ambient_tick(dt, menu_open)
water_audio_tick(dt,y,speed,player_in_water(),fall_pk,menu_open)
step_tick(dt,x,y,z,speed,grounded,menu_open)
mine_tick(dt)
local reach = 5
update_block_outline(reach,menu_open)
local hit = voxel.target(reach,0)
mining = 0
local punch = -1
if menu_open == 0 and key_down("left_click") then
punch = entity.pick(5)
if key_pressed("left_click") then
local picked = entity.pick(4)
hit_chicken(picked)
hit_pig(picked)
end
end
chicken_tick(dt)
pig_tick(dt)
if chk_flt > 0 and mp_world_host() then
chk_flt = chk_flt - dt
if chk_flt <= 0 then
chk_flt = 0
for s = 13,18 do
if entity.alive(s) == 1 then entity.color(s,1,1,1) end
end
end
end
if menu_open == 0 and hit == 1 and key_down("left_click") and (punch < 13 or punch > 18) and (punch < 22 or punch > 25) then
local bx = voxel.target(reach,1)
local by = voxel.target(reach,2)
local bz = voxel.target(reach,3)
if bx ~= mine_id_x or by ~= mine_id_y or bz ~= mine_id_z then mine_id_x = bx mine_id_y = by mine_id_z = bz progress = 0 player.play(3,1) end
local id = voxel.get(bx,by,bz)
if id ~= mp.mine_block then mp.mine_block = id progress = 0 end
local tool = 0
local tier = 0
local hi = sg(0,sel)
if sg(1,sel) > 0 and (hi >= 10 and hi <= 26 and hi ~= 11 and hi ~= 12 and hi ~= 13 and hi ~= 21 and hi ~= 22) then
if hi == 10 or hi == 17 or hi == 23 then tool = 1 end
if hi == 14 or hi == 18 or hi == 24 then tool = 2 end
if hi == 15 or hi == 19 or hi == 25 then tool = 3 end
if hi == 16 or hi == 20 or hi == 26 then tool = 6 end
if hi >= 23 then tier = 3 elseif hi >= 17 then tier = 2 else tier = 1 end
end
local need = block.mine_time(id,tool,tier)
if need >= 0 then
mining = 1
mine_hit_sound(id)
progress = progress + dt
var.set("mine",math.min(progress / math.max(need,0.05),1))
if progress >= need then
if block.harvest(id,tool,tier) == 1 then
local drop = id
if id == 2 then drop = 3 end
local item = block_item(drop)
if id == 21 then item = 11 end
if id == 11 then item = 0 end
if item > 0 then
if id == 48 or id == 49 then wild_carrot_drop(bx,by,bz) else add_item(item,1) end
end
end
voxel.put(bx,by,bz,0,0)
break_sound(id)
if is_fence(id) then fence_touch(bx,by,bz) end
if id == 22 then drop_torch_light(bx,by,bz) end
if id == 14 then furnace_remove(bx,by,bz) end
if id == 16 then chest_remove(bx,by,bz) end
cactus_break_above(bx,by,bz)
progress = 0
end
end
else
progress = 0
mine_stop()
end
gui.show("mine_bar",mining)
if place_t > 0 then place_t = place_t - dt end
if menu_open == 0 and key_pressed("right_click") then
local shift_held = key_down("shift")
local acted = 0
if hit == 1 and not shift_held then
local tx = voxel.target(reach,1)
local ty = voxel.target(reach,2)
local tz = voxel.target(reach,3)
local tid = voxel.get(tx,ty,tz)
if tid == 13 then
open_crafting_table() acted = 1
elseif tid == 14 then
open_furnace(tx,ty,tz) acted = 1
elseif tid == 16 then
open_chest(tx,ty,tz) acted = 1
elseif tid == 40 or tid == 41 then
door_toggle(tx,ty,tz) acted = 1
elseif tid == 42 or tid == 43 then
gate_toggle(tx,ty,tz) acted = 1
end
end
if acted == 0 and (sg(0,sel) == 28 or sg(0,sel) == 34) and sg(1,sel) > 0 then
acted = 1
local food = sg(0,sel)
local heal = 25
if food == 34 then heal = 10 end
local h = var.get("health") + heal
if h > 100 then h = 100 end
var.set("health",h)
if food == 34 then play_sfx(7,0.35,0,1.5) end
use_selected()
end
if acted == 0 and hit == 0 and not shift_held then
nearest_door()
end
if acted == 0 and hit == 1 and sg(1,sel) > 0 and ib(sg(0,sel)) > 0 then
local px = voxel.target(reach,4)
local py = voxel.target(reach,5)
local pz = voxel.target(reach,6)
local blocked = 0
if px < x + 0.35 and px + 1 > x - 0.35 and pz < z + 0.35 and pz + 1 > z - 0.35 and py < y + 1.8 and py + 1 > y then blocked = 1 end
if ib(sg(0,sel)) == 14 and ffd(0,-1,0) == 0 then blocked = 1 end
local pb = place_id(sg(0,sel),px,py,pz)
if (pb == 40 or pb == 41) and voxel.get(px,py + 1,pz) ~= 0 then blocked = 1 end
if pb == 15 then
local cb = voxel.get(px,py - 1,pz)
if cb ~= 4 and cb ~= 15 then blocked = 1 end
end
if blocked == 0 then
voxel.put(px,py,pz,pb,0)
if voxel.get(px,py,pz) == pb then
place_sound(pb)
if pb == 22 then light_torch_at(px,py,pz) if mp.in_game then net.send(2,px,py,pz) end end
if pb == 14 then furnace_add(px,py,pz) end
if pb == 15 then cactus_on_place(px,py,pz) end
if is_fence(pb) then fence_touch(px,py,pz) end
use_selected() place_t = 0.3 body_clip = -1 player.play(4,1)
end
end
end
end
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

function start()
input.escape(1)
hotbar_touch = input_device()=="touch"
menu_start()
end
