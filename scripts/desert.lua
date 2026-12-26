-- Desert cactus spawning, daily growth (max 3 blocks), and chain breaking.

cactus_day = 0
cactus_checked_day = 0
cactus_list = {}
desert_chunks = {}

function desert_hash2(ix, iz, seed)
    local s = seed % 997
    local x = ((ix % 997) + 997) % 997
    local z = ((iz % 997) + 997) % 997
    local n = (x * 131 + z * 197 + s * 257) % 997
    n = (n * 73 + 41) % 997
    n = (n * n) % 997
    n = (n * 37 + 19) % 997
    return n / 997.0
end

function desert_reset()
    cactus_day = 0
    cactus_checked_day = 0
    cactus_list = {}
    desert_chunks = {}
end

function desert_mark_loaded_area(px, pz, radius)
    if desert_chunks == nil then desert_chunks = {} end
    local r = radius or 4
    local pcx = math.floor(px / 16)
    local pcz = math.floor(pz / 16)
    desert_chunks._init = true
    for dx = -r, r do
        for dz = -r, r do
            local key = (pcx + dx) .. "," .. (pcz + dz)
            if not desert_chunks[key] then
                desert_chunks[key] = true
            end
        end
    end
end

function cactus_register(x, y, z)
    if cactus_list == nil then cactus_list = {} end
    for i = 1, #cactus_list do
        local c = cactus_list[i]
        if c.x == x and c.y == y and c.z == z then
            return
        end
    end
    cactus_list[#cactus_list + 1] = {x = x, y = y, z = z, day = cactus_day}
end

function cactus_on_place(x, y, z)
    local by = y
    local guard = 0
    while guard < 4 and voxel.get(x, by - 1, z) == 15 do
        by = by - 1
        guard = guard + 1
    end
    if voxel.get(x, by - 1, z) == 4 then
        cactus_register(x, by, z)
    end
end

function cactus_break_above(bx, by, bz)
    local cy = by + 1
    local broke = 0
    while voxel.get(bx, cy, bz) == 15 do
        voxel.put(bx, cy, bz, 0, 0)
        add_item(32, 1)
        broke = 1
        cy = cy + 1
    end
    if broke == 1 then
        break_sound(15)
    end
end

function desert_try_cactus(tx, tz, seed)
    local top = world_top_at(tx, tz)
    if top < tt_sea + 2 or top > world_max_y - 8 then return end
    if voxel.get(tx, top, tz) ~= 4 then return end
    if voxel.get(tx, top + 1, tz) ~= 0 then return end

    -- Ensure surrounding area is sand (desert biome, not a narrow beach)
    if voxel.get(tx - 2, world_top_at(tx - 2, tz), tz) ~= 4 then return end
    if voxel.get(tx + 2, world_top_at(tx + 2, tz), tz) ~= 4 then return end
    if voxel.get(tx, world_top_at(tx, tz - 2), tz - 2) ~= 4 then return end
    if voxel.get(tx, world_top_at(tx, tz + 2), tz + 2) ~= 4 then return end

    -- Keep 1-block clearance around the cactus
    if voxel.get(tx - 1, top + 1, tz) ~= 0 then return end
    if voxel.get(tx + 1, top + 1, tz) ~= 0 then return end
    if voxel.get(tx, top + 1, tz - 1) ~= 0 then return end
    if voxel.get(tx, top + 1, tz + 1) ~= 0 then return end

    local r = desert_hash2(tx, tz, seed + 911)
    local h = 1 + math.floor(r * 3)
    if h > 3 then h = 3 end

    for dy = 1, h do
        if voxel.get(tx, top + dy, tz) ~= 0 then break end
        voxel.put(tx, top + dy, tz, 15, 0)
    end
    if h < 3 then
        cactus_register(tx, top + 1, tz)
    end
end

function desert_populate_chunk(cx, cz)
    local seed = (menu_ui and menu_ui.seed) or 1
    local x0 = cx * 16
    local z0 = cz * 16
    for gx = 0, 3 do
        for gz = 0, 3 do
            local ox = math.floor(desert_hash2(cx * 4 + gx, cz * 4 + gz, seed + 131) * 4)
            local oz = math.floor(desert_hash2(cx * 4 + gx, cz * 4 + gz, seed + 263) * 4)
            local tx = x0 + gx * 4 + ox
            local tz = z0 + gz * 4 + oz
            local chance = desert_hash2(tx, tz, seed + 509)
            if chance < 0.18 then
                desert_try_cactus(tx, tz, seed)
            end
        end
    end
end

function desert_tick(px, pz)
    if desert_chunks == nil then desert_chunks = {} end
    if cactus_list == nil then cactus_list = {} end
    if mp and mp.in_game and not mp_world_host() then return end

    -- Populate up to 1 unvisited chunk within near render distance (4 chunks, not far LOD)
    local pcx = math.floor(px / 16)
    local pcz = math.floor(pz / 16)
    local best_cx = nil
    local best_cz = nil
    local best_d2 = 999
    for dx = -4, 4 do
        for dz = -4, 4 do
            local cx = pcx + dx
            local cz = pcz + dz
            local key = cx .. "," .. cz
            if not desert_chunks[key] then
                local d2 = dx * dx + dz * dz
                if d2 < best_d2 then
                    best_d2 = d2
                    best_cx = cx
                    best_cz = cz
                end
            end
        end
    end
    if best_cx ~= nil then
        desert_chunks._init = true
        desert_chunks[best_cx .. "," .. best_cz] = true
        desert_populate_chunk(best_cx, best_cz)
        wild_carrot_populate_chunk(best_cx, best_cz)
    end

    -- Grow registered cactuses 1 block per in-game day (max 3 blocks tall)
    if cactus_checked_day ~= cactus_day then
        cactus_checked_day = cactus_day
        local i = #cactus_list
        while i >= 1 do
            local c = cactus_list[i]
            if voxel.get(c.x, c.y - 1, c.z) ~= 4 or voxel.get(c.x, c.y, c.z) ~= 15 then
                table.remove(cactus_list, i)
            else
                local h = 0
                while h < 3 and voxel.get(c.x, c.y + h, c.z) == 15 do
                    h = h + 1
                end
                while c.day < cactus_day and h < 3 do
                    c.day = c.day + 1
                    if voxel.get(c.x, c.y + h, c.z) == 0 then
                        voxel.put(c.x, c.y + h, c.z, 15, 0)
                        h = h + 1
                    else
                        break
                    end
                end
                if h >= 3 then
                    table.remove(cactus_list, i)
                end
            end
            i = i - 1
        end
    end
end
