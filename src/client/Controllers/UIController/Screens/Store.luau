--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PassConfig = require(ReplicatedStorage.Config.PassConfig)
local Packets = require(ReplicatedStorage.Packets)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Types)
local Label = require(script.Parent.Parent.Widgets.Label)
local Modal = require(script.Parent.Parent.Widgets.Modal)
local Row = require(script.Parent.Parent.Widgets.Row)
local ScrollList = require(script.Parent.Parent.Widgets.ScrollList)

local function attribute(name: string): () -> boolean
	local player = Players.LocalPlayer
	local value = Vide.source(player:GetAttribute(name) == true)
	local connection = player:GetAttributeChangedSignal(name):Connect(function()
		value(player:GetAttribute(name) == true)
	end)
	Vide.cleanup(function()
		connection:Disconnect()
	end)
	return function()
		return value()
	end
end

local function prompt(passKey: string)
	local pass = PassConfig.Passes[passKey]
	if pass and pass.Id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, pass.Id)
	end
end

local function heading(text: string, order: number): GuiObject
	return Label({
		Name = "Heading",
		Text = text,
		Font = Theme.Fonts.Heavy,
		Color = Theme.Colors.TextMuted,
		LayoutOrder = order,
	})
end

local function passRow(key: string, order: number): GuiObject
	local pass = PassConfig.Passes[key]
	local owned = attribute(key)
	return Row({
		Name = key,
		Title = pass.Name,
		Action = function()
			return if owned() then "Куплено" elseif pass.Id == 0 then "Скоро" else "Купить"
		end,
		Disabled = function()
			return owned() or pass.Id == 0
		end,
		Activated = function()
			prompt(key)
		end,
		LayoutOrder = order,
	})
end

local function cosmeticRow(context: Types.Context, id: string, order: number): GuiObject
	local cosmetic = PassConfig.Cosmetics[id]
	local equipped = context.Data({ "Cosmetic" })
	local passKey = cosmetic.Pass
	local pass = if passKey then PassConfig.Passes[passKey] else nil
	local owned: () -> boolean = if passKey
		then attribute(passKey)
		else function()
			return true
		end
	return Row({
		Name = id,
		Title = cosmetic.Name,
		Detail = "Цвет снаряжения",
		Action = function()
			if equipped() == id then
				return "Надето"
			end
			return if owned()
				then "Надеть"
				elseif pass and pass.Id ~= 0 then "Купить"
				else "Скоро"
		end,
		Disabled = function()
			return equipped() == id or (not owned() and (pass == nil or pass.Id == 0))
		end,
		Activated = function()
			if owned() then
				task.spawn(function()
					Packets.EquipCosmetic:Fire(id)
				end)
			elseif passKey then
				prompt(passKey)
			end
		end,
		LayoutOrder = order,
	})
end

local Store: Types.Screen = {
	Layer = "Modal",
	Hotkeys = { Enum.KeyCode.B },
	Render = function(context: Types.Context): GuiObject
		local rows: { any } = { heading("Возможности", 0) }
		for index, key in PassConfig.PassOrder do
			table.insert(rows, passRow(key, index))
		end
		table.insert(rows, heading("Косметика", 10))
		for index, id in PassConfig.CosmeticOrder do
			table.insert(rows, cosmeticRow(context, id, 10 + index))
		end
		return Modal({
			Context = context,
			Title = "Магазин",
			Size = Vector2.new(640, 400),
			Children = { ScrollList({ Name = "Items", Children = rows }) },
		})
	end,
}

return Store
