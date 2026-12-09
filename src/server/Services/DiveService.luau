--!strict

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Packets = require(ReplicatedStorage.Packets)
local Bag = require(ReplicatedStorage.Rules.Bag)
local Progression = require(ReplicatedStorage.Rules.Progression)
local RateLimit = require(ReplicatedStorage.Utils.RateLimit)

type State = {
	Air: number,
	MaxAir: number,
	Rate: number,
	Depth: number,
	Underwater: boolean,
	Bag: { Bag.Item },
	LastDig: number,
	SyncedAt: number,
}

local DiveService = { Name = "DiveService" }
local services: { [string]: any } = {}
local states: { [Player]: State } = {}
local connections: { RBXScriptConnection } = {}
local digLimit = RateLimit.new(6, 1)
local tickSeconds = 0.2
local syncSeconds = 3
local elapsed = 0

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function sync(player: Player, state: State)
	state.SyncedAt = os.clock()
	Packets.DiveState:FireClient(player, state.Air, state.MaxAir, state.Rate, workspace:GetServerTimeNow())
end

local function sendBag(player: Player, state: State)
	Packets.Bag:FireClient(player, #state.Bag, math.min(Bag.Total(state.Bag), 4294967295))
end

local function stateOf(player: Player): State?
	local state = states[player]
	if state then
		return state
	end
	local data = services.DataService:GetData(player)
	if not data then
		return nil
	end
	local maxAir = Progression.MaxAir(DiveConfig.Air.Base, DiveConfig.Air.PerLevel, data.Upgrades.AirTank)
	local created: State = {
		Air = maxAir,
		MaxAir = maxAir,
		Rate = 0,
		Depth = 0,
		Underwater = false,
		Bag = {},
		LastDig = 0,
		SyncedAt = 0,
	}
	states[player] = created
	sync(player, created)
	return created
end

local function secure(player: Player, state: State)
	local data = services.DataService:GetData(player)
	if not data then
		return
	end
	local count, value = #state.Bag, Bag.Total(state.Bag)
	services.DataService:Set(player, { "Inventory" }, Bag.Merge(data.Inventory, state.Bag))
	services.DataService:RequestSave(player)
	state.Bag = {}
	sendBag(player, state)
	Packets.Secured:FireClient(player, count, math.min(value, 4294967295))
end

local function spawnCFrame(): CFrame
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.CFrame + Vector3.new(0, 4, 0) else CFrame.new(0, WaterConfig.SurfaceY + 8, 0)
end

local function outOfAir(player: Player, state: State)
	state.Bag = Bag.Scale(state.Bag, DiveConfig.AirOutKeep)
	state.Air = state.MaxAir
	sendBag(player, state)
	Packets.Blackout:FireClient(player)
	task.delay(0.6, function()
		local character = player.Character
		if character and player.Parent == Players then
			character:PivotTo(spawnCFrame())
		end
	end)
end

local function step(player: Player, state: State, dt: number)
	local data = services.DataService:GetData(player)
	local root = rootOf(player)
	if not data or not root then
		return
	end
	state.MaxAir = Progression.MaxAir(DiveConfig.Air.Base, DiveConfig.Air.PerLevel, data.Upgrades.AirTank)
	state.Depth = WaterConfig.SurfaceY - root.Position.Y
	local underwater = state.Depth > DiveConfig.UnderwaterDepth
	local previousRate = state.Rate
	if underwater then
		state.Air -= DiveConfig.Air.DrainPerSecond * dt
		if state.Air <= 0 then
			outOfAir(player, state)
		end
	else
		if #state.Bag > 0 then
			secure(player, state)
		end
		state.Air = math.min(state.MaxAir, state.Air + DiveConfig.Air.RefillPerSecond * dt)
	end
	state.Rate = if underwater
		then -DiveConfig.Air.DrainPerSecond
		elseif state.Air < state.MaxAir then DiveConfig.Air.RefillPerSecond
		else 0
	local changed = underwater ~= state.Underwater or previousRate ~= state.Rate
	state.Underwater = underwater
	if changed or os.clock() - state.SyncedAt > syncSeconds then
		sync(player, state)
	end
end

local function finite(vector: Vector3): boolean
	return vector.X == vector.X and vector.Y == vector.Y and vector.Z == vector.Z and vector.Magnitude < 1e6
end

local function dig(player: Player, spot: Vector3): number
	if not digLimit:Allow(player) then
		return 0
	end
	local state = stateOf(player)
	local data = services.DataService:GetData(player)
	local root = rootOf(player)
	if not state or not data or not root or typeof(spot) ~= "Vector3" or not finite(spot) then
		return 0
	end
	local tool = DiveConfig.PickupTools[data.PickupTier] or DiveConfig.PickupTools[1]
	local now = os.clock()
	if now - state.LastDig < tool.DigTime * (1 - DiveConfig.Dig.Tolerance) then
		return 0
	end
	local range = Progression.UseRange(tool, DiveConfig.UseRangePerLevel, data.Upgrades.UseRange)
	if (spot - root.Position).Magnitude > range + DiveConfig.UseRangeTolerance then
		return 0
	end
	local sand = services.LootService:SandBelow(spot, DiveConfig.Dig.SurfaceReach)
	if not sand then
		return 0
	end
	state.LastDig = now
	local itemId, value = services.LootService:Dig(player, sand, tool.DigRadius)
	if not itemId then
		return 0
	end
	table.insert(state.Bag, { Id = itemId, Value = value })
	sendBag(player, state)
	return value
end

function DiveService.Init(_self: any, registry: { [string]: any })
	services = registry
	local group = DiveConfig.Swim.LimbGroup
	if not PhysicsService:IsCollisionGroupRegistered(group) then
		PhysicsService:RegisterCollisionGroup(group)
	end
	PhysicsService:CollisionGroupSetCollidable(group, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(group, group, false)
end

function DiveService.Start(_self: any)
	Packets.Dig.OnServerInvoke = dig
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			if elapsed < tickSeconds then
				return
			end
			local delta = elapsed
			elapsed = 0
			for _, player in Players:GetPlayers() do
				local state = stateOf(player)
				if state then
					step(player, state, delta)
				end
			end
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			states[player] = nil
			digLimit:Remove(player)
		end)
	)
end

function DiveService.IsUnderwater(_self: any, player: Player): boolean
	local state = states[player]
	return state ~= nil and state.Underwater
end

function DiveService.GetDepth(_self: any, player: Player): number
	local state = states[player]
	return if state then state.Depth else 0
end

function DiveService.SharkHit(_self: any, player: Player, from: Vector3)
	local state = states[player]
	local root = rootOf(player)
	if not state or not state.Underwater or not root then
		return
	end
	state.Air = math.max(0, state.Air - DiveConfig.Shark.AirLoss)
	state.Bag = Bag.Scale(state.Bag, DiveConfig.Shark.Keep)
	sendBag(player, state)
	sync(player, state)
	local away = root.Position - from
	local direction = if away.Magnitude > 0.01 then away.Unit else Vector3.yAxis
	Packets.SharkHit:FireClient(player, direction)
end

function DiveService.Destroy(_self: any)
	Packets.Dig.OnServerInvoke = nil
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(states)
end

return DiveService
