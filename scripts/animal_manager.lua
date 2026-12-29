-- Shared Distant-Spawning, Exact-Spot Hibernation & Server-Side Animal Manager
-- ============================================================================
-- Manages all pigs, chickens and sheep on a unified dynamic AI entity slot pool:
--   slots 1..19 and 22..31 (29 max active; 24 on Low-End hardware tier)
--   NOTE: Pinecone engine ai.* calls strictly require slots 0..31!
--   Slot 0 = player body; slots 20..21 = held/offhand items;
--   block outline edges moved to 128..139; dropped carrots moved to 140..143.
--
-- Features:
--   1. Authority: runs on dedicated server (net.is_server() == true), or on
--      solo / relay-only host when no dedicated server claims net.get(31) == 1.
--   2. Distant pre-generation up to 12 chunks (192 blocks) BEFORE rendering.
--   3. Wake-up within 128 blocks (8 chunks), hibernation beyond 144 blocks from
--      ALL online players, saving exact (x, y, z, yaw, head_yaw, head_pitch,
--      hunger, hp, panic_t, flee_x, flee_z).
--   4. Multi-player awareness via reusable flat arrays (zero per-tick allocs).
--   5. Unified hit, attacker-directed flee panic, meat drop, and throttled
--      head-look network replication on channel 6.

ANIMAL_SLOT_MIN = 1
ANIMAL_SLOT_MAX = 31

function animal_slot_valid(s)
  if s == nil or s % 1 ~= 0 then return false end
  return (s >= 1 and s <= 19) or (s >= 22 and s <= 31)
end
ANIMAL_SP_NONE = 0
ANIMAL_SP_PIG = 1
ANIMAL_SP_CHICKEN = 2
ANIMAL_SP_SHEEP = 3

ANIMAL_PREGEN_CHUNK_R = 12
ANIMAL_WAKE_CHUNK_R = 8
ANIMAL_WAKE_R2 = 128 * 128
ANIMAL_HIBERNATE_R2 = 144 * 144
ANIMAL_MAX_RECORDS = 64
ANIMAL_MAX_CHUNKS_DONE = 160
animal_chunk_done_count = 0

animal_records = {}
animal_chunk_done = {}
animal_chunk_recs = {}
animal_next_id = 1
animal_record_count = 0

animal_slot_rec = {}
animal_slot_species = {}
animal_head_yaw = {}
animal_head_pitch = {}
animal_head_net_yaw = {}
animal_head_net_pitch = {}
animal_head_net_t = {}
animal_head_tgt_yaw = {}
animal_head_tgt_pitch = {}
animal_head_has_tgt = {}

for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
  animal_slot_rec[s] = 0
  animal_slot_species[s] = ANIMAL_SP_NONE
  animal_head_yaw[s] = 0
  animal_head_pitch[s] = 0
  animal_head_net_yaw[s] = 0
  animal_head_net_pitch[s] = 0
  animal_head_net_t[s] = 0
  animal_head_tgt_yaw[s] = 0
  animal_head_tgt_pitch[s] = 0
  animal_head_has_tgt[s] = 0
end

-- Reusable flat online-player arrays (no per-tick table allocations).
ap_x = {}
ap_y = {}
ap_z = {}
ap_spd = {}
ap_seat = {}
ap_n = 0
ap_prev_x = {}
ap_prev_z = {}
ap_prev_valid = {}
for seat = 0, 63 do
  ap_prev_x[seat] = 0
  ap_prev_z[seat] = 0
  ap_prev_valid[seat] = 0
end

animal_pregen_t = 0
animal_stream_t = 0
animal_ring_r = 1
animal_ring_i = 0
animal_flash_t = 0
animal_flash_slot = 0

function animal_max_active()
  if menu_ui and menu_ui.lod_tier == 1 then return 24 end
  return 29
end

function animal_is_authority()
  if net.is_server() then return true end
  if mp and mp.in_game and net.get(31) == 1 then return false end
  return mp_world_host()
end

function animal_chunk_key(cx, cz)
  -- Zero-allocation integer key strictly within 0..999,999.
  local ux = cx
  local uz = cz
  if ux < -499 then ux = -499 elseif ux > 499 then ux = 499 end
  if uz < -499 then uz = -499 elseif uz > 499 then uz = 499 end
  return (ux + 500) * 1000 + (uz + 500)
