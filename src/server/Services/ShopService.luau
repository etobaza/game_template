--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Packets = require(ReplicatedStorage.Packets)
local Bag = require(ReplicatedStorage.Rules.Bag)
local Progression = require(ReplicatedStorage.Rules.Progression)
local RateLimit = require(ReplicatedStorage.Utils.RateLimit)

local ShopService = { Name = "ShopService" }
local services: { [string]: any } = {}
local buyLimit = RateLimit.new(5, 1)
local equipLimit = RateLimit.new(5, 1)
local sellLimit = RateLimit.new(2, 1)
local playerRemoving: RBXScriptConnection? = nil

local function near(player: Player, tag: string): boolean
	local character = player.Character
	if not character then
		return false
	end
	local position = character:GetPivot().Position
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsA("PVInstance") and instance:IsDescendantOf(workspace) then
			if (instance:GetPivot().Position - position).Magnitude <= DiveConfig.InteractRange + 4 then
				return true
			end
		end
	end
	return false
end

local function indexOf<T>(list: { T }, id: string): number?
	for index, entry in list do
		if (entry :: any).Id == id then
			return index
		end
	end
	return nil
end

local function charge(player: Player, cost: number): boolean
	local data = services.DataService:GetData(player)
	return data ~= nil and data.Cash >= cost and services.DataService:AdjustCash(player, -cost)
end

local function buyUpgrade(player: Player, data: any, id: string): boolean
	local upgrade = (DiveConfig.Upgrades :: any)[id]
	local level = data.Upgrades[id]
	if not upgrade or type(level) ~= "number" then
		return false
	end
	local cost = Progression.UpgradeCost(upgrade, level)
	if not cost or not charge(player, cost) then
		return false
	end
	return services.DataService:Set(player, { "Upgrades", id }, level + 1)
end

local function buyTool(player: Player, data: any, id: string): boolean
	local index = indexOf(DiveConfig.PickupTools, id)
	if index ~= data.PickupTier + 1 then
		return false
	end
	local tool = DiveConfig.PickupTools[index :: number]
	if not charge(player, tool.Cost) then
		return false
	end
	return services.DataService:Set(player, { "PickupTier" }, index)
end

local function buyDetector(player: Player, data: any, id: string): boolean
	local index = indexOf(DiveConfig.Detectors, id)
	if not index or data.Detectors[id] then
		return false
	end
	local previous = DiveConfig.Detectors[index - 1]
	if previous and not data.Detectors[previous.Id] then
		return false
	end
	if not charge(player, DiveConfig.Detectors[index].Cost) then
		return false
	end
	services.DataService:Set(player, { "Detectors", id }, true)
	return services.DataService:Set(player, { "Detector" }, id)
end

local buyers: { [string]: (Player, any, string) -> boolean } = {
	Upgrade = buyUpgrade,
	Tool = buyTool,
	Detector = buyDetector,
}

local function buy(player: Player, kind: string, id: string): boolean
	if not buyLimit:Allow(player) or type(kind) ~= "string" or type(id) ~= "string" then
		return false
	end
	local buyer = buyers[kind]
	local data = services.DataService:GetData(player)
	if not buyer or not data or not near(player, "Shop") then
		return false
	end
	return buyer(player, data, id)
end

local function equipDetector(player: Player, id: string): boolean
	if not equipLimit:Allow(player) or type(id) ~= "string" then
		return false
	end
	local data = services.DataService:GetData(player)
	if not data or data.Detectors[id] ~= true then
		return false
	end
	return services.DataService:Set(player, { "Detector" }, id)
end

local function sell(player: Player): number
	if not sellLimit:Allow(player) or not near(player, "Trader") then
		return 0
	end
	local data = services.DataService:GetData(player)
	if not data then
		return 0
	end
	local total = math.min(Bag.InventoryTotal(data.Inventory), 4294967295)
	if total <= 0 or not services.DataService:AdjustCash(player, total) then
		return 0
	end
	services.DataService:Set(player, { "Inventory" }, {})
	return total
end

function ShopService.Init(_self: any, registry: { [string]: any })
	services = registry
end

function ShopService.Start(_self: any)
	Packets.Buy.OnServerInvoke = buy
	Packets.EquipDetector.OnServerInvoke = equipDetector
	Packets.SellLoot.OnServerInvoke = sell
	playerRemoving = Players.PlayerRemoving:Connect(function(player: Player)
		buyLimit:Remove(player)
		equipLimit:Remove(player)
		sellLimit:Remove(player)
	end)
end

function ShopService.Destroy(_self: any)
	Packets.Buy.OnServerInvoke = nil
	Packets.EquipDetector.OnServerInvoke = nil
	Packets.SellLoot.OnServerInvoke = nil
	if playerRemoving then
		playerRemoving:Disconnect()
		playerRemoving = nil
	end
end

return ShopService
