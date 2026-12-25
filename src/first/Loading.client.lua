-- STAYVILLE: loading screen (ReplicatedFirst runs before anything else loads).
-- Hides Roblox's default loader, shows a title card with a rotating tip until the world is built.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "StayvilleLoading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = player:WaitForChild("PlayerGui")

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(8, 8, 9)
bg.BorderSizePixel = 0
bg.Parent = gui

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.42)
title.Size = UDim2.fromScale(0.7, 0.14)
title.BackgroundTransparency = 1
title.Font = Enum.Font.SpecialElite
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(232, 226, 212)
title.Text = "STAYVILLE"
title.Parent = bg

local sub = Instance.new("TextLabel")
sub.AnchorPoint = Vector2.new(0.5, 0)
sub.Position = UDim2.fromScale(0.5, 0.52)
sub.Size = UDim2.fromScale(0.7, 0.04)
sub.BackgroundTransparency = 1
sub.Font = Enum.Font.Gotham
sub.TextScaled = true
sub.TextColor3 = Color3.fromRGB(150, 146, 138)
sub.Text = "population: you"
sub.Parent = bg

local tip = Instance.new("TextLabel")
tip.AnchorPoint = Vector2.new(0.5, 1)
tip.Position = UDim2.new(0.5, 0, 1, -40)
tip.Size = UDim2.new(0.8, 0, 0, 24)
tip.BackgroundTransparency = 1
tip.Font = Enum.Font.GothamMedium
tip.TextScaled = true
tip.TextColor3 = Color3.fromRGB(214, 168, 92)
tip.Parent = bg

local TIPS = {
	"Lock BOTH doors. They always try the back door.",
	"If a friend knocks, check the survivors list. Are they really outside?",
	"When the floor creaks, get up on a bed or a table.",
	"Crouch (C) in the woods. Something out there hunts by sound.",
	"Don't stare at the tall one in the trees.",
	"Fix the old truck: battery, fuel, fuses, spark plugs.",
	"On the fifth night, the bells ring. Be inside.",
}

local done = false
task.spawn(function()
	local i = math.random(1, #TIPS)
	while not done do
		tip.Text = TIPS[i]
		i = i % #TIPS + 1
		task.wait(4)
	end
end)

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local state = ReplicatedStorage:WaitForChild("GameState", 120)
local t0 = os.clock()
while state and state:GetAttribute("Phase") == "Loading" and os.clock() - t0 < 60 do
	sub.Text = "building the town..."
	task.wait(0.25)
end
task.wait(0.5)
done = true
for _, o in ipairs({ title, sub, tip }) do
	TweenService:Create(o, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
end
TweenService:Create(bg, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
task.wait(1.3)
gui:Destroy()
