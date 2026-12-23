-- Slot 15 stores world seeds. Slot 14 stores the multiplayer server list.
function menu_start()
 gui_overlay(true)
 seed1=0 seed2=0 seed3=0 seed4=0 seed5=0 seed6=0
 mp_servers={}
 menu_ui={phase=0,slot=0,seed=1,w=0,h=0,focus=0}
 player.freeze(1)
 gui.menu("title",1)
 gui.image("bg1","bottom_left",0,0,512,160,15) gui.color("bg1",1,1,1,1)
 gui.image("bg2","bottom_left",512,0,512,160,15) gui.color("bg2",1,1,1,1)
 gui.image("bg3","bottom_left",1024,0,512,160,15) gui.color("bg3",1,1,1,1)
 gui.text("logo_shadow","center",0,0,4,"Voxel Game")
 gui.color("logo_shadow",0.05,0.03,0.02,1)
 gui.text("logo","center",0,0,4,"Voxel Game")
 gui.color("logo",0.98,0.92,0.72,1)
 gui.panel("worlds_b","center",0,0,1,1) gui.color("worlds_b",0.58,0.52,0.40,1)
 gui.button("worlds","center",0,0,1,1,"Worlds","worlds") gui.color("worlds",0.28,0.31,0.24,1)
 gui.panel("multiplayer_b","center",0,0,1,1) gui.color("multiplayer_b",0.58,0.52,0.40,1)
 gui.button("multiplayer","center",0,0,1,1,"Multiplayer","multiplayer") gui.color("multiplayer",0.28,0.31,0.24,1)
 gui.close("title")
 gui.menu("world_slots",1)
 gui.text("slots_title","center",0,0,2,"Worlds")
 gui.panel("world1_b","center",0,0,1,1) gui.color("world1_b",0.55,0.49,0.38,1)
 gui.button("world1","center",0,0,1,1,"1  Create World","world1") gui.color("world1",0.26,0.28,0.23,1)
 gui.panel("world2_b","center",0,0,1,1) gui.color("world2_b",0.55,0.49,0.38,1)
 gui.button("world2","center",0,0,1,1,"2  Create World","world2") gui.color("world2",0.26,0.28,0.23,1)
 gui.panel("world3_b","center",0,0,1,1) gui.color("world3_b",0.55,0.49,0.38,1)
 gui.button("world3","center",0,0,1,1,"3  Create World","world3") gui.color("world3",0.26,0.28,0.23,1)
 gui.panel("world4_b","center",0,0,1,1) gui.color("world4_b",0.55,0.49,0.38,1)
 gui.button("world4","center",0,0,1,1,"4  Create World","world4") gui.color("world4",0.26,0.28,0.23,1)
 gui.panel("world5_b","center",0,0,1,1) gui.color("world5_b",0.55,0.49,0.38,1)
 gui.button("world5","center",0,0,1,1,"5  Create World","world5") gui.color("world5",0.26,0.28,0.23,1)
 gui.panel("world6_b","center",0,0,1,1) gui.color("world6_b",0.55,0.49,0.38,1)
 gui.button("world6","center",0,0,1,1,"6  Create World","world6") gui.color("world6",0.26,0.28,0.23,1)
 gui.panel("menu_back_b","center",0,0,1,1) gui.color("menu_back_b",0.55,0.49,0.38,1)
 gui.button("menu_back","center",0,0,1,1,"Back","menu_back") gui.color("menu_back",0.21,0.23,0.19,1)
 gui.panel("wd_play_b","center",0,0,1,1) gui.color("wd_play_b",0.55,0.49,0.38,1)
 gui.button("wd_play","center",0,0,1,1,"Play","world_play") gui.color("wd_play",0.26,0.34,0.24,1)
 gui.panel("wd_del_b","center",0,0,1,1) gui.color("wd_del_b",0.55,0.49,0.38,1)
 gui.button("wd_del","center",0,0,1,1,"Delete","world_delete") gui.color("wd_del",0.38,0.22,0.20,1)
 gui.panel("wd_back_b","center",0,0,1,1) gui.color("wd_back_b",0.55,0.49,0.38,1)
 gui.button("wd_back","center",0,0,1,1,"Back","world_action_back") gui.color("wd_back",0.21,0.23,0.19,1)
 gui.text("wd_ask","center",0,0,1,"Are you sure you want to delete this World?")
 gui.color("wd_ask",0.98,0.92,0.72,1)
 gui.panel("wd_yes_b","center",0,0,1,1) gui.color("wd_yes_b",0.55,0.49,0.38,1)
 gui.button("wd_yes","center",0,0,1,1,"Yes","world_del_yes") gui.color("wd_yes",0.38,0.22,0.20,1)
 gui.panel("wd_no_b","center",0,0,1,1) gui.color("wd_no_b",0.55,0.49,0.38,1)
 gui.button("wd_no","center",0,0,1,1,"No","world_del_no") gui.color("wd_no",0.21,0.23,0.19,1)
 world_slots_mode(0)
 gui.close("world_slots")
 mp_build_menu()
 gui.hud()
 save.read(0,14)
 save.read(0,15)
