--!strict

local SharkFight = require("../src/shared/Rules/SharkFight")

local fight = SharkFight.New(0)
assert(SharkFight.Power(fight, 5, 1.5) == 0, "an untouched fight stays at zero")
fight = SharkFight.Tap(fight, 0, 1.5)
fight = SharkFight.Tap(fight, 0, 1.5)
assert(SharkFight.Power(fight, 0, 1.5) == 2, "each tap adds one")
assert(SharkFight.Power(fight, 1, 1.5) == 0.5, "power decays over time")
assert(SharkFight.Power(fight, 10, 1.5) == 0, "power never goes negative")
fight = SharkFight.Tap(fight, 1, 1.5)
assert(SharkFight.Power(fight, 1, 1.5) == 1.5, "a tap adds to the decayed power")
assert(SharkFight.Progress(fight, 1, 1.5, 3) == 0.5, "progress is power over the required taps")
assert(SharkFight.Progress(SharkFight.New(0), 0, 1.5, 0) == 0, "progress handles zero required taps")
