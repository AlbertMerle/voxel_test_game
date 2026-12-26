-- Inventory presentation. World texture imports and block bindings stay independent.
-- Recipe/icon tables are rebuilt by the running code, never trusted from an old save.
function inventory_ui_reset_tables()
inventory_icon_data()
craft_cells = {[1]={0,0,0},[3]={1,0,0},[4]={2,0,0},[2]={0,1,0},[9]={1,1,0},[13]={2,1,0},[10]={0,0,1},[11]={1,0,1},[12]={2,0,1},[5]={0,0,2},[6]={1,0,2},[7]={2,0,2},[8]={0,1,2}}
craft_needs = {[1]={5,1,0,0,8},[2]={5,2,0,0,1},[3]={7,1,0,0,4},[4]={11,1,8,1,4},[9]={1,8,0,0,1},[13]={7,8,0,0,1},[10]={7,6,0,0,3},[11]={7,4,8,2,3},[12]={7,2,8,4,1}}
inv_recipe={0,0,0,0,0,0,0,0,0,0,0,0,0}
inv_out={0,0,0,0,0,0,0,0,0,0,0,0,0}
inv_ui_ver=2
end
function inventory_ui_ensure()
if inv_ui_ver ~= 2 or inv_pixels == nil or inv_colors == nil or inv_colors[107] == nil or inv_pixels[34] == nil or inv_recipe == nil or inv_out == nil or inv_out[13] ~= 33 or craft_cells == nil or craft_cells[1] == nil or craft_needs == nil or craft_needs[12] == nil then
inventory_ui_reset_tables()
return 1
end
return 0
end
function inventory_ui_start()
inventory_ui_reset_tables()
-- These frames are drawn together below the GUI, allowing the baked icon pixels
-- to share a batch. The existing GUI widgets still handle all input and labels.
gui.color("inv_bg",0,0,0,0)
gui.color("inv_sidebar",0,0,0,0)
gui.color("offhand",0,0,0,0)
gui.color("inv_title",0.89,0.93,0.96,1)
gui.color("inv_crafting",0.89,0.93,0.96,1)
gui.show("inv_cursor_h",0)
gui.show("inv_cursor_v",0)
gui.layer("inv_title",2)
gui.layer("inv_crafting",2)
gui.layer("craft_title",2)
gui.layer("craft_hint",2)
gui.layer("craft_empty",2)
gui.layer("furn_title",2)
gui.layer("furn_hint",2)

gui.menu("hotbar_pick",true)
gui.close("hotbar_pick")
end

function hotbar_slot_under_pointer()
local x = mouse.x() - screen.width() / 2
local y = mouse.y()
if y < 10*u or y > 58*u then return 0 end
for s = 1,6 do
local left = (-159 + (s-1)*54)*u
if x >= left and x <= left + 48*u then return s end
end
return 0
end

function close_hotbar_picker()
gui.close("hotbar_pick")
hotbar_picked = false
hotbar_tap_pending = false
end

function update_hotbar_picker()
if gui.is_open("inv") then return false end
local device = input_device()
if gui.is_open("hotbar_pick") then
 if hotbar_tap_pending then
 local slot = hotbar_slot_under_pointer()
 if slot > 0 then select_hotbar(slot) end
 close_hotbar_picker()
 elseif hotbar_picked and not mouse.left_down() then
 close_hotbar_picker()
 elseif mouse.left_pressed() and not hotbar_picked then
 local slot = hotbar_slot_under_pointer()
 if slot > 0 then
 select_hotbar(slot)
 -- Keep the pointer in the menu until the click is released.
 hotbar_picked = true
 end
 end
 return true
end
if hotbar_touch and device == "keyboard" and mouse.left_pressed() and pad_axis("rt") < 0.35 then
 -- On the next tick the free cursor can read the phone's retained tap position.
 hotbar_tap_pending = true
 gui.open("hotbar_pick")
 return true
end
return false
end
active_setting_drag = nil

function drag_setting_slider(slider_name, lo, hi, step, get_fn, set_fn)
if mouse.left_pressed() and gui.hover() == slider_name then active_setting_drag = slider_name end
if active_setting_drag ~= slider_name or not mouse.left_down() then return end
local k = pu or 1
local t = (mouse.x() - (screen.width() / 2 - 120 * k)) / (240 * k)
if t < 0 then t = 0 elseif t > 1 then t = 1 end
local v = lo + math.floor((hi - lo) * t / step + 0.5) * step
if v < lo then v = lo elseif v > hi then v = hi end
if math.abs(v - get_fn()) > step * 0.25 then
set_fn(v)
refresh_pause_settings_labels()
end
end

