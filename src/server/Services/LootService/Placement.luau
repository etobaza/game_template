--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local LootConfig = require(ReplicatedStorage.Config.LootConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Progression = require(ReplicatedStorage.Rules.Progression)

export type Spot = {
	Position: Vector3,
	Depth: number,
	Zone: string,
}

local Placement = {}

local diggable = {
	[Enum.Material.Sand] = true,
	[Enum.Material.Mud] = true,
}
local propClearance = 6

local function terrainParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	return params
end

local function blocked(position: Vector3): boolean
	local map = workspace:FindFirstChild("Map")
	local props = map and map:FindFirstChild("Props")
	if not props then
		return false
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { props }
	for _, part in workspace:GetPartBoundsInRadius(position, propClearance, overlap) do
		if part.CanCollide then
			return true
		end
	end
	return false
end

function Placement.SandBelow(position: Vector3, reach: number): Vector3?
	local result =
		workspace:Raycast(position + Vector3.new(0, reach, 0), Vector3.new(0, -reach * 2, 0), terrainParams())
	return if result and diggable[result.Material] then result.Position else nil
end

function Placement.Find(random: Random): Spot?
	local radius = DiveConfig.MapRadius * 0.95 * math.sqrt(random:NextNumber())
	local angle = random:NextNumber() * 2 * math.pi
	local origin = Vector3.new(math.cos(angle) * radius, WaterConfig.SurfaceY - 1, math.sin(angle) * radius)
	local result = workspace:Raycast(origin, Vector3.new(0, -2000, 0), terrainParams())
	if not result or not diggable[result.Material] or blocked(result.Position) then
		return nil
	end
	local depth = WaterConfig.SurfaceY - result.Position.Y
	if depth <= DiveConfig.UnderwaterDepth * 2 then
		return nil
	end
	return {
		Position = result.Position - result.Normal * DiveConfig.Dig.BuryDepth,
		Depth = depth,
		Zone = Progression.ZoneFor(DiveConfig.Zones, depth).Id,
	}
end

function Placement.Marker(position: Vector3): Part
	local marker = Instance.new("Part")
	marker.Name = "Buried"
	marker.Size = Vector3.one
	marker.Transparency = 1
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.CastShadow = false
	marker.Position = position
	return marker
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

function Placement.Build(itemId: string, position: Vector3, random: Random): PVInstance
	local item = LootConfig.Items[itemId]
	local instance: PVInstance = prefab(itemId) or fallback(item)
	settle(instance, item)
	local tilt = CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 2 * math.pi), 0)
	instance:PivotTo(CFrame.new(position) * tilt)
	instance.Name = itemId
	return instance
end

return Placement
