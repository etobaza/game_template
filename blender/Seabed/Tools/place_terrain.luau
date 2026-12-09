--!strict

local half = 720
local resolution = 4
local shell = 20
local chunk = 48
local deepFrom = 150
local deepTo = 230
local sand = Color3.fromRGB(214, 196, 150)
local mud = Color3.fromRGB(112, 104, 90)

local terrain = workspace.Terrain
local map = workspace:FindFirstChild("Map") :: Model
assert(map, "Workspace.Map is missing")

local function height(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	local base = 22 + math.clamp((r - 90) / 530, 0, 1) * 300
	local roughness = 1 + base / 120
	return -base
		+ math.noise(x / 140, z / 140, 1.7) * 14 * roughness
		+ math.noise(x / 45, z / 45, 4.2) * 3 * roughness
end

local function groundBelow(position: Vector3, include: { Instance }): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
	local hit = workspace:Raycast(Vector3.new(position.X, 50, position.Z), Vector3.new(0, -1000, 0), params)
	return if hit then hit.Position.Y else nil
end

local props = map:FindFirstChild("Props")
local oldSeabed = map:FindFirstChild("Seabed")
local kept: { { Part: PVInstance, Ground: number } } = {}
if props and oldSeabed then
	for _, child in props:GetChildren() do
		if child.Name == "Rock" then
			child:Destroy()
		elseif child:IsA("PVInstance") then
			local ground = groundBelow(child:GetPivot().Position, { oldSeabed })
			if ground then
				table.insert(kept, { Part = child, Ground = ground })
			end
		end
	end
end

terrain:Clear()
terrain.Decoration = false
terrain:SetMaterialColor(Enum.Material.Sand, sand)
terrain:SetMaterialColor(Enum.Material.Mud, mud)

local columns = half * 2 / resolution
for cx = 0, columns - 1, chunk do
	for cz = 0, columns - 1, chunk do
		local sizeX = math.min(chunk, columns - cx)
		local sizeZ = math.min(chunk, columns - cz)
		local heights = table.create(sizeX)
		local low, high = math.huge, -math.huge
		for i = 1, sizeX do
			local row = table.create(sizeZ)
			for k = 1, sizeZ do
				local x = -half + (cx + i - 0.5) * resolution
				local z = -half + (cz + k - 0.5) * resolution
				local h = height(x, z)
				row[k] = h
				low = math.min(low, h)
				high = math.max(high, h)
			end
			heights[i] = row
		end
		local bottom = math.floor((low - shell) / resolution) * resolution
		local top = math.ceil((high + resolution) / resolution) * resolution
		local sizeY = (top - bottom) / resolution
		local materials = table.create(sizeX)
		local occupancy = table.create(sizeX)
		for i = 1, sizeX do
			local materialX = table.create(sizeY)
			local occupancyX = table.create(sizeY)
			for j = 1, sizeY do
				local y0 = bottom + (j - 1) * resolution
				local materialY = table.create(sizeZ)
				local occupancyY = table.create(sizeZ)
				for k = 1, sizeZ do
					local h = heights[i][k]
					local fill = if y0 < h - shell then 0 else math.clamp((h - y0) / resolution, 0, 1)
					local depth = -h
					local blend = math.clamp((depth - deepFrom) / (deepTo - deepFrom), 0, 1)
					local deep = blend > 0.5 + 0.35 * math.noise(i * 0.21 + cx, k * 0.21 + cz, 7.3)
					materialY[k] = if fill > 0
						then (if deep then Enum.Material.Mud else Enum.Material.Sand)
						else Enum.Material.Air
					occupancyY[k] = fill
				end
				materialX[j] = materialY
				occupancyX[j] = occupancyY
			end
			materials[i] = materialX
			occupancy[i] = occupancyX
		end
		local corner = Vector3.new(-half + cx * resolution, bottom, -half + cz * resolution)
		local region = Region3.new(corner, corner + Vector3.new(sizeX, sizeY, sizeZ) * resolution)
		terrain:WriteVoxels(region, resolution, materials, occupancy)
		task.wait()
	end
end

for _, entry in kept do
	local pivot = entry.Part:GetPivot()
	local ground = groundBelow(pivot.Position, { terrain })
	if ground then
		entry.Part:PivotTo(pivot + Vector3.new(0, ground - entry.Ground, 0))
	end
end
if oldSeabed then
	oldSeabed:Destroy()
end
return `terrain {columns}x{columns} columns, {#kept} props re-seated`
