--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Parent.Theme)

local create = Vide.create

export type Props = {
	Name: string,
	Text: string | () -> string,
	Held: (held: boolean) -> (),
	LayoutOrder: number?,
	Active: (() -> boolean)?,
}

local function HoldButton(props: Props): GuiObject
	local held = Vide.source(false)
	local function set(value: boolean)
		if Vide.untrack(held) ~= value then
			held(value)
			props.Held(value)
		end
	end
	Vide.cleanup(function()
		set(false)
	end)
	return create("TextButton")({
		Name = props.Name,
		Size = UDim2.fromOffset(Theme.ButtonSize.X * 0.6, Theme.ButtonSize.Y),
		LayoutOrder = props.LayoutOrder,
		BackgroundColor3 = function()
			return if held() or (props.Active and props.Active())
				then Theme.Colors.Accent
				else Theme.Colors.Surface
		end,
		AutoButtonColor = false,
		Text = props.Text,
		TextSize = Theme.TextSize.Body,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = function()
			return if held() or (props.Active and props.Active())
				then Theme.Colors.AccentText
				else Theme.Colors.Text
		end,
		MouseButton1Down = function()
			set(true)
		end,
		MouseButton1Up = function()
			set(false)
		end,
		MouseLeave = function()
			set(false)
		end,
		[1] = {
			create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Medium) }),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Colors.Border,
				Thickness = Theme.StrokeThickness,
			}),
		},
	})
end

return HoldButton
