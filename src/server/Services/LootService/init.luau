--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local LootConfig = require(ReplicatedStorage.Config.LootConfig)
local Progression = require(ReplicatedStorage.Rules.Progression)
local Placement = require(script.Placement)

type Treasure = {
	ItemId: string,
	Value: number,
	Zone: string,
	Instance: PVInstance,
}

local LootService = { Name = "LootService" }
local treasures: { [number]: Treasure } = {}
local counts: { [string]: number } = {}
local nextUid = 0
local folder: Folder? = nil
local refill: thread? = nil
local random = Random.new()
local warnedMap = false

local function mapParams(): RaycastParams?
	local map = workspace:FindFirstChild("Map")
	if not map then
		if not warnedMap then
			warnedMap = true
			warn("[LootService] Workspace.Map is missing; no treasure spawns")
		end
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	return params
end

local function spawnOne(params: RaycastParams, pools: { [string]: { string } }): boolean
	for _ = 1, LootConfig.Spawn.Attempts do
		local spot = Placement.Find(params, random)
		local pool = spot and pools[spot.Zone]
		local wanted = spot and (LootConfig.Spawn.Counts :: any)[spot.Zone] or 0
		if spot and pool and #pool > 0 and (counts[spot.Zone] or 0) < wanted then
			local itemId = pool[random:NextInteger(1, #pool)]
			local item = LootConfig.Items[itemId]
			local instance = Placement.Build(itemId, spot, random)
			nextUid += 1
			instance:SetAttribute("Uid", nextUid)
			instance.Parent = folder
			treasures[nextUid] = {
				ItemId = itemId,
				Value = Progression.ItemValue(item.Value, spot.Depth, DiveConfig.ValuePerDepth),
				Zone = spot.Zone,
				Instance = instance,
			}
			counts[spot.Zone] = (counts[spot.Zone] or 0) + 1
			return true
		end
	end
	return false
end

local function missing(): number
	local total = 0
	for zone, wanted in LootConfig.Spawn.Counts :: { [string]: number } do
		total += math.max(0, wanted - (counts[zone] or 0))
	end
	return total
end

local function fill()
	local map = LootConfig.Maps[GameConfig.Map]
	if not map then
		warn(`[LootService] Unknown map {GameConfig.Map} in GameConfig`)
		return
	end
	while true do
		local params = mapParams()
		if params then
			local budget = math.min(missing(), LootConfig.Spawn.PerRefill)
			for _ = 1, budget do
				spawnOne(params, map.Pools)
			end
		end
		task.wait(LootConfig.Spawn.RefillSeconds)
	end
end

function LootService.Init(_self: any, _services: { [string]: any }) end

function LootService.Start(_self: any)
	local treasuresFolder = Instance.new("Folder")
	treasuresFolder.Name = "Treasures"
	treasuresFolder.Parent = workspace
	folder = treasuresFolder
	refill = task.spawn(fill)
end

function LootService.Take(_self: any, uid: number, position: Vector3, range: number): (string?, number)
	local treasure = treasures[uid]
	if not treasure or (treasure.Instance:GetPivot().Position - position).Magnitude > range then
		return nil, 0
	end
	treasures[uid] = nil
	counts[treasure.Zone] -= 1
	treasure.Instance:Destroy()
	return treasure.ItemId, treasure.Value
end

function LootService.Destroy(_self: any)
	if refill then
		task.cancel(refill)
		refill = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(treasures)
	table.clear(counts)
end

return LootService
