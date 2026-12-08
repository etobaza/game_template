--!strict

local Waves = require("../src/shared/Utils/Waves")

local waves = {
	{ DirX = 1, DirZ = 0, Length = 100, Amplitude = 2, Speed = 10 },
	{ DirX = 0, DirZ = 1, Length = 50, Amplitude = 0.5, Speed = 5 },
}

assert(Waves.Height({}, 3, 4, 5) == 0, "no waves give a flat surface")
assert(Waves.MaxAmplitude(waves) == 2.5, "max amplitude sums amplitudes")
for step = 0, 200 do
	local height = Waves.Height(waves, step * 3.7, step * -1.3, step * 0.1)
	assert(math.abs(height) <= 2.5 + 1e-9, "height stays within the max amplitude")
end
local a = Waves.Height(waves, 10, 20, 1)
local b = Waves.Height(waves, 110, 20, 1)
local c = Waves.Height(waves, 10, 70, 1)
assert(math.abs(a - b) < 1e-9 and math.abs(a - c) < 1e-9, "waves repeat every wavelength")
local single = { waves[1] }
assert(
	math.abs(Waves.Height(single, 10, 20, 0) - Waves.Height(single, 20, 20, 1)) < 1e-9,
	"waves travel at their speed"
)
local full = { 1, 1 }
for step = 0, 50 do
	local x, z, t = step * 2.3, step * -4.1, step * 0.07
	local height, slopeX, slopeZ = Waves.Sample(waves, full, x, z, t)
	assert(math.abs(height - Waves.Height(waves, x, z, t)) < 1e-9, "sampled height matches Height")
	local e = 1e-4
	local dx = (Waves.Height(waves, x + e, z, t) - Waves.Height(waves, x - e, z, t)) / (2 * e)
	local dz = (Waves.Height(waves, x, z + e, t) - Waves.Height(waves, x, z - e, t)) / (2 * e)
	assert(math.abs(slopeX - dx) < 1e-6 and math.abs(slopeZ - dz) < 1e-6, "slopes match the height gradient")
end
local muted = { Waves.Sample(waves, { 0, 1 }, 10, 20, 1) }
assert(math.abs(muted[1] - Waves.Height({ waves[2] }, 10, 20, 1)) < 1e-9, "a zero scale mutes its wave")
