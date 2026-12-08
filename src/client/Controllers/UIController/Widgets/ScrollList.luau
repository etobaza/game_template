--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Theme)

local create = Vide.create

export type Props = {
	Name: string?,
	Size: UDim2?,
	Position: UDim2?,
	Children: { any },
}

local function ScrollList(props: Props): GuiObject
	return create("ScrollingFrame")({
		Name = props.Name or "List",
		Size = props.Size or UDim2.fromScale(1, 1),
		Position = props.Position,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.Colors.Border,
		[1] = {
			create("UIListLayout")({ Padding = UDim.new(0, Theme.Spacing.Small) }),
			create("UIPadding")({ PaddingRight = UDim.new(0, Theme.Spacing.Small) }),
			props.Children,
		},
	})
end

return ScrollList
