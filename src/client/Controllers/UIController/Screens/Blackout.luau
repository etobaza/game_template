--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Types)
local Backdrop = require(script.Parent.Parent.Widgets.Backdrop)
local Label = require(script.Parent.Parent.Widgets.Label)

local create = Vide.create

local Blackout: Types.Screen = {
	Layer = "Overlay",
	Render = function(context: Types.Context): GuiObject
		return create("Frame")({
			Name = "Blackout",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[1] = {
				Backdrop({
					Transparency = function()
						return 1 - context.Progress()
					end,
				}),
				Label({
					Name = "Message",
					Text = "Воздух закончился. Половина добычи потеряна",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.8, 0),
					XAlignment = Enum.TextXAlignment.Center,
					TextSize = Theme.TextSize.Title,
					Font = Theme.Fonts.Heavy,
					Visible = function()
						return context.Progress() > 0.5
					end,
				}),
			},
		})
	end,
}

return Blackout
