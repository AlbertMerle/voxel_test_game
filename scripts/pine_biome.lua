-- Deterministic biome classification for the stretched "Pine" world type.
-- Import with import_script("pine_biome.lua"); pure Lua, no engine calls.
-- Call pine_biome_setup(seed) once before world.generator / the generator snapshot.
--
-- Layout: two low-frequency rotated value-noise fields built from one fixed
-- 1024-entry random table (same idea as custom_terrain.lua tt_build_rand/tt_hash/tt_noise):
--   A (cell ~85 blocks)  -> biome zones and pine patches about 60..140 blocks across
--   B (cell ~150 blocks) -> grouped snowy regions (snow line shared by nearby patches)
-- Results are deterministic for the same seed; every arithmetic intermediate stays
-- within the script engine's +/-1,000,000 number limit (and below 2^24, so exact).

PINE_PLAINS = 0
PINE_FOREST = 1
PINE_PINE_FOREST = 2
PINE_SNOWY_PINE = 3

-- Biome thresholds on the two noise fields (-1..1).
PINE_T_FOREST = -0.125   -- A above this is normal forest, below is open plains
PINE_T_PINE = 0.29       -- A above this is a pine forest patch (~25% of land)
PINE_T_SNOW = 0.115      -- B above this makes a pine patch snowy (~40% of pine)
PINE_COVER_MIN_H = 61    -- dry land: top solid block at or above sea level + 1

-- Rotation 0.47 rad, cell 85 blocks: cos/85 and sin/85.
PINE_A_COS = 0.01048904
PINE_A_SIN = 0.00532807
-- Rotation 0.71 rad, cell 150 blocks: cos/150 and sin/150.
PINE_B_COS = 0.00505575
PINE_B_SIN = 0.00434556

pbiome_seed = 1

-- Per-seed sample offsets (seed 1 defaults; pine_biome_setup refreshes them).
pine_a_ox = 12.071
pine_a_oz = -4.587
pine_b_ox = 4.557
pine_b_oz = -6.969

-- Arithmetic lattice hash -> [0, 1] (no random table; every intermediate stays well under 1,000,000).
function pbiome_hash(ix, iz, s)
 local x = ix % 4093
 if x < 0 then x = x + 4093 end
 local z = iz % 4093
 if z < 0 then z = z + 4093 end
 local c = s % 1024
 if c < 0 then c = c + 1024 end
 local n = (x * 73 + z * 151 + c * 257 + 17) % 4093
 n = (n * 131 + x * 89 + z * 53 + c * 31 + 41) % 4093
 n = (n * 37 + x * 7 + z * 11 + 19) % 4093
 return n / 4093.0
end

-- Smooth (smoothstep) bilinear value noise in -1..1.
function pine_noise(x, z, s)
 local ix = math.floor(x)
 local iz = math.floor(z)
 local fx = x - ix
 local fz = z - iz
 local ux = fx * fx * (3.0 - 2.0 * fx)
 local uz = fz * fz * (3.0 - 2.0 * fz)
 local n00 = pbiome_hash(ix, iz, s)
 local n10 = pbiome_hash(ix + 1, iz, s)
 local n01 = pbiome_hash(ix, iz + 1, s)
 local n11 = pbiome_hash(ix + 1, iz + 1, s)
 local a = n00 + (n10 - n00) * ux
 local b = n01 + (n11 - n01) * ux
 return (a + (b - a) * uz) * 2.0 - 1.0
end

-- Set the world seed and make sure the random table is built (no engine calls;
-- safe before the generator snapshot). Negative seeds are folded into 0..999999.
function pine_biome_setup(seed)
 local s = seed
 if type(s) ~= "number" then s = 1 end
 if s ~= s then s = 1 end
 s = math.floor(s) % 1000000
 if s < 0 then s = s + 1000000 end
 pbiome_seed = s
 pine_a_ox = 11.7 + (s % 977) * 0.371
 pine_a_oz = -5.2 + (s % 991) * 0.613
 pine_b_ox = 4.1 + (s % 983) * 0.457
 pine_b_oz = -7.3 + (s % 997) * 0.331
end

-- Biome id at world column (x, z): 0..3. Uses at most two noise evaluations.
function pine_biome_at(x, z)
 local a = pine_noise(
  x * PINE_A_COS - z * PINE_A_SIN + pine_a_ox,
  x * PINE_A_SIN + z * PINE_A_COS + pine_a_oz,
  pbiome_seed + 101)
 if a <= PINE_T_FOREST then return PINE_PLAINS end
 if a <= PINE_T_PINE then return PINE_FOREST end
 local b = pine_noise(
  x * PINE_B_COS - z * PINE_B_SIN + pine_b_ox,
  x * PINE_B_SIN + z * PINE_B_COS + pine_b_oz,
  pbiome_seed + 137)
 if b > PINE_T_SNOW then return PINE_SNOWY_PINE end
 return PINE_PINE_FOREST
end

-- 1 when the column is a pine forest (plain or snowy), else 0.
function pine_is_pine(x, z)
 if pine_biome_at(x, z) >= PINE_PINE_FOREST then return 1 end
 return 0
end

-- 1 when the column is snowy pine forest, else 0.
function pine_is_snowy(x, z)
 if pine_biome_at(x, z) == PINE_SNOWY_PINE then return 1 end
 return 0
end

-- 1 when a 1/16 snow cover layer belongs on top of the solid block at height h:
-- snowy pine forest only, and only on dry land (h >= 61). At most two noise evaluations.
function pine_cover_wanted(x, z, h)
 if h < PINE_COVER_MIN_H then return 0 end
 if pine_biome_at(x, z) == PINE_SNOWY_PINE then return 1 end
 return 0
end
