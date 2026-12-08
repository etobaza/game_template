--!strict

export type Upgrade = { MaxLevel: number, BaseCost: number, CostGrowth: number }
export type Tool = { Range: number }

local Progression = {}

function Progression.UpgradeCost(upgrade: Upgrade, level: number): number?
	if level >= upgrade.MaxLevel then
		return nil
	end
	return math.floor(upgrade.BaseCost * upgrade.CostGrowth ^ level + 0.5)
end

function Progression.MaxAir(base: number, perLevel: number, level: number): number
	return base + perLevel * level
end

function Progression.SwimSpeed(base: number, perLevel: number, level: number): number
	return base + perLevel * level
end

function Progression.UseRange(tool: Tool, perLevel: number, level: number): number
	return tool.Range + perLevel * level
end

function Progression.ZoneFor<T>(zones: { T }, depth: number): T
	for _, zone in zones do
		if depth <= (zone :: any).MaxDepth then
			return zone
		end
	end
	return zones[#zones]
end

function Progression.ItemValue(base: number, depth: number, perDepth: number): number
	return math.max(1, math.floor(base * (1 + math.max(0, depth) * perDepth) + 0.5))
end

return Progression
