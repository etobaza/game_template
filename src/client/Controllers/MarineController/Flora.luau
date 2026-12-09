--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarineConfig = require(ReplicatedStorage.Config.MarineConfig)

type Entry = {
	Part: BasePart,
	Base: CFrame,
	Offset: CFrame,
	Phase: number,
}

local Flora = {}

local config = MarineConfig.Flora
local entries: { [BasePart]: Entry } = {}
local near: { Entry } = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local connections: { RBXScriptConnection } = {}
local refreshedAt = 0

local function add(instance: Instance)
	if instance:IsA("BasePart") and not entries[instance] then
		local position = instance.Position
		entries[instance] = {
			Part = instance,
			Base = instance:GetPivot(),
			Offset = instance.PivotOffset:Inverse(),
			Phase = (position.X * 0.13 + position.Z * 0.07) % (2 * math.pi),
		}
	end
end

local function remove(instance: Instance)
	if instance:IsA("BasePart") then
		entries[instance] = nil
	end
end

function Flora.Start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local folder = map and map:WaitForChild(config.Folder, 30)
		if not folder then
			return
		end
		for _, child in folder:GetChildren() do
			add(child)
		end
		table.insert(connections, folder.ChildAdded:Connect(add))
		table.insert(connections, folder.ChildRemoved:Connect(remove))
	end)
end

function Flora.Step(focus: Vector3)
	local now = os.clock()
	if now - refreshedAt > config.Refresh then
		refreshedAt = now
		table.clear(near)
		for _, entry in entries do
			if (entry.Base.Position - focus).Magnitude <= config.Distance then
				table.insert(near, entry)
			end
		end
	end
	table.clear(parts)
	table.clear(frames)
	for _, entry in near do
		if entry.Part.Parent then
			local t = now * config.Speed + entry.Phase
			local sway = CFrame.Angles(math.sin(t) * config.Angle, 0, math.cos(t * 0.8) * config.Angle * 0.7)
			table.insert(parts, entry.Part)
			table.insert(frames, entry.Base * sway * entry.Offset)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Flora.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(entries)
	table.clear(near)
end

return Flora
