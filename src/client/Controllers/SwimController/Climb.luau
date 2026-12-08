--!strict

export type Path = { From: Vector3, Peak: number, Land: Vector3, Facing: Vector3 }
export type Settings = { LedgeReach: number, LedgeStep: number, MaxClimb: number, ClimbClearance: number }

local Climb = {}

function Climb.Find(
	character: Model,
	root: BasePart,
	standing: number,
	forward: Vector3,
	surface: number,
	settings: Settings
): Path?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local over: number? = nil
	local land: Vector3? = nil
	for distance = settings.LedgeStep, settings.LedgeReach, settings.LedgeStep do
		local origin = root.Position + forward * distance + Vector3.yAxis * settings.MaxClimb
		local hit = workspace:Raycast(origin, Vector3.yAxis * -(settings.MaxClimb + 4), params)
		if hit and hit.Position.Y > surface then
			over = math.max(over or hit.Position.Y, hit.Position.Y)
			if hit.Normal.Y > 0.7 then
				land = hit.Position
			end
		end
	end
	if not over or not land then
		return nil
	end
	local target = land + Vector3.yAxis * standing
	return {
		From = root.Position,
		Peak = math.max(over + standing + settings.ClimbClearance, target.Y),
		Land = target,
		Facing = forward,
	}
end

local function smooth(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

function Climb.At(path: Path, alpha: number): CFrame
	local rise = smooth(alpha / 0.55)
	local across = smooth((alpha - 0.45) / 0.55)
	local base = path.From:Lerp(Vector3.new(path.Land.X, path.From.Y, path.Land.Z), across)
	local height = path.From.Y + (path.Peak - path.From.Y) * rise
	height += (path.Land.Y - path.Peak) * smooth((alpha - 0.8) / 0.2)
	local position = Vector3.new(base.X, height, base.Z)
	return CFrame.lookAt(position, position + path.Facing)
end

return Climb
