--!strict

return table.freeze({
	Fish = table.freeze({
		Prefab = "Fish",
		Schools = 14,
		PerSchool = table.freeze({ 7, 13 }),
		Speed = 6,
		FleeSpeed = 18,
		FleeRadius = 14,
		FleeSeconds = 2.5,
		Turn = 0.6,
		Spread = 4,
		FleeSpread = 9,
		SpawnRadius = table.freeze({ 50, 150 }),
		DespawnRadius = 210,
		SeabedClearance = 3,
		SurfaceClearance = 5,
		Scale = table.freeze({ 0.8, 1.6 }),
		Colors = table.freeze({
			Color3.fromRGB(255, 196, 60),
			Color3.fromRGB(90, 170, 255),
			Color3.fromRGB(255, 120, 80),
			Color3.fromRGB(200, 210, 220),
			Color3.fromRGB(120, 230, 170),
		}),
	}),
	Flora = table.freeze({
		Folder = "Flora",
		Distance = 140,
		Refresh = 0.5,
		Speed = 0.9,
		Angle = math.rad(7),
	}),
})
