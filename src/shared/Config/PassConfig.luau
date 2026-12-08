--!strict

export type Pass = { Id: number, Name: string }
export type Cosmetic = { Name: string, Color: Color3, Material: Enum.Material, Pass: string? }

local Passes: { [string]: Pass } = {
	FastSprint = table.freeze({ Id = 0, Name = "Бесконечный спринт" }),
	SharkDetector = table.freeze({ Id = 0, Name = "Детектор акул" }),
	GoldGear = table.freeze({ Id = 0, Name = "Золотое снаряжение" }),
	ReefGear = table.freeze({ Id = 0, Name = "Рифовое снаряжение" }),
}

local Cosmetics: { [string]: Cosmetic } = {
	Standard = table.freeze({
		Name = "Стандарт",
		Color = Color3.fromRGB(230, 200, 40),
		Material = Enum.Material.Metal,
	}),
	Gold = table.freeze({
		Name = "Золото",
		Color = Color3.fromRGB(255, 196, 50),
		Material = Enum.Material.Foil,
		Pass = "GoldGear",
	}),
	Reef = table.freeze({
		Name = "Риф",
		Color = Color3.fromRGB(255, 110, 140),
		Material = Enum.Material.SmoothPlastic,
		Pass = "ReefGear",
	}),
}

return table.freeze({
	Passes = table.freeze(Passes),
	PassOrder = table.freeze({ "FastSprint", "SharkDetector" }),
	Cosmetics = table.freeze(Cosmetics),
	CosmeticOrder = table.freeze({ "Standard", "Gold", "Reef" }),
})
