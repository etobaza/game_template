--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Vide = require(ReplicatedStorage.Packages.Vide)
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Progression = require(ReplicatedStorage.Rules.Progression)
local Climb = require(script.Climb)
local Ladder = require(script.Ladder)
local Rig = require(script.Rig)

local config = DiveConfig.Swim
local SwimController = { Name = "SwimController" }
local controllers: { [string]: any } = {}
local connections: { RBXScriptConnection } = {}
local rig: Rig.Rig? = nil
local swimming = Vide.source(false)
local staminaShown = Vide.source(1)
local stamina = 1
local velocity = Vector3.zero
local sprintRequested = false
local descendRequested = false
local blockedUntil = 0
local climb: { Path: Climb.Path, Elapsed: number }? = nil
local ladder: { Part: BasePart, Height: number }? = nil
local sinceShown = 0
local onFloor = false
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.RespectCanCollide = true

local function sprintKey(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

local function descendKey(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C)
end

local function ascendKey(current: Rig.Rig): boolean
	return current.Humanoid.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space)
end

local function baseSpeed(): number
	local level = controllers.DataController:Get({ "Upgrades", "SwimSpeed" })
	return Progression.SwimSpeed(
		config.BaseSpeed,
		config.PerLevel,
		if type(level) == "number" then level else 0
	)
end

local function sprintMultiplier(dt: number, moving: boolean): number
	local wants = (sprintRequested or sprintKey()) and moving
	if Players.LocalPlayer:GetAttribute("FastSprint") == true then
		stamina = 1
		return if wants then config.FastSprintMultiplier else 1
	end
	if wants and stamina > 0 then
		stamina = math.max(0, stamina - dt / config.SprintSeconds)
		return config.SprintMultiplier
	end
	if not wants then
		stamina = math.min(1, stamina + dt / config.SprintRechargeSeconds)
	end
	return 1
end

local function setSwimming(current: Rig.Rig, active: boolean)
	if swimming() == active then
		return
	end
	swimming(active)
	if active then
		velocity = current.Root.AssemblyLinearVelocity * 0.3
	end
	Rig.SetActive(current, active)
end

local function targetVelocity(current: Rig.Rig, dt: number, surface: number): Vector3
	local direction = current.Humanoid.MoveDirection
	local camera = workspace.CurrentCamera
	if camera and direction.Magnitude > 0.01 then
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			local yaw = CFrame.lookAt(Vector3.zero, flat)
			direction = camera.CFrame.Rotation:VectorToWorldSpace(yaw:VectorToObjectSpace(direction))
		end
	end
	local vertical = (if ascendKey(current) then 1 else 0)
		- (if descendRequested or descendKey() then 1 else 0)
	direction += Vector3.yAxis * vertical
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end
	local target = direction * baseSpeed() * sprintMultiplier(dt, direction.Magnitude > 0.1)
	local position = current.Root.Position
	local ceiling = surface - config.FloatDepth
	if position.Y > ceiling - 0.5 and target.Y >= 0 then
		target = Vector3.new(target.X, (ceiling - position.Y) * 4, target.Z)
	end
	local hover = current.Humanoid.HipHeight + current.Root.Size.Y / 2 + config.FloorClearance
	floorParams.FilterDescendantsInstances = { current.Character }
	local floor = workspace:Raycast(position, Vector3.new(0, -(hover + 2), 0), floorParams)
	onFloor = floor ~= nil and position.Y < floor.Position.Y + hover + 0.5 and target.Y <= 0
	if floor and position.Y < floor.Position.Y + hover and target.Y <= 0 then
		target = Vector3.new(target.X, (floor.Position.Y + hover - position.Y) * 4, target.Z)
	end
	local flat = Vector3.new(position.X, 0, position.Z)
	if flat.Magnitude > DiveConfig.MapRadius and target:Dot(flat) > 0 then
		target -= flat.Unit * target:Dot(flat.Unit)
	end
	return target
end

local function face(current: Rig.Rig)
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local camera = workspace.CurrentCamera
	if camera and Players.LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
		local look = camera.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	elseif flat.Magnitude < 1 then
		local look = current.Root.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end
	if flat.Magnitude < 0.01 then
		return
	end
	local pitch = if onFloor
		then 0
		else math.clamp(math.atan2(velocity.Y, math.max(flat.Magnitude, 1)), -0.6, 0.6)
	current.Turn.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit) * CFrame.Angles(pitch * 0.5, 0, 0)
end

local function forwardOf(current: Rig.Rig): Vector3
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else current.Root.CFrame.LookVector
	local moving = current.Humanoid.MoveDirection
	local flat = if moving.Magnitude > 0.1 then moving else Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.zero
end

local function standingHeight(current: Rig.Rig): number
	return current.Humanoid.HipHeight + current.Root.Size.Y / 2
end

