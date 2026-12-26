-- Main menu: a horizontal list of saved worlds (max 64), Play/Delete/Create World.
-- Slot 15 stores the world book (name + seed per world) in a table; world saves use slots 1..64,
-- player saves use slots 1..64 and void checkpoints use slots 128+slot.
world_max = 64
meta_probe_mark = 11111

-- Multiplayer is disabled in the menu; these keep the old shared gameplay hooks compile-safe.
function mp_world_host() return true end
function mp_update_world() return false end
function mp_server_slot(address) return 0 end
function mp_tag_hide(i) end
function mp_tag_show(i,uname,slot,range) end

function world_cp_slot(slot)
 return 128 + slot
end

function menu_text_x(msg, scale)
 return -string.len(msg) * 3 * scale
end

function menu_trim(s)
 while string.len(s) > 0 and string.sub(s, 1, 1) == " " do
  s = string.sub(s, 2)
 end
 while string.len(s) > 0 and string.sub(s, -1) == " " do
  s = string.sub(s, 1, -2)
 end
 return s
end

function menu_short_name(name, maxlen)
 if name == nil then name = "World" end
 if string.len(name) > maxlen then
  return string.sub(name, 1, maxlen - 2) .. ".."
 end
 return name
end

function world_find_slot(slot)
 if world_book == nil then return nil end
 for i = 1, #world_book do
  local w = world_book[i]
  if w ~= nil and w.slot == slot then return w end
 end
 return nil
end

function world_find_index(slot)
 if world_book == nil then return 0 end
 for i = 1, #world_book do
  local w = world_book[i]
  if w ~= nil and w.slot == slot then return i end
 end
 return 0
end

function world_remove_slot(slot)
 local idx = world_find_index(slot)
 if idx > 0 then table.remove(world_book, idx) end
end

function menu_meta_pending_tick()
 if meta_save_pending then
  meta_save_pending = false
  if save.ok() == 0 then
   menu_ui.meta_failed = 1
   if menu_ui.phase == 1 then menu_ui.status = "Could not save the world list." end
  else
   menu_ui.meta_failed = 0
  end
  config.set("save.tables", 0)
 end
end

function menu_save_worlds()
 meta_save_pending = true
 menu_ui.meta_failed = 0
 config.set("save.tables", 1)
 save.write(0, 15)
end

