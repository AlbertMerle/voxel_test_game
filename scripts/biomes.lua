-- Deterministic 2D biomes: Forest (densely packed trees) and Plains (no trees)

biome_seed = 1
biome_done = {}
biome_chunks_edited = 0
biome_max_chunks = 320

biome_cur_cx = nil
biome_cur_cz = nil
biome_x0 = 0
biome_z0 = 0
biome_x1 = 0
biome_z1 = 0
biome_cx0 = 0
biome_cx1 = 0
biome_cz0 = 0
biome_cz1 = 0
biome_gx = 0
biome_gz = 0
biome_planted = false

function biome_hash2(ix, iz, seed)
    local s = seed % 997
    local x = ((ix % 997) + 997) % 997
    local z = ((iz % 997) + 997) % 997
    local n = (x * 131 + z * 197 + s * 257) % 997
    n = (n * 73 + 41) % 997
    n = (n * n) % 997
    n = (n * 37 + 19) % 997
    return n / 997.0
end

function biome_noise2(x, z, scale, seed)
    local gx = x / scale
    local gz = z / scale
    local ix = math.floor(gx)
    local iz = math.floor(gz)
    local fx = gx - ix
    local fz = gz - iz
    local ux = fx * fx * (3 - 2 * fx)
    local uz = fz * fz * (3 - 2 * fz)
    local n00 = biome_hash2(ix, iz, seed)
    local n10 = biome_hash2(ix + 1, iz, seed)
    local n01 = biome_hash2(ix, iz + 1, seed)
    local n11 = biome_hash2(ix + 1, iz + 1, seed)
    local nx0 = n00 + (n10 - n00) * ux
    local nx1 = n01 + (n11 - n01) * ux
    return nx0 + (nx1 - nx0) * uz
end

-- Returns 1 for Forest biome, 0 for Plains biome
function biome_at(x, z)
    local n1 = biome_noise2(x, z, 56, biome_seed)
    local n2 = biome_noise2(x, z, 24, biome_seed + 1337)
    local v = n1 * 0.78 + n2 * 0.22
    if v >= 0.45 then
        return 1
    end
    return 0
end

function biome_plant_tree(tx, tz, top, r)
    if tx < -900000 or tx > 900000 or tz < -900000 or tz > 900000 then return false end
    if top < tt_sea + 1 or top > world_max_y - 12 then return false end
    if voxel.get(tx, top, tz) ~= 2 then return false end
    if voxel.get(tx, top + 1, tz) ~= 0 then return false end
    local px = player.get(0)
    local pz = player.get(2)
    local pdxx = tx + 0.5 - px
    local pdzz = tz + 0.5 - pz
    if pdxx * pdxx + pdzz * pdzz < 25 then return false end

    for s = 13, 18 do
        if entity.alive(s) == 1 then
            local dx = entity.get(s, 0) - (tx + 0.5)
            local dz = entity.get(s, 2) - (tz + 0.5)
            if dx * dx + dz * dz < 9 then return false end
        end
    end
    for s = 22, 25 do
        if entity.alive(s) == 1 then
            local dx = entity.get(s, 0) - (tx + 0.5)
            local dz = entity.get(s, 2) - (tz + 0.5)
            if dx * dx + dz * dz < 9 then return false end
        end
    end

    local trunk_h = 5 + math.floor(r * 3)
    if trunk_h > 7 then trunk_h = 7 end

    local cy = top + trunk_h
    voxel.fill(tx - 2, cy - 1, tz - 1, tx + 2, cy - 1, tz + 1, 11)
    voxel.fill(tx - 1, cy - 1, tz - 2, tx + 1, cy - 1, tz + 2, 11)
    voxel.fill(tx - 1, cy, tz - 1, tx + 1, cy + 1, tz + 1, 11)
    voxel.fill(tx, top + 1, tz, tx, top + trunk_h, tz, 10)
    return true
end

-- Pine tree placement (Pine Wilds): pine schematics, keep clear of the player.
function pine_tree_plant_at(tx, tz, top)
    local px = player.get(0)
    local pz = player.get(2)
    local pdxx = tx + 0.5 - px
    local pdzz = tz + 0.5 - pz
    if pdxx * pdxx + pdzz * pdzz < 25 then return false end
    if top < tt_pine_sea + 2 or top > tt_pine_sea + 31 then return false end
    if not pine_can_plant(tx, tz, top) then return false end
    local v = pine_variant_at(tx, tz, 911)
    return pine_plant(tx, tz, top, v)
end

function biome_init(seed, spawn_x, spawn_z)
    biome_seed = (seed or 1) % 999000
    biome_done = {}
    biome_chunks_edited = 0
    biome_cur_cx = nil
    biome_cur_cz = nil
end

