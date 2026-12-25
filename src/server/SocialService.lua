-- STAYVILLE: the social layer. Sitting anywhere there's a seat, looking at things (R), and the
-- diner's interactive objects: coffee pot, pie case, jukebox, service bell, light switch.
-- Everything is server-authoritative: clients only press prompts.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Noise = require(script.Parent:WaitForChild("Noise"))

local SocialService = {}
local remotes

local function prompt(parent, key, action, objectText, dist, hold)
	local pp = Instance.new("ProximityPrompt")
	pp.KeyboardKeyCode = key
	pp.ActionText = action
	pp.ObjectText = objectText or ""
	pp.MaxActivationDistance = dist or 7
	pp.HoldDuration = hold or 0
	pp.RequiresLineOfSight = false
	pp.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	pp.Parent = parent
	return pp
end

local function notify(player, text, kind)
	remotes.Notify:FireClient(player, text, kind or "info")
end

local function humanoidOf(player)
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function sound(parent, key, volume, looped)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.8
	s.Looped = looped or false
	s.RollOffMaxDistance = 70
	s.Parent = parent
	return s
end

---------------------------------------------------------------- sitting
local function setupSeat(seat)
	if not seat:IsA("Seat") then
		return
	end
	seat.CanTouch = false -- no accidental sitting when you walk into a booth
	local pp = prompt(seat, Enum.KeyCode.E, "Sit", "", 6)
	pp.Triggered:Connect(function(player)
		local hum = humanoidOf(player)
		if hum and hum.Health > 0 and not seat.Occupant and not hum.SeatPart then
			seat:Sit(hum)
			task.delay(0.25, function()
				-- fallback: some engine versions only seat on touch
				if seat.Occupant ~= hum and not seat.Occupant and hum.Parent then
					seat.CanTouch = true
					seat:Sit(hum)
					task.delay(0.5, function()
						seat.CanTouch = false
					end)
				end
			end)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		pp.Enabled = seat.Occupant == nil
	end)
end

---------------------------------------------------------------- looking at things
local lastExamine = {}
local function setupExamine(part)
	local text = part:GetAttribute("ExamineText")
	if not text then
		return
	end
	local pp = prompt(part, Enum.KeyCode.R, "Look", "", 8, 0.25)
	pp.Triggered:Connect(function(player)
		if os.clock() - (lastExamine[player] or 0) < 0.6 then
			return
		end
		lastExamine[player] = os.clock()
		notify(player, text, "examine")
	end)
end

---------------------------------------------------------------- carried items
local function makeTool(name)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	if name == "Coffee" then
		handle.Size = Vector3.new(0.7, 0.9, 0.7)
		handle.Color = Color3.fromRGB(245, 245, 240)
		local top = Instance.new("Part")
		top.Name = "CoffeeTop"
		top.Size = Vector3.new(0.6, 0.05, 0.6)
		top.Color = Color3.fromRGB(70, 44, 30)
		top.CanCollide = false
		top.Massless = true
		top.CFrame = handle.CFrame * CFrame.new(0, 0.4, 0)
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = top
		w.Parent = top
		top.Parent = tool
		tool.ToolTip = "Still hot"
	else
		handle.Size = Vector3.new(1.2, 0.5, 1)
		handle.Color = Color3.fromRGB(200, 140, 80)
		tool.ToolTip = "Cherry pie"
	end
	handle.Parent = tool
	local sips = 0
	tool.Activated:Connect(function()
		local player = Players:GetPlayerFromCharacter(tool.Parent)
		if not player then
			return
		end
		sips = sips + 1
		if name == "Coffee" then
			local lines = { "Hot. Bitter. Perfect.", "It tastes exactly like the coffee you had this morning. Before.", "It's still full. You've been drinking it for a while." }
			notify(player, lines[math.min(sips, #lines)], "info")
		else
			notify(player, sips == 1 and "Best pie you've ever had." or "There's always one more bite left.", "info")
		end
	end)
	return tool
end

local function give(player, item, message)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if not backpack then
		return
	end
	if backpack:FindFirstChild(item) or (char and char:FindFirstChild(item)) then
		notify(player, "You already have one.", "info")
		return
	end
	makeTool(item).Parent = backpack
	notify(player, message or ("You got: " .. item), "good")
end

---------------------------------------------------------------- diner interactions
local BELL_LINES = { "Ding. Nobody comes.", "Ding. Something in the kitchen stops moving.", "Ding. A voice from the back: 'Be right with you.' Nobody is back there." }

local function setupInteract(part)
	local action = part:GetAttribute("Action")
	local key = Enum.KeyCode.E
	if action == "Lights" then
		key = Enum.KeyCode.T
	end
	local pp = prompt(part, key, part:GetAttribute("Prompt") or action, "", 8)
	if action == "Give" then
		pp.Triggered:Connect(function(player)
			give(player, part:GetAttribute("Item"), part:GetAttribute("Message"))
		end)
	elseif action == "Bell" then
		local n = 0
		local s = sound(part, "ServiceBell", 0.6)
		pp.Triggered:Connect(function(player)
			n = n + 1
			if s then
				s:Play()
			end
			Noise.Emit(part.Position, Config.NOISE.BELL, "bell")
			notify(player, BELL_LINES[(n - 1) % #BELL_LINES + 1], "examine")
		end)
	elseif action == "Jukebox" then
		local music = sound(part, "Jukebox", 0.55, true)
		if music then
			music.RollOffMaxDistance = 90
		end
		part:SetAttribute("Playing", false)
		pp.Triggered:Connect(function(player)
			local on = not part:GetAttribute("Playing")
			part:SetAttribute("Playing", on)
			Noise.Source("jukebox", on and part.Position or nil, Config.NOISE.JUKEBOX, "music")
			if music then
				if on then
					music:Play()
				else
					music:Stop()
				end
			else
				notify(player, on and "The jukebox crackles to life. It's loud. (Add a music ID to Config.SOUNDS.Jukebox.)" or "The jukebox goes quiet.", "info")
			end
			pp.ActionText = on and "Stop music" or "Play music"
		end)
	elseif action == "Lights" then
		pp.Triggered:Connect(function()
			local model = part:FindFirstAncestorWhichIsA("Model")
			while model and not CollectionService:HasTag(model, "DinerModel") do
				model = model.Parent and model.Parent:FindFirstAncestorWhichIsA("Model")
			end
			if not model then
				return
			end
			local on = not model:GetAttribute("LightsOn")
			model:SetAttribute("LightsOn", on)
			for _, light in ipairs(CollectionService:GetTagged("DinerLight")) do
				if light:IsDescendantOf(model) then
					light.Enabled = on
					local lp = light.Parent
					if lp:IsA("BasePart") and lp:GetAttribute("Glow") then
						lp.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
					end
				end
			end
		end)
	end
end

function SocialService.Init(remoteFolder)
	remotes = remoteFolder
	local counts = { seats = 0, examine = 0, interact = 0 }
	for _, s in ipairs(CollectionService:GetTagged("Sittable")) do
		setupSeat(s)
		counts.seats = counts.seats + 1
	end
	for _, p in ipairs(CollectionService:GetTagged("Examine")) do
		setupExamine(p)
		counts.examine = counts.examine + 1
	end
	for _, p in ipairs(CollectionService:GetTagged("Interact")) do
		setupInteract(p)
		counts.interact = counts.interact + 1
	end
	Players.PlayerRemoving:Connect(function(p)
		lastExamine[p] = nil
	end)
	print(("[Stayville] social: %d seats, %d things to look at, %d interactive objects"):format(counts.seats, counts.examine, counts.interact))
end

return SocialService
