--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Parent.Types)
local Label = require(script.Parent.Parent.Parent.Widgets.Label)

local create = Vide.create

export type Props = {
	Context: Types.Context,
	LayoutOrder: number?,
}

local width = 320

local function AirGauge(props: Props): GuiObject
	local dive = props.Context.Controllers.DiveController
	local swim = props.Context.Controllers.SwimController

	local function fraction(): number
		local max = dive:GetMaxAir()
		return if max > 0 then math.clamp(dive:GetAir() / max, 0, 1) else 0
	end

	local function low(): boolean
		return fraction() < DiveConfig.Air.LowFraction
	end

	return create("Frame")({
		Name = "AirGauge",
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = props.LayoutOrder,
		Visible = function()
			return swim:IsSwimming() or fraction() < 1
		end,
		[1] = {
			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Small),
			}),
			create("Frame")({
				Name = "Bar",
				Size = UDim2.fromOffset(width, 30),
				BackgroundColor3 = Theme.Colors.Background,
				BackgroundTransparency = 0.2,
				LayoutOrder = 1,
				[1] = {
					create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Small) }),
					create("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = function()
							return if low() then Theme.Colors.Negative else Theme.Colors.Border
						end,
						Thickness = Theme.StrokeThickness,
					}),
					create("Frame")({
						Name = "Fill",
						Size = function()
							return UDim2.fromScale(fraction(), 1)
						end,
						BackgroundColor3 = function()
							return if low() then Theme.Colors.Negative else Theme.Colors.Cold
						end,
						[1] = {
							create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Small) }),
						},
					}),
					Label({
						Name = "Seconds",
						Text = function()
							return `Воздух {math.ceil(dive:GetAir())} с`
						end,
						Size = UDim2.fromScale(1, 1),
						AutomaticSize = Enum.AutomaticSize.None,
						XAlignment = Enum.TextXAlignment.Center,
						Font = Theme.Fonts.Bold,
						Outlined = true,
					}),
				},
			}),
			Label({
				Name = "Depth",
				Text = function()
					return `Глубина {math.floor(dive:GetDepth())} м`
				end,
				XAlignment = Enum.TextXAlignment.Center,
				Outlined = true,
				LayoutOrder = 2,
			}),
		},
	})
end

return AirGauge
