--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

type Style = { Name: string, Color: Color3, Material: Enum.Material }

local graphite = Color3.fromRGB(28, 30, 33)
local orange = Color3.fromRGB(240, 115, 20)
local styles: { [string]: Style } = {
	HotCold_Body = { Name = "Body", Color = graphite, Material = Enum.Material.SmoothPlastic },
	HotCold_Grip = { Name = "Trim", Color = orange, Material = Enum.Material.SmoothPlastic },
	HotCold_Lamp = { Name = "Glow", Color = Color3.fromRGB(40, 130, 255), Material = Enum.Material.Neon },
	Direction_Body = { Name = "Body", Color = graphite, Material = Enum.Material.SmoothPlastic },
	Direction_Bezel = { Name = "Trim", Color = orange, Material = Enum.Material.SmoothPlastic },
	Direction_Screen = { Name = "Glow", Color = Color3.fromRGB(30, 230, 200), Material = Enum.Material.Neon },
	Direction_Needle = { Name = "Needle", Color = Color3.fromRGB(255, 65, 50), Material = Enum.Material.SmoothPlastic },
	Radar_Body = { Name = "Body", Color = graphite, Material = Enum.Material.SmoothPlastic },
	Radar_Rim = { Name = "Trim", Color = orange, Material = Enum.Material.SmoothPlastic },
	Radar_Screen = { Name = "Glow", Color = Color3.fromRGB(30, 215, 80), Material = Enum.Material.Neon },
	Radar_Sweep = { Name = "Needle", Color = Color3.fromRGB(215, 255, 215), Material = Enum.Material.Neon },
}
local bodyFromGrip = {
	HotCold = Vector3.new(0, 0, -0.72),
	Direction = Vector3.new(0, 0, -0.42),
	Radar = Vector3.new(0, 0, -0.55),
}

local inserted = workspace:FindFirstChild("Detectors") :: Model
local prefabs = ReplicatedStorage:FindFirstChild("Prefabs")
assert(inserted and prefabs, "insert the Detectors model into Workspace first")
local folder = prefabs:FindFirstChild("Detectors") or Instance.new("Folder")
folder.Name = "Detectors"
folder.Parent = prefabs

local models: { [string]: Model } = {}
for _, child in inserted:GetDescendants() do
	if child:IsA("MeshPart") and styles[child.Name] then
		local kind = string.match(child.Name, "^(%a+)_") :: string
		local model = models[kind]
		if not model then
			local old = folder:FindFirstChild(kind)
			if old then
				old:Destroy()
			end
			model = Instance.new("Model")
			model.Name = kind
			models[kind] = model
		end
		local style = styles[child.Name]
		local position = child.Position
		child.PivotOffset = CFrame.identity
		child.CFrame = CFrame.new(position)
		child.Name = style.Name
		child.Color = style.Color
		child.Material = style.Material
		child.Anchored = true
		child.CanCollide = false
		child.CanQuery = false
		child.CanTouch = false
		child.CastShadow = false
		child.Parent = model
	end
end
for kind, model in models do
	local body = model:FindFirstChild("Body") :: BasePart
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new(body.Position - bodyFromGrip[kind])
	model:PivotTo(CFrame.identity)
	model.Parent = folder
end
inserted:Destroy()
return `placed {#folder:GetChildren()} detectors`
