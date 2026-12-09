--!strict

local fs = require("@lune/fs")

local rate = 44100
local tau = 2 * math.pi
local seed = 12345

local function random(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 1073741824 - 1
end

local function lowpass(cutoff: number): (number) -> number
	local state = 0
	return function(x: number): number
		local a = 1 - math.exp(-tau * cutoff / rate)
		state += a * (x - state)
		return state
	end
end

local function sweep(): (number, number) -> number
	local state = 0
	return function(x: number, cutoff: number): number
		state += (1 - math.exp(-tau * cutoff / rate)) * (x - state)
		return state
	end
end

local function render(seconds: number, voice: (number, number) -> number): { number }
	local samples = table.create(math.floor(seconds * rate))
	for index = 1, math.floor(seconds * rate) do
		local t = (index - 1) / rate
		samples[index] = voice(t, t / seconds)
	end
	return samples
end

local function loop(seconds: number, fade: number, voice: (number, number) -> number): { number }
	local long = render(seconds + fade, function(t: number)
		return voice(t, t / seconds)
	end)
	local count = math.floor(seconds * rate)
	local overlap = math.floor(fade * rate)
	local samples = table.create(count)
	for index = 1, count do
		local value = long[index]
		if index <= overlap then
			local mix = (index - 1) / overlap
			value = long[count + index] * (1 - mix) + value * mix
		end
		samples[index] = value
	end
	return samples
end

local function write(path: string, samples: { number }, peak: number)
	local largest = 1e-9
	for _, value in samples do
		largest = math.max(largest, math.abs(value))
	end
	local count = #samples
	local data = buffer.create(44 + count * 2)
	buffer.writestring(data, 0, "RIFF")
	buffer.writeu32(data, 4, 36 + count * 2)
	buffer.writestring(data, 8, "WAVEfmt ")
	buffer.writeu32(data, 16, 16)
	buffer.writeu16(data, 20, 1)
	buffer.writeu16(data, 22, 1)
	buffer.writeu32(data, 24, rate)
	buffer.writeu32(data, 28, rate * 2)
	buffer.writeu16(data, 32, 2)
	buffer.writeu16(data, 34, 16)
	buffer.writestring(data, 36, "data")
	buffer.writeu32(data, 40, count * 2)
	for index, value in samples do
		buffer.writei16(data, 44 + (index - 1) * 2, math.floor(value / largest * peak * 32767))
	end
	fs.writeFile(path, data)
end

local function envelope(t: number, attack: number, decay: number): number
	if t < attack then
		return t / attack
	end
	return math.exp(-(t - attack) * decay)
end

local function circle(): { number }
	local swish = lowpass(380)
	local rumble = lowpass(120)
	return loop(4, 0.25, function(t: number)
		local drone = math.sin(tau * 55 * t) * 0.5 + math.sin(tau * 82.5 * t) * 0.25
		drone *= 0.55 + 0.45 * math.sin(tau * 0.5 * t)
		local phase = t % 1
		local beat = math.sin(tau * 46 * phase) * envelope(phase, 0.01, 9)
		local stroke = math.sin(math.pi * t / 2) ^ 2
		local water = swish(random()) * 3 * stroke + rumble(random()) * 4
		return drone * 0.5 + beat * 0.7 + water
	end)
end

local function charge(): { number }
	local filter = sweep()
	local growlFilter = lowpass(900)
	return render(1.6, function(t: number, progress: number)
		local cutoff = 200 + 1800 * progress ^ 1.5
		local rush = filter(random(), cutoff) * 3
		local pitch = 70 + 40 * progress
		local saw = ((t * pitch) % 1) * 2 - 1
		local growl = growlFilter(saw) * (0.6 + 0.4 * math.sin(tau * 24 * t))
		local level = math.min(progress / 0.7, 1) * (if progress > 0.93 then (1 - progress) / 0.07 else 1)
		return (rush + growl * 0.8) * level
	end)
end

local function bite(): { number }
	local crunch = lowpass(2200)
	local body = lowpass(600)
	local hits = { 0, 0.05, 0.11 }
	return render(0.7, function(t: number)
		local thud = math.sin(tau * (60 + 40 * math.exp(-t * 20)) * t) * envelope(t, 0.004, 11)
		local snap = 0
		for _, at in hits do
			if t >= at then
				snap += envelope(t - at, 0.002, 45)
			end
		end
		local noise = random()
		return thud * 0.9 + (crunch(noise) * 1.6 - body(noise) * 0.8) * snap
	end)
end

local function flee(): { number }
	local filter = sweep()
	local bubbles = {}
	for index = 1, 14 do
		bubbles[index] = { At = 0.05 + (random() * 0.5 + 0.5) * 0.7, Pitch = 500 + (random() * 0.5 + 0.5) * 700 }
	end
	return render(1, function(t: number, progress: number)
		local whoosh = filter(random(), 1500 - 1300 * progress) * 3 * envelope(t, 0.12, 3.2)
		local pops = 0
		for _, bubble in bubbles do
			local since = t - bubble.At
			if since >= 0 and since < 0.08 then
				pops += math.sin(tau * bubble.Pitch * (1 + since * 6) * since) * envelope(since, 0.003, 50)
			end
		end
		return whoosh + pops * 0.35
	end)
end

local function tap(): { number }
	local click = lowpass(1500)
	return render(0.22, function(t: number)
		local punch = math.sin(tau * (60 + 70 * math.exp(-t * 30)) * t) * envelope(t, 0.003, 18)
		return punch + click(random()) * envelope(t, 0.001, 60) * 2
	end)
end

local function dig(): { number }
	local high = lowpass(2600)
	local low = lowpass(350)
	return loop(1.2, 0.1, function(t: number)
		local noise = random()
		local band = high(noise) - low(noise)
		local stroke = math.sin(math.pi * t / 0.6) ^ 2
		local grain = 0.7 + 0.3 * math.sin(tau * 37 * t)
		return band * stroke * grain * 2.5
	end)
end

local function vacuum(): { number }
	local air = lowpass(1800)
	local rumble = lowpass(200)
	return loop(2, 0.2, function(t: number)
		local wobble = 1 + 0.03 * math.sin(tau * 3 * t)
		local hum = 0
		for harmonic = 1, 5 do
			hum += math.sin(tau * 120 * harmonic * t * wobble) / harmonic
		end
		local noise = random()
		return hum * 0.25 + air(noise) * 1.6 + rumble(noise) * 2
	end)
end

local function reveal(): { number }
	local notes = { { At = 0, Pitch = 1047 }, { At = 0.09, Pitch = 1319 }, { At = 0.18, Pitch = 1568 } }
	return render(0.9, function(t: number)
		local value = 0
		for _, note in notes do
			local since = t - note.At
			if since >= 0 then
				local bell = math.sin(tau * note.Pitch * since) + 0.3 * math.sin(tau * note.Pitch * 2.01 * since)
				value += bell * envelope(since, 0.004, 5)
			end
		end
		return value
	end)
end

local root = "assets/sounds"
for _, folder in { "Shark", "Dive" } do
	if not fs.isDir(`{root}/{folder}`) then
		fs.writeDir(`{root}/{folder}`)
	end
end
write(`{root}/Shark/Circle.wav`, circle(), 0.8)
write(`{root}/Shark/Charge.wav`, charge(), 0.8)
write(`{root}/Shark/Bite.wav`, bite(), 0.8)
write(`{root}/Shark/Flee.wav`, flee(), 0.8)
write(`{root}/Dive/Tap.wav`, tap(), 0.8)
write(`{root}/Dive/Dig.wav`, dig(), 0.8)
write(`{root}/Dive/Vacuum.wav`, vacuum(), 0.8)
write(`{root}/Dive/Reveal.wav`, reveal(), 0.8)
print("wrote 8 sounds")
