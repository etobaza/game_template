--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Packets = require(ReplicatedStorage.Packets)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Progression = require(ReplicatedStorage.Rules.Progression)
local Theme = require(script.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Types)
local Label = require(script.Parent.Parent.Widgets.Label)
local Modal = require(script.Parent.Parent.Widgets.Modal)
local Row = require(script.Parent.Parent.Widgets.Row)
local ScrollList = require(script.Parent.Parent.Widgets.ScrollList)

local upgradeDetails: { [string]: (level: number) -> string } = {
	AirTank = function(level)
		return `{Progression.MaxAir(DiveConfig.Air.Base, DiveConfig.Air.PerLevel, level)} с воздуха`
	end,
	SwimSpeed = function(level)
		return `Скорость {Progression.SwimSpeed(
			DiveConfig.Swim.BaseSpeed,
			DiveConfig.Swim.PerLevel,
			level
		)}`
	end,
	UseRange = function(level)
		return `+{level * DiveConfig.UseRangePerLevel} к дальности`
	end,
}

local function heading(text: string, order: number): GuiObject
	return Label({
		Name = "Heading",
		Text = text,
		Font = Theme.Fonts.Heavy,
		Color = Theme.Colors.TextMuted,
		LayoutOrder = order,
	})
end

local Shop: Types.Screen = {
	Layer = "Modal",
	Render = function(context: Types.Context): GuiObject
		local cash = context.Data({ "Cash" })
		local upgrades = context.Data({ "Upgrades" })
		local tier = context.Data({ "PickupTier" })
		local owned = context.Data({ "Detectors" })
		local equipped = context.Data({ "Detector" })
		local busy = Vide.source(false)

		local function afford(cost: number?): boolean
			local current = cash()
			return cost ~= nil and type(current) == "number" and current >= cost and not busy()
		end

		local function send(request: () -> any)
			busy(true)
			task.spawn(function()
				request()
				busy(false)
			end)
		end

		local function level(id: string): number
			local current = upgrades()
			return if type(current) == "table" and type(current[id]) == "number" then current[id] else 0
		end

		local function currentTier(): number
			local current = tier()
			return if type(current) == "number" then current else 1
		end

		local rows: { any } = { heading("Улучшения", 0) }
		for index, id in DiveConfig.UpgradeOrder do
			local upgrade = (DiveConfig.Upgrades :: any)[id]
			local function cost(): number?
				return Progression.UpgradeCost(upgrade, level(id))
			end
			table.insert(
				rows,
				Row({
					Name = id,
					Title = function()
						return `{upgrade.Name} · {level(id)}/{upgrade.MaxLevel}`
					end,
					Detail = function()
						return upgradeDetails[id](level(id))
					end,
					Action = function()
						local price = cost()
						return if price then `${price}` else "Макс."
					end,
					Disabled = function()
						return not afford(cost())
					end,
					Activated = function()
						send(function()
							return Packets.Buy:Fire("Upgrade", id)
						end)
					end,
					LayoutOrder = index,
				})
			)
		end

		table.insert(rows, heading("Инструмент подбора", 10))
		for index, tool in DiveConfig.PickupTools do
			table.insert(
				rows,
				Row({
					Name = tool.Id,
					Title = tool.Name,
					Detail = `Дальность {tool.Range} · копает {tool.DigTime} с`,
					Action = function()
						local current = currentTier()
						return if index <= current then "Есть" else `${tool.Cost}`
					end,
					Disabled = function()
						return index ~= currentTier() + 1 or not afford(tool.Cost)
					end,
					Activated = function()
						send(function()
							return Packets.Buy:Fire("Tool", tool.Id)
						end)
					end,
					LayoutOrder = 10 + index,
				})
			)
		end

		table.insert(rows, heading("Металлоискатели", 20))
		local function ownsDetector(id: string): boolean
			local current = owned()
			return type(current) == "table" and current[id] == true
		end
		for index, detector in DiveConfig.Detectors do
			local previous = DiveConfig.Detectors[index - 1]
			local function has(): boolean
				return ownsDetector(detector.Id)
			end
			table.insert(
				rows,
				Row({
					Name = detector.Id,
					Title = detector.Name,
					Detail = `Радиус {detector.Range}`,
					Action = function()
						if equipped() == detector.Id then
							return "Выбран"
						end
						return if has() then "Выбрать" else `${detector.Cost}`
					end,
					Disabled = function()
						if equipped() == detector.Id or busy() then
							return true
						end
						if has() then
							return false
						end
						return (previous ~= nil and not ownsDetector(previous.Id))
							or not afford(detector.Cost)
					end,
					Activated = function()
						send(function()
							if has() then
								return Packets.EquipDetector:Fire(detector.Id)
							end
							return Packets.Buy:Fire("Detector", detector.Id)
						end)
					end,
					LayoutOrder = 20 + index,
				})
			)
		end

		return Modal({
			Context = context,
			Title = function()
				local current = cash()
				return if type(current) == "number"
					then `Снаряжение · ${current}`
					else "Снаряжение"
			end,
			Size = Vector2.new(720, 400),
			Children = { ScrollList({ Name = "Items", Children = rows }) },
		})
	end,
}

return Shop
