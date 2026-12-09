--!strict

local Debris = game:GetService("Debris")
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
	Position: Vector3,
	Marker: BasePart,
}

local LootService = { Name = "LootService" }
local treasures: { [number]: Treasure } = {}
local counts: { [string]: number } = {}
local nextUid = 0
local folder: Folder? = nil
local revealed: Folder? = nil
local refill: thread? = nil
local random = Random.new()
local revealSeconds = 1.6

local function spawnOne(pools: { [string]: { string } }): boolean
	for _ = 1, LootConfig.Spawn.Attempts do
		local spot = Placement.Find(random)
		local pool = spot and pools[spot.Zone]
		local wanted = spot and (LootConfig.Spawn.Counts :: any)[spot.Zone] or 0
		if spot and pool and #pool > 0 and (counts[spot.Zone] or 0) < wanted then
			local itemId = pool[random:NextInteger(1, #pool)]
			local item = LootConfig.Items[itemId]
			local marker = Placement.Marker(spot.Position)
			nextUid += 1
			marker:SetAttribute("Uid", nextUid)
			marker.Parent = folder
			treasures[nextUid] = {
				ItemId = itemId,
				Value = Progression.ItemValue(item.Value, spot.Depth, DiveConfig.ValuePerDepth),
				Zone = spot.Zone,
				Position = spot.Position,
				Marker = marker,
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
		for _ = 1, math.min(missing(), LootConfig.Spawn.PerRefill) do
			spawnOne(map.Pools)
		end
		task.wait(LootConfig.Spawn.RefillSeconds)
	end
end

local function reveal(treasure: Treasure, player: Player)
	local instance = Placement.Build(treasure.ItemId, treasure.Position, random)
	instance:SetAttribute("Collector", player.UserId)
	instance.Parent = revealed
	Debris:AddItem(instance, revealSeconds)
end

function LootService.Init(_self: any, _services: { [string]: any }) end

function LootService.Start(_self: any)
	local treasuresFolder = Instance.new("Folder")
	treasuresFolder.Name = "Treasures"
	treasuresFolder.Parent = workspace
	folder = treasuresFolder
	local revealedFolder = Instance.new("Folder")
	revealedFolder.Name = "Revealed"
	revealedFolder.Parent = workspace
	revealed = revealedFolder
	refill = task.spawn(fill)
end

function LootService.SandBelow(_self: any, position: Vector3, reach: number): Vector3?
	return Placement.SandBelow(position, reach)
end

function LootService.Dig(_self: any, player: Player, spot: Vector3, radius: number): (string?, number)
	local best, bestUid, bestDistance = nil, nil, radius
	for uid, treasure in treasures do
		local distance = (treasure.Position - spot).Magnitude
		if distance <= bestDistance then
			best, bestUid, bestDistance = treasure, uid, distance
		end
	end
	if not best or not bestUid then
		return nil, 0
	end
	treasures[bestUid] = nil
	counts[best.Zone] -= 1
	best.Marker:Destroy()
	reveal(best, player)
	return best.ItemId, best.Value
end

function LootService.Destroy(_self: any)
	if refill then
		task.cancel(refill)
		refill = nil
	end
	if folder then
		folder:Destroy()
	end
	if revealed then
		revealed:Destroy()
	end
	folder, revealed = nil, nil
	table.clear(treasures)
	table.clear(counts)
end

return LootService
