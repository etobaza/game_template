--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Packets = require(ReplicatedStorage.Packets)
local Progression = require(ReplicatedStorage.Rules.Progression)
local RateLimit = require(ReplicatedStorage.Utils.RateLimit)
local SharkModel = require(script.SharkModel)

type Shark = {
	Rig: SharkModel.Rig,
	Target: Player,
	Leaving: boolean,
	Since: number,
	Away: Vector3,
}

local SharkService = { Name = "SharkService" }
local config = DiveConfig.Shark
local services: { [string]: any } = {}
local sharks: { Shark } = {}
local hunted: { [Player]: Shark } = {}
local nextVisit: { [Player]: number } = {}
local lastRepel: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local repelLimit = RateLimit.new(3, 1)
local folder: Folder? = nil
local random = Random.new()
local tickSeconds = 0.1
local elapsed = 0

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function alert(player: Player, active: boolean)
	if player:GetAttribute("SharkDetector") == true then
		Packets.SharkAlert:FireClient(player, active)
	end
end

local function underSurface(position: Vector3): Vector3
	return Vector3.new(position.X, math.min(position.Y, WaterConfig.SurfaceY - 4), position.Z)
end

local function face(shark: Shark, direction: Vector3)
	if direction.Magnitude > 0.01 then
		shark.Rig.Turn.CFrame = CFrame.lookAt(Vector3.zero, direction.Unit)
	end
end

local function leave(shark: Shark, away: Vector3)
	if shark.Leaving then
		return
	end
	shark.Leaving = true
	shark.Since = os.clock()
	local flat = Vector3.new(away.X, math.min(away.Y, 0) - 0.2, away.Z)
	shark.Away = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.yAxis
	shark.Rig.Move.MaxVelocity = config.LeaveSpeed
	nextVisit[shark.Target] = os.clock() + config.ReturnSeconds
	if hunted[shark.Target] == shark then
		hunted[shark.Target] = nil
		alert(shark.Target, false)
	end
end

local function spawnFor(player: Player, root: BasePart)
	local angle = random:NextNumber() * 2 * math.pi
	local offset = Vector3.new(math.cos(angle), random:NextNumber(-0.2, 0.2), math.sin(angle))
		* config.SpawnDistance
	local position = underSurface(root.Position + offset)
	local rig = SharkModel.Create(CFrame.lookAt(position, root.Position), folder :: Folder)
	rig.Move.MaxVelocity = config.Speed
	local shark = { Rig = rig, Target = player, Leaving = false, Since = os.clock(), Away = Vector3.zero }
	table.insert(sharks, shark)
	hunted[player] = shark
	alert(player, true)
end

local function trySpawn(player: Player, dt: number)
	if hunted[player] or #sharks >= config.MaxSharks or os.clock() < (nextVisit[player] or 0) then
		return
	end
	local depth = services.DiveService:GetDepth(player)
	local root = rootOf(player)
	if not root or depth < config.MinDepth or not services.DiveService:IsUnderwater(player) then
		return
	end
	local zone = Progression.ZoneFor(DiveConfig.Zones, depth)
	if random:NextNumber() < zone.SharksPerMinute / 60 * dt then
		spawnFor(player, root)
	end
end

local function chase(shark: Shark)
	local target = shark.Target
	local root = rootOf(target)
	local position = shark.Rig.Root.Position
	if not root or target.Parent ~= Players or not services.DiveService:IsUnderwater(target) then
		leave(shark, shark.Rig.Root.CFrame.LookVector)
		return
	end
	local offset = root.Position - position
	if offset.Magnitude <= config.AttackRange then
		services.DiveService:SharkHit(target, position)
		leave(shark, offset)
		return
	end
	if os.clock() - shark.Since > config.MaxChaseSeconds then
		leave(shark, -offset)
		return
	end
	shark.Rig.Move.Position = underSurface(root.Position)
	face(shark, offset)
end

local function update(shark: Shark): boolean
	if not shark.Leaving then
		chase(shark)
	end
	if shark.Leaving then
		if os.clock() - shark.Since > config.LeaveSeconds then
			shark.Rig.Model:Destroy()
			return false
		end
		shark.Rig.Move.Position = underSurface(shark.Rig.Root.Position + shark.Away * 60)
		face(shark, shark.Away)
	end
	return true
end

local function tick(dt: number)
	for _, player in Players:GetPlayers() do
		trySpawn(player, dt)
	end
	for index = #sharks, 1, -1 do
		if not update(sharks[index]) then
			table.remove(sharks, index)
		end
	end
end

local function repel(player: Player): boolean
	if not repelLimit:Allow(player) then
		return false
	end
	local root = rootOf(player)
	local now = os.clock()
	if not root or now - (lastRepel[player] or -math.huge) < DiveConfig.Repeller.Cooldown * 0.9 then
		return false
	end
	lastRepel[player] = now
	for _, shark in sharks do
		local offset = shark.Rig.Root.Position - root.Position
		if offset.Magnitude <= DiveConfig.Repeller.Range then
			leave(shark, offset)
		end
	end
	return true
end

function SharkService.Init(_self: any, registry: { [string]: any })
	services = registry
end

function SharkService.Start(_self: any)
	local sharkFolder = Instance.new("Folder")
	sharkFolder.Name = "Sharks"
	sharkFolder.Parent = workspace
	folder = sharkFolder
	Packets.Repel.OnServerInvoke = repel
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			if elapsed >= tickSeconds then
				tick(elapsed)
				elapsed = 0
			end
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			local shark = hunted[player]
			if shark then
				leave(shark, shark.Rig.Root.CFrame.LookVector)
			end
			nextVisit[player] = nil
			lastRepel[player] = nil
			repelLimit:Remove(player)
		end)
	)
end

function SharkService.Destroy(_self: any)
	Packets.Repel.OnServerInvoke = nil
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(sharks)
	table.clear(hunted)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return SharkService
