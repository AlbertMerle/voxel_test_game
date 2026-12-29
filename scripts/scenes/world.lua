-- Scene 2: Live 3D Voxel World.
-- Supports direct boot for automated smoke tests (pinecone-script smoke-test --scene 2)
-- as well as normal transitions from Scene 1 (scenes/title.lua) and dedicated servers.

function build()
  if net.is_server() then
    boot_world_server()
    return
  end
  gui.say("meta_flag", "ready")
  if menu_ui == nil then
    -- Direct jump into Scene 2 (e.g. headless smoke test / container run).
    var.new("cw_smax", 100, 61, 900)
    var.new("cw_smin", 20, -50, 60)
    seed1 = 0 seed2 = 0 seed3 = 0 seed4 = 0 seed5 = 0 seed6 = 0
    world_book = nil
    mp_servers = {}
    mp = {page=1, selected=0, remotes={}, torches={}}
    menu_ui = {
      phase=4, wait=0, slot=0, seed=48271, w=0, h=0, selected=0, scroll=1,
      status="", pending_slot=0, pending_seed=0, pending_name="",
      meta_failed=0, main_shown=0, k=1, terrain_type=0, opt_scroll=0,
      pending_terrain=0, pending_terrain_cfg=nil, cw_inited=0,
      terrain_cfg=tt_default_config()
    }
    meta_save_pending = false
    gui_overlay(true)
  else
    menu_ui.phase = 4
    menu_ui.seed = menu_ui.seed or 48271
    menu_ui.slot = menu_ui.slot or 0
  end
  boot_world()
  if mp and mp.in_game then
    player.freeze(0)
    net.own(0, -1)
    net.on(0, "animal_hit")
    net.on(6, "animal_head")
  elseif (world_loading or 0) == 0 then
    player.freeze(0)
  end
end

function enter()
  if not net.is_server() and (world_loading or 0) == 0 then
    player.freeze(0)
    lock_mouse()
  end
end

function update(dt)
  world_update(dt)
end

function leave()
  if not net.is_server() then
    weather_stop()
    water_audio_stop()
    ambient_stop()
  end
end
