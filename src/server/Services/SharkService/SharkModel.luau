--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Sounds = require(ReplicatedStorage.Assets.Sounds)

export type Rig = {
	Model: Model,
	Root: BasePart,
	Move: AlignPosition,
	Turn: AlignOrientation,
	Sounds: { [string]: Sound },
}

local SharkModel = {}

local skin = Color3.fromRGB(104, 118, 132)
local belly = Color3.fromRGB(214, 220, 226)

local function piece(
	model: Model,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	wedge: boolean?
): BasePart
	local part: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = offset
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = model
	return part
end

local function build(): Model
	local model = Instance.new("Model")
	model.Name = "Shark"
	local body = piece(model, "Body", Vector3.new(3, 3, 9), CFrame.new(), skin)
	piece(model, "Belly", Vector3.new(2.6, 1, 8), CFrame.new(0, -1.2, 0), belly)
	piece(
		model,
		"Snout",
		Vector3.new(3, 2.4, 3),
		CFrame.new(0, -0.2, -6) * CFrame.Angles(0, math.pi, 0),
		skin,
		true
	)
	piece(model, "Tail", Vector3.new(2, 2.4, 4), CFrame.new(0, 0, 6.5), skin, true)
	piece(model, "TailFin", Vector3.new(0.4, 5, 2), CFrame.new(0, 0.6, 8.8), skin)
	piece(model, "DorsalFin", Vector3.new(0.4, 2.4, 2.6), CFrame.new(0, 2.6, 0.4), skin, true)
	piece(
		model,
		"LeftFin",
		Vector3.new(3, 0.3, 1.6),
		CFrame.new(-2.6, -1, -1.6) * CFrame.Angles(0, 0, 0.4),
		skin
	)
	piece(
		model,
		"RightFin",
		Vector3.new(3, 0.3, 1.6),
		CFrame.new(2.6, -1, -1.6) * CFrame.Angles(0, 0, -0.4),
		skin
	)
	model.PrimaryPart = body
	return model
end

local function source(): Model
	local prefabs = ServerStorage:FindFirstChild("Prefabs")
	local prefab = prefabs and prefabs:FindFirstChild("Shark")
	if prefab and prefab:IsA("Model") and prefab.PrimaryPart then
		return prefab:Clone()
	end
	return build()
end

function SharkModel.Create(cframe: CFrame, parent: Instance): Rig
	local model = source()
	local root = model.PrimaryPart :: BasePart
	model:PivotTo(cframe)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.Massless = descendant ~= root
			if descendant ~= root then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = descendant
				weld.Parent = descendant
			end
		end
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local move = Instance.new("AlignPosition")
	move.Mode = Enum.PositionAlignmentMode.OneAttachment
	move.Attachment0 = attachment
	move.MaxForce = math.huge
	move.Responsiveness = 12
	move.Position = cframe.Position
	move.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = 8
	turn.CFrame = cframe.Rotation
	turn.Parent = root
	model.Parent = parent
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = attachment
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)
	lift.Parent = root
	root:SetNetworkOwner(nil)
	local sounds = {}
	for name, id in Sounds.Shark :: { [string]: string } do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = id
		sound.Looped = name == "Circle"
		sound.Volume = if name == "Circle" then 0.9 else 1.2
		sound.RollOffMinDistance = 12
		sound.RollOffMaxDistance = 140
		sound.Parent = root
		sounds[name] = sound
	end
	return { Model = model, Root = root, Move = move, Turn = turn, Sounds = sounds }
end

return SharkModel
