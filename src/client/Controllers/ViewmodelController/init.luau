--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ViewmodelConfig = require(ReplicatedStorage.Config.ViewmodelConfig)
local Arms = require(script.Arms)
local Held = require(script.Held)

local ViewmodelController = { Name = "ViewmodelController" }
local controllers: { [string]: any } = {}
local bindName = "Viewmodel"
local bound = false
local held: Held.Held? = nil
local arms: { Arms.Arm } = {}
local armsOf: Model? = nil
local active = false
local reapply: RBXScriptConnection? = nil

local function hiddenTransparency(character: Model?): number
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.LocalTransparencyModifier else 0
end

local function release()
	if held then
		held.Model:Destroy()
		held = nil
	end
	local transparency = hiddenTransparency(armsOf)
	for _, arm in arms do
		Arms.Release(arm, transparency)
	end
	active = false
end

local function wanted(character: Model?): boolean
	return character ~= nil
		and Players.LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson
		and controllers.SwimController:IsSwimming()
end

local function sync(character: Model, camera: Camera)
	if armsOf ~= character then
		release()
		arms = Arms.Find(character)
		armsOf = character
	end
	local kind = controllers.DataController:Get({ "Detector" })
	if held and held.Kind ~= kind then
		held.Model:Destroy()
		held = nil
	end
	if not held and type(kind) == "string" then
		held = Held.new(kind, camera)
	end
	active = true
end

local function moving(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return if humanoid then math.min(humanoid.MoveDirection.Magnitude, 1) else 0
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	if not camera or not character or not wanted(character) then
		if active then
			release()
		end
		return
	end
	sync(character, camera)
	local now = os.clock()
	local view = camera.CFrame
	local sway = math.sin(now * ViewmodelConfig.StrokeSpeed) * ViewmodelConfig.StrokeSway * moving(character)
	local grip = view * (ViewmodelConfig.RightAim.Unit * ViewmodelConfig.ArmReach)
	local spot = controllers.DiveController:GetDigSpot()
	for _, arm in arms do
		if arm.Side == "Right" then
			grip = Arms.Pose(arm, view * ViewmodelConfig.RightAim)
		elseif spot then
			local scoop = math.sin(now * ViewmodelConfig.DigSpeed) * ViewmodelConfig.DigScoop
			Arms.Pose(arm, spot + view.RightVector * scoop + Vector3.new(0, math.abs(scoop) * 0.5, 0))
		else
			Arms.Pose(arm, view * (ViewmodelConfig.LeftAim + Vector3.new(0, sway, 0)))
		end
	end
	local current = held
	if current then
		local target = view.Position + view.LookVector * ViewmodelConfig.AimDistance
		local tilt = ViewmodelConfig.HeldTilt[current.Kind] or 0
		local origin = grip + view:VectorToWorldSpace(ViewmodelConfig.HeldOffset)
		local pivot = CFrame.lookAt(origin, target, view.UpVector) * CFrame.Angles(tilt, 0, 0)
		Held.Update(current, pivot, controllers.DiveController:GetReading(), now, dt)
	end
end

function ViewmodelController.Init(_self: any, registry: { [string]: any })
	controllers = registry
end

function ViewmodelController.Start(_self: any)
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Camera.Value + 1, step)
	bound = true
	reapply = RunService.PreSimulation:Connect(function()
		if active then
			for _, arm in arms do
				Arms.Apply(arm)
			end
		end
	end)
end

function ViewmodelController.Destroy(_self: any)
	if bound then
		RunService:UnbindFromRenderStep(bindName)
		bound = false
	end
	if reapply then
		reapply:Disconnect()
		reapply = nil
	end
	release()
end

return ViewmodelController