end
function world_slots_mode(mode)
 -- 0 = slot list, 1 = Play/Delete/Back, 2 = delete confirm
 local list=0 local act=0 local conf=0
 if mode==0 then list=1 elseif mode==1 then act=1 else conf=1 end
 gui.show("world1_b",list) gui.show("world1",list)
 gui.show("world2_b",list) gui.show("world2",list)
 gui.show("world3_b",list) gui.show("world3",list)
 gui.show("world4_b",list) gui.show("world4",list)
 gui.show("world5_b",list) gui.show("world5",list)
 gui.show("world6_b",list) gui.show("world6",list)
 gui.show("menu_back_b",list) gui.show("menu_back",list)
 gui.show("wd_play_b",act) gui.show("wd_play",act)
 gui.show("wd_del_b",act) gui.show("wd_del",act)
 gui.show("wd_back_b",act) gui.show("wd_back",act)
 gui.show("wd_ask",conf)
 gui.show("wd_yes_b",conf) gui.show("wd_yes",conf)
 gui.show("wd_no_b",conf) gui.show("wd_no",conf)
 if mode==0 then gui.say("slots_title","Worlds")
 elseif mode==1 then gui.say("slots_title","World "..menu_ui.slot)
 else gui.say("slots_title","Delete World") end
end
function refresh_world_labels()
 if seed1>0 then gui.say("world1","World 1") else gui.say("world1","1  Create World") end
 if seed2>0 then gui.say("world2","World 2") else gui.say("world2","2  Create World") end
 if seed3>0 then gui.say("world3","World 3") else gui.say("world3","3  Create World") end
 if seed4>0 then gui.say("world4","World 4") else gui.say("world4","4  Create World") end
 if seed5>0 then gui.say("world5","World 5") else gui.say("world5","5  Create World") end
 if seed6>0 then gui.say("world6","World 6") else gui.say("world6","6  Create World") end
end
function world_seed_get(n)
 if n==1 then return seed1 end if n==2 then return seed2 end if n==3 then return seed3 end
 if n==4 then return seed4 end if n==5 then return seed5 end if n==6 then return seed6 end
 return 0
end
function world_seed_set(n,v)
 if n==1 then seed1=v end if n==2 then seed2=v end if n==3 then seed3=v end
 if n==4 then seed4=v end if n==5 then seed5=v end if n==6 then seed6=v end