function biome_update(px, pz)
    if biome_done == nil then biome_done = {} end
    if biome_chunks_edited >= biome_max_chunks then return end

    if biome_cur_cx == nil then
        local pcx = math.floor(px / 16)
        local pcz = math.floor(pz / 16)
        local best_cx = nil
        local best_cz = nil
        local best_d2 = 9999

        for dx = -4, 4 do
            for dz = -4, 4 do
                local cx = pcx + dx
                local cz = pcz + dz
                if cx >= -55000 and cx <= 55000 and cz >= -55000 and cz <= 55000 then
                    local key = cx .. "," .. cz
                    if not biome_done[key] then
                        local d2 = dx * dx + dz * dz
                        if d2 < best_d2 then
                            best_d2 = d2
                            best_cx = cx
                            best_cz = cz
                        end
                    end
                end
            end
        end

        if best_cx == nil then return end
        biome_cur_cx = best_cx
        biome_cur_cz = best_cz
        biome_x0 = best_cx * 16
        biome_z0 = best_cz * 16
        biome_x1 = biome_x0 + 15
        biome_z1 = biome_z0 + 15
        biome_cx0 = math.floor(biome_x0 / 3)
        biome_cx1 = math.floor(biome_x1 / 3)
        biome_cz0 = math.floor(biome_z0 / 3)
        biome_cz1 = math.floor(biome_z1 / 3)
        biome_gx = biome_cx0
        biome_gz = biome_cz0
        biome_planted = false
    end

    local steps = 12
    local planted_this_frame = false
    while steps > 0 do
        steps = steps - 1
        local ox = math.floor(biome_hash2(biome_gx, biome_gz, biome_seed + 17) * 3)
        local oz = math.floor(biome_hash2(biome_gx, biome_gz, biome_seed + 53) * 3)
        local tx = biome_gx * 3 + ox
        local tz = biome_gz * 3 + oz
        if tx >= biome_x0 and tx <= biome_x1 and tz >= biome_z0 and tz <= biome_z1 then
            local density = biome_hash2(tx, tz, biome_seed + 99)
            local planted = false
            if tt_pine_active then
                local kind = pine_biome_at(tx, tz)
                if kind >= PINE_PINE_FOREST then
                    if density < 0.34 then
                        local top = world_top_at(tx, tz)
                        if pine_tree_plant_at(tx, tz, top) then planted = true end
                    end
                elseif kind == PINE_FOREST then
                    if density < 0.42 then
                        local top = world_top_at(tx, tz)
                        local r = biome_hash2(tx, tz, biome_seed + 211)
                        if biome_plant_tree(tx, tz, top, r) then planted = true end
                    end
                else
                    if density < 0.045 then
                        local top = world_top_at(tx, tz)
                        if pine_tree_plant_at(tx, tz, top) then planted = true end
                    end
                end
            else
                local forest = biome_at(tx, tz) == 1
                local thr = 0.85
                if not forest then thr = 0.12 end
                if density < thr then
                    local top = world_top_at(tx, tz)
                    local r = biome_hash2(tx, tz, biome_seed + 211)
                    if biome_plant_tree(tx, tz, top, r) then planted = true end
                end
            end
            if planted then
                biome_planted = true
                planted_this_frame = true
            end
        end

        biome_gz = biome_gz + 1
        if biome_gz > biome_cz1 then
            biome_gz = biome_cz0
            biome_gx = biome_gx + 1
            if biome_gx > biome_cx1 then
                local key = biome_cur_cx .. "," .. biome_cur_cz
                biome_done[key] = true
                if biome_planted then
                    biome_chunks_edited = biome_chunks_edited + 1
                end
                biome_cur_cx = nil
                return
            end
        end
        if planted_this_frame then return end
    end
end

-- Straight-line starter trees around a custom-terrain spawn so wood is reachable at once.
-- One tree per update keeps voxel.fill edits under the 8-per-callback geometry budget.
biome_starter_ox = {-9, 9, 0, 0, -14, 14, 6, -6, 15, -15, -13, 13}
biome_starter_oz = {0, 0, -9, 9, 4, -4, 14, -14, 13, -13, -11, 11}
function biome_try_starter(cx, cz, i)
    if i < 1 or i > 12 then return false end
    local tx = math.floor(cx) + biome_starter_ox[i]
    local tz = math.floor(cz) + biome_starter_oz[i]
    local top = world_surface_exact(tx, tz)
    if top > tt_sea + 1 and top < world_max_y - 12 then
        local r = biome_hash2(tx, tz, biome_seed + 311)
        return biome_plant_tree(tx, tz, top, r)
    end
    return false
end

-- Starter pine trees around a Pine Wilds spawn (one per update to respect edit limits).
function pine_try_starter(cx, cz, i)
    if i < 1 or i > 12 then return false end
    local tx = math.floor(cx) + biome_starter_ox[i]
    local tz = math.floor(cz) + biome_starter_oz[i]
    local top = world_surface_exact(tx, tz)
    if top < tt_pine_sea + 2 or top > tt_pine_sea + 31 then return false end
    return pine_tree_plant_at(tx, tz, top)
end
