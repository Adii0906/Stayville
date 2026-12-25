-- STAYVILLE: the whole player UI plus sprint/stamina, danger feedback, knocks, caught and end screens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local state = ReplicatedStorage:WaitForChild("GameState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

---------------------------------------------------------------- ui kit
local FONT = Enum.Font.SpecialElite
local TITLE_FONT = Enum.Font.Fondamento
local INK = Color3.fromRGB(238, 232, 218)
local DIM = Color3.fromRGB(170, 165, 155)
local RED = Color3.fromRGB(214, 64, 58)
local GOOD = Color3.fromRGB(120, 200, 130)
local WARN = Color3.fromRGB(232, 180, 80)
local PANEL = Color3.fromRGB(14, 14, 16)

local gui = Instance.new("ScreenGui")
gui.Name = "StayvilleHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(parent, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, parent)
end

local function panel(props, parent)
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = props.BackgroundColor3 or PANEL
	f.BackgroundTransparency = props.BackgroundTransparency or 0.35
	f.BorderSizePixel = 0
	corner(f, 10)
	return f
end

local function label(props, parent)
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextColor3 = INK, TextScaled = true,
		TextStrokeTransparency = 0.6, Text = "",
	}, parent)
	for k, v in pairs(props) do
		t[k] = v
	end
	return t
end

new("UIScale", { Name = "Scale" }, gui)
local function rescale()
	local cam = workspace.CurrentCamera
	if cam then
		local y = cam.ViewportSize.Y
		gui.Scale.Scale = math.clamp(y / 900, 0.6, 1.25)
	end
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

---------------------------------------------------------------- top: phase clock
local top = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(330, 78) }, gui)
local phaseTitle = label({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -100, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = TITLE_FONT }, top)
local phaseTimer = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 6), Size = UDim2.fromOffset(80, 30), TextXAlignment = Enum.TextXAlignment.Right }, top)
local hint = label({ Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 20), TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left }, top)
local barBack = new("Frame", { Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 5), BackgroundColor3 = Color3.fromRGB(60, 60, 60), BorderSizePixel = 0 }, top)
corner(barBack, 3)
local bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, barBack)
corner(bar, 3)

---------------------------------------------------------------- top right: survivors
local alivePanel = panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(170, 44) }, gui)
local aliveText = label({ Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -24, 1, -14) }, alivePanel)

---------------------------------------------------------------- bottom left: where am I
local where = panel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.fromOffset(250, 86) }, gui)
local whereTitle = label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 26), TextXAlignment = Enum.TextXAlignment.Left }, where)
local doorLine1 = label({ Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = DIM }, where)
local doorLine2 = label({ Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = DIM }, where)

---------------------------------------------------------------- bottom centre: stamina
local stamPanel = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(260, 30), BackgroundTransparency = 1 }, gui)
local stamBack = new("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(30, 30, 30), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, stamPanel)
corner(stamBack, 4)
local stamFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, stamBack)
corner(stamFill, 4)
local stamLabel = label({ Size = UDim2.new(1, 0, 0, 16), Text = "SHIFT  sprint", TextColor3 = DIM }, stamPanel)

---------------------------------------------------------------- centre: banner
local bannerFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(700, 130), BackgroundTransparency = 1 }, gui)
local bannerTitle = label({ Size = UDim2.new(1, 0, 0, 78), Font = TITLE_FONT, TextTransparency = 1, TextStrokeTransparency = 1 }, bannerFrame)
local bannerSub = label({ Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 30), TextTransparency = 1, TextStrokeTransparency = 1, TextColor3 = DIM }, bannerFrame)

---------------------------------------------------------------- toasts
local toastList = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(460, 200), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, toastList)

local toastN = 0
local function toast(text, kind)
	toastN = toastN + 1
	local color = INK
	if kind == "warn" then
		color = WARN
	elseif kind == "danger" then
		color = RED
	elseif kind == "good" then
		color = GOOD
	end
	local f = panel({ Size = UDim2.fromOffset(440, 34), LayoutOrder = toastN, BackgroundTransparency = 0.25 }, toastList)
	local t = label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -10), Text = text, TextColor3 = color }, f)
	task.delay(3.2, function()
		TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.45)
		f:Destroy()
	end)
