--!strict

export type Stack = { Count: number, Value: number }

export type Upgrades = {
	AirTank: number,
	SwimSpeed: number,
	UseRange: number,
}

export type Data = {
	SchemaVersion: number,
	Cash: number,
	LastSeenAt: number,
	Receipts: { [string]: number },
	Inventory: { [string]: Stack },
	Upgrades: Upgrades,
	PickupTier: number,
	Detectors: { [string]: boolean },
	Detector: string,
	Cosmetic: string,
}

local PlayerData = {}

PlayerData.Template = {
	SchemaVersion = 1,
	Cash = 0,
	LastSeenAt = 0,
	Receipts = {},
	Inventory = {},
	Upgrades = { AirTank = 0, SwimSpeed = 0, UseRange = 0 },
	PickupTier = 1,
	Detectors = { HotCold = true },
	Detector = "HotCold",
	Cosmetic = "Standard",
} :: Data

local function natural(value: any): boolean
	return type(value) == "number"
		and value == value
		and math.abs(value) < math.huge
		and value >= 0
		and value % 1 == 0
end

local function optionalMap(value: any, check: (key: any, entry: any) -> boolean): boolean
	if value == nil then
		return true
	end
	if type(value) ~= "table" then
		return false
	end
	for key, entry in value do
		if not check(key, entry) then
			return false
		end
	end
	return true
end

local function validReceipt(purchaseId: any, grantedAt: any): boolean
	return type(purchaseId) == "string" and #purchaseId > 0 and natural(grantedAt)
end

local function validStack(id: any, stack: any): boolean
	return type(id) == "string" and type(stack) == "table" and natural(stack.Count) and natural(stack.Value)
end

local function validLevel(name: any, level: any): boolean
	return type(name) == "string" and natural(level)
end

local function validOwned(id: any, owned: any): boolean
	return type(id) == "string" and type(owned) == "boolean"
end

local function validScalars(data: any): boolean
	for _, key in { "Cash", "LastSeenAt", "PickupTier" } do
		if data[key] ~= nil and not natural(data[key]) then
			return false
		end
	end
	for _, key in { "Detector", "Cosmetic" } do
		if data[key] ~= nil and type(data[key]) ~= "string" then
			return false
		end
	end
	return true
end

function PlayerData.Validate(data: any): boolean
	if type(data) ~= "table" or (data.SchemaVersion ~= nil and data.SchemaVersion ~= 1) then
		return false
	end
	return validScalars(data)
		and optionalMap(data.Receipts, validReceipt)
		and optionalMap(data.Inventory, validStack)
		and optionalMap(data.Upgrades, validLevel)
		and optionalMap(data.Detectors, validOwned)
end

function PlayerData.Migrate(_data: any) end

return PlayerData
