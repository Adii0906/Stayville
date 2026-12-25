-- STAYVILLE: the opening drive, as a cinematic. Every client plays it in sync with the server
-- clock, so friends see the same moment at the same time. Shots:
--   aerial over the forest road -> driver's view -> tracking shot past the trees (a figure) ->
--   driver's view (the same welcome sign, twice) -> back seat (WELCOME BACK) -> the tree falls ->
--   the car stopped in the dark -> black.
-- After you've seen it once, a Skip button appears.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local IntroPath = require(Shared:WaitForChild("IntroPath"))
local state = ReplicatedStorage:WaitForChild("GameState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local I = Config.INTRO

---------------------------------------------------------------- UI
local gui = Instance.new("ScreenGui")
gui.Name = "StayvilleIntro"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function frame(props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in pairs(props) do
		f[k] = v
	end
	f.Parent = props.Parent or gui
	return f
end

local function text(props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.SpecialElite
	t.TextColor3 = Color3.fromRGB(236, 230, 214)
	t.TextStrokeTransparency = 0.5
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = props.Parent or gui
	return t
end

local topBar = frame({ Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5 })
local botBar = frame({ Position = UDim2.fromScale(0, 0.89), Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5 })
local caption = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.87, 0), Size = UDim2.fromOffset(760, 34), ZIndex = 6, TextTransparency = 1, TextStrokeTransparency = 1 })
local title = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(700, 90), Font = Enum.Font.Fondamento, Text = "STAYVILLE", ZIndex = 6, TextTransparency = 1, TextStrokeTransparency = 1 })
local subtitle = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(700, 30), Text = "some roads only go one way", ZIndex = 6, TextTransparency = 1, TextStrokeTransparency = 1 })
local static = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 150, 150), BackgroundTransparency = 1, ZIndex = 3 })
local lines = {}
for i = 1, 14 do
	lines[i] = frame({ Parent = static, Position = UDim2.fromScale(0, i / 15), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 4 })
end
local black = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 8 })
local endText = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 44), Text = "There is no road back.", ZIndex = 9, TextTransparency = 1, TextStrokeTransparency = 1 })
local skip = Instance.new("TextButton")
skip.AnchorPoint = Vector2.new(1, 1)
skip.Position = UDim2.new(1, -24, 1, -24)
skip.Size = UDim2.fromOffset(150, 44)
skip.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
skip.BackgroundTransparency = 0.25
skip.TextColor3 = Color3.fromRGB(236, 230, 214)
skip.Font = Enum.Font.SpecialElite
skip.TextScaled = true
skip.Text = "Skip  >>"
skip.ZIndex = 10
skip.Visible = false
skip.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = skip

---------------------------------------------------------------- sounds
local function sound(key, looped, volume)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped or false
	s.Volume = volume or 0.7
	s.Parent = SoundService
	return s
end

---------------------------------------------------------------- the cinematic
local playing = false
local conn
local snd = {}
local fired = {}
local car, tree, treeBase, figure, radioGlow

local function road()
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("IntroRoad")
end