end

---------------------------------------------------------------- knock alert
local knockFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(520, 90), BackgroundTransparency = 1 }, gui)
local knockText = label({ Size = UDim2.new(1, 0, 0, 56), Font = TITLE_FONT, TextColor3 = RED, TextTransparency = 1, TextStrokeTransparency = 1, Text = "KNOCK  KNOCK" }, knockFrame)
local knockSub = label({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 26), TextTransparency = 1, TextStrokeTransparency = 1 }, knockFrame)

---------------------------------------------------------------- danger vignette (4 gradient edges)
local vignette = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, gui)
local edges = {}
for i, spec in ipairs({
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.28), 90 },
	{ UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.28), -90 },
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.22, 1), 0 },
	{ UDim2.fromScale(0.78, 0), UDim2.fromScale(0.22, 1), 180 },
}) do
	local e = new("Frame", { Position = spec[1], Size = spec[2], BackgroundColor3 = Color3.fromRGB(120, 0, 0), BorderSizePixel = 0, BackgroundTransparency = 1 }, vignette)
	new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, e)
	edges[i] = e
end

---------------------------------------------------------------- full-screen layers
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 20, BorderSizePixel = 0 }, gui)

-- the grin, drawn with frames (used on the caught screen)
local grin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(420, 420), BackgroundColor3 = Color3.fromRGB(226, 220, 208), BorderSizePixel = 0, ZIndex = 21, Visible = false }, gui)
corner(grin, 120)
for _, x in ipairs({ 0.32, 0.68 }) do
	local eye = new("Frame", { Name = "Eye", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.36), Size = UDim2.fromScale(0.17, 0.2), BackgroundColor3 = Color3.fromRGB(10, 8, 8), BorderSizePixel = 0, ZIndex = 22 }, grin)
	corner(eye, 200)
	local shine = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.64, 0.3), Size = UDim2.fromScale(0.24, 0.22), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 23 }, eye)
	corner(shine, 200)
end
local mouth = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.86, 0.24), BackgroundColor3 = Color3.fromRGB(28, 6, 8), BorderSizePixel = 0, ZIndex = 22 }, grin)
corner(mouth, 60)
for i = 0, 9 do
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.08 + i * 0.093, 0.08), Size = UDim2.fromScale(0.075, 0.42), BackgroundColor3 = Color3.fromRGB(236, 230, 210), BorderSizePixel = 0, ZIndex = 23 }, mouth)
end
local bigText = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(800, 70), Font = TITLE_FONT, TextColor3 = RED, ZIndex = 24, TextTransparency = 1, TextStrokeTransparency = 1 }, gui)
local bigSub = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromOffset(800, 32), ZIndex = 24, TextTransparency = 1, TextStrokeTransparency = 1 }, gui)

-- lobby help card
local help = panel({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.45, 0), Size = UDim2.fromOffset(300, 232) }, gui)
label({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 28), Font = TITLE_FONT, Text = "How to stay alive", TextXAlignment = Enum.TextXAlignment.Left }, help)
local helpLines = {
	"Day: explore, sit, pick a house",
	"Bell rings: get inside",
	"E  door / sit / use",
	"F  lock a door (from inside)",
	"Q  curtains    R  look at things",
	"SHIFT sprint   C crouch (silent)",
	"E at a wardrobe / bed / tub: hide",
	"Never open the door at night",
}
for i, line in ipairs(helpLines) do
	label({ Position = UDim2.fromOffset(12, 18 + i * 22), Size = UDim2.new(1, -24, 0, 18), Text = line, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = DIM }, help)
end

-- loading message while the server builds the town
local loadingText = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(700, 60), Font = TITLE_FONT, Text = "Building Stayville...", Visible = false }, gui)

