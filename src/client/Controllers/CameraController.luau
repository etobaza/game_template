--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local CameraController = { Name = "CameraController" }

function CameraController.Init(_self: any, _controllers: { [string]: any }) end

function CameraController.Start(_self: any)
	Players.LocalPlayer.CameraMode = GameConfig.CameraMode
end

function CameraController.Destroy(_self: any)
	Players.LocalPlayer.CameraMode = Enum.CameraMode.Classic
end

return CameraController
