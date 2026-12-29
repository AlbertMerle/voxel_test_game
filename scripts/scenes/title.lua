-- Scene 1: Title screen & world/multiplayer menus.
-- Kept separate from Scene 2 (scenes/world.lua) so both screens can be
-- tested independently (e.g. pinecone-script smoke-test --scene 1 / --scene 2).

function build()
  if menu_ui == nil then
    menu_start()
  else
    menu_ui.phase = 1
    gui.open("title")
    menu_show_title(1)
  end
end

function enter()
  free_mouse()
  player.freeze(1)
  gui_overlay(true)
end

function update(dt)
  menu_tick()
end

function leave()
  gui.close("title")
end
