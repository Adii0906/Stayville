-- STAYVILLE: client-side sky, fog, colour grade, flickering lights and swaying things.
-- Reads Phase / PhaseStart / PhaseEnd from ReplicatedStorage.GameState and animates smoothly.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local state = ReplicatedStorage:WaitForChild("GameState")

local atmo = Lighting:WaitForChild("Atmosphere", 10)
local grade = Lighting:WaitForChild("Grade", 10)
local bloom = Lighting:WaitForChild("Bloom", 10)

-- Looks at key hours of the clock. Everything between is blended.
-- fields: bright, amb, outAmb, dens, haze, fog (atmo colour), decay, sat, con, tint, exp
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local KEYS = {
	-- deep night: dark blue, foggy, but you can still see the street
	{ h = 2.0, bright = 0.7, amb = rgb(34, 38, 56), outAmb = rgb(52, 60, 92), dens = 0.46, haze = 2.4, fog = rgb(40, 48, 74), decay = rgb(20, 24, 40), sat = -0.32, con = 0.16, tint = rgb(192, 204, 255), exp = -0.05 },
	{ h = 5.0, bright = 0.7, amb = rgb(34, 36, 52), outAmb = rgb(52, 58, 86), dens = 0.44, haze = 2.4, fog = rgb(64, 70, 92), decay = rgb(30, 34, 48), sat = -0.28, con = 0.1, tint = rgb(200, 206, 255), exp = -0.12 },
	-- sunrise: low golden haze
	{ h = 6.3, bright = 1.6, amb = rgb(80, 66, 62), outAmb = rgb(130, 106, 96), dens = 0.4, haze = 2.6, fog = rgb(214, 170, 140), decay = rgb(130, 96, 84), sat = -0.05, con = 0.08, tint = rgb(255, 232, 214), exp = 0.05 },
	-- day: green, soft and a little too quiet
	{ h = 9.0, bright = 2.4, amb = rgb(80, 84, 80), outAmb = rgb(126, 132, 122), dens = 0.3, haze = 1.4, fog = rgb(200, 208, 200), decay = rgb(110, 120, 110), sat = 0.06, con = 0.06, tint = rgb(250, 252, 244), exp = 0.1 },
	{ h = 15.0, bright = 2.4, amb = rgb(80, 82, 78), outAmb = rgb(126, 128, 118), dens = 0.3, haze = 1.3, fog = rgb(204, 206, 194), decay = rgb(114, 116, 104), sat = 0.06, con = 0.06, tint = rgb(252, 250, 240), exp = 0.1 },
	-- late afternoon: warm, long shadows
	{ h = 17.2, bright = 2.0, amb = rgb(82, 70, 62), outAmb = rgb(130, 108, 92), dens = 0.34, haze = 2, fog = rgb(214, 176, 140), decay = rgb(136, 96, 74), sat = 0.02, con = 0.08, tint = rgb(255, 234, 210), exp = 0.05 },
	-- sunset: red sky, fog rolling in
	{ h = 18.6, bright = 1.0, amb = rgb(62, 40, 44), outAmb = rgb(116, 64, 62), dens = 0.46, haze = 3.0, fog = rgb(168, 78, 66), decay = rgb(86, 38, 44), sat = -0.02, con = 0.16, tint = rgb(255, 198, 186), exp = -0.05 },
	-- dusk: everything goes blue
	{ h = 19.6, bright = 0.75, amb = rgb(36, 36, 54), outAmb = rgb(54, 56, 86), dens = 0.44, haze = 2.4, fog = rgb(60, 62, 92), decay = rgb(30, 30, 48), sat = -0.22, con = 0.12, tint = rgb(204, 204, 255), exp = -0.1 },
	{ h = 22.0, bright = 0.7, amb = rgb(34, 38, 56), outAmb = rgb(52, 60, 92), dens = 0.46, haze = 2.4, fog = rgb(40, 48, 74), decay = rgb(20, 24, 40), sat = -0.32, con = 0.16, tint = rgb(192, 204, 255), exp = -0.05 },
}

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function sample(hour)
	-- find the two keys around this hour (wrapping past midnight)
	local n = #KEYS
	local a, b = KEYS[n], KEYS[1]
	local ha, hb = a.h - 24, b.h
	for i = 1, n do
		local k = KEYS[i]
		local nk = KEYS[i % n + 1]
		local h0 = k.h
		local h1 = nk.h
		if h1 < h0 then
			h1 = h1 + 24
		end
		local hh = hour
		if hh < h0 then
			hh = hh + 24
		end
		if hh >= h0 and hh <= h1 then
			a, b, ha, hb = k, nk, h0, h1
			hour = hh
			break
		end
	end
	local t = (hb - ha) > 0 and math.clamp((hour - ha) / (hb - ha), 0, 1) or 0
	t = t * t * (3 - 2 * t)
	return {
		bright = lerp(a.bright, b.bright, t),
		amb = a.amb:Lerp(b.amb, t),
		outAmb = a.outAmb:Lerp(b.outAmb, t),
		dens = lerp(a.dens, b.dens, t),
		haze = lerp(a.haze, b.haze, t),
		fog = a.fog:Lerp(b.fog, t),
		decay = a.decay:Lerp(b.decay, t),
		sat = lerp(a.sat, b.sat, t),
		con = lerp(a.con, b.con, t),
		tint = a.tint:Lerp(b.tint, t),
		exp = lerp(a.exp, b.exp, t),
	}
