-- Wild Carrot: a small flowering plant that seeds itself on grass, grows from
-- sprout (block 48) to flowering wild carrot (block 49), and is eaten by pigs.
-- Models 20 (sprout) and 21 (flowering). No per-plant table is kept: blocks in
-- the world are the source of truth, keeping the Lua table pool small.

wild_carrot_checked_day = -1
wc_nx = {0, 0, 0, 0}
wc_ny = {0, 0, 0, 0}
wc_nz = {0, 0, 0, 0}
wc_nd = {99, 99, 99, 99}
wc_nid = {0, 0, 0, 0}
wc_n = 0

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
  for s = 26, 29 do entity.remove(s) end
end

function wild_carrot_defs()
  block.define(48, 70, 150, 55, 0)
  block.mining(48, 0, 0, 0, 1)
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
  for s = 26, 29 do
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
  for s = 26, 29 do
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
  if voxel.get(x, y - 1, z) ~= 2 then return 0 end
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
      if placed < 3 then
        local ox = math.floor(wild_carrot_hash(cx * 4 + gx, cz * 4 + gz, seed + 131) * 4)
        local oz = math.floor(wild_carrot_hash(cx * 4 + gx, cz * 4 + gz, seed + 263) * 4)
        local tx = x0 + gx * 4 + ox
        local tz = z0 + gz * 4 + oz
        local chance = wild_carrot_hash(tx, tz, seed + 509)
        if chance < 0.16 then
          local top = voxel.top(tx, tz)
          if top >= 2 and top <= 112 and voxel.get(tx, top, tz) == 2 and voxel.get(tx, top + 1, tz) == 0 then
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

function wild_carrot_daily_growth(px, pz)
  local bx = math.floor(px)
  local bz = math.floor(pz)
  local r = 15
  local changes = 0
  for tx = bx - r, bx + r do
    for tz = bz - r, bz + r do
      if changes < 10 then
        local top = voxel.top(tx, tz)
        if top > 0 and top <= 112 then
          local wy = top + 1
          local id = voxel.get(tx, wy, tz)
          if id == 48 then
            voxel.put(tx, wy, tz, 49, 0)
            changes = changes + 1
          elseif id == 49 and wild_carrot_hash(tx, tz, cactus_day + 193) < 0.035 then
            local dir = math.floor(wild_carrot_hash(tx, tz, cactus_day + 71) * 4)
            local nx = tx
            local nz = tz
            if dir == 0 then nx = nx + 1
            elseif dir == 1 then nx = nx - 1
            elseif dir == 2 then nz = nz + 1
            else nz = nz - 1 end
            local ntop = voxel.top(nx, nz)
            if ntop == wy - 1 and voxel.get(nx, ntop, nz) == 2 and voxel.get(nx, ntop + 1, nz) == 0 then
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

function wild_carrot_tick(px, pz)
  wild_carrot_collect()
  if mp and mp.in_game and not mp_world_host() then return end
  if wild_carrot_checked_day ~= cactus_day then
    wild_carrot_checked_day = cactus_day
    wild_carrot_daily_growth(px, pz)
  end
end

-- Fill wc_n (up to 4) with the nearest wild carrots around x,y,z within maxd.
function wild_carrot_find_near(x, y, z, maxd)
  wc_n = 0
  for k = 1, 4 do
    wc_nd[k] = 99
    wc_nx[k] = 0
    wc_ny[k] = 0
    wc_nz[k] = 0
    wc_nid[k] = 0
  end
  local r = 10
  if maxd < r then r = math.floor(maxd) end
  local bx = math.floor(x)
  local bz = math.floor(z)
  local maxd2 = maxd * maxd
  for tx = bx - r, bx + r do
    for tz = bz - r, bz + r do
      local top = voxel.top(tx, tz)
      if top > 0 and top <= 112 then
        local wy = top + 1
        local id = voxel.get(tx, wy, tz)
        if id == 48 or id == 49 then
          if math.abs(wy + 0.5 - y) <= 2.6 then
            local dx = tx + 0.5 - x
            local dz = tz + 0.5 - z
            local d2 = dx * dx + dz * dz
            if d2 <= maxd2 then
              local pos = wc_n + 1
              for k = 1, 4 do
                if d2 < wc_nd[k] then pos = k break end
              end
              if pos <= 4 then
                if wc_n < 4 then wc_n = wc_n + 1 end
                local k = 4
                while k > pos do
                  wc_nd[k] = wc_nd[k - 1]
                  wc_nx[k] = wc_nx[k - 1]
                  wc_ny[k] = wc_ny[k - 1]
                  wc_nz[k] = wc_nz[k - 1]
                  wc_nid[k] = wc_nid[k - 1]
                  k = k - 1
                end
                wc_nd[pos] = d2
                wc_nx[pos] = tx
                wc_ny[pos] = wy
                wc_nz[pos] = tz
                wc_nid[pos] = id
              end
            end
          end
        end
      end
    end
  end
end

function wild_carrot_eat(x, y, z)
  local id = voxel.get(x, y, z)
  if id ~= 48 and id ~= 49 then return 0 end
  voxel.put(x, y, z, 0, 0)
  return id
end
