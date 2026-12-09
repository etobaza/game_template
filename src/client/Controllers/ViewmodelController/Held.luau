--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)
local ViewmodelConfig = require(ReplicatedStorage.Config.ViewmodelConfig)

export type Reading = { Heat: number, Stage: number, Angle: number, Distance: number, Blips: { Vector2 } }
export type Held = {
	Kind: string,
	Model: Model,
	Glow: BasePart?,
	Needle: BasePart?,
	NeedleRest: CFrame,
	Angle: number,
	Blips: { BasePart },
}

local Held = {}
local warned = false

local function basePart(model: Model, name: string): BasePart?
	local found = model:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

local function newPart(model: Model, name: string, size: Vector3, offset: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = offset
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = model
	return part
end

local function fallback(kind: string): Model
	local model = Instance.new("Model")
	model.Name = kind
	local body = newPart(
		model,
		"Body",
		Vector3.new(0.3, 0.2, 1.1),
		CFrame.new(0, 0, -0.45),
		Color3.fromRGB(28, 30, 33)
	)
	model.PrimaryPart = body
	if kind == "HotCold" then
		local lamp =
			newPart(model, "Glow", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0, -1.05), ViewmodelConfig.Cold)
		lamp.Shape = Enum.PartType.Ball
		lamp.Material = Enum.Material.Neon
	else
		local screen = newPart(
			model,
			"Glow",
			Vector3.new(0.26, 0.04, 0.26),
			CFrame.new(0, 0.11, -0.55),
			ViewmodelConfig.Cold
		)
		screen.Material = Enum.Material.Neon
		newPart(
			model,
			"Needle",
			Vector3.new(0.03, 0.03, 0.12),
			CFrame.new(0, 0.15, -0.61),
			Color3.new(1, 1, 1)
		)
	end
	model.WorldPivot = CFrame.identity
	return model
end

local function prepare(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
		end
	end
end

function Held.new(kind: string, parent: Instance): Held
	local prefabs = ReplicatedStorage:FindFirstChild("Prefabs")
	local folder = prefabs and prefabs:FindFirstChild(ViewmodelConfig.Prefabs)
	local prefab = folder and folder:FindFirstChild(kind)
	local model: Model
	if prefab and prefab:IsA("Model") then
		model = prefab:Clone()
	else
		if not warned then
			warned = true
			warn(
				`[ViewmodelController] ReplicatedStorage.Prefabs.{ViewmodelConfig.Prefabs}.{kind} is missing`
			)
		end
		model = fallback(kind)
	end
	prepare(model)
	local glow = basePart(model, "Glow")
	local needle = basePart(model, "Needle")
	model.Parent = parent
	return {
		Kind = kind,
		Model = model,
		Glow = glow,
		Needle = needle,
		NeedleRest = if glow and needle then glow.CFrame:ToObjectSpace(needle.CFrame) else CFrame.identity,
		Angle = 0,
		Blips = {},
	}
end

local function lamp(glow: BasePart, heat: number, now: number)
	local color = ViewmodelConfig.Cold:Lerp(ViewmodelConfig.Hot, heat)
	if heat > 0 then
		local rate = ViewmodelConfig.BlinkMin + (ViewmodelConfig.BlinkMax - ViewmodelConfig.BlinkMin) * heat
		if math.sin(now * rate) < -0.2 then
			color = color:Lerp(Color3.new(0, 0, 0), 0.65)
		end
	end
	glow.Color = color
end

local function needleAngle(held: Held, reading: Reading?, now: number, dt: number): number
	if held.Kind == "Radar" then
		return now * ViewmodelConfig.SweepSpeed
	end
	if not reading or reading.Distance < 0 then
		return held.Angle + dt * ViewmodelConfig.SearchSpin
	end
	local target = math.rad(reading.Angle)
	local delta = (target - held.Angle + math.pi) % (2 * math.pi) - math.pi
	return held.Angle + delta * (1 - math.exp(-10 * dt))
end

local function blips(held: Held, glow: BasePart, points: { Vector2 })
	local radius = glow.Size.X / 2 * ViewmodelConfig.ScreenInset
	local lift = glow.Size.Y / 2 + ViewmodelConfig.BlipSize / 2
	for index, point in points do
		local blip = held.Blips[index]
		if not blip then
			local part = Instance.new("Part")
			part.Name = "Blip"
			part.Size = Vector3.one * ViewmodelConfig.BlipSize
			part.Material = Enum.Material.Neon
			part.Color = ViewmodelConfig.BlipColor
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Parent = held.Model
			held.Blips[index] = part
			blip = part
		end
		local offset = if point.Magnitude > 1 then point.Unit else point
		blip.CFrame = glow.CFrame * CFrame.new(offset.X * radius, lift, -offset.Y * radius)
		blip.Transparency = 0
	end
	for index = #points + 1, #held.Blips do
		held.Blips[index].Transparency = 1
	end
end

function Held.Update(held: Held, pivot: CFrame, reading: Reading?, now: number, dt: number)
	held.Model:PivotTo(pivot)
	local glow = held.Glow
	if not glow then
		return
	end
	local heat = if reading then reading.Stage / #DiveConfig.DetectorStages else 0
	if held.Kind ~= "Radar" then
		lamp(glow, heat, now)
	end
	local needle = held.Needle
	if needle then
		held.Angle = needleAngle(held, reading, now, dt)
		needle.CFrame = glow.CFrame * CFrame.Angles(0, -held.Angle, 0) * held.NeedleRest
	end
	if held.Kind == "Radar" then
		blips(held, glow, if reading then reading.Blips else {})
	end
end

return Held