function menu_start()
 var.new("cw_smax",100,61,900)
 var.new("cw_smin",20,-50,60)
 gui_overlay(true)
 seed1 = 0 seed2 = 0 seed3 = 0 seed4 = 0 seed5 = 0 seed6 = 0
 world_book = nil
 mp_servers = {}
 mp = {page=1,selected=0,remotes={},torches={}}
 menu_ui = {phase=9,wait=0,slot=0,seed=1,w=0,h=0,selected=0,scroll=1,status="",pending_slot=0,pending_seed=0,pending_name="",meta_failed=0,main_shown=0,k=1,terrain_type=0,opt_scroll=0,pending_terrain=0,pending_terrain_cfg=nil,cw_inited=0}
 menu_ui.terrain_cfg = tt_default_config()
 meta_save_pending = false

 gui.menu("title", 1)
 gui.image("bg1","bottom_left",0,0,512,160,15) gui.color("bg1",1,1,1,1)
 gui.image("bg2","bottom_left",512,0,512,160,15) gui.color("bg2",1,1,1,1)
 gui.image("bg3","bottom_left",1024,0,512,160,15) gui.color("bg3",1,1,1,1)
 gui.text("logo_shadow","center",0,0,4,"Voxel Game")
 gui.color("logo_shadow",0.05,0.03,0.02,1)
 gui.text("logo","center",0,0,4,"Voxel Game")
 gui.color("logo",0.98,0.92,0.72,1)

 gui.panel("list_panel_b","center",0,0,1,1) gui.color("list_panel_b",0.55,0.49,0.38,0.95)
 gui.panel("list_panel","center",0,0,1,1) gui.color("list_panel",0.10,0.12,0.10,0.90)
 gui.text("worlds_empty","center",0,0,1,"")
 gui.color("worlds_empty",0.90,0.86,0.74,0.90)

 gui.panel("row1_b","center",0,0,1,1) gui.color("row1_b",0.45,0.40,0.30,1)
 gui.button("row1","center",0,0,1,1,"","row1") gui.color("row1",0.20,0.22,0.18,1)
 gui.panel("row2_b","center",0,0,1,1) gui.color("row2_b",0.45,0.40,0.30,1)
 gui.button("row2","center",0,0,1,1,"","row2") gui.color("row2",0.20,0.22,0.18,1)
 gui.panel("row3_b","center",0,0,1,1) gui.color("row3_b",0.45,0.40,0.30,1)
 gui.button("row3","center",0,0,1,1,"","row3") gui.color("row3",0.20,0.22,0.18,1)
 gui.panel("row4_b","center",0,0,1,1) gui.color("row4_b",0.45,0.40,0.30,1)
 gui.button("row4","center",0,0,1,1,"","row4") gui.color("row4",0.20,0.22,0.18,1)
 gui.panel("row5_b","center",0,0,1,1) gui.color("row5_b",0.45,0.40,0.30,1)
 gui.button("row5","center",0,0,1,1,"","row5") gui.color("row5",0.20,0.22,0.18,1)
 gui.panel("row6_b","center",0,0,1,1) gui.color("row6_b",0.45,0.40,0.30,1)
 gui.button("row6","center",0,0,1,1,"","row6") gui.color("row6",0.20,0.22,0.18,1)

 gui.button("list_prev","center",0,0,1,1,"^","list_prev") gui.color("list_prev",0.20,0.23,0.19,1)
 gui.button("list_next","center",0,0,1,1,"v","list_next") gui.color("list_next",0.20,0.23,0.19,1)

 gui.text("world_info","center",0,0,1,"")
 gui.color("world_info",0.95,0.91,0.78,1)

 gui.panel("play_b","center",0,0,1,1) gui.color("play_b",0.34,0.31,0.27,1)
 gui.button("play_world","center",0,0,1,1,"Play World","play_world") gui.color("play_world",0.16,0.16,0.15,1)
 gui.panel("delete_b","center",0,0,1,1) gui.color("delete_b",0.34,0.31,0.27,1)
 gui.button("delete_world","center",0,0,1,1,"Delete World","delete_world") gui.color("delete_world",0.16,0.16,0.15,1)
 gui.panel("create_b","center",0,0,1,1) gui.color("create_b",0.58,0.52,0.40,1)
 gui.button("create_btn","center",0,0,1,1,"Create World","create_world") gui.color("create_btn",0.26,0.34,0.24,1)

 gui.text("menu_status","center",0,0,0.9,"")
 gui.color("menu_status",0.98,0.72,0.42,1)
 gui.close("title")

 gui.menu("create_world", 1)
 gui.panel("cw_dim","center",0,0,1,1) gui.color("cw_dim",0,0,0,0.45)
 gui.panel("cw_panel","center",0,0,1,1) gui.color("cw_panel",0.13,0.15,0.12,0.98)
 gui.text("cw_title","center",0,0,2,"Create World")
 gui.color("cw_title",0.98,0.92,0.72,1)
 gui.text("cw_name_lbl","center",0,0,1,"World Name")
 gui.color("cw_name_lbl",0.93,0.88,0.72,1)
 gui.textbox("cw_name","center",0,0,1,1,"cw_name_done")
 gui.color("cw_name",0.07,0.08,0.07,1)
 gui.text_color("cw_name",0.96,0.93,0.84,1)
 gui.edge("cw_name",0.58,0.52,0.40,1)
 gui.text("cw_seed_lbl","center",0,0,1,"Seed (1 - 999999, blank = random)")
 gui.color("cw_seed_lbl",0.93,0.88,0.72,1)
 gui.textbox("cw_seed","center",0,0,1,1,"cw_seed_done")
 gui.color("cw_seed",0.07,0.08,0.07,1)
 gui.text_color("cw_seed",0.96,0.93,0.84,1)
 gui.edge("cw_seed",0.58,0.52,0.40,1)
 gui.text("cw_status","center",0,0,0.9,"")
 gui.color("cw_status",0.98,0.64,0.42,1)
 gui.panel("cw_create_b","center",0,0,1,1) gui.color("cw_create_b",0.58,0.52,0.40,1)
 gui.button("cw_create","center",0,0,1,1,"Create World","cw_create") gui.color("cw_create",0.26,0.34,0.24,1)
 gui.panel("cw_back_b","center",0,0,1,1) gui.color("cw_back_b",0.46,0.42,0.33,1)
 gui.button("cw_back","center",0,0,1,1,"Back","cw_back") gui.color("cw_back",0.23,0.25,0.21,1)
 gui.text("cw_terrain_lbl","center",0,0,0.9,"Select Terrain Type")
 gui.color("cw_terrain_lbl",0.93,0.88,0.72,1)
 gui.button("cw_terrain_default","center",0,0,1,1,"Default","cw_terrain_default")
 gui.color("cw_terrain_default",0.28,0.42,0.28,1)
 gui.button("cw_terrain_custom","center",0,0,1,1,"Custom","cw_terrain_custom")
 gui.color("cw_terrain_custom",0.16,0.18,0.16,1)
 gui.button("cw_terrain_pine","center",0,0,1,1,"Pine Wilds","cw_terrain_pine")
 gui.color("cw_terrain_pine",0.16,0.18,0.16,1)
 gui.text("cw_def_note","center",0,0,0.88,"Default: classic hills, oceans, caves and biomes.")
 gui.color("cw_def_note",0.78,0.82,0.72,1)
 gui.panel("cw_opt_panel","center",0,0,1,1)
 gui.color("cw_opt_panel",0.075,0.09,0.08,0.96)
 gui.text("cw_opt_info","center",0,0,0.72,"")
 gui.color("cw_opt_info",0.70,0.74,0.66,1)
 gui.button("cw_opt_up","center",0,0,1,1,"^","cw_opt_up")
 gui.color("cw_opt_up",0.20,0.23,0.19,1)
 gui.button("cw_opt_down","center",0,0,1,1,"v","cw_opt_down")
 gui.color("cw_opt_down",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl1","center",0,0,0.82,"")
 gui.color("cw_opt_lbl1",0.94,0.90,0.78,1)
 gui.button("cw_opt_m1","center",0,0,1,1,"-","cw_opt_m1") gui.color("cw_opt_m1",0.20,0.23,0.19,1)
 gui.button("cw_opt_v1","center",0,0,1,1,"","cw_opt_r1") gui.color("cw_opt_v1",0.13,0.16,0.14,1)
 gui.button("cw_opt_p1","center",0,0,1,1,"+","cw_opt_p1") gui.color("cw_opt_p1",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl2","center",0,0,0.82,"")
 gui.color("cw_opt_lbl2",0.94,0.90,0.78,1)
 gui.button("cw_opt_m2","center",0,0,1,1,"-","cw_opt_m2") gui.color("cw_opt_m2",0.20,0.23,0.19,1)
 gui.button("cw_opt_v2","center",0,0,1,1,"","cw_opt_r2") gui.color("cw_opt_v2",0.13,0.16,0.14,1)
 gui.button("cw_opt_p2","center",0,0,1,1,"+","cw_opt_p2") gui.color("cw_opt_p2",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl3","center",0,0,0.82,"")
 gui.color("cw_opt_lbl3",0.94,0.90,0.78,1)
 gui.button("cw_opt_m3","center",0,0,1,1,"-","cw_opt_m3") gui.color("cw_opt_m3",0.20,0.23,0.19,1)
 gui.button("cw_opt_v3","center",0,0,1,1,"","cw_opt_r3") gui.color("cw_opt_v3",0.13,0.16,0.14,1)
 gui.button("cw_opt_p3","center",0,0,1,1,"+","cw_opt_p3") gui.color("cw_opt_p3",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl4","center",0,0,0.82,"")
 gui.color("cw_opt_lbl4",0.94,0.90,0.78,1)
 gui.button("cw_opt_m4","center",0,0,1,1,"-","cw_opt_m4") gui.color("cw_opt_m4",0.20,0.23,0.19,1)
 gui.button("cw_opt_v4","center",0,0,1,1,"","cw_opt_r4") gui.color("cw_opt_v4",0.13,0.16,0.14,1)
 gui.button("cw_opt_p4","center",0,0,1,1,"+","cw_opt_p4") gui.color("cw_opt_p4",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl5","center",0,0,0.82,"")
 gui.color("cw_opt_lbl5",0.94,0.90,0.78,1)
 gui.button("cw_opt_m5","center",0,0,1,1,"-","cw_opt_m5") gui.color("cw_opt_m5",0.20,0.23,0.19,1)
 gui.button("cw_opt_v5","center",0,0,1,1,"","cw_opt_r5") gui.color("cw_opt_v5",0.13,0.16,0.14,1)
 gui.button("cw_opt_p5","center",0,0,1,1,"+","cw_opt_p5") gui.color("cw_opt_p5",0.20,0.23,0.19,1)
 gui.text("cw_opt_lbl6","center",0,0,0.82,"")
 gui.color("cw_opt_lbl6",0.94,0.90,0.78,1)
 gui.button("cw_opt_m6","center",0,0,1,1,"-","cw_opt_m6") gui.color("cw_opt_m6",0.20,0.23,0.19,1)
 gui.button("cw_opt_v6","center",0,0,1,1,"","noop") gui.color("cw_opt_v6",0.13,0.16,0.14,1)
 gui.button("cw_opt_p6","center",0,0,1,1,"+","cw_opt_p6") gui.color("cw_opt_p6",0.20,0.23,0.19,1)
 gui.text("cw_smax_lbl","center",0,0,0.82,"Max Height")
 gui.color("cw_smax_lbl",0.94,0.90,0.78,1)
 gui.bar("cw_smax_bar","center",0,0,1,1,"cw_smax")
 gui.color("cw_smax_bar",0.34,0.58,0.72,1)
 gui.button("cw_smax_hit","center",0,0,1,1,"","noop")
 gui.color("cw_smax_hit",0.20,0.23,0.19,0.28)
 gui.text_color("cw_smax_hit",0.96,0.93,0.84,1)
 gui.text("cw_smin_lbl","center",0,0,0.82,"Min Height")
 gui.color("cw_smin_lbl",0.94,0.90,0.78,1)
 gui.bar("cw_smin_bar","center",0,0,1,1,"cw_smin")
 gui.color("cw_smin_bar",0.72,0.48,0.30,1)
 gui.button("cw_smin_hit","center",0,0,1,1,"","noop")
 gui.color("cw_smin_hit",0.20,0.23,0.19,0.28)
 gui.text_color("cw_smin_hit",0.96,0.93,0.84,1)
 gui.close("create_world")

 gui.menu("world_del", 1)
 gui.panel("wd_dim","center",0,0,1,1) gui.color("wd_dim",0,0,0,0.45)
 gui.panel("wd_panel","center",0,0,1,1) gui.color("wd_panel",0.13,0.15,0.12,0.98)
 gui.text("wd_title","center",0,0,2,"Delete World")
 gui.color("wd_title",0.98,0.92,0.72,1)
 gui.text("wd_ask","center",0,0,1,"Are you sure?")
 gui.color("wd_ask",0.95,0.91,0.78,1)
 gui.panel("wd_yes_b","center",0,0,1,1) gui.color("wd_yes_b",0.58,0.52,0.40,1)
 gui.button("wd_yes","center",0,0,1,1,"Delete","world_del_yes") gui.color("wd_yes",0.38,0.22,0.20,1)
 gui.panel("wd_no_b","center",0,0,1,1) gui.color("wd_no_b",0.46,0.42,0.33,1)
 gui.button("wd_no","center",0,0,1,1,"Cancel","world_del_no") gui.color("wd_no",0.23,0.25,0.21,1)
 gui.close("world_del")

 gui.hud()
 gui.textbox("ui_built_flag","center",0,0,1,1,"noop")
 gui.say("ui_built_flag","0")
 gui.show("ui_built_flag",0)
 gui.textbox("meta_flag","center",0,0,1,1,"noop")
 gui.say("meta_flag","loading0")
 gui.show("meta_flag",0)
 gui.textbox("wload_flag","center",0,0,1,1,"noop")
 gui.say("wload_flag","0")
 gui.show("wload_flag",0)
 config.set("save.tables", 1)
 save.read(0, 15)
end

function menu_after_meta_load()
 tt_reset_fields()
 meta_save_pending = false
 menu_ui.meta_failed = 0
 config.set("save.tables", 0)
 mp = {page=1,selected=0,remotes={},torches={}}
 local migrated = false
 if type(world_book) ~= "table" then
  world_book = {}
  if seed1 ~= nil and seed1 > 0 then table.insert(world_book, {slot=1, name="World 1", seed=seed1}) migrated = true end
  if seed2 ~= nil and seed2 > 0 then table.insert(world_book, {slot=2, name="World 2", seed=seed2}) migrated = true end
  if seed3 ~= nil and seed3 > 0 then table.insert(world_book, {slot=3, name="World 3", seed=seed3}) migrated = true end
  if seed4 ~= nil and seed4 > 0 then table.insert(world_book, {slot=4, name="World 4", seed=seed4}) migrated = true end
  if seed5 ~= nil and seed5 > 0 then table.insert(world_book, {slot=5, name="World 5", seed=seed5}) migrated = true end
  if seed6 ~= nil and seed6 > 0 then table.insert(world_book, {slot=6, name="World 6", seed=seed6}) migrated = true end
 end
 if #world_book > world_max then
  while #world_book > world_max do table.remove(world_book) end
 end
 menu_ui = {phase=1,wait=0,slot=0,seed=1,w=0,h=0,selected=0,scroll=1,status="",pending_slot=0,pending_seed=0,pending_name="",meta_failed=0,main_shown=1,k=1,terrain_type=0,opt_scroll=0,pending_terrain=0,pending_terrain_cfg=nil,cw_inited=0}
 menu_ui.terrain_cfg = tt_default_config()
 gui.close("create_world")
 gui.close("world_del")
 gui.open("title")
 menu_update_layout()
 menu_show_main(1)
 refresh_world_menu()
 if migrated then menu_save_worlds() end
end

function menu_begin_meta_load()
 meta_save_pending = false
 gui.say("meta_flag","loading0")
 world_book = nil
 seed1 = 0 seed2 = 0 seed3 = 0 seed4 = 0 seed5 = 0 seed6 = 0
 menu_ui = {phase=9,wait=0,slot=0,seed=1,w=0,h=0,selected=0,scroll=1,status="",pending_slot=0,pending_seed=0,pending_name="",meta_failed=0,main_shown=0,k=1,terrain_type=0,opt_scroll=0,pending_terrain=0,pending_terrain_cfg=nil,cw_inited=0}
 menu_ui.terrain_cfg = tt_default_config()
 menu_ui.k = 1
 gui.close("title")
 gui.close("create_world")
 gui.close("world_del")
 config.set("save.tables", 1)
 save.read(0, 15)
end

function menu_show_main(show)
 if menu_ui == nil then return end
 menu_ui.main_shown = show
 gui.show("bg1",show) gui.show("bg2",show) gui.show("bg3",show)
 gui.show("logo_shadow",show) gui.show("logo",show)
 gui.show("list_panel_b",show) gui.show("list_panel",show) gui.show("worlds_empty",show)
 gui.show("row1_b",show) gui.show("row1",show) gui.show("row2_b",show) gui.show("row2",show)
 gui.show("row3_b",show) gui.show("row3",show) gui.show("row4_b",show) gui.show("row4",show)
 gui.show("row5_b",show) gui.show("row5",show) gui.show("row6_b",show) gui.show("row6",show)
 gui.show("list_prev",show) gui.show("list_next",show)
 gui.show("world_info",show)
 gui.show("play_b",show) gui.show("play_world",show) gui.show("delete_b",show) gui.show("delete_world",show)
 gui.show("create_b",show) gui.show("create_btn",show)
 gui.show("menu_status",show)
 if show == 1 then
  if menu_ui.panel_w == nil then menu_update_layout() end
  refresh_world_menu()
 end
end

function menu_show_title(show)
 menu_show_main(show)
end

function menu_update_layout()
 if menu_ui == nil then return end
 local w = screen.width()
 local h = screen.height()
 if menu_ui.w == w and menu_ui.h == h and menu_ui.k ~= nil then return end
 menu_ui.w = w
 menu_ui.h = h
 local k = math.min(1, math.min(w / 640, h / 460))
 if k < 0.35 then k = 0.35 end
 menu_ui.k = k
 local pan_w = math.ceil(h * 3.2)
 menu_pan_w = pan_w
 gui.size("bg1", pan_w + 1, h)
 gui.size("bg2", pan_w + 1, h)
 gui.size("bg3", pan_w + 1, h)
 local sx = (menu_scroll_x or 0) % pan_w
 gui.place("bg1","bottom_left",sx - pan_w,0)
 gui.place("bg2","bottom_left",sx,0)
 gui.place("bg3","bottom_left",sx + pan_w,0)

 local ls = 4 * k
 gui.text_scale("logo", ls)
 gui.text_scale("logo_shadow", ls)
 local lx = menu_text_x("Voxel Game", ls)
 gui.place("logo","center",lx,168 * k)
 gui.place("logo_shadow","center",lx + 4,164 * k)

 local panel_w = w - 28 * k
 local panel_h = 238 * k
 menu_ui.panel_w = panel_w
 gui.place("list_panel_b","center",0,22 * k) gui.size("list_panel_b",panel_w,panel_h)
 gui.place("list_panel","center",0,22 * k) gui.size("list_panel",panel_w - 8 * k,panel_h - 8 * k)
 gui.place("worlds_empty","center",0,22 * k)

 local arrow_x = panel_w / 2 - 30 * k
 gui.place("list_prev","center",arrow_x,72 * k) gui.size("list_prev",36 * k,48 * k) gui.text_scale("list_prev",1.4 * k)
 gui.place("list_next","center",arrow_x,-28 * k) gui.size("list_next",36 * k,48 * k) gui.text_scale("list_next",1.4 * k)

 gui.place("world_info","center",0,-116 * k)

 gui.place("play_b","center",-180 * k,-158 * k) gui.size("play_b",176 * k,48 * k)
 gui.place("play_world","center",-180 * k,-158 * k) gui.size("play_world",170 * k,42 * k) gui.text_scale("play_world",1.1 * k)
 gui.place("delete_b","center",0,-158 * k) gui.size("delete_b",140 * k,48 * k)
 gui.place("delete_world","center",0,-158 * k) gui.size("delete_world",134 * k,42 * k) gui.text_scale("delete_world",0.92 * k)
 gui.place("create_b","center",180 * k,-158 * k) gui.size("create_b",176 * k,48 * k)
 gui.place("create_btn","center",180 * k,-158 * k) gui.size("create_btn",170 * k,42 * k) gui.text_scale("create_btn",1.1 * k)
 gui.place("menu_status","center",0,-204 * k)

 gui.place("cw_dim","center",0,0) gui.size("cw_dim",w,h)
 gui.place("cw_panel","center",0,0) gui.size("cw_panel",560 * k,404 * k)
 gui.place("cw_title","center",menu_text_x("Create World",1.8 * k),174 * k) gui.text_scale("cw_title",1.8 * k)
 gui.place("cw_name_lbl","center",-132 * k,142 * k) gui.text_scale("cw_name_lbl",0.85 * k)
 gui.place("cw_name","center",-132 * k,118 * k) gui.size("cw_name",250 * k,30 * k) gui.text_scale("cw_name",0.9 * k)
 gui.place("cw_seed_lbl","center",132 * k,142 * k) gui.text_scale("cw_seed_lbl",0.85 * k)
 gui.place("cw_seed","center",132 * k,118 * k) gui.size("cw_seed",250 * k,30 * k) gui.text_scale("cw_seed",0.9 * k)
 gui.place("cw_terrain_lbl","center",menu_text_x("Select Terrain Type",0.9 * k),86 * k) gui.text_scale("cw_terrain_lbl",0.9 * k)
 gui.place("cw_terrain_default","center",-178 * k,58 * k) gui.size("cw_terrain_default",168 * k,28 * k) gui.text_scale("cw_terrain_default",0.88 * k)
 gui.place("cw_terrain_custom","center",0,58 * k) gui.size("cw_terrain_custom",168 * k,28 * k) gui.text_scale("cw_terrain_custom",0.88 * k)
 gui.place("cw_terrain_pine","center",178 * k,58 * k) gui.size("cw_terrain_pine",168 * k,28 * k) gui.text_scale("cw_terrain_pine",0.88 * k)
 gui.place("cw_def_note","center",0,-46 * k) gui.text_scale("cw_def_note",0.88 * k)
 gui.place("cw_opt_panel","center",0,-46 * k) gui.size("cw_opt_panel",548 * k,178 * k)
 gui.place("cw_opt_info","center",0,-120 * k) gui.text_scale("cw_opt_info",0.72 * k)
 gui.place("cw_opt_up","center",262 * k,18 * k) gui.size("cw_opt_up",22 * k,24 * k) gui.text_scale("cw_opt_up",0.9 * k)
 gui.place("cw_opt_down","center",262 * k,-84 * k) gui.size("cw_opt_down",22 * k,24 * k) gui.text_scale("cw_opt_down",0.9 * k)
 gui.place("cw_opt_lbl1","center",0,26 * k) gui.text_scale("cw_opt_lbl1",0.82 * k)
 gui.place("cw_opt_m1","center",134 * k,26 * k) gui.size("cw_opt_m1",26 * k,22 * k) gui.text_scale("cw_opt_m1",0.82 * k)
 gui.place("cw_opt_v1","center",178 * k,26 * k) gui.size("cw_opt_v1",58 * k,22 * k) gui.text_scale("cw_opt_v1",0.82 * k)
 gui.place("cw_opt_p1","center",221 * k,26 * k) gui.size("cw_opt_p1",26 * k,22 * k) gui.text_scale("cw_opt_p1",0.82 * k)
 gui.place("cw_opt_lbl2","center",0,2 * k) gui.text_scale("cw_opt_lbl2",0.82 * k)
 gui.place("cw_opt_m2","center",134 * k,2 * k) gui.size("cw_opt_m2",26 * k,22 * k) gui.text_scale("cw_opt_m2",0.82 * k)
 gui.place("cw_opt_v2","center",178 * k,2 * k) gui.size("cw_opt_v2",58 * k,22 * k) gui.text_scale("cw_opt_v2",0.82 * k)
 gui.place("cw_opt_p2","center",221 * k,2 * k) gui.size("cw_opt_p2",26 * k,22 * k) gui.text_scale("cw_opt_p2",0.82 * k)
 gui.place("cw_opt_lbl3","center",0,-22 * k) gui.text_scale("cw_opt_lbl3",0.82 * k)
 gui.place("cw_opt_m3","center",134 * k,-22 * k) gui.size("cw_opt_m3",26 * k,22 * k) gui.text_scale("cw_opt_m3",0.82 * k)
 gui.place("cw_opt_v3","center",178 * k,-22 * k) gui.size("cw_opt_v3",58 * k,22 * k) gui.text_scale("cw_opt_v3",0.82 * k)
 gui.place("cw_opt_p3","center",221 * k,-22 * k) gui.size("cw_opt_p3",26 * k,22 * k) gui.text_scale("cw_opt_p3",0.82 * k)
 gui.place("cw_opt_lbl4","center",0,-46 * k) gui.text_scale("cw_opt_lbl4",0.82 * k)
 gui.place("cw_opt_m4","center",134 * k,-46 * k) gui.size("cw_opt_m4",26 * k,22 * k) gui.text_scale("cw_opt_m4",0.82 * k)
 gui.place("cw_opt_v4","center",178 * k,-46 * k) gui.size("cw_opt_v4",58 * k,22 * k) gui.text_scale("cw_opt_v4",0.82 * k)
 gui.place("cw_opt_p4","center",221 * k,-46 * k) gui.size("cw_opt_p4",26 * k,22 * k) gui.text_scale("cw_opt_p4",0.82 * k)
 gui.place("cw_opt_lbl5","center",0,-70 * k) gui.text_scale("cw_opt_lbl5",0.82 * k)
 gui.place("cw_opt_m5","center",134 * k,-70 * k) gui.size("cw_opt_m5",26 * k,22 * k) gui.text_scale("cw_opt_m5",0.82 * k)
 gui.place("cw_opt_v5","center",178 * k,-70 * k) gui.size("cw_opt_v5",58 * k,22 * k) gui.text_scale("cw_opt_v5",0.82 * k)
 gui.place("cw_opt_p5","center",221 * k,-70 * k) gui.size("cw_opt_p5",26 * k,22 * k) gui.text_scale("cw_opt_p5",0.82 * k)
 gui.place("cw_opt_lbl6","center",0,-94 * k) gui.text_scale("cw_opt_lbl6",0.82 * k)
 gui.place("cw_opt_m6","center",134 * k,-94 * k) gui.size("cw_opt_m6",26 * k,22 * k) gui.text_scale("cw_opt_m6",0.82 * k)
 gui.place("cw_opt_v6","center",178 * k,-94 * k) gui.size("cw_opt_v6",58 * k,22 * k) gui.text_scale("cw_opt_v6",0.82 * k)
 gui.place("cw_opt_p6","center",221 * k,-94 * k) gui.size("cw_opt_p6",26 * k,22 * k) gui.text_scale("cw_opt_p6",0.82 * k)
 gui.place("cw_smax_lbl","center",-272 * k,26 * k) gui.text_scale("cw_smax_lbl",0.82 * k)
 gui.place("cw_smax_bar","center",40 * k,26 * k) gui.size("cw_smax_bar",410 * k,18 * k)
 gui.place("cw_smax_hit","center",40 * k,26 * k) gui.size("cw_smax_hit",422 * k,26 * k) gui.text_scale("cw_smax_hit",0.82 * k)
 gui.place("cw_smin_lbl","center",-272 * k,2 * k) gui.text_scale("cw_smin_lbl",0.82 * k)
 gui.place("cw_smin_bar","center",40 * k,2 * k) gui.size("cw_smin_bar",410 * k,18 * k)
 gui.place("cw_smin_hit","center",40 * k,2 * k) gui.size("cw_smin_hit",422 * k,26 * k) gui.text_scale("cw_smin_hit",0.82 * k)
 gui.place("cw_status","center",0,-147 * k) gui.text_scale("cw_status",0.88 * k)
 gui.place("cw_create_b","center",-126 * k,-176 * k) gui.size("cw_create_b",240 * k,44 * k)
 gui.place("cw_create","center",-126 * k,-176 * k) gui.size("cw_create",232 * k,38 * k) gui.text_scale("cw_create",0.95 * k)
 gui.place("cw_back_b","center",126 * k,-176 * k) gui.size("cw_back_b",240 * k,44 * k)
 gui.place("cw_back","center",126 * k,-176 * k) gui.size("cw_back",232 * k,38 * k) gui.text_scale("cw_back",0.95 * k)

 gui.place("wd_dim","center",0,0) gui.size("wd_dim",w,h)
 gui.place("wd_panel","center",0,0) gui.size("wd_panel",460 * k,220 * k)
 gui.place("wd_title","center",menu_text_x("Delete World",2 * k),68 * k) gui.text_scale("wd_title",2 * k)
 gui.place("wd_yes_b","center",-108 * k,-58 * k) gui.size("wd_yes_b",200 * k,52 * k)
 gui.place("wd_yes","center",-108 * k,-58 * k) gui.size("wd_yes",194 * k,46 * k) gui.text_scale("wd_yes",1.0 * k)
 gui.place("wd_no_b","center",108 * k,-58 * k) gui.size("wd_no_b",200 * k,52 * k)
 gui.place("wd_no","center",108 * k,-58 * k) gui.size("wd_no",194 * k,46 * k) gui.text_scale("wd_no",1.0 * k)
 menu_place_delete_ask()
 refresh_cw_menu()
end

function refresh_cw_menu()
 if menu_ui == nil or menu_ui.k == nil then return end
 if menu_ui.terrain_cfg == nil then menu_ui.terrain_cfg = tt_default_config() end
 local k = menu_ui.k
 local ttype = menu_ui.terrain_type or 0
 local custom = (ttype == 1)
 local pine = (ttype == 2)
 local cfg = menu_ui.terrain_cfg
 if ttype == 0 then
  gui.color("cw_terrain_default",0.30,0.44,0.30,1)
 else
  gui.color("cw_terrain_default",0.15,0.17,0.15,1)
 end
 if custom then
  gui.color("cw_terrain_custom",0.30,0.44,0.30,1)
 else
  gui.color("cw_terrain_custom",0.15,0.17,0.15,1)
 end
 if pine then
  gui.color("cw_terrain_pine",0.24,0.40,0.36,1)
 else
  gui.color("cw_terrain_pine",0.15,0.17,0.15,1)
 end
 if custom then
  gui.show("cw_def_note",0)
  gui.show("cw_opt_panel",1)
  gui.show("cw_opt_info",1)
  gui.show("cw_opt_up",1) gui.show("cw_opt_down",1)
  local lsc = 0.82 * k
  local fmax = tt_fields[1]
  local fmin = tt_fields[2]
  var.set("cw_smax", cfg[fmax.key])
  var.set("cw_smin", cfg[fmin.key])
  gui.show("cw_smax_lbl",1) gui.show("cw_smax_bar",1) gui.show("cw_smax_hit",1)
  gui.say("cw_smax_lbl",fmax.label)
  gui.place("cw_smax_lbl","center",-272 * k + string.len(fmax.label) * 3 * lsc,26 * k)
  gui.say("cw_smax_hit",tt_format_field(fmax,cfg[fmax.key]))
  gui.show("cw_smin_lbl",1) gui.show("cw_smin_bar",1) gui.show("cw_smin_hit",1)
  gui.say("cw_smin_lbl",fmin.label)
  gui.place("cw_smin_lbl","center",-272 * k + string.len(fmin.label) * 3 * lsc,2 * k)
  gui.say("cw_smin_hit",tt_format_field(fmin,cfg[fmin.key]))
  local n = #tt_fields
  local sc_n = n - 2
  local maxs = sc_n - 4
  if maxs < 0 then maxs = 0 end
  if menu_ui.opt_scroll < 0 then menu_ui.opt_scroll = 0 end
  if menu_ui.opt_scroll > maxs then menu_ui.opt_scroll = maxs end
  local lo = menu_ui.opt_scroll
  local hi = lo + 4
  if hi > sc_n then hi = sc_n end
  gui.show("cw_opt_lbl1",0) gui.show("cw_opt_m1",0) gui.show("cw_opt_v1",0) gui.show("cw_opt_p1",0)
  gui.show("cw_opt_lbl2",0) gui.show("cw_opt_m2",0) gui.show("cw_opt_v2",0) gui.show("cw_opt_p2",0)
  local f = tt_fields[lo + 3]
  if f ~= nil then
   gui.show("cw_opt_lbl3",1) gui.show("cw_opt_m3",1) gui.show("cw_opt_v3",1) gui.show("cw_opt_p3",1)
   gui.say("cw_opt_lbl3",f.label)
   gui.say("cw_opt_v3",tt_format_field(f,cfg[f.key]))
   gui.place("cw_opt_lbl3","center",-272 * k + string.len(f.label) * 3 * lsc,-22 * k)
  else
   gui.show("cw_opt_lbl3",0) gui.show("cw_opt_m3",0) gui.show("cw_opt_v3",0) gui.show("cw_opt_p3",0)
  end
  f = tt_fields[lo + 4]
  if f ~= nil then
   gui.show("cw_opt_lbl4",1) gui.show("cw_opt_m4",1) gui.show("cw_opt_v4",1) gui.show("cw_opt_p4",1)
   gui.say("cw_opt_lbl4",f.label)
   gui.say("cw_opt_v4",tt_format_field(f,cfg[f.key]))
   gui.place("cw_opt_lbl4","center",-272 * k + string.len(f.label) * 3 * lsc,-46 * k)
  else
   gui.show("cw_opt_lbl4",0) gui.show("cw_opt_m4",0) gui.show("cw_opt_v4",0) gui.show("cw_opt_p4",0)
  end
  f = tt_fields[lo + 5]
  if f ~= nil then
   gui.show("cw_opt_lbl5",1) gui.show("cw_opt_m5",1) gui.show("cw_opt_v5",1) gui.show("cw_opt_p5",1)
   gui.say("cw_opt_lbl5",f.label)
   gui.say("cw_opt_v5",tt_format_field(f,cfg[f.key]))
   gui.place("cw_opt_lbl5","center",-272 * k + string.len(f.label) * 3 * lsc,-70 * k)
  else
   gui.show("cw_opt_lbl5",0) gui.show("cw_opt_m5",0) gui.show("cw_opt_v5",0) gui.show("cw_opt_p5",0)
  end
  f = tt_fields[lo + 6]
  if f ~= nil then
   gui.show("cw_opt_lbl6",1) gui.show("cw_opt_m6",1) gui.show("cw_opt_v6",1) gui.show("cw_opt_p6",1)
   gui.say("cw_opt_lbl6",f.label)
   gui.say("cw_opt_v6",tt_format_field(f,cfg[f.key]))
   gui.place("cw_opt_lbl6","center",-272 * k + string.len(f.label) * 3 * lsc,-94 * k)
  else
   gui.show("cw_opt_lbl6",0) gui.show("cw_opt_m6",0) gui.show("cw_opt_v6",0) gui.show("cw_opt_p6",0)
  end
  gui.say("cw_opt_info",string.format("Options %d-%d of %d  |  wheel or ^ v scrolls",lo + 1,hi,sc_n))
 else
  gui.show("cw_opt_panel",0)
  gui.show("cw_opt_info",0)
  gui.show("cw_opt_up",0) gui.show("cw_opt_down",0)
  gui.show("cw_smax_lbl",0) gui.show("cw_smax_bar",0) gui.show("cw_smax_hit",0)
  gui.show("cw_smin_lbl",0) gui.show("cw_smin_bar",0) gui.show("cw_smin_hit",0)
  gui.show("cw_opt_lbl1",0) gui.show("cw_opt_m1",0) gui.show("cw_opt_v1",0) gui.show("cw_opt_p1",0)
  gui.show("cw_opt_lbl2",0) gui.show("cw_opt_m2",0) gui.show("cw_opt_v2",0) gui.show("cw_opt_p2",0)
  gui.show("cw_opt_lbl3",0) gui.show("cw_opt_m3",0) gui.show("cw_opt_v3",0) gui.show("cw_opt_p3",0)
  gui.show("cw_opt_lbl4",0) gui.show("cw_opt_m4",0) gui.show("cw_opt_v4",0) gui.show("cw_opt_p4",0)
  gui.show("cw_opt_lbl5",0) gui.show("cw_opt_m5",0) gui.show("cw_opt_v5",0) gui.show("cw_opt_p5",0)
  gui.show("cw_opt_lbl6",0) gui.show("cw_opt_m6",0) gui.show("cw_opt_v6",0) gui.show("cw_opt_p6",0)
  gui.show("cw_def_note",1)
  if pine then
   gui.say("cw_def_note","Pine Wilds: big continents, mountains, plateaus, beaches and snowy Pine Forests.")
  else
   gui.say("cw_def_note","Default: classic hills, oceans, caves and biomes.")
  end
 end
end

cw_drag = nil
function cw_drag_slider(hit_name, f, cx, bw)
 if mouse.left_pressed() and gui.hover() == hit_name then cw_drag = hit_name end
 if cw_drag ~= hit_name or not mouse.left_down() then return end
 local k = menu_ui.k or 1
 local left = screen.width() * 0.5 + cx * k - bw * k * 0.5
 local t = (mouse.x() - left) / (bw * k)
 if t < 0 then t = 0 elseif t > 1 then t = 1 end
 local v = 0
 if t >= 0.99 then
  v = f.hi
 elseif t <= 0.01 then
  v = f.lo
 else
  v = f.lo + math.floor((f.hi - f.lo) * t / f.step + 0.5) * f.step
 end
 if v < f.lo then v = f.lo elseif v > f.hi then v = f.hi end
 if v ~= menu_ui.terrain_cfg[f.key] then
  menu_ui.terrain_cfg[f.key] = v
  refresh_cw_menu()
 end
end

function update_cw_sliders()
 if menu_ui == nil or menu_ui.phase ~= 2 or menu_ui.terrain_type ~= 1 then
  cw_drag = nil
  return
 end
 if mouse.left_released() or not mouse.left_down() then cw_drag = nil end
 cw_drag_slider("cw_smax_hit", tt_fields[1], 40, 410)
 cw_drag_slider("cw_smin_hit", tt_fields[2], 40, 410)
end

function on_cw_terrain_default()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 menu_ui.terrain_type = 0
 refresh_cw_menu()
end

function on_cw_terrain_custom()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 menu_ui.terrain_type = 1
 refresh_cw_menu()
end

function on_cw_terrain_pine()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 menu_ui.terrain_type = 2
 refresh_cw_menu()
end

function menu_cw_scroll(delta)
 if menu_ui == nil or menu_ui.phase ~= 2 or menu_ui.terrain_type ~= 1 then return end
 local maxs = #tt_fields - 2 - 4
 if maxs < 0 then maxs = 0 end
 local s = menu_ui.opt_scroll + delta
 if s < 0 then s = 0 end
 if s > maxs then s = maxs end
 if s ~= menu_ui.opt_scroll then
  menu_ui.opt_scroll = s
  refresh_cw_menu()
 end
end

function on_cw_opt_up() menu_cw_scroll(-1) end
function on_cw_opt_down() menu_cw_scroll(1) end

function cw_opt_change(row, dir)
 if menu_ui == nil or menu_ui.terrain_type ~= 1 then return end
 local f = tt_fields[menu_ui.opt_scroll + row]
 if f == nil then return end
 tt_change_field(menu_ui.terrain_cfg, f, dir)
 refresh_cw_menu()
end

function cw_opt_reset(row)
 if menu_ui == nil or menu_ui.terrain_type ~= 1 then return end
 local f = tt_fields[menu_ui.opt_scroll + row]
 if f == nil then return end
 tt_reset_field(menu_ui.terrain_cfg, f)
 refresh_cw_menu()
end

function on_cw_opt_m1() cw_opt_change(1,-1) end
function on_cw_opt_p1() cw_opt_change(1,1) end
function on_cw_opt_r1() cw_opt_reset(1) end
function on_cw_opt_m2() cw_opt_change(2,-1) end
function on_cw_opt_p2() cw_opt_change(2,1) end
function on_cw_opt_r2() cw_opt_reset(2) end
function on_cw_opt_m3() cw_opt_change(3,-1) end
function on_cw_opt_p3() cw_opt_change(3,1) end
function on_cw_opt_r3() cw_opt_reset(3) end
function on_cw_opt_m4() cw_opt_change(4,-1) end
function on_cw_opt_p4() cw_opt_change(4,1) end
function on_cw_opt_r4() cw_opt_reset(4) end
function on_cw_opt_m5() cw_opt_change(5,-1) end
function on_cw_opt_p5() cw_opt_change(5,1) end
function on_cw_opt_r5() cw_opt_reset(5) end
function on_cw_opt_m6() cw_opt_change(6,-1) end
function on_cw_opt_p6() cw_opt_change(6,1) end
function on_cw_opt_r6() cw_opt_reset(6) end

function menu_scroll_background()
 if menu_pan_w == nil or menu_pan_w <= 0 then return end
 local h = menu_ui.h or screen.height()
 menu_scroll_x = ((menu_scroll_x or 0) + h * 0.0014) % menu_pan_w
 local sx = menu_scroll_x
 gui.place("bg1","bottom_left",sx - menu_pan_w,0)
 gui.place("bg2","bottom_left",sx,0)
 gui.place("bg3","bottom_left",sx + menu_pan_w,0)
end

function menu_place_delete_ask()
 if menu_ui == nil then return end
 local k = menu_ui.k or 1
 local msg = "Are you sure?"
 local w = world_find_slot(menu_ui.pending_slot)
 if w ~= nil then
  local nm = menu_short_name(w.name or "this world", 30)
  msg = "Delete " .. nm .. "? This cannot be undone."
 end
 gui.say("wd_ask", msg)
 gui.text_scale("wd_ask", 1.0 * k)
 gui.place("wd_ask","center",menu_text_x(msg, 1.0 * k),12 * k)
end

function menu_place_rows(count)
 local k = menu_ui.k or 1
 local panel_w = menu_ui.panel_w or (menu_ui.w - 28 * k)
 local show_arrows = count > 6
 local row_w = panel_w - 16 * k
 local row_cx = 0
 if show_arrows then
  row_w = panel_w - 60 * k
  row_cx = -22 * k
 end
 local row_top = 117 * k
 local row_step = 38 * k
 local idx = 1
 while idx <= 6 do
  local ry = row_top - (idx - 1) * row_step
  local inner_w = row_w - 6 * k
  local inner_h = 28 * k
  local ts = 1.25 * k
  if idx == 1 then
   gui.place("row1_b","center",row_cx,ry) gui.size("row1_b",row_w,34 * k)
   gui.place("row1","center",row_cx,ry) gui.size("row1",inner_w,inner_h) gui.text_scale("row1",ts)
  elseif idx == 2 then
   gui.place("row2_b","center",row_cx,ry) gui.size("row2_b",row_w,34 * k)
   gui.place("row2","center",row_cx,ry) gui.size("row2",inner_w,inner_h) gui.text_scale("row2",ts)
  elseif idx == 3 then
   gui.place("row3_b","center",row_cx,ry) gui.size("row3_b",row_w,34 * k)
   gui.place("row3","center",row_cx,ry) gui.size("row3",inner_w,inner_h) gui.text_scale("row3",ts)
  elseif idx == 4 then
   gui.place("row4_b","center",row_cx,ry) gui.size("row4_b",row_w,34 * k)
   gui.place("row4","center",row_cx,ry) gui.size("row4",inner_w,inner_h) gui.text_scale("row4",ts)
  elseif idx == 5 then
   gui.place("row5_b","center",row_cx,ry) gui.size("row5_b",row_w,34 * k)
   gui.place("row5","center",row_cx,ry) gui.size("row5",inner_w,inner_h) gui.text_scale("row5",ts)
  else
   gui.place("row6_b","center",row_cx,ry) gui.size("row6_b",row_w,34 * k)
   gui.place("row6","center",row_cx,ry) gui.size("row6",inner_w,inner_h) gui.text_scale("row6",ts)
  end
  idx = idx + 1
 end
end

function menu_apply_row(tag, w, selected, hover)
 local label = ""
 if w ~= nil then label = menu_short_name(w.name or ("World " .. w.slot), 54) end
 local hot = (hover == "row" .. tag)
 local on = 0
 if w ~= nil then on = 1 end
 local r1 = 0.20 local g1 = 0.22 local b1 = 0.18
 local r2 = 0.45 local g2 = 0.40 local b2 = 0.30
 if selected then
  r1 = 0.42 g1 = 0.46 b1 = 0.29
  r2 = 0.96 g2 = 0.88 b2 = 0.52
 elseif hot then
  r1 = 0.30 g1 = 0.33 b1 = 0.27
  r2 = 0.70 g2 = 0.63 b2 = 0.46
 end
 if tag == 1 then
  gui.show("row1_b", on) gui.show("row1", on) gui.say("row1", label)
  gui.color("row1", r1, g1, b1, 1) gui.color("row1_b", r2, g2, b2, 1)
 elseif tag == 2 then
  gui.show("row2_b", on) gui.show("row2", on) gui.say("row2", label)
  gui.color("row2", r1, g1, b1, 1) gui.color("row2_b", r2, g2, b2, 1)
 elseif tag == 3 then
  gui.show("row3_b", on) gui.show("row3", on) gui.say("row3", label)
  gui.color("row3", r1, g1, b1, 1) gui.color("row3_b", r2, g2, b2, 1)
 elseif tag == 4 then
  gui.show("row4_b", on) gui.show("row4", on) gui.say("row4", label)
  gui.color("row4", r1, g1, b1, 1) gui.color("row4_b", r2, g2, b2, 1)
 elseif tag == 5 then
  gui.show("row5_b", on) gui.show("row5", on) gui.say("row5", label)
  gui.color("row5", r1, g1, b1, 1) gui.color("row5_b", r2, g2, b2, 1)
 else
  gui.show("row6_b", on) gui.show("row6", on) gui.say("row6", label)
  gui.color("row6", r1, g1, b1, 1) gui.color("row6_b", r2, g2, b2, 1)
 end
end

function refresh_world_menu()
 if menu_ui == nil or menu_ui.main_shown ~= 1 then return end
 if world_book == nil then world_book = {} end
 local count = #world_book
 local visible = 6
 local maxs = 1
 if count > visible then maxs = count - visible + 1 end
 if menu_ui.scroll < 1 then menu_ui.scroll = 1 end
 if menu_ui.scroll > maxs then menu_ui.scroll = maxs end
 if menu_ui.selected ~= 0 and world_find_slot(menu_ui.selected) == nil then menu_ui.selected = 0 end
 local k = menu_ui.k or 1
 local hover = gui.hover()
 menu_place_rows(count)

 gui.show("worlds_empty", count == 0 and 1 or 0)
 if count == 0 then
  local emsg = "No worlds yet. Click Create World to start one."
  gui.say("worlds_empty", emsg)
  gui.text_scale("worlds_empty", 1.0 * k)
  gui.place("worlds_empty","center",menu_text_x(emsg, 1.0 * k),22 * k)
 end

 for i = 1, visible do
  local w = world_book[menu_ui.scroll + i - 1]
  local sel = (w ~= nil and w.slot == menu_ui.selected)
  menu_apply_row(i, w, sel, hover)
 end

 local show_arrows = count > visible
 gui.show("list_prev", show_arrows and 1 or 0)
 gui.show("list_next", show_arrows and 1 or 0)
 if show_arrows then
  if menu_ui.scroll > 1 then
   if hover == "list_prev" then gui.color("list_prev",0.46,0.50,0.36,1) else gui.color("list_prev",0.24,0.27,0.22,1) end
  else
   gui.color("list_prev",0.13,0.14,0.12,1)
  end
  if menu_ui.scroll < maxs then
   if hover == "list_next" then gui.color("list_next",0.46,0.50,0.36,1) else gui.color("list_next",0.24,0.27,0.22,1) end
  else
   gui.color("list_next",0.13,0.14,0.12,1)
  end
 end

 local sw = world_find_slot(menu_ui.selected)
 local info = ""
 if sw ~= nil then
  local nm = menu_short_name(sw.name or ("World " .. sw.slot), 32)
  info = "Selected: " .. nm .. "   Seed: " .. sw.seed
 else
  info = "Scroll with the mouse wheel, click a world tag to select it."
 end
 gui.say("world_info", info)
 gui.text_scale("world_info", 0.95 * k)
 gui.place("world_info","center",menu_text_x(info, 0.95 * k),-116 * k)

 local has_sel = menu_ui.selected > 0
 if not has_sel then
  gui.color("play_world",0.16,0.16,0.15,1) gui.color("play_b",0.34,0.31,0.27,1)
  gui.color("delete_world",0.16,0.16,0.15,1) gui.color("delete_b",0.34,0.31,0.27,1)
 else
  if hover == "play_world" then
   gui.color("play_world",0.48,0.52,0.38,1) gui.color("play_b",0.96,0.88,0.52,1)
  else
   gui.color("play_world",0.26,0.34,0.24,1) gui.color("play_b",0.55,0.49,0.38,1)
  end
  if hover == "delete_world" then
   gui.color("delete_world",0.56,0.32,0.28,1) gui.color("delete_b",0.96,0.88,0.52,1)
  else
   gui.color("delete_world",0.38,0.22,0.20,1) gui.color("delete_b",0.55,0.49,0.38,1)
  end
 end
 if hover == "create_btn" then
  gui.color("create_btn",0.48,0.52,0.38,1) gui.color("create_b",0.96,0.88,0.52,1)
 else
  gui.color("create_btn",0.26,0.34,0.24,1) gui.color("create_b",0.58,0.52,0.40,1)
 end

 gui.show("menu_status", string.len(menu_ui.status) > 0 and 1 or 0)
 if string.len(menu_ui.status) > 0 then
  gui.say("menu_status", menu_ui.status)
  gui.text_scale("menu_status",0.88 * k)
  gui.place("menu_status","center",menu_text_x(menu_ui.status,0.88 * k),-204 * k)
 end
end

function menu_scroll(delta)
 if menu_ui == nil or menu_ui.phase ~= 1 then return end
 local count = #world_book
 local maxs = 1
 if count > 6 then maxs = count - 5 end
 local s = menu_ui.scroll + delta
 if s < 1 then s = 1 end
 if s > maxs then s = maxs end
 menu_ui.scroll = s
 menu_ui.status = ""
 refresh_world_menu()
end

function menu_row_click(i)
 if menu_ui == nil or menu_ui.phase ~= 1 then return end
 local w = world_book[menu_ui.scroll + i - 1]
 if w ~= nil then
  menu_ui.selected = w.slot
  menu_ui.status = ""
  refresh_world_menu()
 end
end

function on_row1() menu_row_click(1) end
function on_row2() menu_row_click(2) end
function on_row3() menu_row_click(3) end
function on_row4() menu_row_click(4) end
function on_row5() menu_row_click(5) end
function on_row6() menu_row_click(6) end
function on_list_prev() menu_scroll(-1) end
function on_list_next() menu_scroll(1) end

function on_play_world()
 if menu_ui == nil or menu_ui.phase ~= 1 then return end
 local w = world_find_slot(menu_ui.selected)
 if w == nil then
  menu_ui.selected = 0
  menu_ui.status = "Select a world first."
  refresh_world_menu()
  return
 end
 menu_ui.pending_slot = w.slot
 menu_ui.pending_seed = w.seed
 menu_ui.pending_terrain = w.terrain or 0
 menu_ui.pending_terrain_cfg = w.terrain_cfg
 menu_ui.status = ""
 menu_ui.phase = 8
end

function on_delete_world()
 if menu_ui == nil or menu_ui.phase ~= 1 then return end
 local w = world_find_slot(menu_ui.selected)
 if w == nil then
  menu_ui.selected = 0
  menu_ui.status = "Select a world first."
  refresh_world_menu()
  return
 end
 menu_ui.pending_slot = w.slot
 menu_place_delete_ask()
 menu_ui.status = ""
 menu_ui.phase = 10
 gui.open("world_del")
end

function on_world_del_yes()
 if menu_ui == nil or menu_ui.phase ~= 10 then return end
 local slot = menu_ui.pending_slot
 if slot > 0 then
  save.delete(0, slot)
  save.delete(1, slot)
  save.delete(0, world_cp_slot(slot))
  if slot <= 6 then save.delete(0, slot + 6) end
  world_remove_slot(slot)
  if menu_ui.selected == slot then menu_ui.selected = 0 end
  menu_save_worlds()
 end
 menu_ui.pending_slot = 0
 gui.close("world_del")
 menu_ui.phase = 1
 menu_ui.status = "World deleted."
 refresh_world_menu()
end

function on_world_del_no()
 if menu_ui == nil or menu_ui.phase ~= 10 then return end
 menu_ui.pending_slot = 0
 gui.close("world_del")
 menu_ui.phase = 1
 refresh_world_menu()
end

function on_create_world()
 if menu_ui == nil or menu_ui.phase ~= 1 then return end
 if #world_book >= world_max then
  menu_ui.status = "All 64 worlds are full. Delete a world first."
  refresh_world_menu()
  return
 end
 gui.clear("cw_name")
 gui.clear("cw_seed")
 gui.say("cw_status","")
 menu_ui.terrain_type = 0
 menu_ui.terrain_cfg = tt_default_config()
 menu_ui.opt_scroll = 0
 cw_drag = nil
 menu_ui.status = ""
 menu_ui.pending_slot = 0
 menu_ui.phase = 2
 gui.open("create_world")
 menu_update_layout()
 refresh_cw_menu()
 gui.focus("cw_name")
end

function on_cw_back()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 cw_drag = nil
 gui.close("create_world")
 menu_ui.phase = 1
 refresh_world_menu()
end

function on_cw_name_done()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 local nm = menu_trim(gui.value("cw_name"))
 if string.len(nm) == 0 then
  gui.say("cw_status","Enter a world name.")
  return
 end
 if string.len(nm) > 64 then
  gui.say("cw_status","Name must be 64 characters or fewer.")
  return
 end
 gui.say("cw_status","")
 gui.focus("cw_seed")
end

function on_cw_seed_done()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 on_cw_create()
end

function on_cw_create()
 if menu_ui == nil or menu_ui.phase ~= 2 then return end
 if meta_save_pending then return end
 local name = menu_trim(gui.value("cw_name"))
 if string.len(name) == 0 then
  gui.say("cw_status","Enter a world name.")
  return
 end
 if string.len(name) > 64 then
  gui.say("cw_status","Name must be 64 characters or fewer.")
  return
 end
 local seed_text = menu_trim(gui.value("cw_seed"))
 local seed = 0
 if string.len(seed_text) == 0 then
  seed = irand(1, 999999)
 else
  local raw = tonumber(seed_text)
  if raw == nil then
   gui.say("cw_status","Seed must be a whole number from 1 to 999999.")
   return
  end
  seed = math.floor(raw)
  if seed ~= raw or seed < 1 or seed > 999999 then
   gui.say("cw_status","Seed must be a whole number from 1 to 999999.")
   return
  end
 end
 if #world_book >= world_max then
  gui.say("cw_status","All 64 worlds are full. Delete a world first.")
  return
 end
 local slot = 0
 for s = 1, world_max do
  if world_find_slot(s) == nil then slot = s break end
 end
 if slot == 0 then
  gui.say("cw_status","All 64 worlds are full. Delete a world first.")
  return
 end
 local entry = {slot=slot, name=name, seed=seed}
 local tbook = nil
 if menu_ui.terrain_type == 1 and menu_ui.terrain_cfg ~= nil then
  tbook = tt_compact_config(menu_ui.terrain_cfg)
  entry.terrain = 1
  entry.terrain_cfg = tbook
 elseif menu_ui.terrain_type == 2 then
  entry.terrain = 2
 end
 table.insert(world_book, entry)
 menu_ui.pending_slot = slot
 menu_ui.pending_seed = seed
 menu_ui.pending_name = name
 menu_ui.pending_terrain = menu_ui.terrain_type
 menu_ui.pending_terrain_cfg = tbook
 menu_ui.phase = 3
 gui.say("cw_status","Saving world...")
 menu_save_worlds()
end

function start_pending_world()
 if menu_ui == nil then return end
 local slot = menu_ui.pending_slot
 local seed = menu_ui.pending_seed
 if slot <= 0 then
  menu_ui.phase = 1
  return
 end
 menu_ui.terrain_type = menu_ui.pending_terrain or 0
 menu_ui.terrain_cfg = tt_copy_config(menu_ui.pending_terrain_cfg)
 menu_ui.opt_scroll = 0
 menu_ui.pending_slot = 0
 menu_ui.pending_seed = 0
 menu_ui.pending_terrain = 0
 menu_ui.pending_terrain_cfg = nil
 menu_ui.slot = slot
 menu_ui.seed = seed
 menu_ui.status = ""
 gui.close("create_world")
 gui.close("world_del")
 gui.close("title")
 menu_ui.phase = 4
 boot_world()
 if (world_loading or 0) == 0 then player.freeze(0) end
end

function menu_tick()
 menu_meta_pending_tick()
 if menu_ui == nil then return end
 if menu_ui.phase == 9 then
  menu_ui.wait = (menu_ui.wait or 0) + 1
  if menu_ui.wait >= 2 then menu_after_meta_load() end
  return
 end
 if menu_ui.phase == 3 then
  if menu_ui.meta_failed == 1 or save.ok() == 0 then
   local ps = menu_ui.pending_slot
   if ps > 0 then world_remove_slot(ps) end
   menu_ui.pending_slot = 0
   menu_ui.phase = 2
   gui.say("cw_status","Could not save the world. Try again.")
  else
   start_pending_world()
  end
  return
 end
 if menu_ui.phase == 8 then
  start_pending_world()
  return
 end
 menu_update_layout()
 menu_scroll_background()
 if menu_ui.phase == 1 then
  if key_pressed("wheel_down") or key_pressed("right") or key_pressed("d") or key_pressed("down") or key_pressed("s") then
   menu_scroll(1)
  elseif key_pressed("wheel_up") or key_pressed("left") or key_pressed("a") or key_pressed("up") or key_pressed("w") then
   menu_scroll(-1)
  elseif key_pressed("space") then
   on_play_world()
  end
  refresh_world_menu()
 elseif menu_ui.phase == 2 then
  update_cw_sliders()
  if key_pressed("ctrl") then
   on_cw_back()
  elseif key_pressed("wheel_down") then
   menu_cw_scroll(1)
  elseif key_pressed("wheel_up") then
   menu_cw_scroll(-1)
  end
 elseif menu_ui.phase == 10 then
  if key_pressed("ctrl") then on_world_del_no() end
 end
end

function furnace_pack_globals()
 fp_saved=1
 if type(furnace_positions) ~= "table" then furnace_positions = {} end
 for i = 1, 4 do
  if type(furnace_positions[i]) ~= "table" then furnace_positions[i] = {0,-1,0} end
 end
 fp1x=furnace_positions[1][1] or 0 fp1y=furnace_positions[1][2] or -1 fp1z=furnace_positions[1][3] or 0
 fp2x=furnace_positions[2][1] or 0 fp2y=furnace_positions[2][2] or -1 fp2z=furnace_positions[2][3] or 0
 fp3x=furnace_positions[3][1] or 0 fp3y=furnace_positions[3][2] or -1 fp3z=furnace_positions[3][3] or 0
 fp4x=furnace_positions[4][1] or 0 fp4y=furnace_positions[4][2] or -1 fp4z=furnace_positions[4][3] or 0
end
function furnace_unpack_globals()
 if fp_saved~=1 then return end
 if type(furnace_positions) ~= "table" then furnace_positions = {} end
 for i = 1, 4 do
  if type(furnace_positions[i]) ~= "table" then furnace_positions[i] = {0,-1,0} end
 end
 furnace_positions[1][1]=fp1x or 0 furnace_positions[1][2]=fp1y or -1 furnace_positions[1][3]=fp1z or 0
 furnace_positions[2][1]=fp2x or 0 furnace_positions[2][2]=fp2y or -1 furnace_positions[2][3]=fp2z or 0
 furnace_positions[3][1]=fp3x or 0 furnace_positions[3][2]=fp3y or -1 furnace_positions[3][3]=fp3z or 0
 furnace_positions[4][1]=fp4x or 0 furnace_positions[4][2]=fp4y or -1 furnace_positions[4][3]=fp4z or 0
end
function show_world_hud(on)
 gui.show("ch_h",on) gui.show("ch_v",on)
 gui.show("offhand",on) gui.show("health_bar",on)
 gui.show("hs1",on) gui.show("hs2",on) gui.show("hs3",on)
 gui.show("hs4",on) gui.show("hs5",on) gui.show("hs6",on)
 if on==0 then
  gui.show("offhand_i",0) gui.show("offhand_c",0)
  gui.show("hi1",0) gui.show("hc1",0) gui.show("hi2",0) gui.show("hc2",0)
  gui.show("hi3",0) gui.show("hc3",0) gui.show("hi4",0) gui.show("hc4",0)
  gui.show("hi5",0) gui.show("hc5",0) gui.show("hi6",0) gui.show("hc6",0)
  gui.show("mine_bar",0)
  gui.show("death_black",0) gui.show("death_title",0)
 end
end
function show_pause_menu(on)
 pause_open=(on==1)
 if on==0 then
  pause_settings_open=false
  active_setting_drag=nil
 end
 gui.show("pause_dim",on) gui.show("pause_box",on)
 gui.show("pause_title",on)
 local main_on=(on==1 and not pause_settings_open) and 1 or 0
 local set_on=(on==1 and pause_settings_open) and 1 or 0
 gui.show("pause_resume",main_on)
 gui.show("pause_settings_btn",main_on)
 gui.show("pause_exit_btn",main_on)
 gui.show("pause_settings_back",set_on)
 gui.show("pause_gscale_lbl",set_on) gui.show("gscale_bar",set_on) gui.show("gscale_slider",set_on)
 gui.show("pause_fov_lbl",set_on) gui.show("fov_bar",set_on) gui.show("fov_slider",set_on)
 gui.show("pause_lmin_lbl",set_on) gui.show("lmin_bar",set_on) gui.show("lmin_slider",set_on)
 gui.show("pause_lmax_lbl",set_on) gui.show("lmax_bar",set_on) gui.show("lmax_slider",set_on)
 if on==1 then relayout_pause() end
end
function open_pause_menu()
 if menu_ui==nil or menu_ui.phase~=4 then return end
 if held_item>0 then cancel_drag() end
 drag_release_pending=0
 gui.close("inv")
 close_hotbar_picker()
 pause_settings_open=false
 show_pause_menu(1)
 gui.navigate(1)
 player.freeze(1)
 free_mouse()
end
function on_pause_resume()
 show_pause_menu(0)
 gui.navigate(0)
 if not (mp and mp.disconnected) then player.freeze(0) lock_mouse() end
end
function on_pause_settings()
 if not pause_open then return end
 pause_settings_open=true
 show_pause_menu(1)
end
function on_pause_settings_back()
 if not pause_open then return end
 pause_settings_open=false
 active_setting_drag=nil
 show_pause_menu(1)
end
function on_pause_quit_menu()
 show_pause_menu(0)
 gui.navigate(0)
 menu_ui.quit_after_save=false
 on_leave_save()
end
function return_to_menu()
 weather_stop()
 water_audio_stop()
 ambient_stop()
 for s=0,31 do entity.remove(s) end
 if mp and mp.remotes then
  for seat in pairs(mp.remotes) do entity.remove(64+seat) end
  mp.remotes={}
 end
 show_pause_menu(0)
 gui.close("inv")
 close_hotbar_picker()
 show_world_hud(0)
 gui.say("wload_flag","0")
 world_loading = 0
 world_load_t = 0
 world_load_fade = 0
 if show_world_loading ~= nil then show_world_loading(0) end
 player.freeze(1)
 -- Unload the active world and 3D skybox on the engine side so chunks, tiles, worker threads and GPU meshes are freed.
 world.unload()
 sky3d.enable(0)
 camera.shader(-1)
 -- Unload world-specific Lua state from memory so another world can be loaded cleanly.
 chests={}
 cactus_list={}
 desert_chunks={}
 furnace_positions=nil
 inv_pixels=nil
 inv_colors=nil
 icons_rebuild_pending=0
 config.set("save.tables",0)
 cave_made=0
 if menu_ui ~= nil then
  menu_ui.world_defs_built=false
  menu_ui.lod_tier=nil
  menu_ui.generated_seed=nil
  menu_ui.loaded_world=false
  menu_ui.leaving_save=nil
  menu_ui.quit_after_save=nil
  menu_ui.sync_after_load=false
 end
 mp={page=1,selected=0,remotes={},torches={}}
 menu_begin_meta_load()
end
function on_leave_save()
 if menu_ui==nil or menu_ui.phase~=4 then return end
 if held_item>0 then cancel_drag() end
 drag_release_pending=0
 inv_tab=0
 at_table=0
 gui.close("inv")
 close_hotbar_picker()
 if mp.in_game then
  entity.remove(0)
  entity.remove(19)
  entity.remove(20)
  entity.remove(21)
  if mp.address then
   save.write(0,mp_server_slot(mp.address))
   menu_ui.leaving_save=1
   menu_show_main(0)
   gui.open("title")
  else
   net.leave()
   mp.in_game=false
   return_to_menu()
  end
  return
 end
 if menu_ui.slot>=1 and menu_ui.slot<=world_max then
  entity.remove(0)
  entity.remove(19)
  entity.remove(20)
  furnace_pack_globals()
  save.write(0,menu_ui.slot)
  save.write(1,menu_ui.slot)
  menu_ui.leaving_save=1
  menu_show_main(0)
  gui.open("title")
 else
  if menu_ui.quit_after_save then app.quit() else return_to_menu() end
 end
end
