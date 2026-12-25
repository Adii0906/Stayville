-- STAYVILLE: the small things the fear director does to you. Each effect plays a sound if one is
-- set in Config.SOUNDS; if not, a quiet caption describes it, so the scare still lands without audio.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

---------------------------------------------------------------- caption line (bottom-left, quiet)
local gui = Instance.new("ScreenGui")
gui.Name = "StayvilleFx"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 1)
label.Position = UDim2.new(0.5, 0, 1, -190)
label.Size = UDim2.fromOffset(560, 30)
label.BackgroundTransparency = 1
label.Font = Enum.Font.SpecialElite
label.TextScaled = true
label.TextColor3 = Color3.fromRGB(200, 196, 186)
label.TextStrokeTransparency = 0.6
label.TextTransparency = 1
label.Parent = gui
local token = 0
local function whisper(text, seconds)
	token = token + 1
	local my = token
	label.Text = text
	TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 0.1, TextStrokeTransparency = 0.6 }):Play()
	task.delay(seconds or 3.5, function()
		if token == my then
			TweenService:Create(label, TweenInfo.new(1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- 3D sound helper
local function soundAt(key, pos, volume, maxDist)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return false
	end
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = CFrame.new(pos)
	holder.Parent = workspace
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.8
	s.RollOffMaxDistance = maxDist or 150
	s.Parent = holder
	s:Play()
	task.delay(10, function()
		holder:Destroy()
	end)
	return true
end

local function myPos()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position, hrp
end

---------------------------------------------------------------- effects
local handlers = {}

-- footsteps right behind you that stop when you turn round
handlers.steps = function()
	local _, hrp = myPos()
	if not hrp then
		return
	end
	local any = false
	for i = 1, 6 do
		task.delay(i * 0.55, function()
			local h = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if h then
				local p = h.Position - h.CFrame.LookVector * 7 + Vector3.new(0, -2, 0)
				any = soundAt("Footstep", p, 0.9, 40) or any
			end
		end)
	end
	task.delay(0.6, function()
		if not any then
			whisper("Footsteps. Right behind you.")
		end
	end)
end

-- the lights near a spot stutter and drop out for a moment
handlers.flicker = function(pos, radius)
	local lights = {}
	for _, tag in ipairs({ "NightLight", "HouseLight", "DinerLight" }) do
		for _, l in ipairs(CollectionService:GetTagged(tag)) do
			if l:IsA("Light") and l.Parent and l.Parent:IsA("BasePart") and (l.Parent.Position - pos).Magnitude < (radius or 70) and l.Enabled then
				table.insert(lights, l)
			end
		end
	end
	if #lights == 0 then
		return
	end
	task.spawn(function()
		for _ = 1, 10 do
			for _, l in ipairs(lights) do
				l.Enabled = math.random() < 0.4
			end
			task.wait(0.08 + math.random() * 0.12)
		end
		for _, l in ipairs(lights) do
			l.Enabled = false
		end
		task.wait(0.9)
		for _, l in ipairs(lights) do
			l.Enabled = true
		end
	end)
end

handlers.knockFar = function(pos, houseName)
	local me = myPos()
	if not me or (me - pos).Magnitude > 160 then
		return
	end
	if player:GetAttribute("House") == houseName then
		return
	end
	if not soundAt("Knock", pos, 0.7, 160) then
		whisper("Knocking. Somewhere down the street. Nobody lives there.")
	end
end

handlers.forest = function(pos)
	local me = myPos()
	if not me or (me - pos).Magnitude > 300 then
		return
	end
	if not soundAt("ForestCall", pos, 0.9, 300) then
		whisper("Something cries out in the woods.")
	end
end

handlers.whisper = function()
	local me = myPos()
	if not me or not soundAt("Whisper", me + Vector3.new(1.5, 1, 0), 0.6, 20) then
		whisper("Something whispers right next to you. It knows your name.")
	end
end

handlers.stinger = function()
	local me = myPos()
	if me then
		soundAt("NightSting", me, 0.7, 50)
	end
end

handlers.watcher = function(pos)
	soundAt("WatcherHum", pos, 0.5, 120)
end

handlers.watched = function(level)
	if level == 1 then
		whisper("You feel watched.", 4)
	else
		whisper("You can't shake the feeling. It knows which one you are.", 5)
	end
end

handlers.pound = function(pos, houseName)
	local me = myPos()
	if not me then
		return
	end
	if player:GetAttribute("House") == houseName then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			task.spawn(function()
				for i = 1, 5 do
					hum.CameraOffset = Vector3.new(math.random(-10, 10) / 70, math.random(-10, 10) / 70, 0) * (1 - i / 6)
					task.wait(0.03)
				end
				hum.CameraOffset = Vector3.new()
			end)
		end
		if Config.SOUNDS.Pound == "" then
			whisper("Something is clawing at the walls. Stay quiet.")
		end
	end
end

---------------------------------------------------------------- M3-M5 effects
local function shake(strength, steps)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or player:GetAttribute("NoShake") then
		return
	end
	task.spawn(function()
		for i = 1, steps do
			hum.CameraOffset = Vector3.new(math.random(-10, 10), math.random(-10, 10), 0) * strength * (1 - i / (steps + 1))
			task.wait(0.03)
		end
		hum.CameraOffset = Vector3.new()
	end)
end

local tint = Instance.new("Frame")
tint.Size = UDim2.fromScale(1, 1)
tint.BackgroundColor3 = Color3.fromRGB(255, 214, 140)
tint.BackgroundTransparency = 1
tint.BorderSizePixel = 0
tint.ZIndex = 1
tint.Parent = gui

handlers.pickup = function()
	local me = myPos()
	if me then
		soundAt("Pickup", me, 0.5, 20)
	end
end

handlers.ghostSignal = function(pos, name)
	local me = myPos()
	if pos then
		soundAt("Whisper", pos, 0.5, 60)
	end
	if me and pos and (me - pos).Magnitude < 90 then
		whisper((name or "Someone") .. "'s ghost is trying to warn you. Look around.", 4)
	end
	if pos then
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(150, 200, 255)
		p.Transparency = 0.4
		p.Size = Vector3.new(2, 2, 2)
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		local l = Instance.new("PointLight")
		l.Color = p.Color
		l.Range = 22
		l.Brightness = 3
		l.Parent = p
		TweenService:Create(p, TweenInfo.new(3), { Size = Vector3.new(9, 9, 9), Transparency = 1 }):Play()
		TweenService:Create(l, TweenInfo.new(3), { Brightness = 0 }):Play()
		task.delay(3.2, function()
			p:Destroy()
		end)
	end
end

handlers.truckCrank = function(pos)
	if not soundAt("TruckStart", pos, 1, 250) then
		whisper("Somewhere in town, an old engine coughs. Everything heard that.", 4)
	end
end

handlers.creak = function(pos)
	if not soundAt("Creak", pos or myPos() or Vector3.new(), 0.9, 40) then
		whisper("The floorboards creak under you. Get up on something. NOW.", 3.5)
	else
		whisper("Get off the floor.", 3)
	end
	shake(1 / 60, 12)
end

handlers.frozen = function(pos)
	soundAt("Freeze", myPos() or pos, 0.8, 20)
	whisper("Her light is on you. You can't move.", 3)
	tint.BackgroundTransparency = 0.6
	TweenService:Create(tint, TweenInfo.new(3), { BackgroundTransparency = 0.85 }):Play()
end

handlers.unfrozen = function()
	TweenService:Create(tint, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
end

handlers.giggle = function(pos)
	if not soundAt("Giggle", pos, 0.8, 80) then
		whisper("A little girl giggles up ahead. Don't follow her. Check behind you.", 4)
	end
end

handlers.howl = function(pos)
	if not soundAt("Howl", pos, 0.9, 400) then
		whisper("Dogs howl in the woods. Get to the creek or back to town.", 4)
	end
end

handlers.bells = function(pos)
	if not soundAt("WeddingBells", pos, 1, 300) then
		whisper("Wedding bells. Somewhere close. Stay inside, keep the doors shut.", 4)
	end
end

handlers.weddingStart = function()
	whisper("Music. Far away. A wedding... in Stayville?", 5)
	shake(1 / 90, 10)
end

-- the road (or the woods) brings you back: a short blackout and a line
local loopFade = Instance.new("Frame")
loopFade.Size = UDim2.fromScale(1, 1)
loopFade.BackgroundColor3 = Color3.new(0, 0, 0)
loopFade.BackgroundTransparency = 1
loopFade.BorderSizePixel = 0
loopFade.ZIndex = 20
loopFade.Parent = gui
handlers.loopback = function(line)
	TweenService:Create(loopFade, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
	task.delay(0.9, function()
		TweenService:Create(loopFade, TweenInfo.new(1.4), { BackgroundTransparency = 1 }):Play()
		whisper(line or "...and you're back in town.", 4)
	end)
end

handlers.chime = function(pos, house)
	local me = myPos()
	local inside = player:GetAttribute("House") == house
	if me and (inside or (me - pos).Magnitude < 70) then
		if not soundAt("Chime", pos, 0.7, 60) or inside then
			whisper(inside and "The wind chimes on your porch are ringing. Something is right outside." or "Wind chimes ringing on the " .. tostring(house) .. "'s porch...", 3.5)
		end
	end
end

handlers.radio = function()
	local me = myPos()
	if me then
		soundAt("Radio", me, 0.35, 30)
	end
end

remotes.Fx.OnClientEvent:Connect(function(kind, a, b)
	local fn = handlers[kind]
	if fn then
		local ok, err = pcall(fn, a, b)
		if not ok then
			warn("[Stayville] fx " .. tostring(kind) .. ": " .. tostring(err))
		end
	end
end)
