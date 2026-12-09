--!strict

return table.freeze({
	Prefabs = "Detectors",
	RightAim = Vector3.new(1.1, -1.4, -3.2),
	LeftAim = Vector3.new(-1.4, -1.6, -3),
	StrokeSway = 0.35,
	StrokeSpeed = 3,
	HeldTilt = table.freeze({ HotCold = math.rad(8), Direction = math.rad(40), Radar = math.rad(45) }),
	ArmReach = 1.9,
	AimDistance = 4,
	HeldOffset = Vector3.new(-0.05, 0.25, -0.4),
	Cold = Color3.fromRGB(40, 130, 255),
	Hot = Color3.fromRGB(255, 70, 30),
	BlinkMin = 2,
	BlinkMax = 18,
	SearchSpin = 1.5,
	SweepSpeed = 3,
	BlipSize = 0.045,
	BlipColor = Color3.fromRGB(190, 255, 160),
	ScreenInset = 0.88,
	DigSpeed = 9,
	DigScoop = 0.9,
})