end
function menu_tick()
 -- Advancing this RNG while the player uses the menu makes each creation fresh.
 if menu_ui.phase==3 then
  if save.ok()==0 then
   world_slots_mode(0)
   gui.say("slots_title","Save failed")
   menu_ui.phase=2
   return
  end
  world_slots_mode(0)
  gui.close("world_slots") gui.close("title")
  menu_ui.phase=4
  boot_world()
  player.freeze(0)
  return
 end
 menu_ui.seed=irand(1,999999)
 if not gui.is_open("title") then
  -- Player saves can restore globals. Rebuild the transient menu state after loading.
  menu_ui={phase=1,slot=0,seed=menu_ui.seed,w=0,h=0,focus=0,title_focus=1}
  mp={page=1,selected=0,remotes={},torches={}}
  gui.open("title")
  refresh_world_labels()
 end
 if menu_ui.w~=screen.width() or menu_ui.h~=screen.height() then
  menu_ui.w=screen.width() menu_ui.h=screen.height()
  local k=math.min(1,math.min(menu_ui.w/640,menu_ui.h/460))
  local pan_w=math.ceil(menu_ui.h*3.2)
  menu_pan_w=pan_w
  gui.size("bg1",pan_w+1,menu_ui.h)
  gui.size("bg2",pan_w+1,menu_ui.h)
  gui.size("bg3",pan_w+1,menu_ui.h)
  local sx=(menu_scroll_x or 0)%pan_w
  gui.place("bg1","bottom_left",sx-pan_w,0)
  gui.place("bg2","bottom_left",sx,0)
  gui.place("bg3","bottom_left",sx+pan_w,0)
  gui.place("logo","center",-120,86*k)
  gui.place("logo_shadow","center",-116,86*k-4)
  gui.place("worlds_b","center",0,8*k) gui.size("worlds_b",262*k,48*k)
  gui.place("worlds","center",0,8*k) gui.size("worlds",256*k,42*k)
  gui.place("multiplayer_b","center",0,-46*k) gui.size("multiplayer_b",262*k,48*k)
  gui.place("multiplayer","center",0,-46*k) gui.size("multiplayer",256*k,42*k)
  mp_layout(k)
  gui.place("slots_title","center",-36,174*k)
  gui.place("world1_b","center",0,116*k) gui.size("world1_b",306*k,44*k)
  gui.place("world1","center",0,116*k) gui.size("world1",300*k,38*k)
  gui.place("world2_b","center",0,70*k) gui.size("world2_b",306*k,44*k)
  gui.place("world2","center",0,70*k) gui.size("world2",300*k,38*k)
  gui.place("world3_b","center",0,24*k) gui.size("world3_b",306*k,44*k)
  gui.place("world3","center",0,24*k) gui.size("world3",300*k,38*k)
  gui.place("world4_b","center",0,-22*k) gui.size("world4_b",306*k,44*k)
  gui.place("world4","center",0,-22*k) gui.size("world4",300*k,38*k)
  gui.place("world5_b","center",0,-68*k) gui.size("world5_b",306*k,44*k)
  gui.place("world5","center",0,-68*k) gui.size("world5",300*k,38*k)
  gui.place("world6_b","center",0,-114*k) gui.size("world6_b",306*k,44*k)
  gui.place("world6","center",0,-114*k) gui.size("world6",300*k,38*k)
  gui.place("menu_back_b","center",0,-176*k) gui.size("menu_back_b",150*k,38*k)
  gui.place("menu_back","center",0,-176*k) gui.size("menu_back",144*k,32*k)
  gui.place("wd_play_b","center",0,70*k) gui.size("wd_play_b",306*k,44*k)
  gui.place("wd_play","center",0,70*k) gui.size("wd_play",300*k,38*k)
  gui.place("wd_del_b","center",0,12*k) gui.size("wd_del_b",306*k,44*k)
  gui.place("wd_del","center",0,12*k) gui.size("wd_del",300*k,38*k)
  gui.place("wd_back_b","center",0,-46*k) gui.size("wd_back_b",150*k,38*k)
  gui.place("wd_back","center",0,-46*k) gui.size("wd_back",144*k,32*k)
  local ask_scale=1.8*k
  gui.place("wd_ask","center",-232*k,48*k) gui.text_scale("wd_ask",ask_scale)
  gui.place("wd_yes_b","center",-80*k,-40*k) gui.size("wd_yes_b",150*k,44*k)
  gui.place("wd_yes","center",-80*k,-40*k) gui.size("wd_yes",144*k,38*k)
  gui.place("wd_no_b","center",80*k,-40*k) gui.size("wd_no_b",150*k,44*k)
  gui.place("wd_no","center",80*k,-40*k) gui.size("wd_no",144*k,38*k)
 end
 if menu_pan_w then
  local pan_w=menu_pan_w
  menu_scroll_x=((menu_scroll_x or 0)+menu_ui.h*0.0014)%pan_w
  local sx=menu_scroll_x
  gui.place("bg1","bottom_left",sx-pan_w,0)
  gui.place("bg2","bottom_left",sx,0)
  gui.place("bg3","bottom_left",sx+pan_w,0)
 end
 if menu_ui.phase==5 then mp_menu_tick() return end
 if menu_ui.phase==1 then
  local k=math.min(1,math.min(menu_ui.w/640,menu_ui.h/460))
  menu_anim_t=(menu_anim_t or 0)+0.016
  local bob=math.sin(menu_anim_t*2.4)*5*k
  gui.place("logo","center",-120,86*k+bob)
  gui.place("logo_shadow","center",-116,86*k-4+bob)
  if key_pressed("up") or key_pressed("w") then menu_ui.title_focus=1 end
  if key_pressed("down") or key_pressed("s") then menu_ui.title_focus=2 end
  menu_title_highlight()
  if key_pressed("space") then
   if menu_ui.title_focus==2 then on_multiplayer() else on_worlds() end
  end
  return
 end
 if menu_ui.phase==2 then
  local direction=0
  if key_pressed("down") or key_pressed("s") then direction=1 end
  if key_pressed("up") or key_pressed("w") then direction=-1 end
  if direction~=0 then
   if menu_ui.focus==0 then menu_ui.focus=1 else menu_ui.focus=menu_ui.focus+direction end
   if menu_ui.focus<1 then menu_ui.focus=7 end
   if menu_ui.focus>7 then menu_ui.focus=1 end
  end
  menu_highlight()
  if key_pressed("ctrl") then on_menu_back() return end
  if key_pressed("space") then
   if menu_ui.focus==7 then on_menu_back() else
    if menu_ui.focus==0 then menu_ui.focus=1 end
    choose_world(menu_ui.focus)
   end
  end
 end
 if menu_ui.phase==6 then
  local direction=0
  if key_pressed("down") or key_pressed("s") then direction=1 end
  if key_pressed("up") or key_pressed("w") then direction=-1 end
  if direction~=0 then
   if menu_ui.focus==0 then menu_ui.focus=1 else menu_ui.focus=menu_ui.focus+direction end
   if menu_ui.focus<1 then menu_ui.focus=3 end
   if menu_ui.focus>3 then menu_ui.focus=1 end
  end
  world_action_highlight()
  if key_pressed("ctrl") then on_world_action_back() return end
  if key_pressed("space") then
   if menu_ui.focus==2 then on_world_delete()
   elseif menu_ui.focus==3 then on_world_action_back()
   else on_world_play() end
  end
 end
 if menu_ui.phase==7 then
  local direction=0
  if key_pressed("left") or key_pressed("a") or key_pressed("right") or key_pressed("d") then direction=1 end
  if direction~=0 then
   if menu_ui.focus==1 then menu_ui.focus=2 else menu_ui.focus=1 end
  end
  world_confirm_highlight()
  if key_pressed("ctrl") then on_world_del_no() return end
  if key_pressed("space") then
   if menu_ui.focus==2 then on_world_del_no() else on_world_del_yes() end
  end
 end
