--!strict

local ServerStorage = game:GetService("ServerStorage")

type Style = { Color: Color3, Material: Enum.Material, Transparency: number? }

local styles: { [string]: Style } = {
	Speedboat_Hull = { Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic },
	Speedboat_Body = { Color = Color3.fromRGB(242, 244, 246), Material = Enum.Material.SmoothPlastic },
	Speedboat_Glass = { Color = Color3.fromRGB(25, 35, 45), Material = Enum.Material.Glass, Transparency = 0.55 },
	Speedboat_Metal = { Color = Color3.fromRGB(190, 195, 200), Material = Enum.Material.Metal },
	Speedboat_Seats = { Color = Color3.fromRGB(230, 220, 200), Material = Enum.Material.Fabric },
	Speedboat_Platform = { Color = Color3.fromRGB(160, 112, 70), Material = Enum.Material.WoodPlanks },
	Speedboat_Engines = { Color = Color3.fromRGB(25, 27, 30), Material = Enum.Material.SmoothPlastic },
}

local function roblox(x: number, y: number, z: number): Vector3
	return Vector3.new(-x, z, y)
end

local hullCenter = roblox(0, -2, 2.075)
local markers = {
	SpawnLocation = { Position = roblox(0, 12, 3.2), Size = Vector3.new(6, 0.4, 6) },
	ShopStand = { Position = roblox(3.0, -3.4, 3.9), Size = Vector3.new(4.4, 3.2, 2.4) },
	TraderStand = { Position = roblox(-7.6, 19.0, 3.8), Size = Vector3.new(3.2, 3.0, 4.4) },
}

local map = workspace:FindFirstChild("Map") :: Model
local inserted = workspace:FindFirstChild("Speedboat") :: Model
local oldBoat = map:FindFirstChild("Boat") :: Model
assert(map and inserted and oldBoat, "insert the Speedboat model into Workspace first")

local hull = inserted:FindFirstChild("Speedboat_Hull") :: BasePart
local base = hull.CFrame
local boat = Instance.new("Model")
boat.Name = "Boat"
for _, child in inserted:GetChildren() do
	if child:IsA("MeshPart") then
		local style = styles[child.Name]
		local relative = base:ToObjectSpace(child.CFrame)
		child.PivotOffset = CFrame.identity
		child.CFrame = CFrame.new(hullCenter) * relative
		child.Anchored = true
		child.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		if style then
			child.Color = style.Color
			child.Material = style.Material
			child.Transparency = style.Transparency or 0
		end
		child.Parent = boat
	end
end
inserted:Destroy()

local archive = ServerStorage:FindFirstChild("OldTemplate") or Instance.new("Folder")
archive.Name = "OldTemplate"
archive.Parent = ServerStorage
for name, marker in markers do
	local part = oldBoat:FindFirstChild(name) :: BasePart
	part.Size = marker.Size
	part.CFrame = CFrame.new(marker.Position)
	part.Transparency = 1
	part.CanCollide = false
	part.Parent = boat
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.RequiresLineOfSight = false
	end
end
oldBoat.Name = "OldBoat"
oldBoat.Parent = archive
boat.Parent = map
return `placed {#boat:GetChildren()} parts`
