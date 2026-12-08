--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Waves = require(ReplicatedStorage.Utils.Waves)
local Surface = require(script.Surface)
local Underwater = require(script.Underwater)

local WaterController = { Name = "WaterController" }
local renderName = "WaterSurface"
local surface: Surface.Surface? = nil
local underwater: Underwater.Underwater? = nil
local bound = false
local updateRate = WaterConfig.Surface.UpdateRate
local sinceWaves = math.huge
local sinceFog = math.huge

local function rate(): number
	local ok, level = pcall(function()
		return UserSettings().GameSettings.SavedQualityLevel.Value
	end)
	local config = WaterConfig.Surface
	if ok and level > 0 and level <= config.LowQualityLevel then
		return config.LowQualityRate
	end
	return config.UpdateRate
end

local function now(): number
	return workspace:GetServerTimeNow()
end

function WaterController.GetHeight(_self: any, x: number, z: number): number
	return WaterConfig.SurfaceY + Waves.Height(WaterConfig.Waves, x, z, now())
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local position = camera.CFrame.Position
	local depth = WaterController:GetHeight(position.X, position.Z) - position.Y
	sinceWaves += dt
	sinceFog += dt
	local current = surface
	if current then
		Surface.Follow(current, position)
		local config = WaterConfig.Surface
		local visible = depth < config.MaxUpdateDepth and -depth < config.MaxUpdateHeight
		if current.Animated and visible and sinceWaves >= 1 / updateRate then
			sinceWaves = 0
			Surface.Animate(current, now())
		end
	end
	local state = underwater
	if state and (sinceFog >= 1 / WaterConfig.Underwater.RefreshRate or (depth > 0) ~= state.Active) then
		sinceFog = 0
		Underwater.Set(state, depth)
	end
end

function WaterController.Init(_self: any, _controllers: { [string]: any }) end

function WaterController.Start(_self: any)
	updateRate = rate()
	underwater = Underwater.new()
	surface = Surface.new()
	RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, step)
	bound = true
end

function WaterController.Destroy(_self: any)
	if bound then
		RunService:UnbindFromRenderStep(renderName)
		bound = false
	end
	if surface then
		Surface.Destroy(surface)
		surface = nil
	end
	if underwater then
		Underwater.Destroy(underwater)
		underwater = nil
	end
end

return WaterController