end
function on_menu_back()
 if menu_ui.phase~=2 then return end
 world_slots_mode(0)
 gui.close("world_slots")
 menu_show_title(1)
 menu_ui.phase=1
end
function menu_show_title(show)
 gui.show("logo",show) gui.show("logo_shadow",show)
 gui.show("worlds_b",show) gui.show("worlds",show) gui.show("multiplayer_b",show) gui.show("multiplayer",show)
end
function menu_title_highlight()
 local h=gui.hover()
 local w_hot=(h=="worlds") or (h=="" and menu_ui.title_focus==1)
 local m_hot=(h=="multiplayer") or (h=="" and menu_ui.title_focus==2)
 if w_hot then
  gui.color("worlds",0.48,0.52,0.38,1) gui.color("worlds_b",0.96,0.88,0.52,1)
 else
  gui.color("worlds",0.28,0.31,0.24,1) gui.color("worlds_b",0.58,0.52,0.40,1)
 end
 if m_hot then
  gui.color("multiplayer",0.48,0.52,0.38,1) gui.color("multiplayer_b",0.96,0.88,0.52,1)
 else
  gui.color("multiplayer",0.28,0.31,0.24,1) gui.color("multiplayer_b",0.58,0.52,0.40,1)
 end
end
function on_worlds()
 if menu_ui.phase~=1 then return end
 menu_show_title(0)
 world_slots_mode(0)
 gui.open("world_slots") menu_ui.phase=2 menu_ui.focus=0
 menu_highlight()
