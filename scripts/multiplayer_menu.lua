function mp_build_menu()
 gui.menu("mp_list",1)
 gui.panel("mp_panel","center",0,0,1,1)
 gui.color("mp_panel",0.08,0.10,0.12,0.92)
 gui.text("mp_title","center",0,0,2,"Multiplayer")
 gui.color("mp_title",0.98,0.92,0.72,1)
 gui.text("mp_empty","center",0,0,1,"No saved servers")
 gui.color("mp_empty",0.65,0.70,0.74,1)
 gui.button("mp_official","center",0,0,1,1,"Join Official Server","mp_official")
 gui.button("mp_row1","center",0,0,1,1,"","mp_pick1")
 gui.button("mp_row2","center",0,0,1,1,"","mp_pick2")
 gui.button("mp_row3","center",0,0,1,1,"","mp_pick3")
 gui.button("mp_row4","center",0,0,1,1,"","mp_pick4")
 gui.button("mp_row5","center",0,0,1,1,"","mp_pick5")
 gui.button("mp_prev","center",0,0,1,1,"Previous","mp_prev")
 gui.button("mp_next","center",0,0,1,1,"Next","mp_next")
 gui.text("mp_status","center",0,0,1,"")
 gui.color("mp_status",0.94,0.80,0.59,1)
 gui.button("mp_add","center",0,0,1,1,"Add Server","mp_add")
 gui.button("mp_join","center",0,0,1,1,"Join","mp_join")
 gui.button("mp_delete","center",0,0,1,1,"Delete","mp_delete")
 gui.button("mp_back","center",0,0,1,1,"Back","mp_back")
 gui.color("mp_official",0.30,0.44,0.28,1)
 gui.color("mp_row1",0.22,0.25,0.21,1)
 gui.color("mp_row2",0.22,0.25,0.21,1)
 gui.color("mp_row3",0.22,0.25,0.21,1)
 gui.color("mp_row4",0.22,0.25,0.21,1)
 gui.color("mp_row5",0.22,0.25,0.21,1)
 gui.color("mp_prev",0.18,0.21,0.18,1)
 gui.color("mp_next",0.18,0.21,0.18,1)
 gui.color("mp_add",0.26,0.34,0.26,1)
 gui.color("mp_join",0.30,0.42,0.28,1)
 gui.color("mp_delete",0.38,0.22,0.20,1)
 gui.color("mp_back",0.18,0.20,0.22,1)
 gui.close("mp_list")

 gui.menu("mp_add_server",1)
 gui.panel("mp_add_panel","center",0,0,1,1)
 gui.color("mp_add_panel",0.08,0.10,0.12,0.92)
 gui.text("mp_add_title","center",0,0,2,"Add Server")
 gui.color("mp_add_title",0.98,0.92,0.72,1)
 gui.text("mp_prompt","center",0,0,1,"Server IP address or hostname")
 gui.textbox("mp_address","center",0,0,1,1,"mp_connect")
 gui.color("mp_address",0.06,0.07,0.08,1)
 gui.text("mp_add_status","center",0,0,1,"")
 gui.color("mp_add_status",0.94,0.80,0.59,1)
 gui.button("mp_connect","center",0,0,1,1,"Connect","mp_connect")
 gui.button("mp_add_back","center",0,0,1,1,"Back","mp_list_back")
 gui.color("mp_connect",0.30,0.42,0.28,1)
 gui.color("mp_add_back",0.18,0.20,0.22,1)
 gui.close("mp_add_server")

 gui.menu("mp_connection",1)
 gui.panel("mp_wait_panel","center",0,0,1,1)
 gui.color("mp_wait_panel",0.08,0.10,0.12,0.92)
 gui.text("mp_wait_title","center",0,0,2,"Connecting...")
 gui.color("mp_wait_title",0.98,0.92,0.72,1)
 gui.text("mp_wait_address","center",0,0,1,"")
 gui.button("mp_cancel","center",0,0,1,1,"Cancel","mp_list_back")
 gui.color("mp_cancel",0.18,0.20,0.22,1)
 gui.close("mp_connection")

 gui.hud()
 gui.text("mp_world_status","top_left",12,-32,1,"")
 gui.color("mp_world_status",0.94,0.80,0.59,1)
 gui.show("mp_world_status",0)
 for i=1,16 do mp_tag_init(i) end
end

