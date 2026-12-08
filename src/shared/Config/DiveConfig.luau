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
		{ Id = "Hands", Name = "Руки", Cost = 0, Range = 5, Cooldown = 0.9 },
		{ Id = "Grabber", Name = "Хваталка", Cost = 2000, Range = 11, Cooldown = 0.5 },
		{ Id = "Vacuum", Name = "Вакуумная машина", Cost = 15000, Range = 20, Cooldown = 0.2 },
	},
	Detectors = {
		{ Id = "HotCold", Name = "Холодно-горячо", Cost = 0, Range = 80 },
		{ Id = "Direction", Name = "Указатель", Cost = 3000, Range = 140 },
		{ Id = "Radar", Name = "Радар", Cost = 20000, Range = 120 },
	},
	Zones = {
		{ Id = "Shallow", Name = "Мелководье", MaxDepth = 70, SharksPerMinute = 0.15 },
		{ Id = "Middle", Name = "Средняя глубина", MaxDepth = 180, SharksPerMinute = 0.7 },
		{ Id = "Deep", Name = "Большая глубина", MaxDepth = math.huge, SharksPerMinute = 1.5 },
	},
	Shark = {
		Keep = 0.95,
		AirLoss = 8,
		Speed = 15,
		LeaveSpeed = 30,
		SpawnDistance = 70,
		AttackRange = 6,
		MinDepth = 12,
		MaxChaseSeconds = 30,
		LeaveSeconds = 6,
		ReturnSeconds = 20,
		MaxSharks = 8,
	},
	Repeller = {
		Cooldown = 8,
		Range = 24,
	},
})