end
function start_world_slot(n)
 local s=menu_ui.seed
 -- Consecutive slots cannot accidentally share a seed.
 while s==seed1 or s==seed2 or s==seed3 or s==seed4 or s==seed5 or s==seed6 do
  s=(s%999999)+1
 end
 local need_seed_save=false
 if world_seed_get(n)==0 then
  world_seed_set(n,s)
  need_seed_save=true
 end
 menu_ui.seed=world_seed_get(n)
 if need_seed_save then save.write(0,15) end
 menu_ui.phase=3
end
function choose_world(n)
 if menu_ui.phase~=2 then return end
 menu_ui.slot=n
 if world_seed_get(n)==0 then
  start_world_slot(n)
  return
 end
 menu_ui.focus=1
 world_slots_mode(1)
 menu_ui.phase=6
 world_action_highlight()
end
function on_world_play()
 if menu_ui.phase~=6 then return end
 start_world_slot(menu_ui.slot)
end
function on_world_delete()
 if menu_ui.phase~=6 then return end
 menu_ui.focus=2
 world_slots_mode(2)
 menu_ui.phase=7
 world_confirm_highlight()
end
function on_world_action_back()
 if menu_ui.phase~=6 then return end
 menu_ui.focus=menu_ui.slot
 world_slots_mode(0)
 menu_ui.phase=2
 menu_highlight()
end
function on_world_del_yes()
 if menu_ui.phase~=7 then return end
 local n=menu_ui.slot
 save.delete(0,n)
 save.delete(1,n)
 if n >= 1 and n <= 6 then save.delete(0,6+n) end
 world_seed_set(n,0)
 save.write(0,15)
 refresh_world_labels()
 menu_ui.focus=n
 world_slots_mode(0)
 menu_ui.phase=2
 menu_highlight()
end
function on_world_del_no()
 if menu_ui.phase~=7 then return end
 menu_ui.focus=2
 world_slots_mode(1)
 menu_ui.phase=6
 world_action_highlight()