function mp_tag_init(i)
 if i==1 then gui.text("mp_tag_1","bottom_left",0,0,1,"") gui.color("mp_tag_1",1,1,1,0.95) gui.show("mp_tag_1",0)
 elseif i==2 then gui.text("mp_tag_2","bottom_left",0,0,1,"") gui.color("mp_tag_2",1,1,1,0.95) gui.show("mp_tag_2",0)
 elseif i==3 then gui.text("mp_tag_3","bottom_left",0,0,1,"") gui.color("mp_tag_3",1,1,1,0.95) gui.show("mp_tag_3",0)
 elseif i==4 then gui.text("mp_tag_4","bottom_left",0,0,1,"") gui.color("mp_tag_4",1,1,1,0.95) gui.show("mp_tag_4",0)
 elseif i==5 then gui.text("mp_tag_5","bottom_left",0,0,1,"") gui.color("mp_tag_5",1,1,1,0.95) gui.show("mp_tag_5",0)
 elseif i==6 then gui.text("mp_tag_6","bottom_left",0,0,1,"") gui.color("mp_tag_6",1,1,1,0.95) gui.show("mp_tag_6",0)
 elseif i==7 then gui.text("mp_tag_7","bottom_left",0,0,1,"") gui.color("mp_tag_7",1,1,1,0.95) gui.show("mp_tag_7",0)
 elseif i==8 then gui.text("mp_tag_8","bottom_left",0,0,1,"") gui.color("mp_tag_8",1,1,1,0.95) gui.show("mp_tag_8",0)
 elseif i==9 then gui.text("mp_tag_9","bottom_left",0,0,1,"") gui.color("mp_tag_9",1,1,1,0.95) gui.show("mp_tag_9",0)
 elseif i==10 then gui.text("mp_tag_10","bottom_left",0,0,1,"") gui.color("mp_tag_10",1,1,1,0.95) gui.show("mp_tag_10",0)
 elseif i==11 then gui.text("mp_tag_11","bottom_left",0,0,1,"") gui.color("mp_tag_11",1,1,1,0.95) gui.show("mp_tag_11",0)
 elseif i==12 then gui.text("mp_tag_12","bottom_left",0,0,1,"") gui.color("mp_tag_12",1,1,1,0.95) gui.show("mp_tag_12",0)
 elseif i==13 then gui.text("mp_tag_13","bottom_left",0,0,1,"") gui.color("mp_tag_13",1,1,1,0.95) gui.show("mp_tag_13",0)
 elseif i==14 then gui.text("mp_tag_14","bottom_left",0,0,1,"") gui.color("mp_tag_14",1,1,1,0.95) gui.show("mp_tag_14",0)
 elseif i==15 then gui.text("mp_tag_15","bottom_left",0,0,1,"") gui.color("mp_tag_15",1,1,1,0.95) gui.show("mp_tag_15",0)
 elseif i==16 then gui.text("mp_tag_16","bottom_left",0,0,1,"") gui.color("mp_tag_16",1,1,1,0.95) gui.show("mp_tag_16",0)
 end
end