-- build errors, shown on screen so they can be reported
local errorPanel = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(700, 170), BackgroundColor3 = Color3.fromRGB(70, 10, 10), BackgroundTransparency = 0.15, Visible = false }, gui)
local errorText = label({ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 1, -20), TextScaled = false, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Code }, errorPanel)

-- ghost tag
local ghostTag = panel({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -60), Size = UDim2.fromOffset(360, 34), Visible = false }, gui)
label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -10), Text = "You're a ghost now. Watch the others.", TextColor3 = Color3.fromRGB(170, 200, 255) }, ghostTag)

---------------------------------------------------------------- banners
local bannerToken = 0
local function showBanner(title, sub, style)
	bannerToken = bannerToken + 1
	local token = bannerToken
	local color = INK
	if style == "night" or style == "gameover" then
		color = RED
	elseif style == "dusk" then
		color = WARN
	elseif style == "event" then
		color = Color3.fromRGB(255, 170, 90)
	elseif style == "win" or style == "dawn" then
		color = Color3.fromRGB(255, 222, 170)
	end
	bannerTitle.Text = title
	bannerSub.Text = sub
	bannerTitle.TextColor3 = color
	bannerTitle.Size = UDim2.new(1, 0, 0, 70)
	TweenService:Create(bannerTitle, TweenInfo.new(0.8), { TextTransparency = 0, TextStrokeTransparency = 0.5, Size = UDim2.new(1, 0, 0, 78) }):Play()
	TweenService:Create(bannerSub, TweenInfo.new(1.2), { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
	task.delay(4.2, function()
		if bannerToken == token then
			TweenService:Create(bannerTitle, TweenInfo.new(1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(bannerSub, TweenInfo.new(1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- sounds
local function playLocal(key, volume)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 1
	s.Parent = SoundService
	s:Play()
	task.delay(12, function()
		s:Destroy()
	end)
end

local heartbeat
if Config.SOUNDS.Heartbeat ~= "" then
	heartbeat = new("Sound", { SoundId = Config.SOUNDS.Heartbeat, Looped = true, Volume = 0 }, SoundService)
	heartbeat:Play()
end

---------------------------------------------------------------- sprint + stamina
local stamina = Config.STAMINA_MAX
local crouching
local wantSprint = false
local sprinting = false
local lastSprintEnd = 0

local function humanoid()
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function setSprinting(on)
	if on ~= sprinting then
		sprinting = on
		remotes.Sprint:FireServer(on)
		if not on then
			lastSprintEnd = os.clock()
		end
	end
end

ContextActionService:BindAction("StayvilleSprint", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		wantSprint = true
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		wantSprint = false
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle("StayvilleSprint", "RUN")

-- crouch: C (or the CROUCH button on mobile). Slow and silent.
crouching = false
local function setCrouch(on)
	if on == crouching then
		return
	end
	crouching = on
	remotes.Crouch:FireServer(on)
	local hum = humanoid()
	if hum and not on then
		hum.CameraOffset = Vector3.new()
		if hum.WalkSpeed > 0 then
			hum.WalkSpeed = Config.WALK_SPEED
		end
	end
end
ContextActionService:BindAction("StayvilleCrouch", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setCrouch(not crouching)
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
ContextActionService:SetTitle("StayvilleCrouch", "CROUCH")
ContextActionService:SetPosition("StayvilleCrouch", UDim2.new(1, -240, 1, -100))
player.CharacterAdded:Connect(function()
	crouching = false
end)

-- hiding: the view from inside the wardrobe / under the bed / behind the curtain
local hideOverlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 1 }, gui)
local slats = {}
for i = 0, 9 do
	slats[i] = new("Frame", { Position = UDim2.fromScale(0, i / 10), Size = UDim2.fromScale(1, 0.06), BackgroundColor3 = Color3.fromRGB(18, 12, 8), BorderSizePixel = 0, ZIndex = 1 }, hideOverlay)
end
local hideTint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1 }, hideOverlay)
local hideText = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(560, 30), ZIndex = 2, Text = "" }, hideOverlay)
local hiddenSpot = nil

local function leaveHide()
	remotes.LeaveHide:FireServer()
end

local function enterHideView(spot)
	hiddenSpot = spot
	local kind = spot:GetAttribute("Kind") or ""
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local low = kind == "UnderBed"
	local eye = spot.CFrame * CFrame.new(0, low and -0.2 or 1.2, -spot.Size.Z / 2 + 0.3)
	cam.CFrame = CFrame.lookAt(eye.Position, (eye * CFrame.new(0, low and 0.4 or -0.3, -10)).Position)
	local slatted = kind == "Wardrobe" or kind == "Closet" or kind == "Pantry" or kind == "Stall"
	for _, sl in pairs(slats) do
		sl.Visible = slatted
	end
	hideTint.BackgroundTransparency = low and 0.3 or 0.45
	hideText.Text = "Hiding. Stay still.   E / Space to come out"
	hideOverlay.Visible = true
	ContextActionService:BindActionAtPriority("StayvilleLeaveHide", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			leaveHide()
		end
		return Enum.ContextActionResult.Sink
	end, true, 3000, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	ContextActionService:SetTitle("StayvilleLeaveHide", "LEAVE")
end

local function exitHideView()
	if not hiddenSpot then
		return
	end
	hiddenSpot = nil
	hideOverlay.Visible = false
	ContextActionService:UnbindAction("StayvilleLeaveHide")
	local cam = workspace.CurrentCamera
	if not cam:GetAttribute("Cinematic") then
		cam.CameraType = Enum.CameraType.Custom
		local hum = humanoid()
		if hum then
			cam.CameraSubject = hum
		end
	end
end

remotes.Fx.OnClientEvent:Connect(function(kind, spot)
	if kind == "hidden" and typeof(spot) == "Instance" then
		enterHideView(spot)
	end
end)
player:GetAttributeChangedSignal("Hidden"):Connect(function()
	if not player:GetAttribute("Hidden") then
		exitHideView()
	end
end)
ContextActionService:SetPosition("StayvilleSprint", UDim2.new(1, -170, 1, -150))

---------------------------------------------------------------- remotes
remotes.Banner.OnClientEvent:Connect(showBanner)
-- "look at" text: a quiet caption at the bottom of the screen, typed out
local examineFrame = panel({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(620, 70), BackgroundTransparency = 1 }, gui)
local examineText = label({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 1, -16), TextWrapped = true, TextTransparency = 1, TextStrokeTransparency = 1, TextColor3 = Color3.fromRGB(236, 228, 210) }, examineFrame)
local examineToken = 0
local function showExamine(text)
	examineToken = examineToken + 1
	local token = examineToken
	examineFrame.BackgroundTransparency = 0.3
	examineText.TextTransparency = 0
	examineText.TextStrokeTransparency = 0.6
	examineText.Text = ""
	task.spawn(function()
		for i = 1, #text do
			if examineToken ~= token then
				return
			end
			examineText.Text = string.sub(text, 1, i)
			task.wait(0.018)
		end
		task.wait(math.clamp(#text / 18, 3, 7))
		if examineToken == token then
			TweenService:Create(examineFrame, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(examineText, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

remotes.Notify.OnClientEvent:Connect(function(text, kind)
	if kind == "examine" then
		showExamine(text)
	else
		toast(text, kind)
	end
end)

local knockToken = 0
remotes.Knock.OnClientEvent:Connect(function(houseName, doorName)
	if player:GetAttribute("House") ~= houseName then
		return
	end
	knockToken = knockToken + 1
	local token = knockToken
	knockSub.Text = "at the " .. string.lower(doorName) .. " door"
	knockText.TextTransparency = 0
	knockText.TextStrokeTransparency = 0.4
	knockSub.TextTransparency = 0
	knockSub.TextStrokeTransparency = 0.5
	-- small camera thump
	local hum = humanoid()
	if hum then
		task.spawn(function()
			for i = 1, 6 do
				hum.CameraOffset = Vector3.new(math.random(-10, 10) / 60, math.random(-10, 10) / 60, 0) * (1 - i / 7)
				task.wait(0.03)
			end
			hum.CameraOffset = Vector3.new()
		end)
	end
	task.delay(1.8, function()
		if knockToken == token then
			TweenService:Create(knockText, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(knockSub, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end)

remotes.Caught.OnClientEvent:Connect(function(victim, model)
	if victim ~= player then
		toast((victim and victim.DisplayName or "Someone") .. " was taken.", "danger")
		return
	end
	local creature = model and model:GetAttribute("Creature")
	for _, e in ipairs(grin:GetChildren()) do
		if e.Name == "Eye" then
			e.Visible = creature ~= "Listener" -- the Listener has no eyes
		end
	end
	-- jumpscare
	playLocal("Caught", 1)
	black.BackgroundTransparency = 0
	grin.Visible = true
	grin.Size = UDim2.fromOffset(160, 160)
	grin.Rotation = -6
	TweenService:Create(grin, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(620, 620), Rotation = 3 }):Play()
	bigText.Text = creature == "Listener" and "IT HEARD YOU" or "YOU WERE TAKEN"
	bigSub.Text = ""
	bigText.TextTransparency = 0
	bigText.TextStrokeTransparency = 0.4
	task.spawn(function()
		for _ = 1, 10 do
			grin.Position = UDim2.new(0.5, math.random(-8, 8), 0.45, math.random(-8, 8))
			task.wait(0.04)
		end
		grin.Position = UDim2.fromScale(0.5, 0.45)
		task.wait(1.6)
		TweenService:Create(grin, TweenInfo.new(0.8), { BackgroundTransparency = 1, Size = UDim2.fromOffset(900, 900) }):Play()
		for _, d in ipairs(grin:GetDescendants()) do
			if d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
			end
		end
		task.wait(1.2)
		grin.Visible = false
		grin.BackgroundTransparency = 0
		for _, d in ipairs(grin:GetDescendants()) do
			if d:IsA("Frame") then
				d.BackgroundTransparency = 0
			end
		end
		TweenService:Create(black, TweenInfo.new(1.5), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(bigText, TweenInfo.new(1.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end)

---------------------------------------------------------------- end screens
local lastPhase = nil
local function onPhase()
	local phase = state:GetAttribute("Phase")
	if phase == lastPhase then
		return
	end
	lastPhase = phase
	if phase == "GameOver" or phase == "Win" then
		bigText.Text = phase == "Win" and "YOU SURVIVED" or "EVERYONE WAS TAKEN"
		bigText.TextColor3 = phase == "Win" and Color3.fromRGB(255, 222, 170) or RED
		TweenService:Create(black, TweenInfo.new(2), { BackgroundTransparency = phase == "Win" and 0.55 or 0.25 }):Play()
		TweenService:Create(bigText, TweenInfo.new(1.5), { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
		TweenService:Create(bigSub, TweenInfo.new(1.5), { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
	else
		TweenService:Create(black, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(bigText, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(bigSub, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end
state:GetAttributeChangedSignal("Phase"):Connect(onPhase)
onPhase()

---------------------------------------------------------------- per-frame update
local HINTS = {
	Loading = "Stayville is waking up...",
	Lobby = "Waiting for the town to wake up.",
	Day = "Explore. Pick a house before the bell.",
	Dusk = "Get inside a house and lock the doors.",
	Night = "Stay inside. Don't open the door.",
	Dawn = "It's going back to the trees.",
	Win = "The sun is up. You made it.",
	GameOver = "Stayville keeps its guests.",
}

local function fmt(sec)
	sec = math.max(0, math.floor(sec + 0.5))
	return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function doorStatus(houseName)
	local lines = {}
	for _, panelPart in ipairs(CollectionService:GetTagged("Door")) do
		if panelPart:GetAttribute("House") == houseName then
			local s
			if panelPart:GetAttribute("Open") then
				s = "OPEN"
			elseif panelPart:GetAttribute("Locked") then
				s = "locked"
			else
				s = "closed, NOT locked"
			end
			table.insert(lines, { name = panelPart:GetAttribute("DoorName"), status = s })
		end
	end
	table.sort(lines, function(a, b)
		return a.name > b.name
	end)
	return lines
end

RunService.RenderStepped:Connect(function(dt)
	local cinematic = workspace.CurrentCamera:GetAttribute("Cinematic") == true
	gui.Enabled = not cinematic
	if cinematic then
		return
	end
	local phase = state:GetAttribute("Phase") or "Loading"
	local night = state:GetAttribute("Night") or 0
	local total = state:GetAttribute("NightsTotal") or 3
	local s = state:GetAttribute("PhaseStart") or 0
	local e = state:GetAttribute("PhaseEnd") or 0
	local now = workspace:GetServerTimeNow()
	local alive = player:GetAttribute("Alive") == true

	-- clock
	if phase == "Night" then
		phaseTitle.Text = ("NIGHT %d / %d"):format(night, total)
		phaseTitle.TextColor3 = RED
	elseif phase == "Dusk" then
		phaseTitle.Text = "DUSK"
		phaseTitle.TextColor3 = WARN
	elseif phase == "Day" then
		phaseTitle.Text = ("DAY %d"):format(night)
		phaseTitle.TextColor3 = INK
	elseif phase == "Dawn" then
		phaseTitle.Text = "DAWN"
		phaseTitle.TextColor3 = Color3.fromRGB(255, 222, 170)
	elseif phase == "Lobby" then
		phaseTitle.Text = "STAYVILLE"
		phaseTitle.TextColor3 = INK
	else
		phaseTitle.Text = string.upper(phase)
	end
	if e > s then
		phaseTimer.Text = fmt(e - now)
		bar.Size = UDim2.fromScale(math.clamp((now - s) / (e - s), 0, 1), 1)
	else
		phaseTimer.Text = ""
		bar.Size = UDim2.fromScale(0, 1)
	end
	hint.Text = (phase == "Lobby" and e > s) and ("Starting in " .. fmt(e - now)) or (HINTS[phase] or "")
	bar.BackgroundColor3 = phaseTitle.TextColor3
	bigSub.Text = (phase == "GameOver" or phase == "Win") and ("Next round in " .. fmt(e - now)) or bigSub.Text

	aliveText.Text = ("Survivors  %d / %d"):format(state:GetAttribute("AliveCount") or 0, state:GetAttribute("PlayerCount") or 0)
	help.Visible = phase == "Lobby" or (phase == "Day" and night == 1 and now - s < 25)
	-- only a real ghost: the server said Alive = false during a round (nil = still joining)
	local inRound = phase == "Day" or phase == "Dusk" or phase == "Night" or phase == "Dawn"
	ghostTag.Visible = player:GetAttribute("Alive") == false and inRound
	loadingText.Visible = phase == "Loading"
	local buildErr = state:GetAttribute("BuildError")
	errorPanel.Visible = buildErr ~= nil
	if buildErr then
		errorText.Text = "Something failed while building the town:\n" .. buildErr .. "\n\nCopy this (or the red lines in Output) and send it."
	end

	-- where am I
	local house = player:GetAttribute("House") or ""
	if not alive then
		whereTitle.Text = "GHOST"
		whereTitle.TextColor3 = Color3.fromRGB(170, 200, 255)
		doorLine1.Text = ""
		doorLine2.Text = ""
	elseif house == "" then
		whereTitle.Text = "OUTSIDE"
		local exposed = phase == "Night" or phase == "Dusk"
		whereTitle.TextColor3 = exposed and RED or INK
		doorLine1.Text = exposed and "Find a house. Now." or "Walk into a house to claim it."
		doorLine2.Text = ""
	else
		whereTitle.Text = "INSIDE: " .. string.upper(house)
		whereTitle.TextColor3 = GOOD
		local lines = doorStatus(house)
		for i, lbl in ipairs({ doorLine1, doorLine2 }) do
			local l = lines[i]
			if l then
				lbl.Text = l.name .. " door: " .. l.status
				lbl.TextColor3 = l.status == "locked" and GOOD or (l.status == "OPEN" and RED or WARN)
			else
				lbl.Text = ""
			end
		end
	end

	-- sprint
	local hum = humanoid()
	if hum then
		if not alive then
			setSprinting(false)
			if player.Character:GetAttribute("Ghost") then
				hum.WalkSpeed = 20
			end
			stamPanel.Visible = false
		elseif player:GetAttribute("Hidden") then
			setSprinting(false)
			stamPanel.Visible = false
		elseif crouching then
			setSprinting(false)
			stamPanel.Visible = true
			if hum.WalkSpeed > 0 then
				hum.WalkSpeed = Config.CROUCH_SPEED
			end
			hum.CameraOffset = Vector3.new(0, -1.6, 0)
			stamina = math.min(Config.STAMINA_MAX, stamina + Config.STAMINA_REGEN * dt)
			stamFill.Size = UDim2.fromScale(stamina / Config.STAMINA_MAX, 1)
			stamLabel.Text = "CROUCHED (silent)   C to stand"
		else
			stamPanel.Visible = true
			local moving = hum.MoveDirection.Magnitude > 0.1
			local can = wantSprint and moving and stamina > 0 and hum.WalkSpeed > 0
			if sprinting and stamina <= 0 then
				can = false
			end
			if not sprinting and stamina < 15 then
				can = false -- must recover a little before sprinting again
			end
			setSprinting(can)
			if sprinting then
				stamina = math.max(0, stamina - Config.STAMINA_DRAIN * dt * (player:GetAttribute("Role") == "Scout" and 0.67 or 1))
				hum.WalkSpeed = Config.SPRINT_SPEED
			else
				if os.clock() - lastSprintEnd > 0.6 then
					stamina = math.min(Config.STAMINA_MAX, stamina + Config.STAMINA_REGEN * dt)
				end
				if hum.WalkSpeed > 0 then
					hum.WalkSpeed = Config.WALK_SPEED
				end
			end
			local frac = stamina / Config.STAMINA_MAX
			stamFill.Size = UDim2.fromScale(frac, 1)
			stamFill.BackgroundColor3 = frac < 0.25 and RED or INK
			stamLabel.Text = sprinting and "RUNNING (they can hear you)" or "SHIFT  sprint     C  crouch"
		end
	end

	-- danger: how close is it?
	local danger = 0
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if myRoot and alive then
		for _, monster in ipairs(CollectionService:GetTagged("Creature")) do
			if monster:GetAttribute("Dangerous") and monster.Parent then
				local mroot = monster:FindFirstChild("HumanoidRootPart")
				if mroot then
					local d = (mroot.Position - myRoot.Position).Magnitude
					local dd = math.clamp(1 - (d - 12) / 60, 0, 1)
					local st = monster:GetAttribute("State")
					if (st == "Chase" or st == "Hunt") and d < 90 then
						dd = math.max(dd, 0.55)
					end
					danger = math.max(danger, dd)
				end
			end
		end
	end
	local pulse = 0.85 + math.sin(os.clock() * (4 + danger * 6)) * 0.15
	for _, edge in ipairs(edges) do
		edge.BackgroundTransparency = 1 - danger * 0.75 * pulse
	end
	if heartbeat then
		heartbeat.Volume = danger * 0.9
		heartbeat.PlaybackSpeed = 0.9 + danger * 0.5
	end
end)

player:GetAttributeChangedSignal("Alive"):Connect(function()
	if player:GetAttribute("Alive") then
		stamina = Config.STAMINA_MAX
	end
end)
