--!strict

export type Item = { Id: string, Value: number }
export type Stack = { Count: number, Value: number }
export type Inventory = { [string]: Stack }

local Bag = {}

function Bag.Total(bag: { Item }): number
	local total = 0
	for _, item in bag do
		total += item.Value
	end
	return total
end

function Bag.Scale(bag: { Item }, keep: number): { Item }
	local kept = {}
	for _, item in bag do
		local value = math.floor(item.Value * keep)
		if value > 0 then
			table.insert(kept, { Id = item.Id, Value = value })
		end
	end
	return kept
end

function Bag.Merge(inventory: Inventory, bag: { Item }): Inventory
	local merged: Inventory = {}
	for id, stack in inventory do
		merged[id] = { Count = stack.Count, Value = stack.Value }
	end
	for _, item in bag do
		local stack = merged[item.Id]
		if stack then
			stack.Count += 1
			stack.Value += item.Value
		else
			merged[item.Id] = { Count = 1, Value = item.Value }
		end
	end
	return merged
end

function Bag.InventoryTotal(inventory: Inventory): number
	local total = 0
	for _, stack in inventory do
		total += stack.Value
	end
	return total
end

return Bag
