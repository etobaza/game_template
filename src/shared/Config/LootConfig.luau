--!strict

local function deepFreeze<T>(value: T): T
	local tableValue = value :: any
	for _, child in tableValue do
		if type(child) == "table" then
			deepFreeze(child)
		end
	end
	return table.freeze(tableValue) :: any
end

export type Item = {
	Name: string,
	Value: number,
	Shape: string,
	Material: string,
	Color: { number },
	Size: { number },
}

export type Map = {
	Name: string,
	Trader: string,
	Pools: { [string]: { string } },
}

local Items: { [string]: Item } = {
	Shard = {
		Name = "Pottery shard",
		Value = 8,
		Shape = "Block",
		Material = "Slate",
		Color = { 168, 112, 78 },
		Size = { 1.2, 0.4, 1 },
	},
	Mosaic = {
		Name = "Mosaic",
		Value = 14,
		Shape = "Block",
		Material = "Marble",
		Color = { 90, 150, 170 },
		Size = { 1.4, 0.3, 1.4 },
	},
	BronzeCoin = {
		Name = "Bronze coin",
		Value = 18,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 176, 120, 64 },
		Size = { 0.25, 1, 1 },
	},
	Amphora = {
		Name = "Amphora",
		Value = 45,
		Shape = "Ball",
		Material = "Slate",
		Color = { 186, 110, 70 },
		Size = { 1.6, 1.6, 1.6 },
	},
	Tablet = {
		Name = "Stone tablet",
		Value = 60,
		Shape = "Block",
		Material = "Marble",
		Color = { 210, 205, 190 },
		Size = { 1.6, 0.4, 2 },
	},
	SilverCoin = {
		Name = "Silver coin",
		Value = 70,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 200, 205, 215 },
		Size = { 0.25, 1.1, 1.1 },
	},
	Statuette = {
		Name = "Statuette",
		Value = 180,
		Shape = "Block",
		Material = "Marble",
		Color = { 236, 230, 210 },
		Size = { 0.8, 2, 0.8 },
	},
	Crown = {
		Name = "Crown",
		Value = 260,
		Shape = "Cylinder",
		Material = "Foil",
		Color = { 255, 200, 60 },
		Size = { 0.8, 1.6, 1.6 },
	},
	Orb = {
		Name = "Atlantean orb",
		Value = 340,
		Shape = "Ball",
		Material = "Neon",
		Color = { 80, 220, 255 },
		Size = { 1.3, 1.3, 1.3 },
	},
	Nail = {
		Name = "Ship nail",
		Value = 8,
		Shape = "Block",
		Material = "CorrodedMetal",
		Color = { 120, 90, 70 },
		Size = { 0.3, 1.4, 0.3 },
	},
	Bottle = {
		Name = "Bottle",
		Value = 15,
		Shape = "Cylinder",
		Material = "Glass",
		Color = { 70, 140, 90 },
		Size = { 1.4, 0.6, 0.6 },
	},
	CopperCoin = {
		Name = "Copper coin",
		Value = 20,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 190, 110, 70 },
		Size = { 0.25, 1, 1 },
	},
	Compass = {
		Name = "Compass",
		Value = 50,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 150, 120, 60 },
		Size = { 0.4, 1.4, 1.4 },
	},
	Doubloon = {
		Name = "Doubloon",
		Value = 75,
		Shape = "Cylinder",
		Material = "Foil",
		Color = { 255, 196, 50 },
		Size = { 0.25, 1.1, 1.1 },
	},
	Astrolabe = {
		Name = "Astrolabe",
		Value = 90,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 210, 170, 80 },
		Size = { 0.3, 1.8, 1.8 },
	},
	Chest = {
		Name = "Chest",
		Value = 240,
		Shape = "Block",
		Material = "Wood",
		Color = { 110, 70, 40 },
		Size = { 2.4, 1.6, 1.6 },
	},
	Goblet = {
		Name = "Golden goblet",
		Value = 200,
		Shape = "Cylinder",
		Material = "Foil",
		Color = { 255, 205, 70 },
		Size = { 1.4, 0.8, 0.8 },
	},
	Emerald = {
		Name = "Emerald",
		Value = 320,
		Shape = "Ball",
		Material = "Glass",
		Color = { 40, 200, 110 },
		Size = { 0.9, 0.9, 0.9 },
	},
	Spoon = {
		Name = "Spoon",
		Value = 9,
		Shape = "Block",
		Material = "Metal",
		Color = { 190, 190, 195 },
		Size = { 0.3, 0.15, 1.4 },
	},
	Button = {
		Name = "Brass button",
		Value = 14,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 200, 160, 70 },
		Size = { 0.2, 0.7, 0.7 },
	},
	Lantern = {
		Name = "Lantern",
		Value = 22,
		Shape = "Block",
		Material = "CorrodedMetal",
		Color = { 90, 80, 70 },
		Size = { 1, 1.6, 1 },
	},
	PocketWatch = {
		Name = "Pocket watch",
		Value = 55,
		Shape = "Cylinder",
		Material = "Metal",
		Color = { 220, 190, 110 },
		Size = { 0.3, 1.1, 1.1 },
	},
	Telegraph = {
		Name = "Telegraph",
		Value = 70,
		Shape = "Block",
		Material = "Metal",
		Color = { 60, 60, 66 },
		Size = { 1.4, 1, 1 },
	},
	Binoculars = {
		Name = "Binoculars",
		Value = 60,
		Shape = "Block",
		Material = "Metal",
		Color = { 40, 40, 44 },
		Size = { 1.2, 0.6, 1 },
	},
	Safe = {
		Name = "Safe",
		Value = 230,
		Shape = "Block",
		Material = "DiamondPlate",
		Color = { 70, 75, 80 },
		Size = { 2, 2, 2 },
	},
	GoldBar = {
		Name = "Gold bar",
		Value = 280,
		Shape = "Block",
		Material = "Foil",
		Color = { 255, 200, 60 },
		Size = { 1.6, 0.5, 0.8 },
	},
	Gramophone = {
		Name = "Gramophone",
		Value = 190,
		Shape = "Block",
		Material = "Wood",
		Color = { 120, 60, 30 },
		Size = { 1.4, 1.4, 1.4 },
	},
}

local Maps: { [string]: Map } = {
	Ruins = {
		Name = "Sunken ruins",
		Trader = "Antiquities keeper",
		Pools = {
			Shallow = { "Shard", "Mosaic", "BronzeCoin" },
			Middle = { "Amphora", "Tablet", "SilverCoin" },
			Deep = { "Statuette", "Crown", "Orb" },
		},
	},
	Galleons = {
		Name = "16th–17th century galleons",
		Trader = "Old boatswain",
		Pools = {
			Shallow = { "Nail", "Bottle", "CopperCoin" },
			Middle = { "Compass", "Doubloon", "Astrolabe" },
			Deep = { "Chest", "Goblet", "Emerald" },
		},
	},
	Steamships = {
		Name = "19th–20th century ships",
		Trader = "Dockside buyer",
		Pools = {
			Shallow = { "Spoon", "Button", "Lantern" },
			Middle = { "PocketWatch", "Telegraph", "Binoculars" },
			Deep = { "Safe", "GoldBar", "Gramophone" },
		},
	},
}

return deepFreeze({
	Items = Items,
	Maps = Maps,
	Spawn = {
		Counts = { Shallow = 30, Middle = 24, Deep = 18 },
		RefillSeconds = 2,
		PerRefill = 12,
		Attempts = 30,
	},
})
