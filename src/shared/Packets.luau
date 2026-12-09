--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packet = require(ReplicatedStorage.Packages.Packet)

local Packets = {
	Ping = Packet("Ping"):Response(Packet.NumberF64),
	Dig = Packet("Dig", Packet.Vector3F32):Response(Packet.NumberU32),
	SharkTap = Packet("SharkTap"),
	SharkFight = Packet("SharkFight", Packet.NumberU8, Packet.NumberF32, Packet.NumberF64),
	DiveState = Packet("DiveState", Packet.NumberF32, Packet.NumberF32, Packet.NumberF32, Packet.NumberF64),
	Bag = Packet("Bag", Packet.NumberU16, Packet.NumberU32),
	Secured = Packet("Secured", Packet.NumberU16, Packet.NumberU32),
	SharkHit = Packet("SharkHit", Packet.Vector3F32),
	SharkAlert = Packet("SharkAlert", Packet.Boolean8),
	Blackout = Packet("Blackout"),
	Buy = Packet("Buy", Packet.String, Packet.String):Response(Packet.Boolean8),
	EquipDetector = Packet("EquipDetector", Packet.String):Response(Packet.Boolean8),
	EquipCosmetic = Packet("EquipCosmetic", Packet.String):Response(Packet.Boolean8),
	SellLoot = Packet("SellLoot"):Response(Packet.NumberU32),
}

return Packets
