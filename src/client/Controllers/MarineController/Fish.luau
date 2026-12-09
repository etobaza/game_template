--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarineConfig = require(ReplicatedStorage.Config.MarineConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)

type School = {
	Center: Vector3,
	Heading: Vector3,
	Fish: { BasePart },
	Offsets: { Vector3 },
	Phases: { number },
	Floor: number,
	FloorAt: number,
	FleeUntil: number,
	Spread: number,
	Seed: number,
	Active: boolean,
}

local Fish = {}

local config = MarineConfig.Fish
local random = Random.new()
local schools: { School } = {}
local folder: Folder? = nil
local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function floorAt(x: number, z: number): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, WaterConfig.SurfaceY, z), Vector3.new(0, -1000, 0), params)
	return if hit then hit.Position.Y else nil
end

local function band(floor: number): (number, number)
	local low = floor + config.SeabedClearance
	local high = math.min(WaterConfig.SurfaceY - config.SurfaceClearance, floor + 24)
	return low, math.max(low, high)
end

local function place(school: School, focus: Vector3): boolean
	for _ = 1, 5 do
		local angle = random:NextNumber(0, 2 * math.pi)
		local distance = random:NextNumber(config.SpawnRadius[1], config.SpawnRadius[2])
		local x = focus.X + math.cos(angle) * distance
		local z = focus.Z + math.sin(angle) * distance
		local floor = floorAt(x, z)
		if floor and WaterConfig.SurfaceY - floor > config.SeabedClearance + config.SurfaceClearance + 2 then
			local low, high = band(floor)
			school.Center = Vector3.new(x, random:NextNumber(low, high), z)
			local heading = random:NextNumber(0, 2 * math.pi)
			school.Heading = Vector3.new(math.cos(heading), 0, math.sin(heading))
			school.Floor = floor
			school.FloorAt = os.clock()
			school.Active = true
			local color = config.Colors[random:NextInteger(1, #config.Colors)]
			for _, fish in school.Fish do
				fish.Color = color
			end
			return true
		end
	end
	school.Active = false
	return false
end

local function create(template: BasePart, parent: Folder): School
	local count = random:NextInteger(config.PerSchool[1], config.PerSchool[2])
	local school: School = {
		Center = Vector3.zero,
		Heading = Vector3.xAxis,
		Fish = {},
		Offsets = {},
		Phases = {},
		Floor = 0,
		FloorAt = 0,
		FleeUntil = 0,
		Spread = config.Spread,
		Seed = random:NextNumber(0, 1000),
		Active = false,
	}
	local scale = random:NextNumber(config.Scale[1], config.Scale[2])
	for index = 1, count do
		local fish = template:Clone()
		fish.Size *= scale * random:NextNumber(0.85, 1.15)
		fish.Anchored = true
		fish.CanCollide = false
		fish.CanQuery = false
		fish.CanTouch = false
		fish.CastShadow = false
		fish.CFrame = CFrame.new(0, -10000, 0)
		fish.Parent = parent
		school.Fish[index] = fish
		school.Offsets[index] =
			Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-0.4, 0.4), random:NextNumber(-1, 1))
		school.Phases[index] = random:NextNumber(0, 2 * math.pi)
	end
	return school
end

function Fish.Start()
	local prefabs = ReplicatedStorage:FindFirstChild("Prefabs")
	local template = prefabs and prefabs:FindFirstChild(config.Prefab)
	if not template or not template:IsA("BasePart") then
		warn("[MarineController] ReplicatedStorage.Prefabs.Fish is missing; no fish")
		return
	end
	local created = Instance.new("Folder")
	created.Name = "Fish"
	created.Parent = workspace
	folder = created
	for index = 1, config.Schools do
		schools[index] = create(template, created)
	end
end

local function steer(school: School, now: number, dt: number, diver: Vector3?)
	local away = if diver then school.Center - diver else nil
	if away and away.Magnitude < config.FleeRadius then
		school.FleeUntil = now + config.FleeSeconds
		local flat = Vector3.new(away.X, away.Y * 0.3, away.Z)
		if flat.Magnitude > 0.01 then
			school.Heading = flat.Unit
		end
	end
	local turn = math.noise(now * 0.15, school.Seed) * config.Turn * dt * 2
	local flat = Vector3.new(school.Heading.X, 0, school.Heading.Z)
	flat = if flat.Magnitude > 0.01
		then CFrame.Angles(0, turn, 0):VectorToWorldSpace(flat.Unit)
		else Vector3.xAxis
	if now - school.FloorAt > 1 then
		school.FloorAt = now
		school.Floor = floorAt(school.Center.X, school.Center.Z) or school.Floor
	end
	local low, high = band(school.Floor)
	local climb = if school.Center.Y < low then 0.5 elseif school.Center.Y > high then -0.5 else 0
	school.Heading = (flat + Vector3.new(0, climb, 0)).Unit
end

function Fish.Step(dt: number, focus: Vector3, diver: Vector3?)
	if not folder then
		return
	end
	local now = os.clock()
	table.clear(parts)
	table.clear(frames)
	for _, school in schools do
		if not school.Active or (school.Center - focus).Magnitude > config.DespawnRadius then
			if not place(school, focus) then
				continue
			end
		end
		steer(school, now, dt, diver)
		local fleeing = now < school.FleeUntil
		local goal = if fleeing then config.FleeSpread else config.Spread
		school.Spread += (goal - school.Spread) * math.min(dt * 3, 1)
		school.Center += school.Heading * (if fleeing then config.FleeSpeed else config.Speed) * dt
		local basis = CFrame.lookAt(Vector3.zero, school.Heading)
		for index, fish in school.Fish do
			local phase = school.Phases[index]
			local wobble = Vector3.new(math.sin(now * 1.3 + phase), math.sin(now * 0.9 + phase * 2) * 0.4, 0)
				* 0.4
			local position = school.Center
				+ basis:VectorToWorldSpace(school.Offsets[index] * school.Spread + wobble)
			local tail = math.sin(now * (if fleeing then 22 else 9) + phase) * 0.18
			table.insert(parts, fish)
			table.insert(
				frames,
				CFrame.lookAt(position, position + school.Heading) * CFrame.Angles(0, tail, 0)
			)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Fish.Destroy()
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(schools)
end

return Fish
