--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Sounds = require(ReplicatedStorage.Assets.Sounds)

local Effects = {}

local sounds: { [string]: Sound } = {}
local cloud: Attachment? = nil
local emitter: ParticleEmitter? = nil
local sand = Color3.fromRGB(200, 184, 140)

local function sound(name: string): Sound
	local existing = sounds[name]
	if existing then
		return existing
	end
	local created = Instance.new("Sound")
	created.Name = `Dive{name}`
	created.SoundId = (Sounds.Dive :: { [string]: string })[name]
	created.Looped = name == "Dig" or name == "Vacuum"
	created.Volume = if created.Looped then 0.6 else 0.9
	created.Parent = SoundService
	sounds[name] = created
	return created
end

function Effects.Play(name: string)
	local created = sound(name)
	created.TimePosition = 0
	created:Play()
end

function Effects.Loop(name: string, playing: boolean)
	local created = sound(name)
	if playing and not created.IsPlaying then
		created:Play()
	elseif not playing and created.IsPlaying then
		created:Stop()
	end
end

local function ensureCloud(): (Attachment, ParticleEmitter)
	if cloud and emitter and cloud.Parent then
		return cloud, emitter
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "DigCloud"
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/smoke_main.dds"
	particles.Color = ColorSequence.new(sand)
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 2.4),
	})
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.Speed = NumberRange.new(2, 5)
	particles.SpreadAngle = Vector2.new(60, 60)
	particles.Drag = 3
	particles.Rate = 0
	particles.LightEmission = 0
	particles.Parent = attachment
	attachment.Parent = workspace.Terrain
	cloud, emitter = attachment, particles
	return attachment, particles
end

function Effects.Cloud(position: Vector3?, toward: Vector3?)
	if not position then
		if emitter then
			emitter.Rate = 0
		end
		return
	end
	local attachment, particles = ensureCloud()
	attachment.WorldPosition = position
	particles.Rate = if toward then 40 else 18
	particles.Acceleration = if toward then (toward - position).Unit * 14 else Vector3.new(0, 1, 0)
end

function Effects.Destroy()
	for _, created in sounds do
		created:Destroy()
	end
	table.clear(sounds)
	if cloud then
		cloud:Destroy()
		cloud, emitter = nil, nil
	end
end

return Effects
