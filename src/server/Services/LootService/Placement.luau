--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local LootConfig = require(ReplicatedStorage.Config.LootConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Progression = require(ReplicatedStorage.Rules.Progression)

export type Spot = {
	Position: Vector3,
	Normal: Vector3,
	Depth: number,
	Zone: string,
}

local Placement = {}

function Placement.Find(params: RaycastParams, random: Random): Spot?
	local radius = DiveConfig.MapRadius * 0.95 * math.sqrt(random:NextNumber())
	local angle = random:NextNumber() * 2 * math.pi
	local origin = Vector3.new(math.cos(angle) * radius, WaterConfig.SurfaceY - 1, math.sin(angle) * radius)
	local result = workspace:Raycast(origin, Vector3.new(0, -2000, 0), params)
	if not result then
		return nil
	end
	local depth = WaterConfig.SurfaceY - result.Position.Y
	if depth <= DiveConfig.UnderwaterDepth * 2 then
		return nil
	end
	return {
		Position = result.Position,
		Normal = result.Normal,
		Depth = depth,
		Zone = Progression.ZoneFor(DiveConfig.Zones, depth).Id,
	}
end

local function fallback(item: LootConfig.Item): BasePart
	local part = Instance.new("Part")
	part.Shape = (Enum.PartType :: any)[item.Shape] or Enum.PartType.Block
	part.Size = Vector3.new(item.Size[1], item.Size[2], item.Size[3])
	return part
end

local function prefab(itemId: string): PVInstance?
	local prefabs = ServerStorage:FindFirstChild("Prefabs")
	local loot = prefabs and prefabs:FindFirstChild("Loot")
	local source = loot and loot:FindFirstChild(itemId)
	if source and source:IsA("PVInstance") then
		return source:Clone()
	end
	return nil
end

local function settle(instance: Instance, item: LootConfig.Item)
	local parts: { Instance } = if instance:IsA("BasePart") then { instance } else {}
	for _, descendant in instance:GetDescendants() do
		table.insert(parts, descendant)
	end
	local material = (Enum.Material :: any)[item.Material] or Enum.Material.SmoothPlastic
	local color = Color3.fromRGB(item.Color[1], item.Color[2], item.Color[3])
	for _, descendant in parts do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			if not descendant:FindFirstChildOfClass("SurfaceAppearance") then
				descendant.Material = material
				descendant.Color = color
			end
		end
	end
end

function Placement.Build(itemId: string, spot: Spot, random: Random): PVInstance
	local item = LootConfig.Items[itemId]
	local instance: PVInstance = prefab(itemId) or fallback(item)
	settle(instance, item)
	local size = if instance:IsA("BasePart")
		then instance.Size
		elseif instance:IsA("Model") then instance:GetExtentsSize()
		else Vector3.new(item.Size[1], item.Size[2], item.Size[3])
	local sink = spot.Normal * size.Y * LootConfig.Spawn.BuryFraction
	local up = spot.Normal
	local look = up:Cross(Vector3.xAxis)
	if look.Magnitude < 0.1 then
		look = up:Cross(Vector3.zAxis)
	end
	local base = CFrame.lookAt(spot.Position, spot.Position + look.Unit, up)
	local tilt = CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 2 * math.pi), 0)
	instance:PivotTo((base * tilt) + up * size.Y * 0.5 - sink)
	instance.Name = itemId
	return instance
end

return Placement
