chat_open = 0
chat_built = 0
chat_lines = {}
CHAT_MAX = 6

function chat_show(on)
    if chat_built == 0 then return end
    gui.show("chat_bg", on)
    gui.show("chat_title", on)
    gui.show("chat_l1", on)
    gui.show("chat_l2", on)
    gui.show("chat_l3", on)
    gui.show("chat_l4", on)
    gui.show("chat_l5", on)
    gui.show("chat_l6", on)
    gui.show("chat_box", on)
    gui.show("chat_close", on)
end

function chat_line_at(i)
    local idx = #chat_lines - CHAT_MAX + i
    if idx >= 1 and idx <= #chat_lines then
        return chat_lines[idx]
    end
    return ""
end

function chat_refresh()
    if chat_built == 0 then return end
    gui.say("chat_l1", chat_line_at(1))
    gui.say("chat_l2", chat_line_at(2))
    gui.say("chat_l3", chat_line_at(3))
    gui.say("chat_l4", chat_line_at(4))
    gui.say("chat_l5", chat_line_at(5))
    gui.say("chat_l6", chat_line_at(6))
end

function chat_push(msg)
    if msg == nil or msg == "" then return end
    chat_lines[#chat_lines + 1] = msg
    if #chat_lines > 40 then
        table.remove(chat_lines, 1)
    end
    chat_refresh()
end

function chat_relayout()
    if chat_built == 0 then return end
    local ui = u or 1
    local ts = tu or 1
    local pad = math.floor(12 * ui)
    local w = math.floor(math.min(280 * ui, math.max(180, screen.width() * 0.40)))
    local h = math.floor(204 * ui)
    local top_y = math.floor(h * 0.5)
    local row_h = math.floor(24 * ui)
    local box_h = math.floor(28 * ui)
    local close_w = math.floor(60 * ui)
    local box_w = math.max(80, w - close_w - math.floor(22 * ui))
    local box_y = -top_y + math.floor(20 * ui)
    local lx = pad + math.floor(10 * ui)
    local ly0 = top_y - math.floor(46 * ui)
    local lts = math.max(1.1, ts * 1.15)

    gui.place("chat_bg", "left", pad, 0)
    gui.size("chat_bg", w, h)

    gui.place("chat_title", "left", lx, top_y - math.floor(20 * ui))
    gui.text_scale("chat_title", ts * 1.3)

    gui.place("chat_l1", "left", lx, ly0)
    gui.place("chat_l2", "left", lx, ly0 - row_h)
    gui.place("chat_l3", "left", lx, ly0 - row_h * 2)
    gui.place("chat_l4", "left", lx, ly0 - row_h * 3)
    gui.place("chat_l5", "left", lx, ly0 - row_h * 4)
    gui.place("chat_l6", "left", lx, ly0 - row_h * 5)
    gui.text_scale("chat_l1", lts)
    gui.text_scale("chat_l2", lts)
    gui.text_scale("chat_l3", lts)
    gui.text_scale("chat_l4", lts)
    gui.text_scale("chat_l5", lts)
    gui.text_scale("chat_l6", lts)

    gui.place("chat_box", "left", pad + math.floor(8 * ui), box_y)
    gui.size("chat_box", box_w, box_h)
    gui.text_scale("chat_box", math.max(1.1, ts * 1.2))

    gui.place("chat_close", "left", pad + math.floor(12 * ui) + box_w, box_y)
    gui.size("chat_close", close_w, box_h)
    gui.text_scale("chat_close", lts)
end

function chat_ui_start()
    if chat_built == 1 then return end
    chat_built = 1
    gui.panel("chat_bg", "left", 12, 0, 260, 200)
    gui.color("chat_bg", 0.08, 0.10, 0.13, 0.86)
    gui.layer("chat_bg", 18)

    gui.text("chat_title", "left", 22, 80, 1, "Chat")
    gui.color("chat_title", 0.96, 0.90, 0.68, 1)
    gui.layer("chat_title", 19)

    gui.text("chat_l1", "left", 22, 56, 1, "")
    gui.text("chat_l2", "left", 22, 36, 1, "")
    gui.text("chat_l3", "left", 22, 16, 1, "")
    gui.text("chat_l4", "left", 22, -4, 1, "")
    gui.text("chat_l5", "left", 22, -24, 1, "")
    gui.text("chat_l6", "left", 22, -44, 1, "")
    gui.color("chat_l1", 0.92, 0.94, 0.96, 1)
    gui.color("chat_l2", 0.92, 0.94, 0.96, 1)
    gui.color("chat_l3", 0.92, 0.94, 0.96, 1)
    gui.color("chat_l4", 0.92, 0.94, 0.96, 1)
    gui.color("chat_l5", 0.92, 0.94, 0.96, 1)
    gui.color("chat_l6", 0.92, 0.94, 0.96, 1)
    gui.layer("chat_l1", 19)
    gui.layer("chat_l2", 19)
    gui.layer("chat_l3", 19)
    gui.layer("chat_l4", 19)
    gui.layer("chat_l5", 19)
    gui.layer("chat_l6", 19)

    gui.textbox("chat_box", "left", 20, -80, 180, 24, "chat_send")
    gui.color("chat_box", 0.14, 0.17, 0.22, 0.95)
    gui.edge("chat_box", 0.42, 0.50, 0.60, 0.9)
    gui.text_color("chat_box", 1, 1, 1, 1)
    gui.layer("chat_box", 19)

    gui.button("chat_close", "left", 206, -80, 54, 24, "Close", "chat_close")
    gui.color("chat_close", 0.30, 0.20, 0.22, 0.95)
    gui.layer("chat_close", 19)

    net.on_chat("chat_in")
    chat_relayout()
    chat_show(0)
end

function chat_reset()
    chat_lines = {}
    chat_open = 0
    if chat_built == 1 then
        gui.clear("chat_box")
        chat_refresh()
        chat_show(0)
    end
end

function chat_close()
    if chat_open == 0 then return end
    chat_open = 0
    chat_show(0)
    if menu_ui and menu_ui.phase == 4 and not pause_open and not gui.is_open("inv") and not picking and not (mp and mp.disconnected) and var.get("dth") < 0 then
        player.freeze(0)
        lock_mouse()
    end
end

function on_chat_close()
    chat_close()
end

function on_chat_toggle()
    if menu_ui == nil or menu_ui.phase ~= 4 then return end
    if pause_open or gui.is_open("inv") or picking then return end
    if var.get("dth") >= 0 then return end
    if mp and mp.disconnected then return end
    if chat_open == 0 then
        chat_open = 1
        chat_relayout()
        chat_refresh()
        chat_show(1)
        player.freeze(1)
        free_mouse()
        gui.focus("chat_box")
        if input_device() == "gamepad" then
            gui.letters("chat_box")
        end
    else
        chat_close()
    end
end

function on_chat_send()
    if menu_ui == nil or menu_ui.phase ~= 4 then return end
    local text = gui.value("chat_box")
    if text ~= "" then
        if mp and mp.in_game then
            net.chat(text)
        else
            chat_push("You: " .. text)
        end
        gui.clear("chat_box")
    end
    if chat_open == 1 then
        gui.focus("chat_box")
    end
end

function on_chat_in()
    while net.chat_next() do
        local who = net.chat_from()
        if who == nil or who == "" then
            who = "Player"
        end
        chat_push(who .. ": " .. net.chat_text())
    end
end