end

function animal_hash(ix, iz, seed)
  local x = ((ix % 997) + 997) % 997
  local z = ((iz % 997) + 997) % 997
  local s = ((seed or 48271) % 997 + 997) % 997
  local n = (x * 131 + z * 197 + s * 257) % 997
  n = (n * 73 + 41) % 997
  n = (n * 37 + 19) % 997
  return n / 997.0
end

function animal_manager_reset()
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if entity.alive(s) == 1 then entity.remove(s) end
    animal_slot_rec[s] = 0
    animal_slot_species[s] = ANIMAL_SP_NONE
    animal_head_yaw[s] = 0
    animal_head_pitch[s] = 0
    animal_head_net_yaw[s] = 0
    animal_head_net_pitch[s] = 0
    animal_head_net_t[s] = 0
    animal_head_tgt_yaw[s] = 0
    animal_head_tgt_pitch[s] = 0
    animal_head_has_tgt[s] = 0
  end
  animal_records = {}
  animal_chunk_done = {}
  animal_chunk_done_count = 0
  animal_chunk_recs = {}
  animal_next_id = 1
  animal_record_count = 0
  animal_pregen_t = 0
  animal_stream_t = 0
  animal_ring_r = 1
  animal_ring_i = 0
  animal_flash_t = 0
  animal_flash_slot = 0
  for seat = 0, 63 do
    ap_prev_valid[seat] = 0
  end
  ap_n = 0
end

function animal_gather_players(dt)
  ap_n = 0
  local is_srv = net.is_server()
  local in_mp = (mp and mp.in_game) and true or false
  local my_seat = in_mp and net.me() or -1
  if not is_srv then
    ap_n = ap_n + 1
    local px = player.get(0)
    local py = player.get(1)
    local pz = player.get(2)
    if px == 0 and pz == 0 then
      local rgx = var.get("rgx") or 0
      local rgz = var.get("rgz") or 0
      if rgx > 1 or rgz > 1 then
        px = rgx
        py = 64
        pz = rgz
      end
    end
    ap_x[ap_n] = px
    ap_y[ap_n] = py
    ap_z[ap_n] = pz
    ap_spd[ap_n] = player.get(7) or 0
    ap_seat[ap_n] = my_seat
  end
  if is_srv or in_mp then
    local inv_dt = (dt and dt > 0.001) and (1.0 / dt) or 0
    for seat = 0, 63 do
      if (is_srv or seat ~= my_seat) and net.has(seat, 0) == 1 then
        local rx = net.remote(seat, 0, 0)
        local ry = net.remote(seat, 0, 1)
        local rz = net.remote(seat, 0, 2)
        local spd = 0
        if ap_prev_valid[seat] == 1 and inv_dt > 0 then
          local dx = rx - ap_prev_x[seat]
          local dz = rz - ap_prev_z[seat]
          spd = math.sqrt(dx * dx + dz * dz) * inv_dt
          if spd > 16 then spd = 16 end
        end
        ap_prev_x[seat] = rx
        ap_prev_z[seat] = rz
        ap_prev_valid[seat] = 1
        ap_n = ap_n + 1
        ap_x[ap_n] = rx
        ap_y[ap_n] = ry
        ap_z[ap_n] = rz
        ap_spd[ap_n] = spd
        ap_seat[ap_n] = seat
      else
        ap_prev_valid[seat] = 0
      end
    end
  end
end

-- Reusable outputs of animal_nearest_player() (Pinecone Lua returns one value).
ap_dx = 0
ap_dz = 0
ap_d = 999
ap_speed = 0
ap_near_seat = -1

function animal_nearest_player(x, y, z)
  local best = 999999
  ap_dx = 0
  ap_dz = 0
  ap_d = 999
  ap_speed = 0
  ap_near_seat = -1
  for i = 1, ap_n do
    local dx = ap_x[i] - x
    local dz = ap_z[i] - z
    local d2 = dx * dx + dz * dz
    if d2 < best then
      best = d2
      ap_dx = dx
      ap_dz = dz
      ap_d = math.sqrt(d2)
      ap_speed = ap_spd[i]
      ap_near_seat = ap_seat[i]
    end
  end
  return ap_d
end