local function setFigureVisible(v)
	if not figure then
		return
	end
	for _, p in ipairs(figure:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			p.LocalTransparencyModifier = v and 0 or 1
		end
	end
end

local function cleanup()
	if not playing then
		return
	end
	playing = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	for _, s in pairs(snd) do
		s:Stop()
		s:Destroy()
	end
	snd = {}
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	cam.FieldOfView = 70
	cam:SetAttribute("Cinematic", false)
	-- fade from black into the town
	black.BackgroundTransparency = 0
	TweenService:Create(black, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(endText, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.7, function()
		if not playing then
			gui.Enabled = false
		end
	end)
end

local function show(label, visible, dur)
	TweenService:Create(label, TweenInfo.new(dur or 0.6), { TextTransparency = visible and 0 or 1, TextStrokeTransparency = visible and 0.5 or 1 }):Play()
end

local function once(key, fn)
	if not fired[key] then
		fired[key] = true
		fn()
	end
end

local function start()
	if playing then
		return
	end
	local r = road()
	if not r then
		return
	end
	car = r:FindFirstChild("IntroCar")
	tree = r:FindFirstChild("FallingTree")
	figure = r:FindFirstChild("IntroFigure")
	if not car then
		return
	end
	radioGlow = car:FindFirstChild("RadioGlow")
	treeBase = tree and tree:GetPivot()
	if tree then
		tree:PivotTo(treeBase)
	end
	setFigureVisible(true)
	playing = true
	fired = {}
	gui.Enabled = true
	black.BackgroundTransparency = 0
	endText.TextTransparency = 1
	skip.Visible = player:GetAttribute("SeenIntro") == true
	local cam = workspace.CurrentCamera
	cam:SetAttribute("Cinematic", true)
	cam.CameraType = Enum.CameraType.Scriptable
	snd.engine = sound("Engine", true, 0.5)
	snd.music = sound("IntroMusic", true, 0.45)
	snd.static = sound("RadioStatic", true, 0.5)
	if snd.engine then
		snd.engine:Play()
	end
	if snd.music then
		snd.music:Play()
	end
	TweenService:Create(black, TweenInfo.new(1.5), { BackgroundTransparency = 1 }):Play()

	conn = RunService.RenderStepped:Connect(function()
		local phase = state:GetAttribute("Phase")
		local t = workspace:GetServerTimeNow() - (state:GetAttribute("PhaseStart") or 0)
		if phase ~= "Intro" or t > I.LENGTH then
			cleanup()
			return
		end
		-- the car
		local p = IntroPath.Progress(math.min(t, I.DRIVE))
		local moving = t < I.DRIVE - 0.2
		local bump = moving and CFrame.Angles(math.sin(t * 9) * 0.004, 0, math.sin(t * 6.3) * 0.003) or CFrame.new()
		local carCf = IntroPath.CFrameAt(p, 0, 0.3) * CFrame.new(0, 0.5, 0) * bump
		car:PivotTo(carCf)

		-- shots
		local camCf, fov = nil, 70
		local function dash(sway)
			local sx = math.sin(t * 0.7) * 0.15 * (sway or 1)
			return CFrame.lookAt((carCf * CFrame.new(-1.5 + sx, 6.05, 0.4)).Position, (carCf * CFrame.new(-1.5, 5.4, -40)).Position)
		end
		if t < 6.5 then
			local u = t / 6.5
			camCf = CFrame.lookAt((carCf * CFrame.new(10 - 20 * u, 46 - 28 * u, 80 - 50 * u)).Position, carCf.Position + Vector3.new(0, 2, 0))
			fov = 55
		elseif t < 15 then
			camCf = dash()
		elseif t < 20.2 then
			camCf = CFrame.lookAt((carCf * CFrame.new(17, 4.5, 8 - (t - 15) * 2)).Position, carCf.Position + Vector3.new(0, 3, 0))
			fov = 60
		elseif t < 30 then
			camCf = dash()
		elseif t < 34 then
			camCf = CFrame.lookAt((carCf * CFrame.new(0.7, 6.3, 4.4)).Position, (carCf * CFrame.new(-0.5, 5.5, -40)).Position)
			fov = 65
		elseif t < 39.2 then
			camCf = dash(0.3)
			if t > 36.2 and t < 38.3 then
				local k = (38.3 - t) / 2.1
				camCf = camCf * CFrame.Angles(math.random(-10, 10) / 600 * k, math.random(-10, 10) / 600 * k, 0)
			end
		elseif t < 41.6 then
			camCf = CFrame.lookAt((carCf * CFrame.new(11, 6, -18)).Position, (carCf * CFrame.new(0, 3, -10)).Position)
			fov = 60
		else
			camCf = cam.CFrame
		end
		cam.CFrame = camCf
		cam.FieldOfView = fov

		-- title card
		if t > 1.4 then
			once("title", function()
				show(title, true, 1.2)
				show(subtitle, true, 1.6)
			end)
		end
		if t > 5.4 then
			once("titleOut", function()
				show(title, false, 1)
				show(subtitle, false, 1)
			end)
		end
		-- captions
		local line = nil
		for _, c in ipairs(I.CAPTIONS) do
			if t >= c[1] and t < c[2] then
				line = c[3]
			end
		end
		if line then
			caption.Text = line
			caption.TextTransparency = 0
			caption.TextStrokeTransparency = 0.5
		else
			caption.TextTransparency = 1
			caption.TextStrokeTransparency = 1
		end
		-- the figure in the trees is gone the moment you look back
		if t > 19.3 then
			once("figure", function()
				setFigureVisible(false)
			end)
		end
		-- radio static
		local staticOn = (t > 23 and t < 26.5) or (t > 32.4 and t < 33.2)
		static.BackgroundTransparency = staticOn and (0.86 + math.random() * 0.1) or 1
		for _, l in ipairs(lines) do
			l.BackgroundTransparency = staticOn and (math.random() < 0.3 and 0.6 or 1) or 1
		end
		if radioGlow then
			radioGlow.LocalTransparencyModifier = staticOn and (math.random() < 0.5 and 0.8 or 0) or 0
		end
		if snd.static then
			if staticOn and not snd.static.IsPlaying then
				snd.static:Play()
			elseif not staticOn and snd.static.IsPlaying then
				snd.static:Stop()
			end
		end
		-- brakes, the tree
		if t > 35.9 then
			once("brakes", function()
				local s = sound("Brakes", false, 0.8)
				if s then
					s:Play()
				end
			end)
		end
		if tree and t > 36.0 then
			once("treeSound", function()
				local s = sound("TreeFall", false, 1)
				if s then
					s:Play()
				end
			end)
			local u = math.clamp((t - 36.0) / 1.3, 0, 1)
			tree:PivotTo(treeBase * CFrame.Angles(0, 0, math.rad(88 * u * u)))
		end
		if snd.engine then
			snd.engine.Volume = moving and 0.5 or math.max(0, snd.engine.Volume - 0.01)
		end
		-- fade out
		if t > 41.4 then
			once("fade", function()
				TweenService:Create(black, TweenInfo.new(0.5), { BackgroundTransparency = 0 }):Play()
				task.delay(0.6, function()
					if playing then
						show(endText, true, 1)
					end
				end)
			end)
		end
	end)
end

skip.MouseButton1Click:Connect(function()
	remotes.SkipIntro:FireServer()
	cleanup()
end)

local function check()
	if state:GetAttribute("Phase") == "Intro" then
		local t = workspace:GetServerTimeNow() - (state:GetAttribute("PhaseStart") or 0)
		if t < I.LENGTH - 2 then
			start()
		end
	end
end
state:GetAttributeChangedSignal("Phase"):Connect(check)
state:GetAttributeChangedSignal("PhaseStart"):Connect(check)
player:GetAttributeChangedSignal("SeenIntro"):Connect(function()
	skip.Visible = playing and player:GetAttribute("SeenIntro") == true
end)
check()
