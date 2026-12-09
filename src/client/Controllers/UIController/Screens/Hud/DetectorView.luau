--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Parent.Types)
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Label = require(script.Parent.Parent.Parent.Widgets.Label)

local create = Vide.create

export type Props = {
	Context: Types.Context,
	LayoutOrder: number?,
}

type Reading = {
	Kind: string,
	Heat: number,
	Stage: number,
	Angle: number,
	Vertical: number,
	Distance: number,
	Blips: { Vector2 },
}

local size = 150

local function round(): Instance
	return create("UICorner")({ CornerRadius = UDim.new(0.5, 0) })
end

local function caption(text: () -> string): GuiObject
	return Label({
		Name = "Caption",
		Text = text,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -Theme.Spacing.Small),
		AutomaticSize = Enum.AutomaticSize.Y,
		XAlignment = Enum.TextXAlignment.Center,
		TextSize = Theme.TextSize.Caption,
		Font = Theme.Fonts.Bold,
		Outlined = true,
	})
end

local stages = DiveConfig.DetectorStages
local pip = 12

local function hotCold(reading: () -> Reading?): GuiObject
	local function stage(): number
		local current = reading()
		return if current then current.Stage else 0
	end
	local function heat(): number
		return stage() / #stages
	end
	local pips = {}
	for index = 1, #stages do
		pips[index] = create("Frame")({
			Name = `Pip{index}`,
			LayoutOrder = index,
			Size = UDim2.fromOffset(pip, pip),
			BackgroundColor3 = function()
				return if stage() >= index
					then Theme.Colors.Cold:Lerp(Theme.Colors.Negative, index / #stages)
					else Theme.Colors.Surface
			end,
			[1] = { round() },
		})
	end
	return create("Frame")({
		Name = "HotCold",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[1] = {
			create("Frame")({
				Name = "Lamp",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.36),
				Size = UDim2.fromOffset(64, 64),
				BackgroundColor3 = function()
					return Theme.Colors.Cold:Lerp(Theme.Colors.Negative, heat())
				end,
				[1] = { round() },
			}),
			create("Frame")({
				Name = "Stages",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.68),
				Size = UDim2.fromOffset(#stages * (pip + 3), pip),
				BackgroundTransparency = 1,
				[1] = {
					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 3),
					}),
					pips,
				},
			}),
			caption(function()
				local entry = stages[stage()]
				return if entry then entry.Name else "Nothing"
			end),
		},
	})
end

local function direction(reading: () -> Reading?): GuiObject
	return create("Frame")({
		Name = "Direction",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[1] = {
			create("TextLabel")({
				Name = "Arrow",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.42),
				Size = UDim2.fromOffset(80, 80),
				BackgroundTransparency = 1,
				Text = "▲",
				TextSize = 64,
				FontFace = Theme.Fonts.Heavy,
				TextColor3 = Theme.Colors.Accent,
				Rotation = function()
					local current = reading()
					return if current then current.Angle else 0
				end,
				Visible = function()
					local current = reading()
					return current ~= nil and current.Distance >= 0
				end,
			}),
			caption(function()
				local current = reading()
				if not current or current.Distance < 0 then
					return "Nothing"
				end
				local hint = if current.Vertical > 0.4
					then " ↑"
					elseif current.Vertical < -0.4 then " ↓"
					else ""
				return `{math.floor(current.Distance)} m{hint}`
			end),
		},
	})
end

local function radar(reading: () -> Reading?): GuiObject
	local blips = function(): { Vector2 }
		local current = reading()
		return if current then current.Blips else {}
	end
	return create("Frame")({
		Name = "Radar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -Theme.Spacing.Medium, 1, -Theme.Spacing.Medium),
		BackgroundColor3 = Theme.Colors.Surface,
		[1] = {
			round(),
			create("UIStroke")({ Color = Theme.Colors.Positive, Thickness = Theme.StrokeThickness }),
			create("Frame")({
				Name = "Self",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = Theme.Colors.Text,
				[1] = { round() },
			}),
			Vide.indexes(blips, function(blip: () -> Vector2)
				return create("Frame")({
					Name = "Blip",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = function()
						local value = blip()
						return UDim2.fromScale(0.5 + value.X * 0.5, 0.5 - value.Y * 0.5)
					end,
					Size = UDim2.fromOffset(8, 8),
					BackgroundColor3 = Theme.Colors.Accent,
					[1] = { round() },
				})
			end) :: any,
		},
	})
end

local function DetectorView(props: Props): GuiObject
	local dive = props.Context.Controllers.DiveController
	local function reading(): Reading?
		return dive:GetReading()
	end
	local function kind(): string?
		local current = reading()
		return if current then current.Kind else nil
	end
	return create("Frame")({
		Name = "Detector",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.3,
		LayoutOrder = props.LayoutOrder,
		Visible = function()
			return kind() ~= nil
		end,
		[1] = {
			create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Large) }),
			Vide.switch(kind)({
				HotCold = function()
					return hotCold(reading)
				end,
				Direction = function()
					return direction(reading)
				end,
				Radar = function()
					return radar(reading)
				end,
			}),
		},
	})
end

return DetectorView
