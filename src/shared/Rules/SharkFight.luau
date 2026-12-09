--!strict

export type Fight = { Power: number, At: number }

local SharkFight = {
	State = table.freeze({ None = 0, Active = 1, Repelled = 2, Bitten = 3 }),
}

function SharkFight.New(now: number): Fight
	return { Power = 0, At = now }
end

function SharkFight.Power(fight: Fight, now: number, decay: number): number
	return math.max(0, fight.Power - decay * math.max(0, now - fight.At))
end

function SharkFight.Tap(fight: Fight, now: number, decay: number): Fight
	return { Power = SharkFight.Power(fight, now, decay) + 1, At = now }
end

function SharkFight.Progress(fight: Fight, now: number, decay: number, required: number): number
	return math.clamp(SharkFight.Power(fight, now, decay) / math.max(required, 1), 0, 1)
end

return SharkFight
