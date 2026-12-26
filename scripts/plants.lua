-- PLANT CATEGORY + ANIMAL DIETS + HUNGER RULES
-- ============================================================
-- Every harvestable/eatable plant in the world is registered here so animals
-- and future carnivores/omnivores share one table of what can be eaten.
--
-- HUNGER / SATIETY MODEL
--   Each animal keeps a hunger meter 0..1 where 1 = 100% FULL and 0 = starving.
--   - Activity slowly LOWERS hunger (animal_hunger_drain).
--   - Grazing grass raises it only up to 0.65 (animal_grass_cap); grass keeps
--     animals alive but never fully satisfies them.
--   - Eating a plant raises hunger by that species' plant gain (e.g. wild
--     carrot: pig +0.65, chicken +0.55, sheep +0.60), up to 1.0.
--   - Hunger NEVER damages health or kills an animal. It only changes the AI's
--     food-seeking drive: low hunger -> look for plants / drift east (+X) to
--     find food; full hunger (100) -> no food-seeking, hang out with the group.
--
-- PLANT -> ANIMALS THAT CAN EAT IT (mature edible stage only)
--   wild_carrot (block 49, item 34): pig, chicken, sheep
--   baby wild carrot (block 48) is a plant but NOT edible yet and not pickable.
--
-- ANIMAL -> DIET / HUNGER SOURCES
--   pig     : wild_carrot (+0.65), grass graze (up to 0.65)
--   chicken : wild_carrot (+0.55), grass peck  (up to 0.65)
--   sheep   : wild_carrot (+0.60), grass graze (up to 0.65)
--   (future carnivores: add a "prey" entry and use the same hunger meter)

PLANT_NONE = 0
PLANT_WILD_CARROT = 1

plant_name = { "Wild Carrot" }
plant_block = { 49 }        -- mature, edible block id (0 = none)
plant_baby_block = { 48 }   -- baby / sprout block id (not edible, not pickable)
plant_item = { 34 }         -- harvested item id

-- Readable plant table: which animals may eat each plant.
plant_edible_by = {
  wild_carrot = "pig, chicken, sheep"
}

-- Readable animal table: foods and hunger recovery.
animal_diet = {
  pig = "eats wild_carrot (+0.65) and grazes grass (up to 0.65); hunger drains 0.0022/s (+0.0025/s sprinting)",
  chicken = "eats wild_carrot (+0.55) and pecks grass (up to 0.65); hunger drains 0.0025/s (+0.0025/s sprinting)",
  sheep = "eats wild_carrot (+0.60) and grazes grass (up to 0.65); hunger drains 0.0020/s (+0.0020/s sprinting)"
}

function plant_id_for_block(id)
  if id == 49 then return PLANT_WILD_CARROT end
  return PLANT_NONE
end

function plant_can_eat(species, pid)
  if pid == PLANT_WILD_CARROT then
    if species == "pig" or species == "chicken" or species == "sheep" then return 1 end
  end
  return 0
end

function plant_gain(species, pid)
  if pid == PLANT_WILD_CARROT then
    if species == "pig" then return 0.65 end
    if species == "chicken" then return 0.55 end
    if species == "sheep" then return 0.60 end
  end
  return 0
end

function animal_hunger_drain(species)
  if species == "pig" then return 0.0022 end
  if species == "chicken" then return 0.0025 end
  if species == "sheep" then return 0.0020 end
  return 0.0022
end

function animal_sprint_drain(species)
  if species == "pig" then return 0.0025 end
  if species == "chicken" then return 0.0025 end
  if species == "sheep" then return 0.0020 end
  return 0.0022
end

function animal_grass_gain(species)
  if species == "pig" then return 0.0018 end
  if species == "chicken" then return 0.0022 end
  if species == "sheep" then return 0.0016 end
  return 0.0018
end

function animal_grass_cap()
  return 0.65
end

-- Eating animation duration (seconds): pig/chicken clips are 1.1 s; sheep eat
-- clip is 1.6 s with three head bobs.
function plant_eat_duration(species)
  if species == "chicken" then return 1.1 end
  if species == "sheep" then return 1.6 end
  return 1.1
end

-- Shared nearest-edible-plant scan results (up to 4 plants, sorted nearest).
plant_n = 0
plant_nx = { 0, 0, 0, 0 }
plant_ny = { 0, 0, 0, 0 }
plant_nz = { 0, 0, 0, 0 }
plant_nd = { 99, 99, 99, 99 }
plant_nid = { 0, 0, 0, 0 }
plant_npid = { 0, 0, 0, 0 }

function plant_find_near(species, x, y, z, maxd)
  plant_n = 0
  for k = 1, 4 do
    plant_nd[k] = 99
    plant_nx[k] = 0
    plant_ny[k] = 0
    plant_nz[k] = 0
    plant_nid[k] = 0
    plant_npid[k] = 0
  end
  local r = 10
  if maxd < r then r = math.floor(maxd) end
  local bx = math.floor(x)
  local bz = math.floor(z)
  local maxd2 = maxd * maxd
  for tx = bx - r, bx + r, 4 do
    for tz = bz - r, bz + r, 4 do
      local top = world_top_at(tx, tz)
      if top > world_min_y and top <= world_max_y - 8 then
        local wy = top + 1
        local id = voxel.get(tx, wy, tz)
        local pid = plant_id_for_block(id)
        if pid ~= PLANT_NONE and plant_can_eat(species, pid) == 1 then
          if math.abs(wy + 0.5 - y) <= 2.6 then
            local dx = tx + 0.5 - x
            local dz = tz + 0.5 - z
            local d2 = dx * dx + dz * dz
            if d2 <= maxd2 then
              local pos = plant_n + 1
              for k = 1, 4 do
                if d2 < plant_nd[k] then pos = k break end
              end
              if pos <= 4 then
                if plant_n < 4 then plant_n = plant_n + 1 end
                local k = 4
                while k > pos do
                  plant_nd[k] = plant_nd[k - 1]
                  plant_nx[k] = plant_nx[k - 1]
                  plant_ny[k] = plant_ny[k - 1]
                  plant_nz[k] = plant_nz[k - 1]
                  plant_nid[k] = plant_nid[k - 1]
                  plant_npid[k] = plant_npid[k - 1]
                  k = k - 1
                end
                plant_nd[pos] = d2
                plant_nx[pos] = tx
                plant_ny[pos] = wy
                plant_nz[pos] = tz
                plant_nid[pos] = id
                plant_npid[pos] = pid
              end
            end
          end
        end
      end
    end
  end
end

-- Tuning counters (useful for testing/balancing).
plant_eat_count = 0
plant_eat_pig = 0
plant_eat_chicken = 0
plant_eat_sheep = 0

-- Remove an edible plant block. Baby carrots (48) are refused -> returns 0.
function plant_eat_at(x, y, z)
  local id = voxel.get(x, y, z)
  local pid = plant_id_for_block(id)
  if pid == PLANT_NONE then return PLANT_NONE end
  voxel.put(x, y, z, 0, 0)
  plant_eat_count = plant_eat_count + 1
  return pid
end
