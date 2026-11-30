--- Items (GDD §10). `icon` names an entry in assets/sprites/items.png.
return {
  iron_ore   = { name = "IRON ORE", icon = "iron ore" },
  copper_ore = { name = "COPPER ORE", icon = "copper ore" },
  salt_rock  = { name = "SALT ROCK", icon = "salt rock" },   -- Level 2: crushed into Salt (D70)
  minerals   = { name = "MINERALS", icon = "minerals" },     -- Level 2: the fertilizer (D70)
  salt       = { name = "SALT", icon = "salt" },             -- Level 2: kills Blight (D70)
  coal       = { name = "COAL", icon = "coal" },
  stone      = { name = "STONE", icon = "stone" },
  iron_plate = { name = "IRON PLATE", icon = "iron plate" },
  copper_plate = { name = "COPPER PLATE", icon = "copper plate" },   -- Level 2
  gear       = { name = "GEAR", icon = "gear" },                       -- Level 2: a part for kits
  pip_seed   = { name = "PIP SEED", icon = "pip seed" },
  sprout_seed = { name = "SPROUT SEED", icon = "sprout seed" },   -- Level 2: needs fertilized soil
  grass_seed = { name = "GRASS SEED", icon = "grass seed" },      -- Level 2: regrows withered ground
  -- Level 1 rebuild (D80): intermediates and the first Nature Sample (research is spent in the Core)
  stone_brick = { name = "STONE BRICK", icon = "stone brick" },   -- a furnace bakes stone
  dirt       = { name = "DIRT", icon = "dirt" },                     -- a Stone Crusher grinds stone
  grassland_sample = { name = "GRASSLAND SAMPLE", icon = "grassland sample" },   -- Fabricator only
  riverbank_sample = { name = "RIVERBANK SAMPLE", icon = "riverbank sample" },   -- Level 2 (D82), Fabricator only
  remedy     = { name = "REMEDY", icon = "remedy" },   -- D86: brewed in a restored Apothecary; cures a Blight Heart
  -- D91: flowers from a Flower Bed; dyes from the Fabricator, for the Paint tool
  red_flower    = { name = "RED FLOWER", icon = "red flower" },
  yellow_flower = { name = "YELLOW FLOWER", icon = "yellow flower" },
  blue_flower   = { name = "BLUE FLOWER", icon = "blue flower" },
  red_dye       = { name = "RED DYE", icon = "red dye" },
  yellow_dye    = { name = "YELLOW DYE", icon = "yellow dye" },
  blue_dye      = { name = "BLUE DYE", icon = "blue dye" },
}
