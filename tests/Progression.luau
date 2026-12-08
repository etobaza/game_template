--!strict

local Progression = require("../src/shared/Rules/Progression")

local upgrade = { MaxLevel = 3, BaseCost = 100, CostGrowth = 2 }
assert(Progression.UpgradeCost(upgrade, 0) == 100, "level 0 costs the base cost")
assert(Progression.UpgradeCost(upgrade, 2) == 400, "cost grows per level")
assert(Progression.UpgradeCost(upgrade, 3) == nil, "max level has no cost")

assert(Progression.MaxAir(45, 12, 2) == 69, "air grows per level")
assert(Progression.SwimSpeed(12, 1.5, 2) == 15, "speed grows per level")
assert(Progression.UseRange({ Range = 5 }, 1.5, 2) == 8, "range adds tool and level")

local zones = {
	{ Id = "Shallow", MaxDepth = 70 },
	{ Id = "Middle", MaxDepth = 180 },
	{ Id = "Deep", MaxDepth = math.huge },
}
assert(Progression.ZoneFor(zones, 10).Id == "Shallow", "shallow depth")
assert(Progression.ZoneFor(zones, 70).Id == "Shallow", "zone bounds are inclusive")
assert(Progression.ZoneFor(zones, 100).Id == "Middle", "middle depth")
assert(Progression.ZoneFor(zones, 5000).Id == "Deep", "deep depth")

assert(Progression.ItemValue(10, 0, 0.02) == 10, "surface keeps base value")
assert(Progression.ItemValue(10, 100, 0.02) == 30, "depth multiplies value")
assert(Progression.ItemValue(10, -5, 0.02) == 10, "negative depth counts as surface")
assert(Progression.ItemValue(0, 0, 0.02) == 1, "items are worth at least 1")