end

-- phase -> clock time
local function clockFor(phase, t)
	if phase == "Day" then
		return lerp(7, 17.2, t)
	elseif phase == "Dusk" then
		return lerp(17.2, 19.6, t)
	elseif phase == "Night" then
		return (lerp(19.6, 29, t)) % 24
	elseif phase == "Dawn" then
		return lerp(5, 7, t)
	elseif phase == "Intro" then
		return lerp(16.6, 19.3, t)
	elseif phase == "Win" or phase == "Escaped" then
		return 7.5
	elseif phase == "GameOver" then
		return 23.5
	end
	return 10 -- Lobby / Loading
end

local smoothClock = nil

RunService.RenderStepped:Connect(function(dt)
	local phase = state:GetAttribute("Phase") or "Lobby"
	local s = state:GetAttribute("PhaseStart") or 0
	local e = state:GetAttribute("PhaseEnd") or 0
	local now = workspace:GetServerTimeNow()
	local t = (e > s) and math.clamp((now - s) / (e - s), 0, 1) or 0
	local target = clockFor(phase, t)
	-- glide toward the target clock so phase changes never snap
	if not smoothClock then
		smoothClock = target
	else
		local diff = target - smoothClock
		if diff > 12 then
			diff = diff - 24
		elseif diff < -12 then
			diff = diff + 24
		end
		smoothClock = (smoothClock + diff * math.min(1, dt * 1.5)) % 24
	end
	local k = sample(smoothClock)
	Lighting.ClockTime = smoothClock
	Lighting.Brightness = k.bright
	Lighting.Ambient = k.amb
	Lighting.OutdoorAmbient = k.outAmb
	Lighting.ExposureCompensation = k.exp
	local event = state:GetAttribute("Event")
	if event == "Fog" then
		k.dens = math.min(0.75, k.dens + 0.22)
		k.haze = k.haze + 1.5
	end
	if atmo then
		atmo.Density = k.dens
		atmo.Haze = k.haze
		atmo.Color = k.fog
		atmo.Decay = k.decay
	end
	if grade then
		grade.Saturation = k.sat
		grade.Contrast = k.con
		grade.TintColor = k.tint
	end
	if bloom then
		bloom.Intensity = (smoothClock > 19 or smoothClock < 6) and 0.9 or 0.5
	end
end)

