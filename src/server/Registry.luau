--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Lifecycle)

local services: { Lifecycle.System } = {
	require(script.Parent.Services.DataService),
	require(script.Parent.Services.PurchaseService),
	require(script.Parent.Services.GameService),
	require(script.Parent.Services.LootService),
	require(script.Parent.Services.DiveService),
	require(script.Parent.Services.SharkService),
	require(script.Parent.Services.ShopService),
	require(script.Parent.Services.GearService),
	require(script.Parent.Services.ComponentService),
}

return services
