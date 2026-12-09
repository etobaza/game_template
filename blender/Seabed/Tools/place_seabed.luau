--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

type Kind = {
	Names: { string },
	Count: number,
	Scale: NumberRange,
	Sink: number,
	MinDepth: number,
	MaxDepth: number,
	Solid: boolean,
	Patch: number?,
	PatchSize: number?,
	Tilt: number,
}

local half = 700
local surfaceY = 0
local clearance = 4
local random = Random.new(20261209)
local kinds: { [string]: Kind } = {
	Rocks = {
		Names = { "Rock_A", "Rock_A", "Rock_B", "Rock_B", "Rock_C" },
		Count = 320,
		Scale = NumberRange.new(0.6, 1.8),
		Sink = 0.25,
		MinDepth = 6,
		MaxDepth = math.huge,
		Solid = true,
		Tilt = 0.25,
	},
	Crags = {
		Names = { "Crag_A", "Crag_B" },
		Count = 45,
		Scale = NumberRange.new(0.8, 1.7),
		Sink = 0.15,
		MinDepth = 40,
		MaxDepth = math.huge,
		Solid = true,
		Tilt = 0.1,
	},
	Stalagmites = {
		Names = { "Stalagmite_A", "Stalagmite_B", "Stalagmite_C" },
		Count = 40,
		Scale = NumberRange.new(0.8, 1.5),
		Sink = 0.08,
		MinDepth = 110,
		MaxDepth = math.huge,
		Solid = true,
		Patch = 3,
		PatchSize = 9,
		Tilt = 0.12,
	},
	Pebbles = {
		Names = { "Pebbles" },
		Count = 220,
		Scale = NumberRange.new(0.8, 1.6),
		Sink = 0.3,
		MinDepth = 4,
		MaxDepth = math.huge,
		Solid = false,
		Tilt = 0.2,
	},
	Kelp = {
		Names = { "Kelp_A", "Kelp_A", "Kelp_B" },
		Count = 60,
		Scale = NumberRange.new(0.7, 1.3),
		Sink = 0.02,
		MinDepth = 14,
		MaxDepth = 210,
		Solid = false,
		Patch = 6,
		PatchSize = 10,
		Tilt = 0.08,
	},
	SeaGrass = {
		Names = { "SeaGrass" },
		Count = 80,
		Scale = NumberRange.new(0.8, 1.5),
		Sink = 0.05,
		MinDepth = 5,
		MaxDepth = math.huge,
		Solid = false,
		Patch = 8,
		PatchSize = 6,
		Tilt = 0.15,
	},
}
local order = { "Crags", "Stalagmites", "Rocks", "Pebbles", "Kelp", "SeaGrass" }

local map = workspace:FindFirstChild("Map") :: Model
local inserted = workspace:FindFirstChild("Seabed")
assert(map, "Workspace.Map is missing")

local function folderIn(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local serverPrefabs = folderIn(ServerStorage, "Prefabs")
local templates = folderIn(serverPrefabs, "Seabed")
local sharedPrefabs = folderIn(ReplicatedStorage, "Prefabs")
if inserted then
	for _, child in inserted:GetDescendants() do
		if child:IsA("MeshPart") then
			local old = templates:FindFirstChild(child.Name) or sharedPrefabs:FindFirstChild(child.Name)
			if old then
				old:Destroy()
			end
			child.CFrame = CFrame.new()
			child.PivotOffset = CFrame.new(0, -child.Size.Y / 2, 0)
			child.Anchored = true
			child.Color = Color3.new(1, 1, 1)
			child.Material = Enum.Material.SmoothPlastic
			child.CanTouch = false
			child.Parent = if child.Name == "Fish" then sharedPrefabs else templates
		end
	end
	inserted:Destroy()
end
local fish = sharedPrefabs:FindFirstChild("Fish") :: MeshPart
fish.CanCollide = false
fish.CanQuery = false
fish.CastShadow = false

local props = folderIn(map, "Props")
local flora = folderIn(map, "Flora")
for _, child in props:GetChildren() do
	if templates:FindFirstChild(child.Name) then
		child:Destroy()
	end
end
flora:ClearAllChildren()

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }

local function ground(x: number, z: number): RaycastResult?
	return workspace:Raycast(Vector3.new(x, 50, z), Vector3.new(0, -1000, 0), params)
end

local function nearBoat(x: number, z: number): boolean
	return math.abs(x) < 18 and math.abs(z) < 46
end

local function place(kind: Kind, name: string, x: number, z: number, parent: Folder): boolean
	local hit = ground(x, z)
	if not hit or nearBoat(x, z) then
		return false
	end
	local depth = surfaceY - hit.Position.Y
	if depth < kind.MinDepth or depth > kind.MaxDepth then
		return false
	end
	local template = templates:FindFirstChild(name) :: MeshPart
	local scale = random:NextNumber(kind.Scale.Min, kind.Scale.Max)
	local height = template.Size.Y * scale
	if height * (1 - kind.Sink) > depth - clearance then
		scale = (depth - clearance) / (template.Size.Y * (1 - kind.Sink))
		height = template.Size.Y * scale
		if scale < kind.Scale.Min * 0.5 then
			return false
		end
	end
	local part = template:Clone()
	part.Size *= scale
	part.PivotOffset = CFrame.new(0, -part.Size.Y / 2, 0)
	local up = Vector3.yAxis:Lerp(hit.Normal, 0.5).Unit
	local tilt = CFrame.Angles(random:NextNumber(-kind.Tilt, kind.Tilt), 0, random:NextNumber(-kind.Tilt, kind.Tilt))
	local base = CFrame.fromMatrix(hit.Position, up:Cross(Vector3.zAxis).Unit, up)
	part:PivotTo(base * tilt * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0) - up * height * kind.Sink)
	local shade = if kind.Solid or name == "Pebbles" then random:NextNumber(0.5, 0.68) else random:NextNumber(0.82, 1)
	part.Color = Color3.new(math.min(shade * 1.04, 1), shade, shade * 0.93)
	part.CanCollide = kind.Solid
	part.CanQuery = kind.Solid
	part.CastShadow = kind.Solid
	part.Parent = parent
	return true
end

local placed = 0
for _, kindName in order do
	local kind = kinds[kindName]
	local parent = if kindName == "Kelp" or kindName == "SeaGrass" then flora else props
	for _ = 1, kind.Count do
		local x, z = random:NextNumber(-half, half), random:NextNumber(-half, half)
		local name = kind.Names[random:NextInteger(1, #kind.Names)]
		for _ = 1, kind.Patch or 1 do
			local spread = kind.PatchSize or 0
			local px = x + random:NextNumber(-spread, spread)
			local pz = z + random:NextNumber(-spread, spread)
			if place(kind, name, px, pz, parent) then
				placed += 1
			end
			if kind.Patch then
				name = kind.Names[random:NextInteger(1, #kind.Names)]
			end
		end
	end
	task.wait()
end
return `placed {placed} seabed props`