---------------------------------------------------------------- flickering lights
local flickers = {}
local function addFlicker(light)
	if light:IsA("Light") then
		flickers[light] = { base = light.Brightness, burstUntil = 0, nextBurst = os.clock() + math.random(3, 15) }
	end
end
for _, l in ipairs(CollectionService:GetTagged("Flicker")) do
	addFlicker(l)
end
CollectionService:GetInstanceAddedSignal("Flicker"):Connect(addFlicker)
local function addNightFlicker(light)
	addFlicker(light)
	if flickers[light] then
		flickers[light].nightOnly = true
	end
end
for _, l in ipairs(CollectionService:GetTagged("NightFlicker")) do
	addNightFlicker(l)
end
CollectionService:GetInstanceAddedSignal("NightFlicker"):Connect(addNightFlicker)

local function isDark()
	local h = Lighting.ClockTime
	return h > 18.8 or h < 5.6
end

---------------------------------------------------------------- swaying things (swings, rope, sheets)
local swingers = {}
local function addSwing(part)
	if part:IsA("BasePart") then
		-- pivot at the top edge of the part
		swingers[part] = { cf = part.CFrame, half = part.Size.Y / 2, phase = math.random() * 6.28, amp = math.rad(math.random(4, 9)) }
	end
end
for _, p in ipairs(CollectionService:GetTagged("Swing")) do
	addSwing(p)
end
CollectionService:GetInstanceAddedSignal("Swing"):Connect(addSwing)

local tAcc = 0
RunService.Heartbeat:Connect(function(dt)
	tAcc = tAcc + dt
	local now = os.clock()
	for light, f in pairs(flickers) do
		if not light.Parent then
			flickers[light] = nil
		elseif light.Enabled and f.nightOnly and not isDark() then
			light.Brightness = f.base
		elseif light.Enabled then
			if now > f.nextBurst then
				f.burstUntil = now + math.random(3, 12) / 10
				f.nextBurst = now + math.random(4, 18)
			end
			if now < f.burstUntil then
				light.Brightness = (math.random() < 0.5) and f.base * 0.08 or f.base
			else
				light.Brightness = f.base * (0.94 + math.noise(now * 3, f.base) * 0.12)
			end
		end
	end
	local phase = state:GetAttribute("Phase")
	local windy = (phase == "Night" or phase == "Dusk") and 1.6 or 0.6
	for part, s in pairs(swingers) do
		if not part.Parent then
			swingers[part] = nil
		else
			local ang = math.sin(tAcc * 1.3 + s.phase) * s.amp * windy
			local pivot = s.cf * CFrame.new(0, s.half, 0)
			part.CFrame = pivot * CFrame.Angles(ang, 0, 0) * CFrame.new(0, -s.half, 0)
		end
	end
end)

---------------------------------------------------------------- spinning fans, blinking beacons
local spinners = {}
local function addSpin(p)
	if p:IsA("BasePart") then
		spinners[p] = { cf = p.CFrame, speed = p:GetAttribute("SpinSpeed") or 1, a = math.random() * 6 }
	end
end
for _, p in ipairs(CollectionService:GetTagged("Spin")) do
	addSpin(p)
end
CollectionService:GetInstanceAddedSignal("Spin"):Connect(addSpin)
local blinkers = CollectionService:GetTagged("Blink")
CollectionService:GetInstanceAddedSignal("Blink"):Connect(function(p)
	table.insert(blinkers, p)
end)
RunService.Heartbeat:Connect(function(dt)
	for p, s in pairs(spinners) do
		if not p.Parent then
			spinners[p] = nil
		else
			s.a = s.a + dt * s.speed
			p.CFrame = s.cf * CFrame.Angles(0, s.a, 0)
		end
	end
	local on = (os.clock() % 2) < 0.35
	for _, b in ipairs(blinkers) do
		if b.Parent then
			b.Transparency = on and 0 or 0.85
			local l = b:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = on
			end
		end
	end
end)

