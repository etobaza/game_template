--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local Packets = require(ReplicatedStorage.Packets)
local Vide = require(ReplicatedStorage.Packages.Vide)
local Progression = require(ReplicatedStorage.Rules.Progression)
local SharkFight = require(ReplicatedStorage.Rules.SharkFight)
local Detector = require(script.Detector)
local Effects = require(script.Effects)
local Reveal = require(script.Reveal)
local Seep = require(script.Seep)

type Snapshot = { Air: number, MaxAir: number, Rate: number, At: number }
type Toast = { Text: string, Id: number }
type Fight = { Progress: number, Ends: number, Taps: number }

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
local canDig = Vide.source(false)
local digProgress = Vide.source(0)
local fight = Vide.source(nil :: Fight?)
local digHeld = false
local digBusy = false
local digElapsed = 0
local digSpot: Vector3? = nil
local lastTap = 0
local toastId = 0
local sinceTick = 0
local actions = { "DiveDig", "DiveTap" }
local diggable = {
	[Enum.Material.Sand] = true,
	[Enum.Material.Mud] = true,
}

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

local function terrainHit(origin: Vector3, direction: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local result = workspace:Raycast(origin, direction, params)
	return if result and diggable[result.Material] then result.Position else nil
end

local function digTarget(part: BasePart): Vector3?
	if not controllers.SwimController:IsSwimming() then
		return nil
	end
	local reach = useRange()
	local camera = workspace.CurrentCamera
	if camera then
		local origin = camera.CFrame.Position
		local length = reach + (origin - part.Position).Magnitude
		local aimed = terrainHit(origin, camera.CFrame.LookVector * length)
		if aimed and (aimed - part.Position).Magnitude <= reach then
			return aimed
		end
	end
	return terrainHit(part.Position, Vector3.new(0, -reach, 0))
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

local function finishDig(spot: Vector3)
	digBusy = true
	task.spawn(function()
		local value = Packets.Dig:Fire(spot)
		digBusy = false
		if value and value > 0 then
			Effects.Play("Reveal")
			DiveController:Toast(`Found it! +${value}`)
		else
			DiveController:Toast("Nothing")
		end
	end)
end

local function stopDig()
	digElapsed = 0
	digSpot = nil
	Effects.Cloud(nil)
	Effects.Loop("Dig", false)
	Effects.Loop("Vacuum", false)
end

local function updateDig(dt: number)
	local part = root()
	local spot = if digHeld and part and not digBusy then digTarget(part) else nil
	if not spot or not part then
		if digSpot then
			stopDig()
		end
		return
	end
	local current = tool()
	local vacuum = current.Id == "Vacuum"
	digSpot = spot
	digElapsed += dt
	Effects.Cloud(spot, if vacuum then part.Position else nil)
	Effects.Loop(if vacuum then "Vacuum" else "Dig", true)
	if digElapsed >= current.DigTime then
		stopDig()
		finishDig(spot)
	end
end

function DiveController.SetDigHeld(_self: any, held: boolean)
	digHeld = held
end

function DiveController.Tap(_self: any)
	local now = os.clock()
	local current = Vide.untrack(fight)
	if not current or now - lastTap < 1 / DiveConfig.Shark.TapsPerSecond then
		return
	end
	lastTap = now
	Effects.Play("Tap")
	fight({ Progress = current.Progress, Ends = current.Ends, Taps = current.Taps + 1 })
	Packets.SharkTap:Fire()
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
	digProgress(if digSpot then math.min(digElapsed / tool().DigTime, 1) else 0)
	local part = root()
	if not part then
		return
	end
	depth(
		math.max(0, controllers.WaterController:GetHeight(part.Position.X, part.Position.Z) - part.Position.Y)
	)
	canDig(digTarget(part) ~= nil)
	if controllers.SwimController:IsSwimming() then
		readDetector(part)
	else
		reading(nil)
	end
end

local function blackout()
	controllers.UIController:Open("Blackout")
	task.delay(1.6, function()
		controllers.UIController:Close("Blackout")
	end)
end

local function onFight(state: number, progress: number, ends: number)
	local current = Vide.untrack(fight)
	if state == SharkFight.State.Active then
		fight({ Progress = progress, Ends = ends, Taps = if current then current.Taps else 0 })
		return
	end
	fight(nil)
	if state == SharkFight.State.Repelled then
		DiveController:Toast("The shark backed off!")
	end
end

local function bind()
	ContextActionService:BindAction("DiveDig", function(_name: string, state: Enum.UserInputState)
		DiveController:SetDigHeld(state == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	ContextActionService:BindAction("DiveTap", function(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			DiveController:Tap()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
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
			DiveController:Toast(`Loot secured: {count} items · ${value}`)
		end)
	)
	table.insert(
		connections,
		Packets.SharkHit.OnClientEvent:Connect(function(direction: Vector3)
			controllers.SwimController:Push(direction)
			DiveController:Toast("Shark bite! Lost air and some loot")
		end)
	)
	table.insert(connections, Packets.SharkFight.OnClientEvent:Connect(onFight))
	table.insert(connections, Packets.SharkAlert.OnClientEvent:Connect(alert))
	table.insert(connections, Packets.Blackout.OnClientEvent:Connect(blackout))
end

function DiveController.Init(_self: any, registry: { [string]: any })
	controllers = registry
end

function DiveController.Start(_self: any)
	listen()
	bind()
	task.spawn(function()
		local connection = Reveal.Start()
		if connection then
			table.insert(connections, connection)
		end
	end)
	task.spawn(function()
		local connection = Seep.Start()
		if connection then
			table.insert(connections, connection)
		end
	end)
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			updateDig(dt)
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

function DiveController.CanDig(_self: any): boolean
	return canDig()
end

function DiveController.GetDigProgress(_self: any): number
	return digProgress()
end

function DiveController.GetDigSpot(_self: any): Vector3?
	return digSpot
end

function DiveController.GetFight(_self: any): Fight?
	return fight()
end

function DiveController.Destroy(_self: any)
	for _, name in actions do
		ContextActionService:UnbindAction(name)
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	Effects.Destroy()
end

return DiveController