local function swim(current: Rig.Rig, dt: number, surface: number, depth: number)
	if ascendKey(current) and depth < config.FloatDepth + 0.6 and not descendKey() then
		local path = Climb.Find(
			current.Character,
			current.Root,
			standingHeight(current),
			forwardOf(current),
			surface,
			config
		)
		setSwimming(current, false)
		blockedUntil = os.clock() + 0.6
		if path then
			climb = { Path = path, Elapsed = 0 }
			current.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		else
			local exit = current.Root.AssemblyLinearVelocity
			current.Root.AssemblyLinearVelocity = Vector3.new(exit.X, config.ExitBoost, exit.Z)
		end
		return
	end
	if current.Humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		current.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	local target = targetVelocity(current, dt, surface)
	velocity = velocity:Lerp(target, 1 - math.exp(-config.Acceleration * dt))
	current.Velocity.VectorVelocity = velocity
	face(current)
	Rig.Animate(current, velocity.Magnitude)
end

local function grabLadder(current: Rig.Rig): boolean
	local position = current.Root.Position
	local part = Ladder.Find(position, config.LadderReach)
	if
		not part or not (ascendKey(current) or current.Humanoid.MoveDirection:Dot(Ladder.Facing(part)) > 0.5)
	then
		return false
	end
	setSwimming(current, false)
	current.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	ladder = { Part = part, Height = position.Y }
	return true
end

local function climbLadder(current: Rig.Rig, dt: number, state: { Part: BasePart, Height: number })
	local part = state.Part
	if not part:IsDescendantOf(workspace) then
		ladder = nil
		Rig.Climb(current, nil)
		current.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		return
	end
	local facing = Ladder.Facing(part)
	local push = current.Humanoid.MoveDirection:Dot(facing)
	local up = if ascendKey(current) or push > 0.3 then 1 elseif descendKey() or push < -0.3 then -1 else 0
	local bottom = Ladder.Bottom(part)
	state.Height = math.max(state.Height + up * config.LadderSpeed * dt, bottom)
	current.Root.CFrame = Ladder.At(part, state.Height, config.LadderOffset)
	current.Root.AssemblyLinearVelocity = Vector3.zero
	Rig.Climb(current, up)
	if state.Height >= Ladder.Top(part) + config.LadderLift then
		ladder = nil
		Rig.Climb(current, nil)
		local standing = standingHeight(current)
		climb = {
			Path = {
				From = current.Root.Position,
				Peak = Ladder.Top(part) + standing + config.ClimbClearance,
				Land = Ladder.Landing(part, config.LadderStep, standing),
				Facing = facing,
			},
			Elapsed = 0,
		}
	elseif up < 0 and state.Height <= bottom then
		ladder = nil
		Rig.Climb(current, nil)
		current.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function step(dt: number)
	local current = rig
	if not current or current.Humanoid.Health <= 0 then
		return
	end
	local held = ladder
	if held then
		climbLadder(current, dt, held)
		return
	end
	if swimming() and grabLadder(current) then
		return
	end
	local active = climb
	if active then
		active.Elapsed += dt
		local alpha = math.min(active.Elapsed / config.ClimbTime, 1)
		current.Root.CFrame = Climb.At(active.Path, alpha)
		current.Root.AssemblyLinearVelocity = Vector3.zero
		if alpha >= 1 then
			climb = nil
			current.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		return
	end
	local position = current.Root.Position
	local surface = controllers.WaterController:GetHeight(position.X, position.Z)
	local depth = surface - position.Y
	if not swimming() then
		local falling = current.Root.AssemblyLinearVelocity.Y <= 0
		if
			depth > config.EnterDepth
			and (falling or os.clock() >= blockedUntil)
			and not current.Humanoid.Sit
		then
			setSwimming(current, true)
		end
	elseif depth < -config.ExitHeight then
		setSwimming(current, false)
	end
	if swimming() then
		swim(current, dt, surface, depth)
	else
		sprintMultiplier(dt, false)
	end
	sinceShown += dt
	if sinceShown >= 0.1 then
		sinceShown = 0
		staminaShown(stamina)
	end
end

local function attach(character: Model)
	if rig then
		Rig.Destroy(rig)
		rig = nil
	end
	swimming(false)
	climb = nil
	ladder = nil
	velocity = Vector3.zero
	task.spawn(function()
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Humanoid", 10)
		if character.Parent then
			rig = Rig.new(character)
		end
	end)
end

function SwimController.Init(_self: any, registry: { [string]: any })
	controllers = registry
end

function SwimController.Start(_self: any)
	local player = Players.LocalPlayer
	table.insert(connections, player.CharacterAdded:Connect(attach))
	if player.Character then
		attach(player.Character)
	end
	table.insert(connections, RunService.PreSimulation:Connect(step))
end

function SwimController.IsSwimming(_self: any): boolean
	return swimming()
end

function SwimController.GetStamina(_self: any): number
	return staminaShown()
end

function SwimController.SetSprint(_self: any, active: boolean)
	sprintRequested = active
end

function SwimController.SetDescend(_self: any, active: boolean)
	descendRequested = active
end

function SwimController.Push(_self: any, direction: Vector3)
	if swimming() then
		velocity += direction * config.PushSpeed
	end
end

function SwimController.Destroy(_self: any)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if rig then
		Rig.Destroy(rig)
		rig = nil
	end
end

return SwimController
