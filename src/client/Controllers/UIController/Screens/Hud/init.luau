--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local Theme = require(script.Parent.Parent.Theme)
local Types = require(script.Parent.Parent.Types)
local Button = require(script.Parent.Parent.Widgets.Button)
local Label = require(script.Parent.Parent.Widgets.Label)
local AirGauge = require(script.AirGauge)
local DetectorView = require(script.DetectorView)
local HoldButton = require(script.HoldButton)
local Meter = require(script.Meter)

local create = Vide.create

local function cluster(
	name: string,
	anchor: Vector2,
	position: UDim2,
	context: Types.Context,
	children: { any }
): GuiObject
	return create("Frame")({
		Name = name,
		AnchorPoint = anchor,
		Position = position,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		[1] = {
			create("UIScale")({ Scale = context.Scale }),
			children,
		},
	})
end

local function list(alignment: Enum.HorizontalAlignment, vertical: Enum.VerticalAlignment?): Instance
	return create("UIListLayout")({
		HorizontalAlignment = alignment,
		VerticalAlignment = vertical or Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, Theme.Spacing.Small),
	})
end

local function money(value: any): string
	return if type(value) == "number" then `${value}` else "..."
end

local function actions(context: Types.Context): { any }
	local dive = context.Controllers.DiveController
	local swim = context.Controllers.SwimController
	return {
		create("UIGridLayout")({
			CellSize = UDim2.fromOffset(Theme.ButtonSize.X * 0.6, Theme.ButtonSize.Y),
			CellPadding = UDim2.fromOffset(Theme.Spacing.Small, Theme.Spacing.Small),
			FillDirectionMaxCells = 2,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
		HoldButton({
			Name = "Sprint",
			Text = function()
				return `Sprint {math.floor(swim:GetStamina() * 100)}%`
			end,
			LayoutOrder = 1,
			Held = function(held: boolean)
				swim:SetSprint(held)
			end,
		}),
		HoldButton({
			Name = "Descend",
			Text = "Down",
			LayoutOrder = 2,
			Held = function(held: boolean)
				swim:SetDescend(held)
			end,
		}),
		HoldButton({
			Name = "Dig",
			Text = "Dig",
			LayoutOrder = 3,
			Active = function()
				return dive:CanDig()
			end,
			Held = function(held: boolean)
				dive:SetDigHeld(held)
			end,
		}),
	}
end

local Hud: Types.Screen = {
	Layer = "Hud",
	StartsOpen = true,
	Render = function(context: Types.Context): GuiObject
		local dive = context.Controllers.DiveController
		local swim = context.Controllers.SwimController
		local cash = context.Data({ "Cash" })
		local margin = Theme.Spacing.Medium

		return create("Frame")({
			Name = "Hud",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[1] = {
				cluster("TopLeft", Vector2.zero, UDim2.fromOffset(margin, margin), context, {
					list(Enum.HorizontalAlignment.Left),
					Label({
						Name = "Cash",
						Text = function()
							return money(cash())
						end,
						Size = UDim2.fromOffset(220, 0),
						TextSize = Theme.TextSize.Title,
						Font = Theme.Fonts.Heavy,
						Color = Theme.Colors.Accent,
						Outlined = true,
						LayoutOrder = 1,
					}),
					Label({
						Name = "Bag",
						Text = function()
							local current = dive:GetBag()
							return `Bag: {current.Count} · ${current.Value}`
						end,
						Size = UDim2.fromOffset(220, 0),
						Outlined = true,
						LayoutOrder = 2,
					}),
				}),
				cluster("Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, margin), context, {
					list(Enum.HorizontalAlignment.Center),
					AirGauge({ Context = context, LayoutOrder = 1 }),
					Label({
						Name = "SharkAlert",
						Text = "Shark nearby!",
						Size = UDim2.fromOffset(320, 0),
						XAlignment = Enum.TextXAlignment.Center,
						TextSize = Theme.TextSize.Title,
						Font = Theme.Fonts.Heavy,
						Color = Theme.Colors.Negative,
						Outlined = true,
						Visible = function()
							return dive:IsAlert()
						end,
						LayoutOrder = 2,
					}),
				}),
				cluster("TopRight", Vector2.new(1, 0), UDim2.new(1, -margin, 0, margin), context, {
					list(Enum.HorizontalAlignment.Right),
					DetectorView({ Context = context, LayoutOrder = 1 }),
				}),
				cluster("Center", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.6), context, {
					list(Enum.HorizontalAlignment.Center),
					Meter({
						Name = "SharkFight",
						Text = "Fight back! Click fast",
						Fraction = function()
							local fight = dive:GetFight()
							return if fight then fight.Progress else 0
						end,
						Color = Theme.Colors.Negative,
						Width = 440,
						Height = 64,
						Visible = function()
							return dive:GetFight() ~= nil
						end,
						Activated = function()
							dive:Tap()
						end,
						LayoutOrder = 1,
					}),
					Meter({
						Name = "DigProgress",
						Text = "Digging…",
						Fraction = function()
							return dive:GetDigProgress()
						end,
						Color = Theme.Colors.Accent,
						Width = 260,
						Height = 36,
						Visible = function()
							return dive:GetDigProgress() > 0
						end,
						LayoutOrder = 2,
					}),
				}),
				cluster("BottomCenter", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -margin * 6), context, {
					list(Enum.HorizontalAlignment.Center),
					Label({
						Name = "Toast",
						Text = function()
							return dive:GetToast() or ""
						end,
						Size = UDim2.fromOffset(480, 0),
						XAlignment = Enum.TextXAlignment.Center,
						TextSize = Theme.TextSize.Title,
						Font = Theme.Fonts.Heavy,
						Outlined = true,
						Visible = function()
							return dive:GetToast() ~= nil
						end,
					}),
				}),
				cluster("BottomLeft", Vector2.new(0, 1), UDim2.new(0, margin, 1, -margin), context, {
					list(Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom),
					Button({
						Name = "Store",
						Text = "Store ★",
						Style = "Secondary",
						Size = UDim2.fromOffset(Theme.ButtonSize.X * 0.8, Theme.ButtonSize.Y),
						Activated = function()
							context.Open("Store")
						end,
					}),
				}),
				create("Frame")({
					Name = "Actions",
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -margin, 1, -margin * 9),
					Size = UDim2.fromOffset(
						Theme.ButtonSize.X * 1.2 + Theme.Spacing.Small,
						Theme.ButtonSize.Y * 2 + Theme.Spacing.Small
					),
					BackgroundTransparency = 1,
					Visible = function()
						return swim:IsSwimming()
					end,
					[1] = {
						create("UIScale")({ Scale = context.Scale }),
						actions(context),
					},
				}),
			},
		})
	end,
}

return Hud