function animal_min_player_dist2(x, z)
  if ap_n == 0 then return 999999 end
  local best = 999999
  for i = 1, ap_n do
    local dx = ap_x[i] - x
    local dz = ap_z[i] - z
    local d2 = dx * dx + dz * dz
    if d2 < best then best = d2 end
  end
  return best
end

function animal_alloc_slot()
  local cap = animal_max_active()
  local active = 0
  local free_s = 0
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_slot_valid(s) then
      if animal_slot_rec[s] ~= 0 then
        active = active + 1
      elseif free_s == 0 then
        free_s = s
      end
    end
  end
  if active >= cap then return 0 end
  return free_s
end

function animal_add_rec_to_chunk(rec)
  local key = animal_chunk_key(rec.cx, rec.cz)
  local list = animal_chunk_recs[key]
  if not list then
    list = {}
    animal_chunk_recs[key] = list
  end
  list[#list + 1] = rec.id
end

function animal_remove_rec_from_chunk(rec, old_cx, old_cz)
  local key = animal_chunk_key(old_cx, old_cz)
  local list = animal_chunk_recs[key]
  if not list then return end
  for i = 1, #list do
    if list[i] == rec.id then
      list[i] = list[#list]
      list[#list] = nil
      return
    end
  end
end

function animal_evict_if_full()
  if animal_record_count < ANIMAL_MAX_RECORDS then return end
  local worst_id = 0
  local worst_d2 = -1
  for id, rec in pairs(animal_records) do
    if rec.slot == 0 and (not rec.alive or not rec.modified) then
      local d2 = animal_min_player_dist2(rec.x, rec.z)
      if not rec.alive then d2 = 999999 end
      if d2 > worst_d2 then
        worst_d2 = d2
        worst_id = id
      end
    end
  end
  if worst_id > 0 then
    local rec = animal_records[worst_id]
    animal_remove_rec_from_chunk(rec, rec.cx, rec.cz)
    animal_records[worst_id] = nil
    animal_record_count = animal_record_count - 1
  end
end

function animal_create_record(species, x, y, z, yaw, hunger, max_hp)
  if animal_record_count >= ANIMAL_MAX_RECORDS then
    animal_evict_if_full()
    if animal_record_count >= ANIMAL_MAX_RECORDS then return nil end
  end
  local id = animal_next_id
  animal_next_id = animal_next_id + 1
  local cx = math.floor(x / 16)
  local cz = math.floor(z / 16)
  local rec = {
    id = id,
    species = species,
    x = x,
    y = y,
    z = z,
    yaw = yaw,
    head_yaw = 0,
    head_pitch = 0,
    hunger = hunger,
    hp = max_hp,
    max_hp = max_hp,
    panic_t = 0,
    flee_x = 0,
    flee_z = 0,
    alive = true,
    modified = false,
    slot = 0,
    cx = cx,
    cz = cz
  }
  animal_records[id] = rec
  animal_record_count = animal_record_count + 1
  animal_add_rec_to_chunk(rec)
  return rec
end

function animal_try_pregen_chunk(cx, cz)
  local key = animal_chunk_key(cx, cz)
  if animal_chunk_done[key] then return false end
  local seed = (menu_ui and menu_ui.seed) or 48271
  local x0 = cx * 16
  local z0 = cz * 16
  local bx = x0 + math.floor(animal_hash(cx, cz, seed + 17) * 12) + 2
  local bz = z0 + math.floor(animal_hash(cx, cz, seed + 53) * 12) + 2
  local top = world_surface_exact(bx, bz)
  if top <= world_min_y then
    -- Default world chunk not loaded yet; retry when closer.
    return false
  end
  if animal_chunk_done_count >= ANIMAL_MAX_CHUNKS_DONE then
    animal_chunk_done = {}
    animal_chunk_done_count = 0
  end
  animal_chunk_done[key] = true
  animal_chunk_done_count = animal_chunk_done_count + 1
  local sea = (tt_gen_active and tt_gen_cfg and tt_gen_cfg.sea) or 56
  if top <= sea then return true end
  local snow_line = world_max_y - 16
  if tt_gen_active and tt_gen_cfg then
    snow_line = sea + math.floor((world_max_y - 16 - sea) * 0.80)
  end
  if top >= snow_line then return true end
  if top < world_min_y then top = world_min_y elseif top > world_max_y - 2 then top = world_max_y - 2 end
  local roll = animal_hash(cx, cz, seed + 97)
  if roll > 0.14 then return true end

  -- If blocks are loaded, verify grass surface and open air above.
  local tb = voxel.get(bx, top, bz)
  if tb ~= 0 and tb ~= 2 and tb ~= 23 then return true end
  if tb ~= 0 and voxel.get(bx, top + 1, bz) ~= 0 then return true end

  local sp_r = animal_hash(cx, cz, seed + 149)
  local species = ANIMAL_SP_PIG
  local want = 2 + math.floor(animal_hash(cx, cz, seed + 211) * 3) -- 2..4
  local max_hp = 8
  if sp_r < 0.35 then
    species = ANIMAL_SP_PIG
    max_hp = 8
  elseif sp_r < 0.65 then
    species = ANIMAL_SP_SHEEP
    want = 2 + math.floor(animal_hash(cx, cz, seed + 211) * 2) -- 2..3
    max_hp = 8
  else
    species = ANIMAL_SP_CHICKEN
    max_hp = 5
  end

  for i = 1, want do
    local ox = math.floor(animal_hash(cx * 7 + i, cz * 3 + i, seed + 307) * 7) - 3
    local oz = math.floor(animal_hash(cx * 5 + i, cz * 11 + i, seed + 353) * 7) - 3
    local tx = bx + ox
    local tz = bz + oz
    local tt = world_surface_exact(tx, tz)
    if tt > sea and tt < snow_line then
      if tt < world_min_y then tt = world_min_y elseif tt > world_max_y - 2 then tt = world_max_y - 2 end
      local gb = voxel.get(tx, tt, tz)
      if gb == 0 or ((gb == 2 or gb == 23) and voxel.get(tx, tt + 1, tz) == 0) then
        local yaw = animal_hash(tx, tz, seed + 409) * 360.0
        local hunger = 0.50 + animal_hash(tx, tz, seed + 461) * 0.40
        animal_create_record(species, tx + 0.5, tt + 1, tz + 0.5, yaw, hunger, max_hp)
      end
    end
  end
  return true
end

function animal_pregen_step()
  if ap_n == 0 then return end
  local budget = 3
  for pi = 1, ap_n do
    local pcx = math.floor(ap_x[pi] / 16)
    local pcz = math.floor(ap_z[pi] / 16)
    for tries = 1, 6 do
      if budget <= 0 then return end
      local r = animal_ring_r
      local perim = r * 8
      local idx = animal_ring_i % perim
      animal_ring_i = animal_ring_i + 1
      if animal_ring_i >= perim then
        animal_ring_i = 0
        animal_ring_r = animal_ring_r + 1
        if animal_ring_r > ANIMAL_PREGEN_CHUNK_R then animal_ring_r = 1 end
      end
      local dx = 0
      local dz = 0
      local side = math.floor(idx / (2 * r))
      local off = idx % (2 * r)
      if side == 0 then dx = -r + off dz = -r
      elseif side == 1 then dx = r dz = -r + off
      elseif side == 2 then dx = r - off dz = r
      else dx = -r dz = r - off end
      local key = animal_chunk_key(pcx + dx, pcz + dz)
      if not animal_chunk_done[key] then
        animal_try_pregen_chunk(pcx + dx, pcz + dz)
        budget = budget - 1
      end
    end
  end
end

function animal_save_slot_to_rec(s)
  local rec_id = animal_slot_rec[s]
  if rec_id == 0 then return end
  local rec = animal_records[rec_id]
  if not rec then return end
  if entity.alive(s) == 1 then
    local ex = entity.get(s, 0)
    local ey = entity.get(s, 1)
    local ez = entity.get(s, 2)
    rec.x = ex
    rec.y = ey
    rec.z = ez
    local new_cx = math.floor(ex / 16)
    local new_cz = math.floor(ez / 16)
    if new_cx ~= rec.cx or new_cz ~= rec.cz then
      animal_remove_rec_from_chunk(rec, rec.cx, rec.cz)
      rec.cx = new_cx
      rec.cz = new_cz
      animal_add_rec_to_chunk(rec)
    end
  end
  rec.head_yaw = animal_head_yaw[s] or 0
  rec.head_pitch = animal_head_pitch[s] or 0
  local sp = animal_slot_species[s]
  if sp == ANIMAL_SP_PIG then
    rec.yaw = pig_yaw[s] or rec.yaw
    rec.hunger = pig_hunger[s] or rec.hunger
    rec.panic_t = pig_panic_t[s] or 0
    rec.flee_x = pig_flee_x[s] or 0
    rec.flee_z = pig_flee_z[s] or 0
  elseif sp == ANIMAL_SP_SHEEP then
    rec.yaw = shp_yaw[s] or rec.yaw
    rec.hunger = shp_hunger[s] or rec.hunger
    rec.panic_t = shp_panic_t[s] or 0
    rec.flee_x = shp_flee_x[s] or 0
    rec.flee_z = shp_flee_z[s] or 0
  elseif sp == ANIMAL_SP_CHICKEN then
    rec.yaw = chk_yaw[s] or rec.yaw
    rec.hunger = chk_hunger[s] or rec.hunger
    rec.panic_t = chk_panic_t[s] or 0
    rec.flee_x = chk_flee_x[s] or 0
    rec.flee_z = chk_flee_z[s] or 0
  end
  rec.modified = true
end

function animal_hibernate_slot(s)
  local rec_id = animal_slot_rec[s]
  if rec_id == 0 then return end
  animal_save_slot_to_rec(s)
  local rec = animal_records[rec_id]
  if rec then rec.slot = 0 end
  if entity.alive(s) == 1 then entity.remove(s) end
  animal_slot_rec[s] = 0
  animal_slot_species[s] = ANIMAL_SP_NONE
  animal_head_yaw[s] = 0
  animal_head_pitch[s] = 0
  animal_head_net_t[s] = 0
end

function animal_wake_rec(rec)
  if not rec or not rec.alive or rec.slot ~= 0 then return false end
  local s = animal_alloc_slot()
  if s == 0 then return false end
  local rx = rec.x
  local ry = rec.y
  local rz = rec.z
  -- If a player placed a block directly on top of the saved spot, step up.
  local bx = math.floor(rx)
  local by = math.floor(ry + 0.1)
  local bz = math.floor(rz)
  if by < world_min_y + 1 then by = world_min_y + 1 elseif by > world_max_y - 2 then by = world_max_y - 2 end
  local cur_b = voxel.get(bx, by, bz)
  if cur_b ~= 0 and cur_b ~= 6 and cur_b ~= 48 and cur_b ~= 49 then
    if voxel.get(bx, by + 1, bz) == 0 then ry = by + 1 end
  end
  rec.slot = s
  animal_slot_rec[s] = rec.id
  animal_slot_species[s] = rec.species
  animal_head_yaw[s] = rec.head_yaw or 0
  animal_head_pitch[s] = rec.head_pitch or 0
  animal_head_net_yaw[s] = animal_head_yaw[s]
  animal_head_net_pitch[s] = animal_head_pitch[s]
  animal_head_net_t[s] = 0

  if rec.species == ANIMAL_SP_PIG then
    pig_wake_slot(s, rx, ry, rz, rec.yaw, rec.hunger, rec.panic_t, rec.flee_x, rec.flee_z)
  elseif rec.species == ANIMAL_SP_SHEEP then
    sheep_wake_slot(s, rx, ry, rz, rec.yaw, rec.hunger, rec.panic_t, rec.flee_x, rec.flee_z)
  elseif rec.species == ANIMAL_SP_CHICKEN then
    chicken_wake_slot(s, rx, ry, rz, rec.yaw, rec.hunger, rec.panic_t, rec.flee_x, rec.flee_z)
  end
  entity.head(s, 1, animal_head_yaw[s], animal_head_pitch[s])
  return true
end

function animal_stream_step()
  if ap_n == 0 then return end
  -- Hibernate active slots too far from ALL online players.
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    local rec_id = animal_slot_rec[s]
    if rec_id ~= 0 then
      if entity.alive(s) ~= 1 then
        local rec = animal_records[rec_id]
        if rec then rec.slot = 0 end
        animal_slot_rec[s] = 0
        animal_slot_species[s] = ANIMAL_SP_NONE
      else
        local ex = entity.get(s, 0)
        local ez = entity.get(s, 2)
        if animal_min_player_dist2(ex, ez) > ANIMAL_HIBERNATE_R2 then
          animal_hibernate_slot(s)
        end
      end
    end
  end

  -- Wake hibernated records within ANIMAL_WAKE_R2 of any online player.
  local woke = 0
  for pi = 1, ap_n do
    local pcx = math.floor(ap_x[pi] / 16)
    local pcz = math.floor(ap_z[pi] / 16)
    for cx = pcx - ANIMAL_WAKE_CHUNK_R, pcx + ANIMAL_WAKE_CHUNK_R do
      for cz = pcz - ANIMAL_WAKE_CHUNK_R, pcz + ANIMAL_WAKE_CHUNK_R do
        local list = animal_chunk_recs[animal_chunk_key(cx, cz)]
        if list then
          for i = 1, #list do
            local rec = animal_records[list[i]]
            if rec and rec.alive and rec.slot == 0 then
              if animal_min_player_dist2(rec.x, rec.z) <= ANIMAL_WAKE_R2 then
                if animal_wake_rec(rec) then
                  woke = woke + 1
                  if woke >= 6 then return end
                else
                  return
                end
              end
            end
          end
        end
      end
    end
  end
end

function animal_manager_stream_tick()
  if not animal_is_authority() then return end
  animal_gather_players(0.5)
  animal_pregen_step()
  animal_stream_step()
end

function raise_animal_panic(x, y, z, ax, az)
  local fx = ax or x
  local fz = az or z
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    local sp = animal_slot_species[s]
    if sp ~= ANIMAL_SP_NONE and entity.alive(s) == 1 then
      local dx = entity.get(s, 0) - x
      local dz = entity.get(s, 2) - z
      if dx * dx + dz * dz <= 256 then
        if sp == ANIMAL_SP_PIG then
          pig_panic_t[s] = 6.0
          pig_flee_x[s] = fx
          pig_flee_z[s] = fz
        elseif sp == ANIMAL_SP_SHEEP then
          shp_panic_t[s] = 6.0
          shp_flee_x[s] = fx
          shp_flee_z[s] = fz
        elseif sp == ANIMAL_SP_CHICKEN then
          chk_panic_t[s] = 6.0
          chk_flee_x[s] = fx
          chk_flee_z[s] = fz
        end
      end
    end
  end
end

function animal_apply_hit(s, attacker_seat)
  if not animal_slot_valid(s) then return end
  local rec_id = animal_slot_rec[s]
  if rec_id == 0 or entity.alive(s) ~= 1 then return end
  local rec = animal_records[rec_id]
  if not rec or not rec.alive then return end

  local ex = entity.get(s, 0)
  local ey = entity.get(s, 1)
  local ez = entity.get(s, 2)
  local ax = ex
  local az = ez
  if attacker_seat and attacker_seat >= 0 and net.has(attacker_seat, 0) == 1 then
    ax = net.remote(attacker_seat, 0, 0)
    az = net.remote(attacker_seat, 0, 2)
  elseif not net.is_server() then
    ax = player.get(0)
    az = player.get(2)
  end

  rec.hp = rec.hp - 1
  rec.modified = true
  local dead = rec.hp <= 0

  if rec.species == ANIMAL_SP_PIG then
    pig_voice(s, dead)
  elseif rec.species == ANIMAL_SP_SHEEP then
    sheep_voice(s, dead)
  elseif rec.species == ANIMAL_SP_CHICKEN then
    chicken_voice(s, dead)
  end

  raise_animal_panic(ex, ey, ez, ax, az)

  if not dead then
    entity.color(s, 1, 0.2, 0.2)
    animal_flash_t = 0.14
    animal_flash_slot = s
    return
  end

  -- Death burst + meat drop.
  local meat = (rec.species == ANIMAL_SP_CHICKEN) and 1 or 2
  particle.place(13, ex, ey + 0.5, ez)
  particle.life(13, 1.3)
  particle.size(13, 0.14, 0.55)
  particle.velocity(13, 0, 1.1, 0, 0.6)
  if rec.species == ANIMAL_SP_CHICKEN then
    particle.color(13, 0.92, 0.96, 1, 0.85)
  elseif rec.species == ANIMAL_SP_SHEEP then
    particle.color(13, 0.95, 0.94, 0.90, 0.85)
  else
    particle.color(13, 0.96, 0.72, 0.78, 0.85)
  end
  particle.texture(13, -1)
  particle.burst(13, 12)

  if (not net.is_server()) and ((not mp or not mp.in_game) or attacker_seat == net.me()) then
    add_item(27, meat)
  elseif attacker_seat and attacker_seat >= 0 then
    net.send(1, attacker_seat, meat, 0)
  end

  rec.alive = false
  rec.slot = 0
  animal_slot_rec[s] = 0
  animal_slot_species[s] = ANIMAL_SP_NONE
  entity.remove(s)
end

function hit_animal(slot)
  if not animal_slot_valid(slot) then return end
  if entity.alive(slot) ~= 1 then return end
  if animal_is_authority() then
    animal_apply_hit(slot, (mp and mp.in_game) and net.me() or -1)
  else
    net.send(0, slot, 0, 0)
  end
end

function on_animal_hit()
  if not animal_is_authority() then return end
  local seat = event.who()
  local slot = event.x()
  if not animal_slot_valid(slot) then return end
  if net.has(seat, 0) ~= 1 or entity.alive(slot) ~= 1 then return end
  local dx = net.remote(seat, 0, 0) - entity.get(slot, 0)
  local dy = net.remote(seat, 0, 1) - entity.get(slot, 1)
  local dz = net.remote(seat, 0, 2) - entity.get(slot, 2)
  if math.abs(dx) <= 6.5 and math.abs(dy) <= 6.5 and math.abs(dz) <= 6.5 and dx * dx + dy * dy + dz * dz <= 42.25 then
    animal_apply_hit(slot, seat)
  end
end

function on_animal_drop()
  if net.state() == 2 and event.x() == net.me() then
    local n = event.y()
    if n < 1 then n = 1 end
    add_item(27, n)
  end
end

function on_animal_head()
  if animal_is_authority() then return end
  local slot = event.x()
  if not animal_slot_valid(slot) then return end
  animal_head_tgt_yaw[slot] = event.y()
  animal_head_tgt_pitch[slot] = event.z()
  animal_head_has_tgt[slot] = 1
end

function animal_sync_heads_tick(dt)
  if not (net.is_server() or (mp and mp.in_game)) then return end
  local sent = 0
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_slot_species[s] ~= ANIMAL_SP_NONE and entity.alive(s) == 1 then
      animal_head_net_t[s] = animal_head_net_t[s] - dt
      if animal_head_net_t[s] <= 0 and sent < 8 then
        local hy = animal_head_yaw[s]
        local hp = animal_head_pitch[s]
        if math.abs(hy - animal_head_net_yaw[s]) > 8 or math.abs(hp - animal_head_net_pitch[s]) > 8 then
          animal_head_net_yaw[s] = hy
          animal_head_net_pitch[s] = hp
          animal_head_net_t[s] = 0.30
          net.send(6, s, hy, hp)
          sent = sent + 1
        end
      end
    end
  end
end

function animal_client_head_tick(dt)
  local k = math.min(1, dt * 8)
  for s = ANIMAL_SLOT_MIN, ANIMAL_SLOT_MAX do
    if animal_head_has_tgt[s] == 1 and entity.alive(s) == 1 then
      animal_head_yaw[s] = animal_head_yaw[s] + (animal_head_tgt_yaw[s] - animal_head_yaw[s]) * k
      animal_head_pitch[s] = animal_head_pitch[s] + (animal_head_tgt_pitch[s] - animal_head_pitch[s]) * k
      entity.head(s, 1, animal_head_yaw[s], animal_head_pitch[s])
    end
  end
end

function animal_manager_tick(dt)
  if not animal_is_authority() then
    animal_client_head_tick(dt)
    return
  end
  animal_gather_players(dt)
  if animal_flash_t > 0 then
    animal_flash_t = animal_flash_t - dt
    if animal_flash_t <= 0 then
      animal_flash_t = 0
      if animal_flash_slot >= ANIMAL_SLOT_MIN and entity.alive(animal_flash_slot) == 1 then
        entity.color(animal_flash_slot, 1, 1, 1)
      end
      animal_flash_slot = 0
    end
  end
  animal_pregen_t = animal_pregen_t - dt
  if animal_pregen_t <= 0 then
    animal_pregen_t = 0.25
    animal_pregen_step()
  end
  animal_stream_t = animal_stream_t - dt
  if animal_stream_t <= 0 then
    animal_stream_t = 0.5
    animal_stream_step()
  end
  pig_tick(dt)
  sheep_tick(dt)
  chicken_tick(dt)
  animal_sync_heads_tick(dt)
end
