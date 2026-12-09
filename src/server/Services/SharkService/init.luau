--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Packets = require(ReplicatedStorage.Packets)
local Progression = require(ReplicatedStorage.Rules.Progression)
local SharkFight = require(ReplicatedStorage.Rules.SharkFight)
local RateLimit = require(ReplicatedStorage.Utils.RateLimit)
local SharkModel = require(script.SharkModel)

type Phase = "Approach" | "Circle" | "WindUp" | "Charge" | "Leave"

type Shark = {
	Rig: SharkModel.Rig,
	Target: Player,
	Phase: Phase,
	Since: number,
	Spawned: number,
	Until: number,
	Angle: number,
	Turn: number,
	Reach: number,
	Fight: SharkFight.Fight,
	Required: number,
	Away: Vector3,
}

local SharkService = { Name = "SharkService" }
local config = DiveConfig.Shark
local State = SharkFight.State
local services: { [string]: any } = {}
local sharks: { Shark } = {}
local hunted: { [Player]: Shark } = {}
local nextVisit: { [Player]: number } = {}
local connections: { { Disconnect: (self: any) -> () } } = {}
local tapLimit = RateLimit.new(config.TapsPerSecond, 1)
local folder: Folder? = nil
local random = Random.new()
local tickSeconds = 0.05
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

local function fighting(shark: Shark): boolean
	return shark.Phase == "WindUp" or shark.Phase == "Charge"
end

local function sendFight(shark: Shark, state: number, progress: number)
	local ends = 0
	if fighting(shark) then
		local windUp = if shark.Phase == "WindUp" then config.WindUpSeconds else 0
		ends = shark.Since + windUp + config.ChargeSeconds - os.clock() + workspace:GetServerTimeNow()
	end
	Packets.SharkFight:FireClient(shark.Target, state, progress, ends)
end

local function underSurface(position: Vector3): Vector3
	return Vector3.new(position.X, math.min(position.Y, WaterConfig.SurfaceY - 4), position.Z)
end

local function face(shark: Shark, direction: Vector3)
	if direction.Magnitude > 0.01 then
		shark.Rig.Turn.CFrame = CFrame.lookAt(Vector3.zero, direction.Unit)
	end
end

local function enter(shark: Shark, phase: Phase)
	shark.Phase = phase
	shark.Since = os.clock()
end

local function leave(shark: Shark, away: Vector3)
	if shark.Phase == "Leave" then
		return
	end
	local wasFighting = fighting(shark)
	enter(shark, "Leave")
	local flat = Vector3.new(away.X, math.min(away.Y, 0) - 0.2, away.Z)
	shark.Away = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.yAxis
	shark.Rig.Move.MaxVelocity = config.LeaveSpeed
	shark.Rig.Move.Responsiveness = 12
	shark.Rig.Sounds.Circle:Stop()
	nextVisit[shark.Target] = os.clock() + config.ReturnSeconds
	if hunted[shark.Target] == shark then
		hunted[shark.Target] = nil
		alert(shark.Target, false)
		if wasFighting and shark.Target.Parent == Players then
			sendFight(shark, State.None, 0)
		end
	end
end

local function spawnFor(player: Player, root: BasePart, depth: number)
	local angle = random:NextNumber() * 2 * math.pi
	local offset = Vector3.new(math.cos(angle), random:NextNumber(-0.2, 0.2), math.sin(angle))
		* config.SpawnDistance
	local position = underSurface(root.Position + offset)
	local rig = SharkModel.Create(CFrame.lookAt(position, root.Position), folder :: Folder)
	rig.Move.MaxVelocity = config.Speed
	local now = os.clock()
	local shark: Shark = {
		Rig = rig,
		Target = player,
		Phase = "Approach",
		Since = now,
		Spawned = now,
		Until = 0,
		Angle = angle,
		Turn = if random:NextNumber() < 0.5 then 1 else -1,
		Reach = 0,
		Fight = SharkFight.New(now),
		Required = Progression.ZoneFor(DiveConfig.Zones, depth).FightTaps,
		Away = Vector3.zero,
	}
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
		spawnFor(player, root, depth)
	end
end

local function ring(center: Vector3, angle: number, radius: number): Vector3
	return center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
end

local function repelled(shark: Shark, offset: Vector3)
	shark.Rig.Sounds.Flee:Play()
	sendFight(shark, State.Repelled, 1)
	leave(shark, offset)
end

local function bite(shark: Shark, root: BasePart)
	shark.Rig.Sounds.Bite:Play()
	services.DiveService:SharkHit(shark.Target, shark.Rig.Root.Position)
	sendFight(
		shark,
		State.Bitten,
		SharkFight.Progress(shark.Fight, os.clock(), config.FightDecay, shark.Required)
	)
	leave(shark, shark.Rig.Root.Position - root.Position)
