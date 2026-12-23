-- Chests: 21-slot inventory-sized storage, open/close lid animation + sounds.

chests = {}
chest_cur = nil
chest_page = 1
chest_saved_i = {}
chest_saved_n = {}
chest_ui_built = 0

function chest_key(x, y, z)
    return x .. "," .. y .. "," .. z
end

function chest_reset()
    chests = {}
    chest_cur = nil
    chest_page = 1
    chest_saved_i = {}
    chest_saved_n = {}
end

function chest_ui_start()
    if chest_ui_built == 1 then return end
    chest_ui_built = 1
    gui.text("chest_header", "center", -16, 128, 1, "Chest (1/2)")
    gui.color("chest_header", 0.96, 0.90, 0.68, 1)
    gui.layer("chest_header", 2)
    gui.button("chest_page_btn", "center", 176, 128, 84, 22, "Page 1/2", "chest_page")
    gui.color("chest_page_btn", 0.22, 0.30, 0.36, 1)
    gui.layer("chest_page_btn", 2)
    gui.show("chest_header", 0)
    gui.show("chest_page_btn", 0)
end

function chest_relayout()
    if chest_ui_built == 0 then return end
    gui.place("chest_header", "center", -16 * iu, 126 * iu)
    gui.text_scale("chest_header", tu)
    gui.place("chest_page_btn", "center", 174 * iu, 128 * iu)
    gui.size("chest_page_btn", 84 * iu, 22 * iu)
    gui.text_scale("chest_page_btn", math.max(0.75, tu * 0.85))
end

function chest_get_or_create(x, y, z)
    local k = chest_key(x, y, z)
    local c = chests[k]
    if c == nil then
        local items = {}
        local counts = {}
        for i = 1, 21 do
            items[i] = 0
            counts[i] = 0
        end
        c = {x = x, y = y, z = z, key = k, items = items, counts = counts}
        chests[k] = c
    end
    return c
end

function chest_slot_index(s)
    if s < 7 or s > 21 then return 0 end
    if chest_page == 1 then
        return s - 6
    end
    local cs = s + 9
    if cs <= 21 then return cs end
    return 0
end

function chest_sync_to_ui()
    if chest_cur == nil then return end
    for s = 7, 21 do
        local cs = chest_slot_index(s)
        if cs > 0 then
            sw_raw(0, s, chest_cur.items[cs])
            sw_raw(1, s, chest_cur.counts[cs])
        else
            sw_raw(0, s, 0)
            sw_raw(1, s, 0)
        end
    end
    if chest_ui_built == 1 then
        gui.say("chest_header", "Chest (" .. chest_page .. "/2)")
        gui.say("chest_page_btn", chest_page == 1 and "Page 2 >" or "< Page 1")
    end
end

function chest_write_slot(k, s, v)
    if inv_tab ~= 4 or chest_cur == nil then return end
    local cs = chest_slot_index(s)
    if cs <= 0 then return end
    if k == 0 then
        chest_cur.items[cs] = v
    else
        chest_cur.counts[cs] = v
    end
end

function open_chest(x, y, z)
    if held_item > 0 then cancel_drag() end
    drag_release_pending = 0
    if chest_cur ~= nil then
        close_chest(true)
    end
    for s = 7, 21 do
        chest_saved_i[s] = sg(0, s)
        chest_saved_n[s] = sg(1, s)
    end
    chest_cur = chest_get_or_create(x, y, z)
    chest_page = 1
    inv_tab = 4
    chest_sync_to_ui()
    gui.open("inv")
    block.anim(x, y, z, 1, 0)
    play_sfx(14, 0.82, 0, 1.0)
    ra()
end

function close_chest(silent)
    if chest_cur == nil then return end
    if held_item > 0 then
        cancel_drag()
    end
    local cx = chest_cur.x
    local cy = chest_cur.y
    local cz = chest_cur.z
    for s = 7, 21 do
        sw_raw(0, s, chest_saved_i[s] or 0)
        sw_raw(1, s, chest_saved_n[s] or 0)
    end
    chest_cur = nil
    if inv_tab == 4 then inv_tab = 0 end
    if voxel.get(cx, cy, cz) == 16 then
        block.anim(cx, cy, cz, 0, 0)
    end
    if not silent then
        play_sfx(13, 0.70, 0, 1.18)
    end
    ra()
end

function chest_remove(x, y, z)
    local k = chest_key(x, y, z)
    if chest_cur ~= nil and chest_cur.key == k then
        close_chest(false)
    end
    local c = chests[k]
    if c ~= nil then
        for i = 1, 21 do
            if c.items[i] > 0 and c.counts[i] > 0 then
                add_item(c.items[i], c.counts[i])
            end
        end
        chests[k] = nil
    end
end

function on_chest_page()
    if inv_tab ~= 4 or chest_cur == nil then return end
    if held_item > 0 then cancel_drag() end
    drag_release_pending = 0
    chest_page = (chest_page == 1) and 2 or 1
    chest_sync_to_ui()
    ra()
end
