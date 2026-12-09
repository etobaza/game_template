--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Reveal = {}

local riseSeconds = 0.6
local flySeconds = 0.6
local riseHeight = 2.5

local function animate(instance: Instance)
	if not instance:IsA("PVInstance") then
		return
	end
	local start = instance:GetPivot()
	local collector = Players:GetPlayerByUserId(instance:GetAttribute("Collector") :: number? or 0)
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - began
		if not instance.Parent or elapsed > riseSeconds + flySeconds then
			if connection then
				connection:Disconnect()
			end
			if instance.Parent then
				instance:PivotTo(start + Vector3.new(0, -1000, 0))
			end
			return
		end
		local spin = CFrame.Angles(0, elapsed * 6, 0)
		local rise = math.min(elapsed / riseSeconds, 1)
		local position = start.Position + Vector3.new(0, riseHeight * (1 - (1 - rise) ^ 2), 0)
		local character = collector and collector.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if elapsed > riseSeconds and root and root:IsA("BasePart") then
			local fly = (elapsed - riseSeconds) / flySeconds
			position = position:Lerp(root.Position, fly * fly)
		end
		instance:PivotTo(CFrame.new(position) * start.Rotation * spin)
	end)
end

function Reveal.Start(): { Disconnect: (self: any) -> () }?
	local folder = workspace:WaitForChild("Revealed", 30)
	if not folder then
		return nil
	end
	for _, child in folder:GetChildren() do
		animate(child)
	end
	return folder.ChildAdded:Connect(animate)
end

return Reveal
