--!strict

export type Reading = {
	Kind: string,
	Heat: number,
	Angle: number,
	Vertical: number,
	Distance: number,
	Blips: { Vector2 },
}

local Detector = {}

local maxBlips = 24

function Detector.Read(
	kind: string,
	range: number,
	origin: Vector3,
	look: Vector3,
	positions: { Vector3 }
): Reading
	local nearest: Vector3? = nil
	local nearestDistance = math.huge
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local forward = if flatLook.Magnitude > 0.01 then flatLook.Unit else Vector3.zAxis
	local right = forward:Cross(Vector3.yAxis)
	local blips = {}
	for _, position in positions do
		local offset = position - origin
		local distance = offset.Magnitude
		if distance <= range then
			if distance < nearestDistance then
				nearest, nearestDistance = offset, distance
			end
			if kind == "Radar" and #blips < maxBlips then
				table.insert(blips, Vector2.new(offset:Dot(right), offset:Dot(forward)) / range)
			end
		end
	end
	local angle, vertical = 0, 0
	if nearest then
		angle = math.deg(math.atan2(nearest:Dot(right), nearest:Dot(forward)))
		vertical = nearest.Y / math.max(nearestDistance, 1)
	end
	return {
		Kind = kind,
		Heat = if nearest then 1 - nearestDistance / range else 0,
		Angle = angle,
		Vertical = vertical,
		Distance = if nearest then nearestDistance else -1,
		Blips = blips,
	}
end

return Detector
