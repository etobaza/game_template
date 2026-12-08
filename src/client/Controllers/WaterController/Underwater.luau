--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)

local config = WaterConfig.Underwater

export type Underwater = {
	Active: boolean,
	_tint: ColorCorrectionEffect,
	_blur: BlurEffect,
	_atmosphere: Atmosphere?,
	_fog: { Start: number, End: number, Color: Color3 }?,
}

local Underwater = {}

function Underwater.new(): Underwater
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "UnderwaterTint"
	tint.TintColor = config.Tint
	tint.Enabled = false
	tint.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Name = "UnderwaterBlur"
	blur.Size = config.Blur
	blur.Enabled = false
	blur.Parent = Lighting
	return { Active = false, _tint = tint, _blur = blur, _atmosphere = nil, _fog = nil }
end

local function enter(state: Underwater)
	state.Active = true
	state._fog = { Start = Lighting.FogStart, End = Lighting.FogEnd, Color = Lighting.FogColor }
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		state._atmosphere = atmosphere
		atmosphere.Parent = nil
	end
	Lighting.FogStart = 0
	state._tint.Enabled = true
	state._blur.Enabled = true
end

local function leave(state: Underwater)
	state.Active = false
	local fog = state._fog
	if fog then
		Lighting.FogStart = fog.Start
		Lighting.FogEnd = fog.End
		Lighting.FogColor = fog.Color
	end
	local atmosphere = state._atmosphere
	if atmosphere then
		atmosphere.Parent = Lighting
		state._atmosphere = nil
	end
	state._tint.Enabled = false
	state._blur.Enabled = false
end

function Underwater.Set(state: Underwater, depth: number)
	if depth > 0 and not state.Active then
		enter(state)
	elseif depth <= 0 and state.Active then
		leave(state)
	end
	if not state.Active then
		return
	end
	local t = math.clamp(depth / config.DeepAt, 0, 1)
	Lighting.FogColor = config.ShallowColor:Lerp(config.DeepColor, t)
	Lighting.FogEnd = config.ShallowFogEnd + (config.DeepFogEnd - config.ShallowFogEnd) * t
	state._tint.Brightness = config.DeepBrightness * t
end

function Underwater.Destroy(state: Underwater)
	if state.Active then
		leave(state)
	end
	state._tint:Destroy()
	state._blur:Destroy()
end

return Underwater
