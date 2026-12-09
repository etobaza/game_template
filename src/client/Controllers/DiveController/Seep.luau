--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)

local Seep = {}

local config = DiveConfig.Dig.Seep
local texture = "rbxasset://textures/particles/smoke_main.dds"

local function emitter(name: string, color: Color3): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Name = name
	particles.Texture = texture
	particles.Color = ColorSequence.new(color)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.LightEmission = 0
	particles.LightInfluence = 0.6
	return particles
end

local function attach(instance: Instance)
	if not instance:IsA("BasePart") or instance:FindFirstChild("Seep") then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Seep"
	attachment.Position = Vector3.new(0, DiveConfig.Dig.BuryDepth, 0)

	local haze = emitter("Haze", Color3.fromRGB(150, 128, 88))
	haze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, config.Opacity),
		NumberSequenceKeypoint.new(1, 1),
	})
	haze.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, config.Size[1]),
		NumberSequenceKeypoint.new(1, config.Size[2]),
	})
	haze.Lifetime = NumberRange.new(config.Lifetime[1], config.Lifetime[2])
	haze.Speed = NumberRange.new(config.Speed[1], config.Speed[2])
	haze.SpreadAngle = Vector2.new(config.Spread, config.Spread)
	haze.Rotation = NumberRange.new(0, 360)
	haze.RotSpeed = NumberRange.new(-40, 40)
	haze.Drag = 0.6
	haze.Rate = config.Rate
	haze.Parent = attachment

	local grains = emitter("Grains", Color3.fromRGB(140, 118, 80))
	grains.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	grains.Size = NumberSequence.new(config.GrainSize)
	grains.Lifetime = NumberRange.new(config.GrainLifetime[1], config.GrainLifetime[2])
	grains.Speed = NumberRange.new(config.GrainSpeed[1], config.GrainSpeed[2])
	grains.SpreadAngle = Vector2.new(10, 10)
	grains.Acceleration = Vector3.new(0, -1.2, 0)
	grains.Drag = 0.4
	grains.Rate = config.GrainRate
	grains.Parent = attachment

	attachment.Parent = instance
end

function Seep.Start(): { Disconnect: (self: any) -> () }?
	local folder = workspace:WaitForChild("Treasures", 30)
	if not folder then
		return nil
	end
	for _, child in folder:GetChildren() do
		attach(child)
	end
	return folder.ChildAdded:Connect(attach)
end

return Seep