function update_pause_settings_sliders()
if not pause_open or not pause_settings_open then active_setting_drag = nil return end
if mouse.left_released() or not mouse.left_down() then active_setting_drag = nil end
drag_setting_slider("gscale_slider", 0.50, 1.50, 0.05,
function() return var.get("gscale") end,
function(v)
var.set("gscale", v)
u = fit_ui(screen.width(), screen.height())
relayout()
end)
drag_setting_slider("fov_slider", 50, 105, 1,
function() return var.get("fov") end,
function(v) var.set("fov", v) player.fov(v) end)
drag_setting_slider("lmin_slider", 0.04, 0.50, 0.02,
function() return var.get("lmin") end,
function(v) var.set("lmin", v) light.range(v, var.get("lmax")) end)
drag_setting_slider("lmax_slider", 0.50, 1.50, 0.05,
function() return var.get("lmax") end,
function(v) var.set("lmax", v) light.range(var.get("lmin"), v) end)
end
-- Crafting menu: fixed cell per recipe (column, row) and what each one needs.
-- Rows: 0 basics, 1 building, 2 tools (tools only at a crafting table).
function craft_gate()
if at_table == 1 then
gui.say("craft_title","Crafting Table")
gui.place("craft_title","center",ctx(58,14),134*iu)
else
for n = 5,8 do inv_recipe[n] = 0 end
gui.say("craft_title","Crafting")
gui.place("craft_title","center",ctx(58,8),134*iu)
end
end
function craft_locked(id)
if at_table == 1 then return false end
return id == "rc5" or id == "rc6" or id == "rc7" or id == "rc8"
end
-- Sets cn1,ca1 (first ingredient), cn2,ca2 (second) and cc (how many it makes).
function craft_need(n)
local need = craft_needs[n]
if need ~= nil then
cn1 = need[1] ca1 = need[2] cn2 = need[3] ca2 = need[4] cc = need[5]
return
end
local out = inv_out[n]
cn1 = 7 ca1 = 2 cn2 = 8 ca2 = 2 cc = 1
if out >= 23 then cn1 = 21 ca1 = 3 elseif out >= 17 then cn1 = 1 ca1 = 3 end
if n == 8 then ca1 = 2 ca2 = 1 end
end
function craft_line(item,amount,x,y)
local have = ic(item)
local r = 0.55 local g = 0.86 local b = 0.62
if have < amount then r = 0.95 g = 0.45 b = 0.42 end
ui.text(x,y,tu,r,g,b,1,have .. "/" .. amount .. " " .. item_name(item))
end
function craft_panel(cx,cy)
local mx = mouse.x() local my = mouse.y()
local pick = 0
local cats = {"Basics","Build","Tools"}
local cat_x = {-90,22,134}
for c = 0,2 do
 local bx = cx+cat_x[c+1]*iu
 local by = cy+96*iu
 local active = (craft_category == c)
 local hover_cat = mx >= bx-51*iu and mx <= bx+51*iu and my >= by-14*iu and my <= by+14*iu
 inventory_bevel(bx-51*iu,by-14*iu,102*iu,28*iu,active,hover_cat)
 local label = cats[c+1]
 local cr = active and 0.96 or 0.72
 local cg = active and 0.98 or 0.78
 local cb = active and 1.00 or 0.82
 ui.text(cx+ctx(cat_x[c+1],#label),by-4*tu,tu,cr,cg,cb,1,label)
end
ui.rect(cx-152*iu,cy+74*iu,420*iu,iu,0.22,0.28,0.31,1)
ui.rect(cx+82*iu,cy-106*iu,iu,174*iu,0.24,0.30,0.33,1)
for n = 1,13 do
local cell = craft_cells[n]
if cell[3] == craft_category then
local x = cx+(-106+cell[1]*68)*iu
local y = cy+(28-cell[2]*68)*iu
local over = mx >= x-29*iu and mx <= x+29*iu and my >= y-29*iu and my <= y+29*iu
if over then pick = n end
inventory_bevel(x-29*iu,y-29*iu,58*iu,58*iu,false,over and inv_recipe[n] == 1)
inventory_draw_icon(inv_out[n],x,y,44*iu)
if inv_recipe[n] ~= 1 then ui.rect(x-28*iu,y-28*iu,56*iu,56*iu,0.06,0.08,0.10,0.62) end
end
end
if pick == 0 then
ui.text(cx+ctx(181,14),cy+10*iu,tu,0.56,0.66,0.71,1,"Hover a recipe")
if craft_category == 2 and at_table ~= 1 then
ui.text(cx+ctx(181,12),cy-22*iu,tu,0.85,0.70,0.45,1,"Tools need a")
ui.text(cx+ctx(181,14),cy-36*iu,tu,0.85,0.70,0.45,1,"crafting table")
end
return
end
local out = inv_out[pick]
local px = cx+181*iu
inventory_bevel(px-30*iu,cy+14*iu,60*iu,60*iu,false,false)
inventory_draw_icon(out,px,cy+44*iu,48*iu)
local name = item_name(out)
ui.text(cx+ctx(181,#name),cy-4*iu,tu,0.95,0.97,1,1,name)
craft_need(pick)
ui.text(cx+96*iu,cy-26*iu,tu,0.56,0.66,0.71,1,"Makes " .. cc .. ". Needs:")
craft_line(cn1,ca1,cx+102*iu,cy-44*iu)
if ca2 > 0 then craft_line(cn2,ca2,cx+102*iu,cy-60*iu) end
if pick >= 5 and pick <= 8 and at_table ~= 1 then
ui.text(cx+96*iu,cy-84*iu,tu,0.85,0.70,0.45,1,"Needs a table")
elseif inv_recipe[pick] == 1 then
ui.text(cx+96*iu,cy-84*iu,tu,0.55,0.86,0.62,1,"Click to craft")
else
ui.text(cx+96*iu,cy-84*iu,tu,0.95,0.45,0.42,1,"Missing items")
end
end
-- Left edge that centres n characters of tu-scaled text on c (layout units).
function tx(c,n)
return c*u - n*3*tu
end
function ctx(c,n)
return c*iu - n*3*tu
end
-- Item name in a boxed label next to the pointer, at twice the text size.
function inventory_label(label,x,y)
local s = 2*tu
local w = #label*6*s
local h = 10*s
x = x + 14*u
y = y + 10*u
if x + w + 6*tu > screen.width() then x = screen.width() - w - 6*tu end
if y + h + 6*tu > screen.height() then y = screen.height() - h - 6*tu end
ui.rect(x-4*tu,y-4*tu,w+8*tu,h+6*tu,0.02,0.03,0.04,0.92)
ui.rect(x-3*tu,y-3*tu,w+6*tu,h+4*tu,0.10,0.14,0.18,0.96)
ui.rect(x-3*tu,y+h,w+6*tu,tu,0.56,0.79,0.66,1)
ui.text(x+s/2,y-s/2,s,0,0,0,0.8,label)
ui.text(x,y,s,1,1,1,1,label)
end
function inventory_has_icon(item)
if inv_pixels == nil then return 0 end
if inv_pixels[item] ~= nil then return 1 end
return 0
end
function inventory_bevel(x,y,w,h,selected,hover)
local r = 0.10 local g = 0.13 local b = 0.16
if hover then r = 0.17 g = 0.22 b = 0.26 end
ui.rect(x,y,w,h,0.035,0.05,0.065,0.97)
ui.rect(x+u,y+u,w-2*u,h-2*u,r,g,b,1)
ui.rect(x+u,y+h-2*u,w-2*u,u,0.24,0.29,0.32,1)
if selected then
ui.rect(x,y,w,2*u,0.56,0.79,0.66,1)
ui.rect(x,y+h-2*u,w,2*u,0.56,0.79,0.66,1)
ui.rect(x,y,2*u,h,0.56,0.79,0.66,1)
ui.rect(x+w-2*u,y,2*u,h,0.56,0.79,0.66,1)
end
end
function inventory_draw_icon(item,x,y,size)
if inv_pixels == nil or inv_colors == nil then return end
local pixels = inv_pixels[item]
if pixels == nil then return end
local k = size / 20
x = x - size/2 y = y - size/2
for i = 1,#pixels,5 do
local color = inv_colors[pixels[i+4]]
if color ~= nil then ui.rect(x+pixels[i]*k,y+pixels[i+1]*k,pixels[i+2]*k,pixels[i+3]*k,color[1],color[2],color[3],1) end
end
end
function draw()
if menu_ui == nil or menu_ui.phase ~= 4 or inv_pixels == nil then return end
local cx = screen.width()/2
local cy = screen.height()/2
local open = gui.is_open("inv")
local picking = gui.is_open("hotbar_pick") and not hotbar_tap_pending
local hover = gui.hover()
local hovered_slot = open and slot_under_pointer() or 0
local hovered_hotbar = picking and hotbar_slot_under_pointer() or 0
-- HUD slots use the same icon assets as the inventory, including carried items.
inventory_bevel(cx-227*u,10*u,48*u,48*u,false,false)
inventory_draw_icon(var.get("off_i"),cx-203*u,34*u,32*u)
for s = 1,6 do
local x = cx+(-135+(s-1)*54)*u
inventory_bevel(x-24*u,10*u,48*u,48*u,s==sel,s==hovered_hotbar)
inventory_draw_icon(sg(0,s),x,34*u,32*u)
end
if not open then return end
ui.rect(cx-280*iu+4*iu,cy-164*iu,560*iu,320*iu,0.015,0.022,0.03,0.45)
ui.rect(cx-280*iu,cy-160*iu,560*iu,320*iu,0.09,0.12,0.15,0.99)
ui.rect(cx-279*iu,cy-159*iu,558*iu,318*iu,0.12,0.16,0.19,1)
ui.rect(cx-279*iu,cy-159*iu,115*iu,318*iu,0.075,0.10,0.13,1)
ui.rect(cx-164*iu,cy-159*iu,iu,318*iu,0.24,0.30,0.33,1)
ui.rect(cx-164*iu,cy-112*iu,443*iu,iu,0.20,0.25,0.28,1)
if inv_tab == 0 then
ui.text(cx+ctx(58,9),cy+130*iu,tu,0.90,0.94,0.96,1,"Inventory")
ui.text(cx+ctx(58,28),cy+114*iu,tu,0.56,0.66,0.71,1,"Click or drag to move stacks")
for s = 7,21 do
local col = (s-7)%5
local row = math.floor((s-7)/5)
local x = cx+(-90+col*74)*iu
local y = cy+(74-row*72)*iu
inventory_bevel(x-32*iu,y-32*iu,64*iu,64*iu,false,hovered_slot==s)
inventory_draw_icon(sg(0,s),x,y,50*iu)
end
elseif inv_tab == 1 then
craft_panel(cx,cy)
elseif inv_tab == 3 then
inventory_bevel(cx-60*iu,cy+14*iu,60*iu,60*iu,false,hover=="fb_ore")
inventory_bevel(cx+116*iu,cy+14*iu,60*iu,60*iu,false,hover=="fb_out")
inventory_bevel(cx-60*iu,cy-54*iu,60*iu,60*iu,false,hover=="fb_f1")
local cur_f = var.get("cur_f")
local in_item = (cur_f > 0 and fget(cur_f,5) % 2 == 1) and 27 or 13
inventory_draw_icon(in_item,cx-30*iu,cy+44*iu,44*iu)
end
local leave_hover = hover == "leave_save_btn"
local lr = leave_hover and 0.45 or 0.30
local lg = leave_hover and 0.19 or 0.13
local lb = leave_hover and 0.19 or 0.14
ui.rect(cx-62*iu,cy-149*iu,240*iu,30*iu,0.035,0.05,0.065,0.97)
ui.rect(cx-61*iu,cy-148*iu,238*iu,28*iu,lr,lg,lb,1)
ui.rect(cx-61*iu,cy-121*iu,238*iu,iu,0.58,0.32,0.32,1)
if held_item > 0 then
inventory_draw_icon(held_item,mouse.x(),mouse.y(),42*iu)
inventory_label(item_name(held_item),mouse.x()+6*u,mouse.y())
elseif hovered_slot > 0 and sg(1,hovered_slot) > 0 then
inventory_label(item_name(sg(0,hovered_slot)),mouse.x(),mouse.y())
end
end
