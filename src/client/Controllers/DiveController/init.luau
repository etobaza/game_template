--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Packets = require(ReplicatedStorage.Packets)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Progression = require(ReplicatedStorage.Rules.Progression)
local Detector = require(script.Detector)
local Effects = require(script.Effects)

type Snapshot = { Air: number, MaxAir: number, Rate: number, At: number }
type Toast = { Text: string, Id: number }

local DiveController = { Name = "DiveController" }
local controllers: { [string]: any } = {}
local connections: { { Disconnect: (self: any) -> () } } = {}
local snapshot: Snapshot = { Air = 1, MaxAir = 1, Rate = 0, At = 0 }
local air = Vide.source(1)
local maxAir = Vide.source(1)
local depth = Vide.source(0)
local bag = Vide.source({ Count = 0, Value = 0 })
local alert = Vide.source(false)
local toast = Vide.source(nil :: Toast?)
local reading = Vide.source(nil :: Detector.Reading?)
local canPickup = Vide.source(false)
local repelLeft = Vide.source(0)
local pickupHeld = false
local pickupBusy = false
local lastPickup = 0
local repelReadyAt = 0
local toastId = 0
local sinceTick = 0
local actions = { "DivePickup", "DiveRepel" }

local function root(): BasePart?
	local character = Players.LocalPlayer.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function data(path: { string }): any
	return controllers.DataController:Get(path)
end

local function tool()
	local tier = data({ "PickupTier" })
	return DiveConfig.PickupTools[if type(tier) == "number" then tier else 1] or DiveConfig.PickupTools[1]
end

local function useRange(): number
	local level = data({ "Upgrades", "UseRange" })
	return Progression.UseRange(
		tool(),
		DiveConfig.UseRangePerLevel,
		if type(level) == "number" then level else 0
	)
end

local function treasures(): { Instance }
	local folder = workspace:FindFirstChild("Treasures")
	return if folder then folder:GetChildren() else {}
end

local function nearestTreasure(origin: Vector3, range: number): number?
	local best, bestDistance = nil, range
	for _, treasure in treasures() do
		local uid = treasure:GetAttribute("Uid")
		if treasure:IsA("PVInstance") and type(uid) == "number" then
			local distance = (treasure:GetPivot().Position - origin).Magnitude
			if distance <= bestDistance then
				best, bestDistance = uid, distance
			end
		end
	end
	return best
end

function DiveController.Toast(_self: any, text: string)
	toastId += 1
	local id = toastId
	toast({ Text = text, Id = id })
	task.delay(2.5, function()
		local current = Vide.untrack(toast)
		if current and current.Id == id then
			toast(nil)
		end
	end)
end

local function pickup()
	local part = root()
	if pickupBusy or not part or os.clock() - lastPickup < tool().Cooldown then
		return
	end
	local uid = nearestTreasure(part.Position, useRange())
	if not uid then
		return
	end
	pickupBusy = true
	lastPickup = os.clock()
	task.spawn(function()
		local value = Packets.Pickup:Fire(uid)
		pickupBusy = false
		if value and value > 0 then
			DiveController:Toast(`+${value}`)
		end
	end)
end

function DiveController.Repel(_self: any)
	local part = root()
	if not part or os.clock() < repelReadyAt then
		return
	end
	repelReadyAt = os.clock() + DiveConfig.Repeller.Cooldown
	Effects.Pulse(part.Position, DiveConfig.Repeller.Range)
	task.spawn(function()
		if not Packets.Repel:Fire() then
			repelReadyAt = 0
		end
	end)
end

function DiveController.SetPickupHeld(_self: any, held: boolean)
	pickupHeld = held
	if held then
		pickup()
	end
end

local function readDetector(part: BasePart)
	local kind = data({ "Detector" })
	local detector = nil
	for _, entry in DiveConfig.Detectors do
		if entry.Id == kind then
			detector = entry
		end
	end
	local camera = workspace.CurrentCamera
	if not detector or not camera then
		reading(nil)
		return
	end
	local positions = {}
	for _, treasure in treasures() do
		if treasure:IsA("PVInstance") then
			table.insert(positions, treasure:GetPivot().Position)
		end
	end
	reading(Detector.Read(detector.Id, detector.Range, part.Position, camera.CFrame.LookVector, positions))
end

local function tick()
	local now = workspace:GetServerTimeNow()
	air(math.clamp(snapshot.Air + snapshot.Rate * (now - snapshot.At), 0, snapshot.MaxAir))
	maxAir(snapshot.MaxAir)
	repelLeft(math.max(0, repelReadyAt - os.clock()))
	local part = root()
	if not part then
		return
	end
	depth(
		math.max(0, controllers.WaterController:GetHeight(part.Position.X, part.Position.Z) - part.Position.Y)
	)
	canPickup(nearestTreasure(part.Position, useRange()) ~= nil)
	if controllers.SwimController:IsSwimming() then
		readDetector(part)
	else
		reading(nil)
	end
	if pickupHeld then
		pickup()
	end
end

local function blackout()
	controllers.UIController:Open("Blackout")
	task.delay(1.6, function()
		controllers.UIController:Close("Blackout")
	end)
end

local function bind()
	ContextActionService:BindAction("DivePickup", function(_name: string, state: Enum.UserInputState)
		DiveController:SetPickupHeld(state == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	ContextActionService:BindAction("DiveRepel", function(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			DiveController:Repel()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
end

local function listen()
	table.insert(
		connections,
		Packets.DiveState.OnClientEvent:Connect(
			function(current: number, max: number, rate: number, at: number)
				snapshot = { Air = current, MaxAir = max, Rate = rate, At = at }
			end
		)
	)
	table.insert(
		connections,
		Packets.Bag.OnClientEvent:Connect(function(count: number, value: number)
			bag({ Count = count, Value = value })
		end)
	)
	table.insert(
		connections,
		Packets.Secured.OnClientEvent:Connect(function(count: number, value: number)
			DiveController:Toast(`Добыча сохранена: {count} шт. · ${value}`)
		end)
	)
	table.insert(
		connections,
		Packets.SharkHit.OnClientEvent:Connect(function(direction: Vector3)
			controllers.SwimController:Push(direction)
			DiveController:Toast("Акула! Минус воздух и часть добычи")
		end)
	)
	table.insert(connections, Packets.SharkAlert.OnClientEvent:Connect(alert))
	table.insert(connections, Packets.Blackout.OnClientEvent:Connect(blackout))
end

function DiveController.Init(_self: any, registry: { [string]: any })
	controllers = registry
end

function DiveController.Start(_self: any)
	listen()
	bind()
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			sinceTick += dt
			if sinceTick >= 0.1 then
				sinceTick = 0
				tick()
			end
		end)
	)
end

function DiveController.GetAir(_self: any): number
	return air()
end

function DiveController.GetMaxAir(_self: any): number
	return maxAir()
end

function DiveController.GetDepth(_self: any): number
	return depth()
end

function DiveController.GetBag(_self: any): { Count: number, Value: number }
	return bag()
end

function DiveController.IsAlert(_self: any): boolean
	return alert()
end

function DiveController.GetToast(_self: any): string?
	local current = toast()
	return if current then current.Text else nil
end

function DiveController.GetReading(_self: any): Detector.Reading?
	return reading()
end

function DiveController.CanPickup(_self: any): boolean
	return canPickup()
end

function DiveController.GetRepelLeft(_self: any): number
	return repelLeft()
end

function DiveController.Destroy(_self: any)
	for _, name in actions do
		ContextActionService:UnbindAction(name)
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return DiveController
