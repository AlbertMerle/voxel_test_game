-- Wild Carrot: a small flowering plant that seeds itself on grass.
-- Block 48 = baby wild carrot (sprout model 20): NOT edible and NOT pickable.
-- Block 49 = mature wild carrot (flowering model 21): edible by pig/chicken/
-- sheep (see scripts/plants.lua) and harvestable by the player for item 34.
-- Baby carrots mature naturally near the player, and new babies seed
-- themselves rarely on grass so animals have food while players still find
-- mature carrots to pick.

wild_carrot_checked_day = -1
wild_carrot_seed_t = 0
wild_carrot_seed_radius = 14
wild_carrot_seed_target = 10

function wild_carrot_hash(ix, iz, seed)
  local x = ((ix % 997) + 997) % 997
  local z = ((iz % 997) + 997) % 997
  local s = seed % 997
  local n = (x * 131 + z * 197 + s * 257) % 997
  n = (n * 73 + 41) % 997
  n = (n * 37 + 19) % 997
  return n / 997.0
end

function wild_carrot_reset()
  wild_carrot_checked_day = -1
  wild_carrot_seed_t = 8
  for s = 140, 143 do entity.remove(s) end
end

function wild_carrot_defs()
  block.define(48, 70, 150, 55, 0)
  -- Baby carrots cannot be picked yet: unbreakable/unmineable.
  block.mining(48, -1, 0, 0, 0)
  block.model(48, 20, -1)
  block.hitbox(48, 0, 4, 0, 4, 12, 8, 12)
  block.define(49, 95, 172, 78, 0)
  block.mining(49, 0, 0, 0, 1)
  block.model(49, 21, -1)
  block.hitbox(49, 0, 3, 0, 3, 13, 12, 13)
end

function wild_carrot_drop(x, y, z)
  if mp and mp.in_game then
    add_item(34, 1)
    return
  end
  local slot = 0
  for s = 140, 143 do
    if slot == 0 and entity.alive(s) == 0 then slot = s end
  end
  if slot == 0 then
    add_item(34, 1)
    return
  end
  entity.spawn(slot, x + 0.5, y + 0.35, z + 0.5, 0.32, 0.42, 0.32, 1, 1, 1)
  entity.model(slot, 22)
  entity.solid(slot, 0)
  entity.gravity(slot, 1)
end

function wild_carrot_collect()
  local px = player.get(0)
  local py = player.get(1)
  local pz = player.get(2)
  for s = 140, 143 do
    if entity.alive(s) == 1 then
      local dx = entity.get(s, 0) - px
      local dy = entity.get(s, 1) - py
      local dz = entity.get(s, 2) - pz
      if dx * dx + dz * dz <= 2.25 and math.abs(dy) <= 1.8 then
        entity.remove(s)
        add_item(34, 1)
      end
    end
  end
end

function wild_carrot_place(x, y, z, id)
  if voxel.get(x, y, z) ~= 0 then return 0 end
  local gb = voxel.get(x, y - 1, z)
  if gb ~= 2 and gb ~= 23 then return 0 end
  voxel.put(x, y, z, id, 0)
  return 1
end

function wild_carrot_populate_chunk(cx, cz)
  local seed = (menu_ui and menu_ui.seed) or 1
  local x0 = cx * 16
  local z0 = cz * 16
  local placed = 0
  for gx = 0, 3 do
    for gz = 0, 3 do
      if placed < 4 then
        local ox = math.floor(wild_carrot_hash(cx * 4 + gx, cz * 4 + gz, seed + 131) * 4)
        local oz = math.floor(wild_carrot_hash(cx * 4 + gx, cz * 4 + gz, seed + 263) * 4)
        local tx = x0 + gx * 4 + ox
        local tz = z0 + gz * 4 + oz
        local chance = wild_carrot_hash(tx, tz, seed + 509)
        if chance < 0.20 then
          local top = world_top_at(tx, tz)
          local wb = voxel.get(tx, top, tz)
          if top >= world_min_y + 2 and top <= world_max_y - 8 and (wb == 2 or wb == 23) and voxel.get(tx, top + 1, tz) == 0 then
            local id = 49
            if wild_carrot_hash(tx, tz, seed + 613) < 0.45 then id = 48 end
            if wild_carrot_place(tx, top + 1, tz, id) == 1 then
              placed = placed + 1
            end
          end
        end
      end
    end
  end