function mp_tag_show(i,uname,slot,range)
 local ox=-math.floor(#uname*4)
 local vis=uname~="" and 1 or 0
 if i==1 then gui.say("mp_tag_1",uname) gui.place("mp_tag_1","bottom_left",ox,0) gui.follow("mp_tag_1",slot,2.2,range) gui.show("mp_tag_1",vis)
 elseif i==2 then gui.say("mp_tag_2",uname) gui.place("mp_tag_2","bottom_left",ox,0) gui.follow("mp_tag_2",slot,2.2,range) gui.show("mp_tag_2",vis)
 elseif i==3 then gui.say("mp_tag_3",uname) gui.place("mp_tag_3","bottom_left",ox,0) gui.follow("mp_tag_3",slot,2.2,range) gui.show("mp_tag_3",vis)
 elseif i==4 then gui.say("mp_tag_4",uname) gui.place("mp_tag_4","bottom_left",ox,0) gui.follow("mp_tag_4",slot,2.2,range) gui.show("mp_tag_4",vis)
 elseif i==5 then gui.say("mp_tag_5",uname) gui.place("mp_tag_5","bottom_left",ox,0) gui.follow("mp_tag_5",slot,2.2,range) gui.show("mp_tag_5",vis)
 elseif i==6 then gui.say("mp_tag_6",uname) gui.place("mp_tag_6","bottom_left",ox,0) gui.follow("mp_tag_6",slot,2.2,range) gui.show("mp_tag_6",vis)
 elseif i==7 then gui.say("mp_tag_7",uname) gui.place("mp_tag_7","bottom_left",ox,0) gui.follow("mp_tag_7",slot,2.2,range) gui.show("mp_tag_7",vis)
 elseif i==8 then gui.say("mp_tag_8",uname) gui.place("mp_tag_8","bottom_left",ox,0) gui.follow("mp_tag_8",slot,2.2,range) gui.show("mp_tag_8",vis)
 elseif i==9 then gui.say("mp_tag_9",uname) gui.place("mp_tag_9","bottom_left",ox,0) gui.follow("mp_tag_9",slot,2.2,range) gui.show("mp_tag_9",vis)
 elseif i==10 then gui.say("mp_tag_10",uname) gui.place("mp_tag_10","bottom_left",ox,0) gui.follow("mp_tag_10",slot,2.2,range) gui.show("mp_tag_10",vis)
 elseif i==11 then gui.say("mp_tag_11",uname) gui.place("mp_tag_11","bottom_left",ox,0) gui.follow("mp_tag_11",slot,2.2,range) gui.show("mp_tag_11",vis)
 elseif i==12 then gui.say("mp_tag_12",uname) gui.place("mp_tag_12","bottom_left",ox,0) gui.follow("mp_tag_12",slot,2.2,range) gui.show("mp_tag_12",vis)
 elseif i==13 then gui.say("mp_tag_13",uname) gui.place("mp_tag_13","bottom_left",ox,0) gui.follow("mp_tag_13",slot,2.2,range) gui.show("mp_tag_13",vis)
 elseif i==14 then gui.say("mp_tag_14",uname) gui.place("mp_tag_14","bottom_left",ox,0) gui.follow("mp_tag_14",slot,2.2,range) gui.show("mp_tag_14",vis)
 elseif i==15 then gui.say("mp_tag_15",uname) gui.place("mp_tag_15","bottom_left",ox,0) gui.follow("mp_tag_15",slot,2.2,range) gui.show("mp_tag_15",vis)
 elseif i==16 then gui.say("mp_tag_16",uname) gui.place("mp_tag_16","bottom_left",ox,0) gui.follow("mp_tag_16",slot,2.2,range) gui.show("mp_tag_16",vis)
 end
end

function mp_tag_hide(i)
 if i==1 then gui.unfollow("mp_tag_1") gui.show("mp_tag_1",0)
 elseif i==2 then gui.unfollow("mp_tag_2") gui.show("mp_tag_2",0)
 elseif i==3 then gui.unfollow("mp_tag_3") gui.show("mp_tag_3",0)
 elseif i==4 then gui.unfollow("mp_tag_4") gui.show("mp_tag_4",0)
 elseif i==5 then gui.unfollow("mp_tag_5") gui.show("mp_tag_5",0)
 elseif i==6 then gui.unfollow("mp_tag_6") gui.show("mp_tag_6",0)
 elseif i==7 then gui.unfollow("mp_tag_7") gui.show("mp_tag_7",0)
 elseif i==8 then gui.unfollow("mp_tag_8") gui.show("mp_tag_8",0)
 elseif i==9 then gui.unfollow("mp_tag_9") gui.show("mp_tag_9",0)
 elseif i==10 then gui.unfollow("mp_tag_10") gui.show("mp_tag_10",0)
 elseif i==11 then gui.unfollow("mp_tag_11") gui.show("mp_tag_11",0)
 elseif i==12 then gui.unfollow("mp_tag_12") gui.show("mp_tag_12",0)
 elseif i==13 then gui.unfollow("mp_tag_13") gui.show("mp_tag_13",0)
 elseif i==14 then gui.unfollow("mp_tag_14") gui.show("mp_tag_14",0)
 elseif i==15 then gui.unfollow("mp_tag_15") gui.show("mp_tag_15",0)
 elseif i==16 then gui.unfollow("mp_tag_16") gui.show("mp_tag_16",0)
 end
end

function mp_layout(k)
 mp.k=k
 gui.place("mp_panel","center",0,0) gui.size("mp_panel",436*k,396*k)
 gui.place("mp_title","center",-66*k,166*k) gui.text_scale("mp_title",2*k)
 gui.place("mp_official","center",0,128*k) gui.size("mp_official",396*k,34*k) gui.text_scale("mp_official",k)
 gui.place("mp_empty","center",-48*k,16*k) gui.text_scale("mp_empty",k)
 gui.place("mp_row1","center",0,84*k) gui.size("mp_row1",396*k,28*k) gui.text_scale("mp_row1",k)
 gui.place("mp_row2","center",0,50*k) gui.size("mp_row2",396*k,28*k) gui.text_scale("mp_row2",k)
 gui.place("mp_row3","center",0,16*k) gui.size("mp_row3",396*k,28*k) gui.text_scale("mp_row3",k)
 gui.place("mp_row4","center",0,-18*k) gui.size("mp_row4",396*k,28*k) gui.text_scale("mp_row4",k)
 gui.place("mp_row5","center",0,-52*k) gui.size("mp_row5",396*k,28*k) gui.text_scale("mp_row5",k)
 gui.place("mp_prev","center",-102*k,-86*k) gui.size("mp_prev",192*k,26*k) gui.text_scale("mp_prev",k)
 gui.place("mp_next","center",102*k,-86*k) gui.size("mp_next",192*k,26*k) gui.text_scale("mp_next",k)
 gui.place("mp_status","center",-180*k,-112*k) gui.text_scale("mp_status",k)
 gui.place("mp_add","center",-135*k,-138*k) gui.size("mp_add",126*k,30*k) gui.text_scale("mp_add",k)
 gui.place("mp_join","center",0,-138*k) gui.size("mp_join",126*k,30*k) gui.text_scale("mp_join",k)
 gui.place("mp_delete","center",135*k,-138*k) gui.size("mp_delete",126*k,30*k) gui.text_scale("mp_delete",k)
 gui.place("mp_back","center",0,-176*k) gui.size("mp_back",140*k,28*k) gui.text_scale("mp_back",k)

 gui.place("mp_add_panel","center",0,0) gui.size("mp_add_panel",436*k,240*k)
 gui.place("mp_add_title","center",-60*k,82*k) gui.text_scale("mp_add_title",2*k)
 gui.place("mp_prompt","center",-87*k,44*k) gui.text_scale("mp_prompt",k)
 gui.place("mp_address","center",0,12*k) gui.size("mp_address",396*k,34*k) gui.text_scale("mp_address",k)
 gui.place("mp_add_status","center",-150*k,-24*k) gui.text_scale("mp_add_status",k)
 gui.place("mp_connect","center",-76*k,-66*k) gui.size("mp_connect",140*k,32*k) gui.text_scale("mp_connect",k)
 gui.place("mp_add_back","center",76*k,-66*k) gui.size("mp_add_back",140*k,32*k) gui.text_scale("mp_add_back",k)

 gui.place("mp_wait_panel","center",0,0) gui.size("mp_wait_panel",400*k,170*k)
 gui.place("mp_wait_title","center",-78*k,46*k) gui.text_scale("mp_wait_title",2*k)
 gui.place("mp_wait_address","center",-80*k,8*k) gui.text_scale("mp_wait_address",k)
 gui.place("mp_cancel","center",0,-40*k) gui.size("mp_cancel",140*k,32*k) gui.text_scale("mp_cancel",k)
 mp.row_chars=math.max(10,math.floor(396*k/12)-3)
 if gui.is_open("mp_list") then mp_refresh() end
end

function mp_row_text(index)
 local address=mp_servers[index]
 if not address then return "" end
 if #address>mp.row_chars then
  address=string.sub(address,1,mp.row_chars-8) .. "..." .. string.sub(address,-5)
 end
 if mp.selected==index then return "> " .. address end
 return address
end

function mp_refresh()
 local first=(mp.page-1)*5
 gui.say("mp_row1",mp_row_text(first+1))
 gui.say("mp_row2",mp_row_text(first+2))
 gui.say("mp_row3",mp_row_text(first+3))
 gui.say("mp_row4",mp_row_text(first+4))
 gui.say("mp_row5",mp_row_text(first+5))
 local count=#mp_servers
 gui.show("mp_row1",count>=first+1)
 gui.show("mp_row2",count>=first+2)
 gui.show("mp_row3",count>=first+3)
 gui.show("mp_row4",count>=first+4)
 gui.show("mp_row5",count>=first+5)
 gui.show("mp_empty",count==0)
 gui.show("mp_prev",mp.page>1)
 gui.show("mp_next",count>first+5)
 gui.show("mp_join",mp.selected>0)
 gui.show("mp_delete",mp.selected>0)
end

function on_multiplayer()
 if menu_ui.phase~=1 then return end
 menu_show_title(0)
 menu_ui.phase=5
 gui.navigate(1)
 gui.open("mp_list")
 mp_refresh()
end

function on_mp_back()
 gui.close("mp_list")
 gui.navigate(0)
 menu_show_title(1)
 menu_ui.phase=1
end

function mp_pick(row)
 local index=(mp.page-1)*5+row
 if mp_servers[index] then
  mp.selected=index
  mp_refresh()
 end
end

function on_mp_pick1() mp_pick(1) end
function on_mp_pick2() mp_pick(2) end
function on_mp_pick3() mp_pick(3) end
function on_mp_pick4() mp_pick(4) end
function on_mp_pick5() mp_pick(5) end

function on_mp_prev()
 mp.page=mp.page-1
 mp.selected=0
 mp_refresh()
end

function on_mp_next()
 mp.page=mp.page+1
 mp.selected=0
 mp_refresh()
end

function on_mp_add()
 gui.close("mp_list")
 gui.clear("mp_address")
 gui.say("mp_add_status","")
 gui.open("mp_add_server")
end

function on_mp_list_back()
 if mp.connecting then net.leave() mp.connecting=false end
 gui.close("mp_add_server")
 gui.close("mp_connection")
 gui.open("mp_list")
 mp_refresh()
end

function mp_save_servers()
 config.set("save.tables",1)
 save.write(0,14)
 mp.save_pending=true
end

function on_mp_delete()
 if mp.selected==0 or mp.save_pending then return end
 table.remove(mp_servers,mp.selected)
 mp.selected=0
 mp.page=math.min(mp.page,math.max(1,math.ceil(#mp_servers/5)))
 gui.say("mp_status","")
 mp_refresh()
 mp_save_servers()
end

function on_mp_connect()
 if mp.connecting or mp.save_pending then return end
 local address=gui.value("mp_address")
 while string.sub(address,1,1)==" " do address=string.sub(address,2) end
 while string.sub(address,-1)==" " do address=string.sub(address,1,-2) end
 if address=="" or string.find(address," ") then
  gui.say("mp_add_status","Enter a server address.")
  return
 end

 local index=0
 for i,saved in ipairs(mp_servers) do
  if string.lower(saved)==string.lower(address) then index=i break end
 end
 if index==0 then
  if #mp_servers>=100 then
   gui.say("mp_add_status","Delete a saved server to make room.")
   return
  end
  index=#mp_servers+1
  mp_servers[index]=address
  mp_save_servers()
 elseif mp.unsaved then
  mp_save_servers()
 end
 mp.selected=index
 mp.page=math.ceil(index/5)
 mp_connect(mp_servers[index])
end

function on_mp_official()
 if mp.connecting then return end
 mp_connect("198.245.59.3")
end

function on_mp_join()
 if mp.selected==0 or mp.connecting then return end
 mp_connect(mp_servers[mp.selected])
end

function mp_connect(address)
 net.leave()
 mp.address=address
 mp.guest_retry=false
 mp.connecting=true
 gui.say("mp_status","")
 gui.close("mp_list")
 gui.close("mp_add_server")
 gui.say("mp_wait_address",address)
 gui.open("mp_connection")
 net.connect(address)
end

function mp_error_text(code)
 if code==3 then return "No server answered at that address." end
 if code==4 then return "The server refused the connection." end
 if code==6 then return "Connection lost." end
 if code==7 then return "You were kicked from the server." end
 if code==8 then return "This server runs a different game." end
 if code==9 then return "The server rejected the player name." end
 if code==10 then return "The server is full." end
 if code==11 then return "Enter a valid server address." end
 if code==12 then return "The server stopped." end
 return "Could not connect to the server."
end

function mp_menu_tick()
 if mp.save_pending then
  mp.save_pending=false
  mp.unsaved=save.ok()==0
  config.set("save.tables",0)
  if mp.unsaved then gui.say("mp_status","Could not save the server list.") end
 end
 if not mp.connecting then return end
 local state=net.state()
 if state==3 then
  local code=net.error()
  -- Direct servers require a name even when the player hasn't signed in.
  if code==9 and not mp.guest_retry then
   mp.guest_retry=true
   net.name("Guest-" .. irand(100000,999999) .. "-" .. irand(100000,999999))
   net.connect(mp.address)
   return
  end
  on_mp_list_back()
  local message=mp_error_text(code)
  if mp.unsaved then message=message .. " List unsaved." end
  gui.say("mp_status",message)
 elseif state==2 then
  mp.connecting=false
  mp.in_game=true
  mp.disconnected=false
  mp.tod_synced=false
  mp.tod_net_t=0
  gui.show("mp_world_status",0)
  gui.navigate(0)
  gui.close("mp_connection")
  gui.close("title")
  menu_ui.phase=4
  -- Seed used when creating a room. Pinecone restores the server's terrain for returning rooms.
  menu_ui.seed=48271
  boot_world()
  player.freeze(0)
  net.own(0,-1)
  net.on(0,"chicken_hit")
  net.on(1,"chicken_drop")
  net.on(2,"mp_torch")
  net.on(3,"mp_door")
  net.on(4,"pig_hit")
  net.on(5,"pig_drop")
  if mp.unsaved then
   gui.say("mp_world_status","Could not save the server list.")
   gui.show("mp_world_status",1)
  end
 end
end

function mp_server_slot(address)
 local s=string.lower(address or "")
 local chars="0123456789abcdefghijklmnopqrstuvwxyz.:-"
 local h=0
 for i=1,#s do
  local p=string.find(chars,string.sub(s,i,i),1,true)
  h=(h*31+(p or 1))%997
 end
 return 7+(h%7)
end

function mp_world_host()
 return not mp.in_game or (net.state()==2 and net.me()==net.host_seat())
end

function mp_update_world()
 if net.state()~=2 then
  if not mp.disconnected then
   mp.disconnected=true
   gui.say("mp_world_status",mp_error_text(net.error()))
   gui.show("mp_world_status",1)
   player.freeze(1)
   gui.close("inv")
   close_hotbar_picker()
   for seat in pairs(mp.remotes) do entity.remove(64+seat) end
   for i=1,16 do mp_tag_hide(i) end
   mp.remotes={}
   mp.tags={}
   if mp.address then save.write(0,mp_server_slot(mp.address)) end
   net.leave()
  end
  return false
 end
 local own_seat=net.me()
 local tag_range=(menu_ui.lod_tier==3) and 80 or 64
 mp.tags=mp.tags or {}
 local tag_idx=0
 for seat=0,63 do
  local slot=64+seat
  if seat~=own_seat and net.has(seat,0)==1 then
   local respawned=false
   if not mp.remotes[seat] or entity.alive(slot)~=1 then
    entity.spawn(slot,0,-10000,0,1,1.5,0.5,1,1,1)
    entity.model(slot,0)
    entity.solid(slot,0)
    mp.remotes[seat]=true
    respawned=true
   end
   if net.entity(seat,0)~=slot then net.bind(seat,0,slot) end
   if tag_idx<16 then
    tag_idx=tag_idx+1
    local uname=net.username(seat)
    local cur=mp.tags[tag_idx]
    if respawned or not cur or cur.seat~=seat or cur.name~=uname or cur.range~=tag_range then
     mp.tags[tag_idx]={seat=seat,name=uname,range=tag_range}
     mp_tag_show(tag_idx,uname,slot,tag_range)
    end
   end
  elseif mp.remotes[seat] then
   entity.remove(slot)
   mp.remotes[seat]=nil
  end
 end
 for i=tag_idx+1,16 do
  if mp.tags[i] then
   mp.tags[i]=nil
   mp_tag_hide(i)
  end
 end
 for i, torch in pairs(mp.torches) do
  if voxel.get(torch.x,torch.y,torch.z)~=22 then
   particle.clear(i)
   mp.torches[i]=nil
  end
 end
 if mp_world_host() then
  mp.tod_net_t=(mp.tod_net_t or 0)+0.016
  if not mp.tod_synced or mp.tod_net_t>=1.0 then
   mp.tod_synced=true
   mp.tod_net_t=0
   net.set(2,var.get("tod")+1)
  end
 else
  local sv=net.get(2)
  if sv>=1 then
   local host_tod=sv-1
   local diff=math.abs(var.get("tod")-host_tod)
   if diff>12 then diff=24-diff end
   if not mp.tod_synced or diff>0.25 then
    var.set("tod",host_tod)
    sky.hour(host_tod)
    cloud_clock=host_tod*25
    mp.tod_synced=true
   end
  end
 end
 return true
end

function on_mp_torch()
 if net.state()~=2 or event.who()==net.me() then return end
 local x=event.x() local y=event.y() local z=event.z()
 if voxel.get(x,y,z)==22 then light_torch_at(x,y,z) end
end

function on_mp_door()
 if net.state()~=2 or event.who()==net.me() then return end
 local x=event.x() local y=event.y() local z=event.z()
 local id=voxel.get(x,y,z)
 if id>=40 and id<=43 then block.anim(x,y,z,voxel.state(x,y,z),0) end
end
