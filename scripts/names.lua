-- Display names for every block and item id the game uses.
-- Block ids come from block.define() in voxel_world.lua (1..22) and the
-- door/fence/gate blocks in blocks.lua (40..47). Item ids come from
-- block_item()/place_id() in blocks.lua and the recipes and furnace in
-- voxel_world.lua (1..31).
block_names = {
[0] = "Air",
[1] = "Stone",
[2] = "Grass Block",
[3] = "Dirt",
[4] = "Sand",
[5] = "Gravel",
[6] = "Water",
[7] = "Bedrock",
[8] = "Snow",
[9] = "Ice",
[10] = "Oak Log",
[11] = "Oak Leaves",
[12] = "Oak Planks",
[13] = "Crafting Table",
[14] = "Furnace",
[15] = "Cactus",
[16] = "Chest",
[17] = "Pine Log",
[18] = "Pine Needles",
[19] = "Snow Layer",
[20] = "Iron Ore",
[21] = "Coal Ore",
[22] = "Torch",
[48] = "Baby Wild Carrot",
[49] = "Wild Carrot",
[40] = "Oak Door",
[41] = "Oak Door",
[42] = "Fence Gate",
[43] = "Fence Gate",
[44] = "Oak Fence",
[45] = "Oak Fence",
[46] = "Oak Fence",
[47] = "Oak Fence",
}
item_names = {
[1] = "Stone",
[2] = "Dirt",
[3] = "Sand",
[4] = "Gravel",
[5] = "Log",
[6] = "Oak Leaves",
[7] = "Oak Planks",
[8] = "Stick",
[9] = "Crafting Table",
[10] = "Wooden Pickaxe",
[11] = "Coal",
[12] = "Torch",
[13] = "Iron Ore",
[14] = "Wooden Axe",
[15] = "Wooden Shovel",
[16] = "Wooden Sword",
[17] = "Stone Pickaxe",
[18] = "Stone Axe",
[19] = "Stone Shovel",
[20] = "Stone Sword",
[21] = "Iron Ingot",
[22] = "Furnace",
[23] = "Iron Pickaxe",
[24] = "Iron Axe",
[25] = "Iron Shovel",
[26] = "Iron Sword",
[27] = "Raw Meat",
[28] = "Cooked Meat",
[29] = "Oak Door",
[30] = "Oak Fence",
[31] = "Fence Gate",
[32] = "Cactus",
[33] = "Chest",
[34] = "Wild Carrot",
}
function block_name(id)
local name = block_names[id]
if name == nil then return "Unknown Block " .. id end
return name
end
function item_name(id)
local name = item_names[id]
if name == nil then return "Unknown Item " .. id end
return name
end
