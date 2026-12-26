-- PINE TREES ("schem" system) for the Voxel world
-- Import with import_script("pine_trees.lua") after blocks are defined.
-- Blocks used: 17 = Pine Log (trunk), 18 = Pine Needles (canopy).
--
-- Each variant is one fixed schematic: relative inclusive voxel.fill boxes
-- {x0, y0, z0, x1, y1, z1, block}, where y is relative to the surface block
-- y = top (first trunk block is top + 1). Every variant uses at most 3
-- voxel.fill calls (the engine allows at most 8 geometry edits per callback).
--
-- V1 Classic tall spire   : height 9,  footprint 5x5 (cross), 6 fills = trunk + 5 canopy tiers
-- V2 Wide old pine        : height 8,  footprint 7x7 (cross), 6 fills = trunk + 5 canopy tiers
-- V3 Slender young pine   : height 6,  footprint 3x3 (cross), 4 fills = trunk + 3 canopy tiers
-- V4 Twin-tier tall pine  : height 11, footprint 5x5 (cross), 6 fills = trunk + 5 canopy tiers
--                           (lower 5-wide tier, 1-block trunk gap, 3-wide tier, 3-tall spire)
-- V5 Giant snow-country pine: height 10, footprint 7x7 (cross), 6 fills = trunk + 5 canopy tiers
--                           (7-wide cross, 5x5 box, 3x3 box, 1x1 tip)
--
-- API:
--   pine_reset(seed)             set hash seed (integer 1..999999, clamped)
--   pine_variant_at(x, z, salt)  deterministic variant 1..5 (bounded integer hash)
--   pine_can_plant(tx, tz, top)  true when the spot is valid (build area 4..85, top 62..limit,
--                                grass block 2 at top, air 0 or snow layer 19 at top+1)
--   pine_plant(tx, tz, top, v)   place variant v; true when placed, false when invalid
--   pine_variant_height(v)       tree height in blocks above top (0 for invalid variant)
--   pine_variant_radius(v)       canopy half-width in blocks (0 for invalid variant)

PINE_BLOCK_LOG = 17
PINE_BLOCK_NEEDLES = 18
PINE_BLOCK_GRASS = 2
PINE_BLOCK_SNOW = 19
PINE_VARIANTS = 5

PINE_MIN_XZ = -900000
PINE_MAX_XZ = 900000
PINE_MIN_TOP = 62
PINE_MAX_TOP_DEFAULT = 430

pine_seed = 1

PINE_HEIGHT = { 9, 8, 6, 11, 10 }
PINE_RADIUS = { 2, 3, 1, 2, 3 }

PINE_SCHEM = {
  -- V1 Classic tall spire (height 9): 3 fills (trunk + 2 square tiers)
  {
    {  0,  1,  0,  0,  9,  0, 17 },  -- trunk
    { -2,  4, -2,  2,  5,  2, 18 },  -- lower 5x5 tier
    { -1,  6, -1,  1,  9,  1, 18 },  -- upper 3x3 tier / tip
  },
  -- V2 Wide old pine (height 8): 3 fills
  {
    {  0,  1,  0,  0,  8,  0, 17 },
    { -3,  3, -3,  3,  5,  3, 18 },  -- broad 7x7 tier
    { -1,  6, -1,  1,  8,  1, 18 },  -- crown 3x3
  },
  -- V3 Slender young pine (height 6): 3 fills
  {
    {  0,  1,  0,  0,  6,  0, 17 },
    { -1,  3, -1,  1,  4,  1, 18 },
    {  0,  5,  0,  0,  6,  0, 18 },
  },
  -- V4 Twin-tier tall pine (height 11): 3 fills
  {
    {  0,  1,  0,  0, 11,  0, 17 },
    { -2,  4, -2,  2,  6,  2, 18 },
    { -1,  7, -1,  1, 11,  1, 18 },
  },
  -- V5 Giant snow-country pine (height 10): 3 fills
  {
    {  0,  1,  0,  0, 10,  0, 17 },
    { -3,  3, -3,  3,  5,  3, 18 },
    { -1,  6, -1,  1, 10,  1, 18 },
  },
}

function pine_reset(seed)
  local s = seed
  if s == nil then s = 1 end
  s = math.floor(s)
  if s < 1 then s = 1 end
  if s > 999999 then s = 999999 end
  pine_seed = s
  return pine_seed
end

-- Bounded integer hash: all intermediates stay well under 1e6 and exact in 32-bit floats.
function pine_hash(ix, iz, salt)
  local x = ((math.floor(ix) % 1000) + 1000) % 1000
  local z = ((math.floor(iz) % 1000) + 1000) % 1000
  local s = pine_seed % 997
  local k = (((math.floor(salt or 0)) % 100) + 100) % 100
  local n = (x * 131 + z * 197 + k * 61 + s * 257) % 1000
  n = (n * 73 + x * 17 + z * 29 + k * 7 + 41) % 1000
  n = (n * n + k * 13 + x * 3 + z * 5) % 1000
  n = (n * 137 + s * 31 + 11) % 1000
  return n
end

function pine_variant_at(x, z, salt)
  return (pine_hash(x, z, salt) % PINE_VARIANTS) + 1
end

-- Highest allowed surface y: 430, tightened to world_max_y - 12 when that global exists.
function pine_top_limit()
  local hi = PINE_MAX_TOP_DEFAULT
  if world_max_y ~= nil then
    local w = world_max_y - 12
    if w < hi then hi = w end
  end
  return hi
end

function pine_can_plant(tx, tz, top)
  if tx == nil or tz == nil or top == nil then return false end
  if tx ~= math.floor(tx) or tz ~= math.floor(tz) or top ~= math.floor(top) then return false end
  if tx < PINE_MIN_XZ or tx > PINE_MAX_XZ or tz < PINE_MIN_XZ or tz > PINE_MAX_XZ then return false end
  if top < PINE_MIN_TOP or top > pine_top_limit() then return false end
  if voxel.get(tx, top, tz) ~= PINE_BLOCK_GRASS then return false end
  local above = voxel.get(tx, top + 1, tz)
  return above == 0 or above == PINE_BLOCK_SNOW
end

function pine_plant(tx, tz, top, variant)
  if variant == nil then return false end
  local v = math.floor(variant)
  if v ~= variant or v < 1 or v > PINE_VARIANTS then return false end
  if not pine_can_plant(tx, tz, top) then return false end
  local boxes = PINE_SCHEM[v]
  local n = #boxes
  for i = 1, n do
    local b = boxes[i]
    voxel.fill(tx + b[1], top + b[2], tz + b[3], tx + b[4], top + b[5], tz + b[6], b[7])
  end
  return true
end

function pine_variant_height(variant)
  if variant == nil then return 0 end
  local v = math.floor(variant)
  if v ~= variant or v < 1 or v > PINE_VARIANTS then return 0 end
  return PINE_HEIGHT[v]
end

function pine_variant_radius(variant)
  if variant == nil then return 0 end
  local v = math.floor(variant)
  if v ~= variant or v < 1 or v > PINE_VARIANTS then return 0 end
  return PINE_RADIUS[v]
end
