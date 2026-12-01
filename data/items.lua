--- Items (GDD §10). `icon` names an entry in assets/sprites/items.png.
return {
  iron_ore   = { name = "Iron Ore", icon = "iron ore" },
  copper_ore = { name = "Copper Ore", icon = "copper ore" },
  salt_rock  = { name = "Salt Rock", icon = "salt rock" },   -- Level 2: crushed into Salt (D70)
  minerals   = { name = "Minerals", icon = "minerals" },     -- Level 2: the fertilizer (D70)
  salt       = { name = "Salt", icon = "salt" },             -- Level 2: kills Blight (D70)
  coal       = { name = "Coal", icon = "coal" },
  stone      = { name = "Stone", icon = "stone" },
  iron_plate = { name = "Iron Plate", icon = "iron plate" },
  copper_plate = { name = "Copper Plate", icon = "copper plate" },   -- Level 2
  gear       = { name = "Gear", icon = "gear" },                       -- Level 2: a part for kits
  pip_seed   = { name = "Pip Seed", icon = "pip seed" },
  sprout_seed = { name = "Sprout Seed", icon = "sprout seed" },   -- Level 2: needs fertilized soil
  grass_seed = { name = "Grass Seed", icon = "grass seed" },      -- Level 2: regrows withered ground
  -- Level 1 rebuild (D80): intermediates and the first Nature Sample (research is spent in the Core)
  stone_brick = { name = "Stone Brick", icon = "stone brick" },   -- a furnace bakes stone
  dirt       = { name = "Dirt", icon = "dirt" },                     -- a Stone Crusher grinds stone
  grassland_sample = { name = "Grassland Sample", icon = "grassland sample" },   -- Fabricator only
  riverbank_sample = { name = "Riverbank Sample", icon = "riverbank sample" },   -- Level 2 (D82), Fabricator only
  remedy     = { name = "Remedy", icon = "remedy" },   -- D86: brewed in a restored Apothecary; kills a Blight Heart (D104)
  -- D91: flowers from a Flower Bed; dyes from the Fabricator, for the Paint tool
  red_flower    = { name = "Red Flower", icon = "red flower" },
  yellow_flower = { name = "Yellow Flower", icon = "yellow flower" },
  blue_flower   = { name = "Blue Flower", icon = "blue flower" },
  red_dye       = { name = "Red Dye", icon = "red dye" },
  yellow_dye    = { name = "Yellow Dye", icon = "yellow dye" },
  blue_dye      = { name = "Blue Dye", icon = "blue dye" },
}
