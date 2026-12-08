--!strict

local TweenService = game:GetService("TweenService")

local Effects = {}

local pulseInfo = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Effects.Pulse(position: Vector3, radius: number)
	local sphere = Instance.new("Part")
	sphere.Name = "RepelPulse"
	sphere.Shape = Enum.PartType.Ball
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.CanQuery = false
	sphere.CanTouch = false
	sphere.CastShadow = false
	sphere.Material = Enum.Material.ForceField
	sphere.Color = Color3.fromRGB(120, 220, 255)
	sphere.Size = Vector3.one * 2
	sphere.Position = position
	sphere.Parent = workspace
	local tween =
		TweenService:Create(sphere, pulseInfo, { Size = Vector3.one * radius * 2, Transparency = 1 })
	tween.Completed:Once(function()
		sphere:Destroy()
	end)
	tween:Play()
end

return Effects