end

-- Daily spread: a mature carrot may drop a baby carrot on a neighboring grass
-- block; babies are matured by the faster seed/grow tick below.
function wild_carrot_daily_growth(px, pz)
  local bx = math.floor(px)
  local bz = math.floor(pz)
  local r = 15
  local changes = 0
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      if changes < 10 then
        local top = world_top_at(tx, tz)
        if top > world_min_y and top <= world_max_y - 8 then
          local wy = top + 1
          local id = voxel.get(tx, wy, tz)
          if id == 49 and wild_carrot_hash(tx, tz, cactus_day + 193) < 0.05 then
            local dir = math.floor(wild_carrot_hash(tx, tz, cactus_day + 71) * 4)
            local nx = tx
            local nz = tz
            if dir == 0 then nx = nx + 1
            elseif dir == 1 then nx = nx - 1
            elseif dir == 2 then nz = nz + 1
            else nz = nz - 1 end
            local ntop = world_top_at(nx, nz)
            local nb = voxel.get(nx, ntop, nz)
            if ntop == wy - 1 and (nb == 2 or nb == 23) and voxel.get(nx, ntop + 1, nz) == 0 then
              if wild_carrot_place(nx, ntop + 1, nz, 48) == 1 then
                changes = changes + 1
              end
            end
          end
        end
      end
    end
  end
end

-- Every ~10 s near the player: mature up to 2 baby carrots into edible wild
-- carrots, and if the local area has fewer than `target` carrots together,
-- seed 1 new baby carrot at a random grass spot. Keeps a steady supply for
-- animals without flooding the world.
function wild_carrot_seed_tick(px, pz)
  local bx = math.floor(px)
  local bz = math.floor(pz)
  local r = wild_carrot_seed_radius
  local mature = 0
  local baby = 0
  local grown = 0
  local seeds = {}
  local seed_n = 0
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 8 then
        local wy = top + 1
        local id = voxel.get(tx, wy, tz)
        if id == 48 then
          baby = baby + 1
          if grown < 2 then
            voxel.put(tx, wy, tz, 49, 0)
            grown = grown + 1
            mature = mature + 1
          end
        elseif id == 49 then
          mature = mature + 1
        end
      end
    end
  end
  local total = mature + baby
  if total < wild_carrot_seed_target - grown then
    local want = 1
    if total < 6 then want = 2 end
    local tries = 0
    while want > 0 and tries < 6 do
      tries = tries + 1
      local ang = random.range(0, 6.28318)
      local rad = random.range(5, 13)
      local sx = math.floor(px + math.cos(ang) * rad)
      local sz = math.floor(pz + math.sin(ang) * rad)
      local top = world_top_at(sx, sz)
      local sb = voxel.get(sx, top, sz)
      if top >= world_min_y + 2 and top <= world_max_y - 8 and (sb == 2 or sb == 23) and voxel.get(sx, top + 1, sz) == 0 then
        if wild_carrot_place(sx, top + 1, sz, 48) == 1 then
          want = want - 1
        end
      end
    end
  end
end

function wild_carrot_tick(px, pz, dt)
  wild_carrot_collect()
  if mp and mp.in_game and not mp_world_host() then return end
  if dt == nil then dt = 0.1 end
  if wild_carrot_checked_day ~= cactus_day then
    wild_carrot_checked_day = cactus_day
    wild_carrot_daily_growth(px, pz)
  end
  wild_carrot_seed_t = wild_carrot_seed_t - dt
  if wild_carrot_seed_t <= 0 then
    wild_carrot_seed_t = 10
    wild_carrot_seed_tick(px, pz)
  end
end

-- Compatibility helpers. New animal code uses plants.lua's plant_find_near /
-- plant_eat_at directly.
function wild_carrot_find_near(x, y, z, maxd)
  plant_find_near("pig", x, y, z, maxd)
end

function wild_carrot_eat(x, y, z)
  if voxel.get(x, y, z) ~= 49 then return 0 end
  local pid = plant_eat_at(x, y, z)
  if pid == PLANT_NONE then return 0 end
  return 49
end
