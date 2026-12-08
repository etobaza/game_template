--!strict

local CollectionService = game:GetService("CollectionService")

local Ladder = {}

Ladder.Tag = "Ladder"

function Ladder.Find(position: Vector3, reach: number): BasePart?
	for _, instance in CollectionService:GetTagged(Ladder.Tag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(workspace) then
			local offset = instance.CFrame:PointToObjectSpace(position)
			local half = instance.Size / 2
			if
				math.abs(offset.X) <= half.X + 0.5
				and offset.Z >= -half.Z
				and offset.Z <= half.Z + reach
				and offset.Y >= -half.Y - 2
				and offset.Y <= half.Y
			then
				return instance
			end
		end
	end
	return nil
end

function Ladder.Facing(part: BasePart): Vector3
	local look = part.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
end

function Ladder.Bottom(part: BasePart): number
	return part.Position.Y - part.Size.Y / 2
end

function Ladder.Top(part: BasePart): number
	return part.Position.Y + part.Size.Y / 2
end

function Ladder.At(part: BasePart, height: number, offset: number): CFrame
	local base = part.CFrame * Vector3.new(0, 0, part.Size.Z / 2 + offset)
	local position = Vector3.new(base.X, height, base.Z)
	return CFrame.lookAt(position, position + Ladder.Facing(part))
end

function Ladder.Landing(part: BasePart, step: number, standing: number): Vector3
	local ahead = part.CFrame * Vector3.new(0, 0, -part.Size.Z / 2 - step)
	return Vector3.new(ahead.X, Ladder.Top(part) + standing, ahead.Z)
end

return Ladder
