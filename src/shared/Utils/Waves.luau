--!strict
--!native

export type Wave = {
	DirX: number,
	DirZ: number,
	Length: number,
	Amplitude: number,
	Speed: number,
}

local Waves = {}

function Waves.Height(waves: { Wave }, x: number, z: number, time: number): number
	local height = 0
	for _, wave in waves do
		local frequency = 2 * math.pi / wave.Length
		height += wave.Amplitude * math.sin(frequency * (wave.DirX * x + wave.DirZ * z - wave.Speed * time))
	end
	return height
end

function Waves.Sample(
	waves: { Wave },
	scales: { number },
	x: number,
	z: number,
	time: number
): (number, number, number)
	local height, slopeX, slopeZ = 0, 0, 0
	for index, wave in waves do
		local amplitude = wave.Amplitude * scales[index]
		if amplitude ~= 0 then
			local frequency = 2 * math.pi / wave.Length
			local phase = frequency * (wave.DirX * x + wave.DirZ * z - wave.Speed * time)
			local slope = amplitude * frequency * math.cos(phase)
			height += amplitude * math.sin(phase)
			slopeX += slope * wave.DirX
			slopeZ += slope * wave.DirZ
		end
	end
	return height, slopeX, slopeZ
end

function Waves.MaxAmplitude(waves: { Wave }): number
	local total = 0
	for _, wave in waves do
		total += math.abs(wave.Amplitude)
	end
	return total
end

return Waves
