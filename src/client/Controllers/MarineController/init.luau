--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Fish = require(script.Fish)
local Flora = require(script.Flora)

local MarineController = { Name = "MarineController" }
local connection: RBXScriptConnection? = nil

local function diver(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function MarineController.Init(_self: any, _registry: { [string]: any }) end

function MarineController.Start(_self: any)
	Fish.Start()
	Flora.Start()
	connection = RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local focus = camera.CFrame.Position
		Fish.Step(dt, focus, diver())
		Flora.Step(focus)
	end)
end

function MarineController.Destroy(_self: any)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	Fish.Destroy()
	Flora.Destroy()
end

return MarineController
