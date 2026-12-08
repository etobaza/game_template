--!strict

local Bag = require("../src/shared/Rules/Bag")

local bag = { { Id = "Coin", Value = 100 }, { Id = "Coin", Value = 50 }, { Id = "Shard", Value = 1 } }
assert(Bag.Total(bag) == 151, "total sums values")
assert(Bag.Total({}) == 0, "empty bag is worth nothing")

local half = Bag.Scale(bag, 0.5)
assert(#half == 2 and Bag.Total(half) == 75, "scaling halves values and drops worthless items")
assert(Bag.Total(bag) == 151, "scaling does not change the original bag")
assert(Bag.Total(Bag.Scale(bag, 0.95)) == 95 + 47, "shark loss keeps 95 percent")

local inventory = Bag.Merge({ Coin = { Count = 1, Value = 10 } }, bag)
assert(inventory.Coin.Count == 3 and inventory.Coin.Value == 160, "merge stacks matching items")
assert(inventory.Shard.Count == 1 and inventory.Shard.Value == 1, "merge adds new items")
assert(Bag.InventoryTotal(inventory) == 161, "inventory total sums stacks")