end

local function startFight(shark: Shark, now: number)
	enter(shark, "WindUp")
	shark.Fight = SharkFight.New(now)
	shark.Rig.Sounds.Circle:Stop()
	shark.Rig.Sounds.Charge:Play()
	sendFight(shark, State.Active, 0)
end

local function hunt(shark: Shark, root: BasePart, dt: number)
	local now = os.clock()
	local position = shark.Rig.Root.Position
	local offset = position - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local bearing = if flat.Magnitude > 0.01 then flat.Unit else Vector3.xAxis
	if shark.Phase == "Approach" then
		shark.Angle = math.atan2(bearing.Z, bearing.X)
		local goal = underSurface(ring(root.Position, shark.Angle, config.CircleRadius))
		shark.Rig.Move.Position = goal
		face(shark, goal - position)
		if flat.Magnitude <= config.CircleRadius + 6 then
			enter(shark, "Circle")
			shark.Until = now + random:NextNumber(config.CircleSeconds[1], config.CircleSeconds[2])
			shark.Rig.Sounds.Circle:Play()
		end
	elseif shark.Phase == "Circle" then
		shark.Angle += shark.Turn * config.CircleSpeed / config.CircleRadius * dt
		local bob = Vector3.new(0, math.sin(now * 0.8) * 2, 0)
		local goal = underSurface(ring(root.Position, shark.Angle, config.CircleRadius) + bob)
		shark.Rig.Move.Position = goal
		face(shark, Vector3.new(-math.sin(shark.Angle), 0, math.cos(shark.Angle)) * shark.Turn)
		if now >= shark.Until then
			startFight(shark, now)
		end
	elseif shark.Phase == "WindUp" then
		shark.Rig.Move.Position = underSurface(root.Position + bearing * (config.CircleRadius + 4))
		face(shark, -offset)
		if now - shark.Since >= config.WindUpSeconds then
			enter(shark, "Charge")
			shark.Reach = math.max(offset.Magnitude, config.AttackRange * 2)
			shark.Rig.Move.MaxVelocity = 80
			shark.Rig.Move.Responsiveness = 40
		end
	elseif shark.Phase == "Charge" then
		local elapsedCharge = now - shark.Since
		local progress = math.min(elapsedCharge / config.ChargeSeconds, 1)
		local distance = math.max(shark.Reach * (1 - progress) ^ 1.4, config.AttackRange * 0.5)
		local direction = if offset.Magnitude > 0.01 then offset.Unit else bearing
		shark.Rig.Move.Position = underSurface(root.Position + direction * distance)
		face(shark, -offset)
		if offset.Magnitude <= config.AttackRange or elapsedCharge >= config.ChargeSeconds + 0.6 then
			bite(shark, root)
		end
	end
end

local function update(shark: Shark, dt: number): boolean
	if shark.Phase ~= "Leave" then
		local target = shark.Target
		local root = rootOf(target)
		if not root or target.Parent ~= Players or not services.DiveService:IsUnderwater(target) then
			leave(shark, shark.Rig.Root.CFrame.LookVector)
		elseif os.clock() - shark.Spawned > config.MaxChaseSeconds and not fighting(shark) then
			leave(shark, shark.Rig.Root.Position - root.Position)
		else
			hunt(shark, root, dt)
		end
	end
	if shark.Phase == "Leave" then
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
		if not update(sharks[index], dt) then
			table.remove(sharks, index)
		end
	end
end

local function tap(player: Player)
	if not tapLimit:Allow(player) then
		return
	end
	local shark = hunted[player]
	local root = rootOf(player)
	if not shark or not root or not fighting(shark) then
		return
	end
	local now = os.clock()
	shark.Fight = SharkFight.Tap(shark.Fight, now, config.FightDecay)
	local progress = SharkFight.Progress(shark.Fight, now, config.FightDecay, shark.Required)
	if progress >= 1 then
		repelled(shark, shark.Rig.Root.Position - root.Position)
	else
		sendFight(shark, State.Active, progress)
	end
end

function SharkService.Init(_self: any, registry: { [string]: any })
	services = registry
end

function SharkService.Start(_self: any)
	local sharkFolder = Instance.new("Folder")
	sharkFolder.Name = "Sharks"
	sharkFolder.Parent = workspace
	folder = sharkFolder
	table.insert(connections, Packets.SharkTap.OnServerEvent:Connect(tap))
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
			tapLimit:Remove(player)
		end)
	)
end

function SharkService.Destroy(_self: any)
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
