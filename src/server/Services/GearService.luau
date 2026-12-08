--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PassConfig = require(ReplicatedStorage.Config.PassConfig)
local Packets = require(ReplicatedStorage.Packets)
local RateLimit = require(ReplicatedStorage.Utils.RateLimit)

local GearService = { Name = "GearService" }
local services: { [string]: any } = {}
local connections: { { Disconnect: (self: any) -> () } } = {}
local characterConnections: { [Player]: RBXScriptConnection } = {}
local equipLimit = RateLimit.new(5, 1)

local function checkPasses(player: Player)
	for key, pass in PassConfig.Passes do
		if pass.Id ~= 0 then
			local ok, owns =
				pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns and player.Parent == Players then
				player:SetAttribute(key, true)
			end
		end
	end
end

local function owns(player: Player, cosmeticId: string): boolean
	local cosmetic = PassConfig.Cosmetics[cosmeticId]
	return cosmetic ~= nil and (cosmetic.Pass == nil or player:GetAttribute(cosmetic.Pass) == true)
end

local function cosmeticOf(player: Player): PassConfig.Cosmetic
	local data = services.DataService:GetData(player)
	local id = if data and owns(player, data.Cosmetic) then data.Cosmetic else "Standard"
	return PassConfig.Cosmetics[id]
end

local function paint(character: Model, cosmetic: PassConfig.Cosmetic)
	local tank = character:FindFirstChild("ScubaTank")
	if not tank then
		return
	end
	for _, part in tank:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Tank" then
			part.Color = cosmetic.Color
			part.Material = cosmetic.Material
		end
	end
end

local function tankPart(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Size = size
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Parent = parent
	return part
end

local function equipTank(player: Player, character: Model)
	local torso = character:WaitForChild("UpperTorso", 5) or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") or character.Parent == nil then
		return
	end
	local model = Instance.new("Model")
	model.Name = "ScubaTank"
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local tank = tankPart("Tank", Vector3.new(2.4, 1.1, 1.1), model)
	tank.CFrame = torso.CFrame * CFrame.new(0, 0, torso.Size.Z / 2 + 0.55) * upright
	local valve = tankPart("Valve", Vector3.new(0.5, 0.4, 0.4), model)
	valve.Color = Color3.fromRGB(60, 60, 64)
	valve.Material = Enum.Material.Metal
	valve.CFrame = tank.CFrame * CFrame.new(1.4, 0, 0)
	for _, part in { tank, valve } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = part
		weld.Parent = part
	end
	model.Parent = character
	paint(character, cosmeticOf(player))
end

local function watch(player: Player)
	task.spawn(checkPasses, player)
	characterConnections[player] = player.CharacterAdded:Connect(function(character: Model)
		equipTank(player, character)
	end)
	if player.Character then
		task.spawn(equipTank, player, player.Character)
	end
end

local function equip(player: Player, cosmeticId: string): boolean
	if not equipLimit:Allow(player) or type(cosmeticId) ~= "string" or not owns(player, cosmeticId) then
		return false
	end
	if not services.DataService:Set(player, { "Cosmetic" }, cosmeticId) then
		return false
	end
	if player.Character then
		paint(player.Character, PassConfig.Cosmetics[cosmeticId])
	end
	return true
end

local function purchased(player: Player, passId: number, wasPurchased: boolean)
	if not wasPurchased then
		return
	end
	for key, pass in PassConfig.Passes do
		if pass.Id ~= 0 and pass.Id == passId then
			player:SetAttribute(key, true)
		end
	end
end

function GearService.Init(_self: any, registry: { [string]: any })
	services = registry
end

function GearService.Start(_self: any)
	Packets.EquipCosmetic.OnServerInvoke = equip
	table.insert(connections, Players.PlayerAdded:Connect(watch))
	table.insert(connections, MarketplaceService.PromptGamePassPurchaseFinished:Connect(purchased))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			equipLimit:Remove(player)
			local connection = characterConnections[player]
			characterConnections[player] = nil
			if connection then
				connection:Disconnect()
			end
		end)
	)
	table.insert(
		connections,
		services.DataService.PlayerLoaded:Connect(function(player: Player)
			if player.Character then
				paint(player.Character, cosmeticOf(player))
			end
		end)
	)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

function GearService.Destroy(_self: any)
	Packets.EquipCosmetic.OnServerInvoke = nil
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
end

return GearService
