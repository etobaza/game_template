--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DiveConfig = require(ReplicatedStorage.Config.DiveConfig)

export type Rig = {
	Character: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	Animator: Animator?,
	Attachment: Attachment,
	Velocity: LinearVelocity,
	Turn: AlignOrientation,
	Swim: AnimationTrack?,
	Idle: AnimationTrack?,
	Climb: AnimationTrack?,
	Collisions: { [BasePart]: string },
}

local Rig = {}

local limbGroup = DiveConfig.Swim.LimbGroup

local function track(animator: Animator?, character: Model, folder: string): AnimationTrack?
	local animate = character:FindFirstChild("Animate")
	local holder = animate and animate:FindFirstChild(folder)
	local animation = holder and holder:FindFirstChildOfClass("Animation")
	if not animator or not animation then
		return nil
	end
	local loaded = animator:LoadAnimation(animation)
	loaded.Looped = true
	loaded.Priority = Enum.AnimationPriority.Movement
	return loaded
end

function Rig.new(character: Model): Rig?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local attachment = Instance.new("Attachment")
	attachment.Name = "SwimAttachment"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "SwimVelocity"
	velocity.Attachment0 = attachment
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.MaxForce = math.huge
	velocity.Enabled = false
	velocity.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Name = "SwimTurn"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = 12
	turn.Enabled = false
	turn.Parent = root
	return {
		Character = character,
		Humanoid = humanoid,
		Root = root,
		Animator = animator,
		Attachment = attachment,
		Velocity = velocity,
		Turn = turn,
		Swim = track(animator, character, "swim"),
		Idle = track(animator, character, "swimidle"),
		Climb = track(animator, character, "climb"),
		Collisions = {},
	}
end

function Rig.SetActive(rig: Rig, active: boolean)
	rig.Velocity.Enabled = active
	rig.Turn.Enabled = active
	if active then
		for _, part in rig.Character:GetDescendants() do
			if part:IsA("BasePart") and part ~= rig.Root and not rig.Collisions[part] then
				rig.Collisions[part] = part.CollisionGroup
				part.CollisionGroup = limbGroup
			end
		end
	else
		for part, group in rig.Collisions do
			if part.Parent then
				part.CollisionGroup = group
			end
		end
		table.clear(rig.Collisions)
	end
	if active then
		local animator = rig.Animator
		if animator then
			for _, playing in animator:GetPlayingAnimationTracks() do
				if playing ~= rig.Swim and playing ~= rig.Idle then
					playing:Stop(0.2)
				end
			end
		end
		rig.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	else
		for _, loaded in { rig.Swim, rig.Idle, rig.Climb } do
			if loaded and loaded.IsPlaying then
				loaded:Stop(0.2)
			end
		end
		rig.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

function Rig.Animate(rig: Rig, speed: number)
	local moving = speed > 2
	local active = if moving or not rig.Idle then rig.Swim else rig.Idle
	local inactive = if active == rig.Swim then rig.Idle else rig.Swim
	if inactive and inactive.IsPlaying then
		inactive:Stop(0.25)
	end
	if active then
		if not active.IsPlaying then
			active:Play(0.25)
		end
		if active == rig.Swim then
			active:AdjustSpeed(math.clamp(speed / 12, 0.4, 2))
		end
	end
end

function Rig.Climb(rig: Rig, speed: number?)
	local loaded = rig.Climb
	for _, other in { rig.Swim, rig.Idle } do
		if other and other.IsPlaying then
			other:Stop(0.2)
		end
	end
	if not loaded then
		return
	end
	if not speed then
		if loaded.IsPlaying then
			loaded:Stop(0.2)
		end
		return
	end
	if not loaded.IsPlaying then
		loaded:Play(0.2)
	end
	loaded:AdjustSpeed(speed)
end

function Rig.Destroy(rig: Rig)
	rig.Attachment:Destroy()
	rig.Velocity:Destroy()
	rig.Turn:Destroy()
end

return Rig
