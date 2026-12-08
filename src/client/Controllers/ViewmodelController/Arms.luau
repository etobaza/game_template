--!strict

export type Joint = {
	Set: (CFrame) -> (),
	Part0: BasePart,
	C0: CFrame,
	C1: CFrame,
}

export type Arm = {
	Side: string,
	Parts: { BasePart },
	Shoulder: Joint,
	Joints: { Joint },
	Rest: Vector3,
	Pose: CFrame?,
}

local Arms = {}

local function joint(parent: Instance?, name: string): Joint?
	local found = parent and parent:FindFirstChild(name)
	if found and found:IsA("Motor6D") and found.Part0 then
		local motor = found
		return {
			Set = function(value: CFrame)
				motor.Transform = value
			end,
			Part0 = found.Part0,
			C0 = found.C0,
			C1 = found.C1,
		}
	end
	if found and found:IsA("AnimationConstraint") then
		local a0, a1 = found.Attachment0, found.Attachment1
		local part0 = a0 and a0.Parent
		if a0 and a1 and part0 and part0:IsA("BasePart") then
			local constraint = found
			return {
				Set = function(value: CFrame)
					constraint.Transform = value
				end,
				Part0 = part0,
				C0 = a0.CFrame,
				C1 = a1.CFrame,
			}
		end
	end
	return nil
end

local function part(character: Model, name: string): BasePart?
	local found = character:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

local function rest(chain: { Joint }, grip: Instance?): Vector3
	local frame = CFrame.identity
	for index, link in chain do
		frame = if index == 1 then link.C1:Inverse() else frame * link.C0 * link.C1:Inverse()
	end
	local offset = if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.identity
	return (frame * offset).Position
end

local function build(side: string, parts: { BasePart }, chain: { Joint }, grip: Instance?): Arm?
	local reach = rest(chain, grip)
	if reach.Magnitude < 0.1 then
		return nil
	end
	local joints = table.clone(chain)
	table.remove(joints, 1)
	return { Side = side, Parts = parts, Shoulder = chain[1], Joints = joints, Rest = reach }
end

local function find(character: Model, side: string): Arm?
	local upper = part(character, `{side}UpperArm`)
	local lower = part(character, `{side}LowerArm`)
	local hand = part(character, `{side}Hand`)
	if upper and lower and hand then
		local shoulder = joint(upper, `{side}Shoulder`)
		local elbow = joint(lower, `{side}Elbow`)
		local wrist = joint(hand, `{side}Wrist`)
		if shoulder and elbow and wrist then
			return build(
				side,
				{ upper, lower, hand },
				{ shoulder, elbow, wrist },
				hand:FindFirstChild(`{side}GripAttachment`)
			)
		end
		return nil
	end
	local arm = part(character, `{side} Arm`)
	local shoulder = joint(character:FindFirstChild("Torso"), `{side} Shoulder`)
	if arm and shoulder then
		return build(side, { arm }, { shoulder }, arm:FindFirstChild(`{side}GripAttachment`))
	end
	return nil
end

function Arms.Find(character: Model): { Arm }
	local found = {}
	for _, side in { "Right", "Left" } do
		local arm = find(character, side)
		if arm then
			table.insert(found, arm)
		end
	end
	return found
end

function Arms.Apply(arm: Arm)
	local pose = arm.Pose
	if not pose then
		return
	end
	arm.Shoulder.Set(pose)
	for _, link in arm.Joints do
		link.Set(CFrame.identity)
	end
end

function Arms.Pose(arm: Arm, target: Vector3): Vector3
	local base = arm.Shoulder.Part0.CFrame * arm.Shoulder.C0
	local direction = target - base.Position
	if direction.Magnitude < 0.01 then
		return base.Position
	end
	local wanted = base:VectorToObjectSpace(direction.Unit)
	arm.Pose = CFrame.fromRotationBetweenVectors(arm.Rest.Unit, wanted)
	Arms.Apply(arm)
	for _, limb in arm.Parts do
		limb.LocalTransparencyModifier = 0
	end
	return base.Position + direction.Unit * arm.Rest.Magnitude
end

function Arms.Release(arm: Arm, transparency: number)
	arm.Pose = nil
	for _, limb in arm.Parts do
		limb.LocalTransparencyModifier = transparency
	end
end

return Arms