end
function on_world1() choose_world(1) end
function on_world2() choose_world(2) end
function on_world3() choose_world(3) end
function on_world4() choose_world(4) end
function on_world5() choose_world(5) end
function on_world6() choose_world(6) end
function menu_highlight()
 local h=gui.hover()
 if h=="world1" or (h=="" and menu_ui.focus==1) then gui.color("world1",0.46,0.50,0.36,1) gui.color("world1_b",0.96,0.88,0.52,1) else gui.color("world1",0.26,0.28,0.23,1) gui.color("world1_b",0.55,0.49,0.38,1) end
 if h=="world2" or (h=="" and menu_ui.focus==2) then gui.color("world2",0.46,0.50,0.36,1) gui.color("world2_b",0.96,0.88,0.52,1) else gui.color("world2",0.26,0.28,0.23,1) gui.color("world2_b",0.55,0.49,0.38,1) end
 if h=="world3" or (h=="" and menu_ui.focus==3) then gui.color("world3",0.46,0.50,0.36,1) gui.color("world3_b",0.96,0.88,0.52,1) else gui.color("world3",0.26,0.28,0.23,1) gui.color("world3_b",0.55,0.49,0.38,1) end
 if h=="world4" or (h=="" and menu_ui.focus==4) then gui.color("world4",0.46,0.50,0.36,1) gui.color("world4_b",0.96,0.88,0.52,1) else gui.color("world4",0.26,0.28,0.23,1) gui.color("world4_b",0.55,0.49,0.38,1) end
 if h=="world5" or (h=="" and menu_ui.focus==5) then gui.color("world5",0.46,0.50,0.36,1) gui.color("world5_b",0.96,0.88,0.52,1) else gui.color("world5",0.26,0.28,0.23,1) gui.color("world5_b",0.55,0.49,0.38,1) end
 if h=="world6" or (h=="" and menu_ui.focus==6) then gui.color("world6",0.46,0.50,0.36,1) gui.color("world6_b",0.96,0.88,0.52,1) else gui.color("world6",0.26,0.28,0.23,1) gui.color("world6_b",0.55,0.49,0.38,1) end
 if h=="menu_back" or (h=="" and menu_ui.focus==7) then gui.color("menu_back",0.46,0.50,0.36,1) gui.color("menu_back_b",0.96,0.88,0.52,1) else gui.color("menu_back",0.21,0.23,0.18,1) gui.color("menu_back_b",0.55,0.49,0.38,1) end
end
function world_action_highlight()
 local h=gui.hover()
 if h=="wd_play" or (h=="" and menu_ui.focus==1) then gui.color("wd_play",0.46,0.50,0.36,1) gui.color("wd_play_b",0.96,0.88,0.52,1) else gui.color("wd_play",0.26,0.34,0.24,1) gui.color("wd_play_b",0.55,0.49,0.38,1) end
 if h=="wd_del" or (h=="" and menu_ui.focus==2) then gui.color("wd_del",0.56,0.32,0.28,1) gui.color("wd_del_b",0.96,0.88,0.52,1) else gui.color("wd_del",0.38,0.22,0.20,1) gui.color("wd_del_b",0.55,0.49,0.38,1) end
 if h=="wd_back" or (h=="" and menu_ui.focus==3) then gui.color("wd_back",0.46,0.50,0.36,1) gui.color("wd_back_b",0.96,0.88,0.52,1) else gui.color("wd_back",0.21,0.23,0.18,1) gui.color("wd_back_b",0.55,0.49,0.38,1) end
end
function world_confirm_highlight()
 local h=gui.hover()
 if h=="wd_yes" or (h=="" and menu_ui.focus==1) then gui.color("wd_yes",0.56,0.32,0.28,1) gui.color("wd_yes_b",0.96,0.88,0.52,1) else gui.color("wd_yes",0.38,0.22,0.20,1) gui.color("wd_yes_b",0.55,0.49,0.38,1) end
 if h=="wd_no" or (h=="" and menu_ui.focus==2) then gui.color("wd_no",0.46,0.50,0.36,1) gui.color("wd_no_b",0.96,0.88,0.52,1) else gui.color("wd_no",0.21,0.23,0.18,1) gui.color("wd_no_b",0.55,0.49,0.38,1) end
