--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Theme)
local Button = require(script.Parent.Button)
local Label = require(script.Parent.Label)

local create = Vide.create

export type Props = {
	Name: string,
	Title: string | () -> string,
	Detail: (string | () -> string)?,
	Action: (string | () -> string)?,
	Activated: (() -> ())?,
	Disabled: (() -> boolean)?,
	LayoutOrder: number?,
}

local actionWidth = 170

local function Row(props: Props): GuiObject
	return create("Frame")({
		Name = props.Name,
		Size = UDim2.new(1, 0, 0, Theme.ButtonSize.Y + Theme.Spacing.Small * 2),
		BackgroundColor3 = Theme.Colors.Surface,
		LayoutOrder = props.LayoutOrder,
		[1] = {
			create("UICorner")({ CornerRadius = UDim.new(0, Theme.Radius.Medium) }),
			create("UIPadding")({
				PaddingLeft = UDim.new(0, Theme.Spacing.Medium),
				PaddingRight = UDim.new(0, Theme.Spacing.Small),
			}),
			create("Frame")({
				Name = "Text",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, -actionWidth - Theme.Spacing.Small, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				[1] = {
					create("UIListLayout")({}),
					Label({
						Name = "Title",
						Text = props.Title,
						Font = Theme.Fonts.Bold,
						Wrapped = false,
						LayoutOrder = 1,
					}),
					if props.Detail
						then Label({
							Name = "Detail",
							Text = props.Detail,
							TextSize = Theme.TextSize.Caption,
							Color = Theme.Colors.TextMuted,
							Wrapped = false,
							LayoutOrder = 2,
						})
						else nil,
				},
			}),
			if props.Action and props.Activated
				then Button({
					Name = "Action",
					Text = props.Action,
					Size = UDim2.fromOffset(actionWidth, Theme.ButtonSize.Y),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					Disabled = props.Disabled,
					Activated = props.Activated,
				})
				else nil,
		},
	})
end

return Row
