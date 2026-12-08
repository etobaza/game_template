--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local LootConfig = require(ReplicatedStorage.Config.LootConfig)
local Packets = require(ReplicatedStorage.Packets)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Bag = require(ReplicatedStorage.Rules.Bag)
local Theme = require(script.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Types)
local Button = require(script.Parent.Parent.Widgets.Button)
local Label = require(script.Parent.Parent.Widgets.Label)
local Modal = require(script.Parent.Parent.Widgets.Modal)
local Row = require(script.Parent.Parent.Widgets.Row)
local ScrollList = require(script.Parent.Parent.Widgets.ScrollList)

local create = Vide.create

type Entry = { Id: string, Count: number, Value: number }

local Trader: Types.Screen = {
	Layer = "Modal",
	Render = function(context: Types.Context): GuiObject
		local inventory = context.Data({ "Inventory" })
		local busy = Vide.source(false)
		local map = LootConfig.Maps[GameConfig.Map]

		local function entries(): { Entry }
			local current = inventory()
			local list = {}
			if type(current) == "table" then
				for id, stack in current do
					table.insert(list, { Id = id, Count = stack.Count, Value = stack.Value })
				end
			end
			table.sort(list, function(a, b)
				return a.Value > b.Value
			end)
			return list
		end

		local function total(): number
			local current = inventory()
			return if type(current) == "table" then Bag.InventoryTotal(current) else 0
		end

		return Modal({
			Context = context,
			Title = if map then map.Trader else "Торговец",
			Size = Vector2.new(640, 400),
			Children = {
				ScrollList({
					Name = "Items",
					Size = UDim2.new(1, 0, 1, -Theme.ButtonSize.Y - Theme.Spacing.Medium),
					Children = {
						Vide.indexes(entries, function(entry: () -> Entry, index: number)
							local item = function()
								return LootConfig.Items[entry().Id]
							end
							return Row({
								Name = "Item",
								Title = function()
									local current = item()
									return `{if current then current.Name else entry().Id} ×{entry().Count}`
								end,
								Detail = function()
									return `${entry().Value}`
								end,
								LayoutOrder = index,
							})
						end),
						Label({
							Name = "Empty",
							Text = "Пока нечего продать",
							Color = Theme.Colors.TextMuted,
							Visible = function()
								return #entries() == 0
							end,
						}),
					},
				}),
				create("Frame")({
					Name = "Footer",
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Size = UDim2.new(1, 0, 0, Theme.ButtonSize.Y),
					BackgroundTransparency = 1,
					[1] = {
						Label({
							Name = "Total",
							Text = function()
								return `Итого: ${total()}`
							end,
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.fromScale(0, 0.5),
							Size = UDim2.new(1, -Theme.ButtonSize.X - Theme.Spacing.Medium, 0, 0),
							TextSize = Theme.TextSize.Title,
							Font = Theme.Fonts.Heavy,
							Wrapped = false,
						}),
						Button({
							Name = "SellAll",
							Text = "Продать всё",
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.fromScale(1, 0),
							Disabled = function()
								return busy() or total() <= 0
							end,
							Activated = function()
								busy(true)
								task.spawn(function()
									local earned = Packets.SellLoot:Fire()
									busy(false)
									if earned and earned > 0 then
										context.Controllers.DiveController:Toast(
											`Продано на ${earned}`
										)
									end
								end)
							end,
						}),
					},
				}),
			},
		})
	end,
}

return Trader