---------------------------------------------------------------- windows glow warm after dark
local windows = {}
local function addWindow(g)
	if g:IsA("BasePart") then
		windows[g] = { color = g.Color, transp = g.Transparency }
	end
end
for _, g in ipairs(CollectionService:GetTagged("WindowGlass")) do
	addWindow(g)
end
CollectionService:GetInstanceAddedSignal("WindowGlass"):Connect(addWindow)
local glowing = nil
task.spawn(function()
	while true do
		local dark = isDark()
		if dark ~= glowing then
			glowing = dark
			for g, w in pairs(windows) do
				if g.Parent then
					if dark then
						g.Color = Color3.fromRGB(255, 206, 140)
						g.Material = Enum.Material.Neon
						g.Transparency = 0.82
					else
						g.Color = w.color
						g.Material = Enum.Material.Glass
						g.Transparency = w.transp
					end
				end
			end
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------- ground fog that drifts through the trees
local lowEnd = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local fogEmitters = {}
local function addFog(part)
	if not part:IsA("BasePart") then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(200, 206, 212))
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 26) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.86), NumberSequenceKeypoint.new(0.7, 0.88), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(16, 24)
	e.Speed = NumberRange.new(0.4, 1.2)
	e.SpreadAngle = Vector2.new(180, 8)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-4, 4)
	e.Drag = 0.2
	e.Rate = 0
	e.Parent = part
	table.insert(fogEmitters, e)
end
for _, p in ipairs(CollectionService:GetTagged("FogBank")) do
	addFog(p)
end
CollectionService:GetInstanceAddedSignal("FogBank"):Connect(addFog)
task.spawn(function()
	while true do
		local rate = isDark() and 0.55 or 0.22
		if lowEnd then
			rate = rate * 0.4
		end
		for _, e in ipairs(fogEmitters) do
			e.Rate = rate
		end
		task.wait(3)
	end
end)

---------------------------------------------------------------- ambience
local function loop(key, volume)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.Parent = SoundService
	s:Play()
	return s, volume
end
local dinerAmb, dinerVol = loop("DinerMusic", 0.35)
local forestAmb, forestVol = loop("ForestAmbience", 0.35)
local dayAmb, dayVol = loop("DayAmbience", 0.4)
local nightAmb, nightVol = loop("NightAmbience", 0.5)
local windAmb, windVol = loop("Wind", 0.45)
RunService.Heartbeat:Connect(function(dt)
	local h = Lighting.ClockTime
	local nightness = (h > 19 or h < 5.5) and 1 or 0
	if dayAmb then
		dayAmb.Volume = lerp(dayAmb.Volume, dayVol * (1 - nightness), math.min(1, dt))
	end
	if nightAmb then
		nightAmb.Volume = lerp(nightAmb.Volume, nightVol * nightness, math.min(1, dt))
	end
	local me = Players.LocalPlayer
	local house = me and me:GetAttribute("House") or ""
	if windAmb then
		-- the wind picks up at sunset and howls at night; walls muffle it
		local w = (h > 17.6 and h <= 19) and 0.5 or nightness
		if state:GetAttribute("Event") == "Fog" then
			w = math.max(w, 0.35)
		end
		windAmb.Volume = lerp(windAmb.Volume, windVol * w * (house ~= "" and 0.35 or 1), math.min(1, dt * 0.6))
	end
	if dinerAmb then
		dinerAmb.Volume = lerp(dinerAmb.Volume, house == "Diner" and dinerVol or 0, math.min(1, dt))
	end
	if forestAmb then
		local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local deep = 0
		if root then
			local r = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(0, 0, 40)).Magnitude
			deep = math.clamp((r - 200) / 80, 0, 1)
		end
		forestAmb.Volume = lerp(forestAmb.Volume, forestVol * deep, math.min(1, dt))
	end
end)
