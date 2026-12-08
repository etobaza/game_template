--!strict
--!native

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WaterConfig = require(ReplicatedStorage.Config.WaterConfig)
local Waves = require(ReplicatedStorage.Utils.Waves)

local config = WaterConfig.Surface
local look = WaterConfig.Look

export type Surface = {
	Part: BasePart,
	_root: PVInstance,
	Animated: boolean,
	_rotation: CFrame,
	_lift: number,
	_bones: { Bone },
	_x: { number },
	_z: { number },
	_rest: { CFrame },
	_restInverse: { CFrame },
	_scales: { { number } },
	_tiles: { BasePart },
	_offsets: { Vector3 },
	_anchor: Vector3?,
}

local Surface = {}

local function style(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = look.Transparency
	part.Reflectance = look.Reflectance
	if not part:FindFirstChildOfClass("SurfaceAppearance") then
		part.Material = look.Material
		part.Color = look.Color
	end
end

local function smoothstep(edge0: number, edge1: number, value: number): number
	local t = math.clamp((value - edge0) / (edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function flatPart(name: string, size: number): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(size, 1, size)
	return part
end

local function source(name: string): PVInstance?
	local prefabs = ReplicatedStorage:FindFirstChild("Prefabs")
	local prefab = prefabs and prefabs:FindFirstChild(config.Prefab)
	local found = prefab and prefab:FindFirstChild(name)
	return if found and found:IsA("PVInstance") then found else nil
end

local function meshOf(root: PVInstance): BasePart?
	if root:IsA("BasePart") then
		return root
	end
	return root:FindFirstChildWhichIsA("MeshPart")
end

local function spacingOf(index: number, xs: { number }, zs: { number }): number
	local best = math.huge
	local x, z = xs[index], zs[index]
	for other = 1, #xs do
		if other ~= index then
			local dx, dz = xs[other] - x, zs[other] - z
			best = math.min(best, dx * dx + dz * dz)
		end
	end
	return math.sqrt(best)
end

local function rig(surface: Surface)
	local origin = surface._root:GetPivot().Position
	local bones: { Bone } = {}
	local xs: { number } = {}
	local zs: { number } = {}
	for _, bone in surface._root:GetDescendants() do
		if bone:IsA("Bone") and string.sub(bone.Name, 1, #config.BonePrefix) == config.BonePrefix then
			table.insert(bones, bone)
			table.insert(xs, bone.WorldPosition.X - origin.X)
			table.insert(zs, bone.WorldPosition.Z - origin.Z)
		end
	end
	local waves = WaterConfig.Waves
	for index, bone in bones do
		local spacing = spacingOf(index, xs, zs)
		local reach = 1
			- smoothstep(config.FadeStart, config.FadeEnd, math.sqrt(xs[index] ^ 2 + zs[index] ^ 2))
		if reach > 0 then
			local scales = table.create(#waves, 0)
			for wave, settings in waves do
				scales[wave] = reach
					* smoothstep(config.NoDetail, config.FullDetail, settings.Length / spacing)
			end
			local rest = bone.WorldCFrame.Rotation
			table.insert(surface._bones, bone)
			table.insert(surface._x, xs[index])
			table.insert(surface._z, zs[index])
			table.insert(surface._rest, rest)
			table.insert(surface._restInverse, rest:Inverse())
			table.insert(surface._scales, scales)
		end
	end
	surface.Animated = #surface._bones > 0
end

local function horizon(surface: Surface, step: number)
	local found = source(config.Tile)
	local template = if found and found:IsA("BasePart") then found else nil
	for x = -config.HorizonRings, config.HorizonRings do
		for z = -config.HorizonRings, config.HorizonRings do
			if x ~= 0 or z ~= 0 then
				local tile: BasePart = if template then template:Clone() else flatPart(config.Tile, step)
				if template then
					tile.Size = Vector3.new(step, tile.Size.Y, step)
				end
				style(tile)
				tile.Parent = workspace
				table.insert(surface._tiles, tile)
				table.insert(surface._offsets, Vector3.new(x * step, 0, z * step))
			end
		end
	end
end

function Surface.new(): Surface
	local template = source(config.Mesh)
	local root: PVInstance = if template then template:Clone() else flatPart(config.Mesh, config.FallbackSize)
	local part = meshOf(root)
	if not template or not part then
		warn(
			`[WaterController] ReplicatedStorage.Prefabs.{config.Prefab}.{config.Mesh} is missing; showing flat water`
		)
		root = flatPart(config.Mesh, config.FallbackSize)
		part = root :: BasePart
	end
	assert(part, "water surface part")
	local animated = template ~= nil and root ~= part
	local surface: Surface = {
		Part = part,
		_root = root,
		Animated = false,
		_rotation = if animated then root:GetPivot().Rotation else CFrame.identity,
		_lift = if animated then 0 else -part.Size.Y / 2,
		_bones = {},
		_x = {},
		_z = {},
		_rest = {},
		_restInverse = {},
		_scales = {},
		_tiles = {},
		_offsets = {},
		_anchor = nil,
	}
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			if descendant ~= part then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = part
				weld.Part1 = descendant
				weld.Parent = descendant
			end
		end
	end
	style(part)
	root:PivotTo(CFrame.new(0, WaterConfig.SurfaceY + surface._lift, 0) * surface._rotation)
	root.Parent = workspace
	if animated then
		rig(surface)
	end
	horizon(surface, part.Size.X)
	return surface
end

function Surface.Follow(surface: Surface, focus: Vector3)
	local snap = config.Snap
	local x = math.floor(focus.X / snap + 0.5) * snap
	local z = math.floor(focus.Z / snap + 0.5) * snap
	local anchor = Vector3.new(x, WaterConfig.SurfaceY + surface._lift, z)
	if surface._anchor == anchor then
		return
	end
	surface._anchor = anchor
	surface._root:PivotTo(CFrame.new(anchor) * surface._rotation)
	for index, tile in surface._tiles do
		tile.CFrame = CFrame.new(anchor + surface._offsets[index]) * tile.CFrame.Rotation
	end
end

function Surface.Animate(surface: Surface, time: number)
	local origin = surface._root:GetPivot().Position
	local ox, oz = origin.X, origin.Z
	local waves = WaterConfig.Waves
	local xs, zs, scales = surface._x, surface._z, surface._scales
	local rest, restInverse = surface._rest, surface._restInverse
	for index, bone in surface._bones do
		local height, slopeX, slopeZ =
			Waves.Sample(waves, scales[index], ox + xs[index], oz + zs[index], time)
		local world = CFrame.new(0, height, 0) * CFrame.Angles(-slopeZ, 0, slopeX)
		bone.Transform = restInverse[index] * world * rest[index]
	end
end

function Surface.Destroy(surface: Surface)
	surface._root:Destroy()
	for _, tile in surface._tiles do
		tile:Destroy()
	end
end

return Surface