end
function furnace_pack_globals()
 fp_saved=1
 fp1x=furnace_positions[1][1] fp1y=furnace_positions[1][2] fp1z=furnace_positions[1][3]
 fp2x=furnace_positions[2][1] fp2y=furnace_positions[2][2] fp2z=furnace_positions[2][3]
 fp3x=furnace_positions[3][1] fp3y=furnace_positions[3][2] fp3z=furnace_positions[3][3]
 fp4x=furnace_positions[4][1] fp4y=furnace_positions[4][2] fp4z=furnace_positions[4][3]
end
function furnace_unpack_globals()
 if fp_saved~=1 then return end
 furnace_positions[1][1]=fp1x furnace_positions[1][2]=fp1y furnace_positions[1][3]=fp1z
 furnace_positions[2][1]=fp2x furnace_positions[2][2]=fp2y furnace_positions[2][3]=fp2z
 furnace_positions[3][1]=fp3x furnace_positions[3][2]=fp3y furnace_positions[3][3]=fp3z
 furnace_positions[4][1]=fp4x furnace_positions[4][2]=fp4y furnace_positions[4][3]=fp4z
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
 gui.show("pause_dim",on) gui.show("pause_box",on)
 gui.show("pause_title",on) gui.show("pause_status",on)
 gui.show("pause_resume",on) gui.show("pause_save",on)
 gui.show("pause_menu_btn",on) gui.show("pause_exit_btn",on)
end
function open_pause_menu()
 if menu_ui==nil or menu_ui.phase~=4 then return end
 if held_item>0 then cancel_drag() end
 drag_release_pending=0
 gui.close("inv")
 close_hotbar_picker()
 gui.say("pause_status","")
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
function on_pause_save()
 if menu_ui==nil or menu_ui.phase~=4 then return end
 if mp and mp.in_game then
  if mp.address then
   save.write(0,mp_server_slot(mp.address))
   pause_save_pending=1
   gui.say("pause_status","Saving...")
  else
   gui.say("pause_status","Nothing to save")
  end
  return
 end
 if menu_ui.slot>=1 and menu_ui.slot<=6 then
  furnace_pack_globals()
  save.write(0,menu_ui.slot)
  save.write(1,menu_ui.slot)
  pause_save_pending=1
  gui.say("pause_status","Saving...")
 else
  gui.say("pause_status","Nothing to save")
 end
end
function on_pause_quit_menu()
 show_pause_menu(0)
 gui.navigate(0)
 menu_ui.quit_after_save=false
 on_leave_save()
end
function on_pause_quit_app()
 show_pause_menu(0)
 gui.navigate(0)
 menu_ui.quit_after_save=true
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
 gui.show("mp_world_status",0)
 show_pause_menu(0)
 gui.close("inv")
 close_hotbar_picker()
 show_world_hud(0)
 player.freeze(1)
 -- Unload world-specific Lua state from memory so another world can be loaded cleanly.
 chests={}
 cactus_list={}
 desert_chunks={}
 furnace_positions=nil
 cave_made=0
 menu_ui.generated_seed=nil
 menu_ui.loaded_world=false
 menu_ui.phase=1
 menu_ui.slot=0
 menu_ui.focus=0
 menu_ui.title_focus=1
 menu_ui.w=0
 menu_ui.h=0
 menu_ui.leaving_save=nil
 menu_ui.quit_after_save=nil
 menu_ui.sync_after_load=false
 if mp then mp.disconnected=false end
 refresh_world_labels()
 world_slots_mode(0)
 gui.open("title")
 menu_show_title(1)
 menu_title_highlight()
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
   menu_show_title(0)
   gui.open("title")
  else
   net.leave()
   mp.in_game=false
   return_to_menu()
  end
  return
 end
 if menu_ui.slot>=1 and menu_ui.slot<=6 then
  entity.remove(0)
  entity.remove(19)
  entity.remove(20)
  furnace_pack_globals()
  save.write(0,menu_ui.slot)
  save.write(1,menu_ui.slot)
  menu_ui.leaving_save=1
  menu_show_title(0)
  gui.open("title")
 else
  if menu_ui.quit_after_save then app.quit() else return_to_menu() end
 end
end
