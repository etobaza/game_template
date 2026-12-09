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

return deepFreeze({
	UnderwaterDepth = 2,
	MapRadius = 680,
	InteractRange = 16,
	ValuePerDepth = 0.02,
	AirOutKeep = 0.5,
	Air = {
		Base = 45,
		PerLevel = 12,
		DrainPerSecond = 1,
		RefillPerSecond = 25,
		LowFraction = 0.25,
	},
	Swim = {
		BaseSpeed = 12,
		PerLevel = 1.5,
		Acceleration = 5,
		SprintMultiplier = 1.5,
		FastSprintMultiplier = 2.1,
		SprintSeconds = 4,
		SprintRechargeSeconds = 6,
		FloatDepth = 1.6,
		EnterDepth = 1,
		ExitHeight = 1.5,
		ExitBoost = 55,
		LedgeReach = 3,
		LedgeStep = 0.5,
		MaxClimb = 10,
		ClimbClearance = 1.5,
		ClimbTime = 0.5,
		LadderReach = 2.5,
		LadderOffset = 1.2,
		LadderSpeed = 7,
		LadderLift = 0.5,
		LadderStep = 1.8,
		PushSpeed = 45,
	},
	UseRangePerLevel = 1.5,
	UseRangeTolerance = 4,
	Upgrades = {
		AirTank = { Name = "Баллон", MaxLevel = 15, BaseCost = 120, CostGrowth = 1.55 },
		SwimSpeed = { Name = "Скорость", MaxLevel = 15, BaseCost = 100, CostGrowth = 1.5 },
		UseRange = { Name = "Дальность", MaxLevel = 10, BaseCost = 150, CostGrowth = 1.6 },
	},
	UpgradeOrder = { "AirTank", "SwimSpeed", "UseRange" },
	PickupTools = {
		{ Id = "Hands", Name = "Руки", Cost = 0, Range = 6, DigTime = 2.2, DigRadius = 6 },
		{ Id = "Grabber", Name = "Хваталка", Cost = 2000, Range = 11, DigTime = 1.3, DigRadius = 9 },
		{
			Id = "Vacuum",
			Name = "Вакуумная машина",
			Cost = 15000,
			Range = 20,
			DigTime = 0.6,
			DigRadius = 14,
		},
	},
	Detectors = {
		{ Id = "HotCold", Name = "Холодно-горячо", Cost = 0, Range = 80 },
		{ Id = "Direction", Name = "Указатель", Cost = 3000, Range = 140 },
		{ Id = "Radar", Name = "Радар", Cost = 20000, Range = 120 },
	},
	DetectorStages = {
		{ Heat = 0, Name = "Ледяно" },
		{ Heat = 0.2, Name = "Холодно" },
		{ Heat = 0.35, Name = "Прохладно" },
		{ Heat = 0.5, Name = "Тепло" },
		{ Heat = 0.64, Name = "Теплее" },
		{ Heat = 0.76, Name = "Горячо" },
		{ Heat = 0.86, Name = "Очень горячо" },
		{ Heat = 0.93, Name = "Обжигает!" },
	},
	Zones = {
		{
			Id = "Shallow",
			Name = "Мелководье",
			MaxDepth = 70,
			SharksPerMinute = 0.15,
			FightTaps = 8,
		},
		{
			Id = "Middle",
			Name = "Средняя глубина",
			MaxDepth = 180,
			SharksPerMinute = 0.7,
			FightTaps = 12,
		},
		{
			Id = "Deep",
			Name = "Большая глубина",
			MaxDepth = math.huge,
			SharksPerMinute = 1.5,
			FightTaps = 16,
		},
	},
	Shark = {
		Keep = 0.95,
		AirLoss = 8,
		Speed = 14,
		LeaveSpeed = 30,
		SpawnDistance = 70,
		CircleRadius = 24,
		CircleSpeed = 12,
		CircleSeconds = { 7, 12 },
		WindUpSeconds = 1.2,
		ChargeSeconds = 4.2,
		AttackRange = 5,
		FightDecay = 1.5,
		TapsPerSecond = 15,
		MinDepth = 12,
		MaxChaseSeconds = 60,
		LeaveSeconds = 6,
		ReturnSeconds = 25,
		MaxSharks = 8,
	},
	Dig = {
		Tolerance = 0.25,
		SurfaceReach = 4,
		BuryDepth = 1.5,
	},
})
