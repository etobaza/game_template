--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local VideRipple = require(ReplicatedStorage.Packages.VideRipple)
local Theme = require(script.Parent.Parent.Parent.Theme)
local Label = require(script.Parent.Parent.Parent.Widgets.Label)

local create = Vide.create

export type Props = {
	Name: string,
	Text: string | () -> string,
	Fraction: () -> number,
	Color: Color3,
	Width: number,
	Height: number,
	Visible: () -> boolean,
	LayoutOrder: number?,
	Activated: (() -> ())?,
}

local function Meter(props: Props): GuiObject
	local fill, spring = VideRipple.useSpring(0, { frequency = 6, dampingRatio = 1 })
	Vide.effect(function()
		spring:setGoal(props.Fraction())
	end)
	return create("TextButton")({
		Name = props.Name,
		Size = UDim2.fromOffset(props.Width, props.Height),
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Visible = props.Visible,
		LayoutOrder = props.LayoutOrder,
		Activated = props.Activated,
		[1] = {
			create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Medium) }),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = props.Color,
				Thickness = Theme.StrokeThickness,
			}),
			create("Frame")({
				Name = "Fill",
				Size = function()
					return UDim2.fromScale(math.clamp(fill(), 0, 1), 1)
				end,
				BackgroundColor3 = props.Color,
				[1] = {
					create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Medium) }),
				},
			}),
			Label({
				Name = "Caption",
				Text = props.Text,
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				XAlignment = Enum.TextXAlignment.Center,
				TextSize = Theme.TextSize.Title,
				Font = Theme.Fonts.Heavy,
				Outlined = true,
			}),
		},
	})
end

return Meter
