-- STAYVILLE: coming back. A Medic can revive a fallen friend once per night (hold E on the ghost).
-- A revive token (daily streak reward or bought) brings you back yourself.
-- Ghosts aren't useless either: G makes the lights near them flicker, to warn the living.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ReviveService = {}
local LifeService, DataService, remotes, gameState
local medicUsed = {}
local lastSignal = {}

local function inRound()
	local ph = gameState:GetAttribute("Phase")
	return ph == "Day" or ph == "Dusk" or ph == "Night" or ph == "Dawn"
end

-- bring a ghost back to life at a position
function ReviveService.Revive(player, cf)
	if player:GetAttribute("Alive") then
		return false
	end
	player:SetAttribute("Alive", true)
	LifeService.Count()
	task.spawn(function()
		player:LoadCharacter()
		local char = player.Character or player.CharacterAdded:Wait()
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if hrp and cf then
			hrp.CFrame = cf
		end
	end)
	remotes.Notify:FireAllClients(player.DisplayName .. " is back.", "good")
	return true
end

function ReviveService.UseToken(player)
	local p = DataService.Get(player)
	if not p or p.ReviveTokens <= 0 then
		DataService.Notify(player, "No revive tokens.", "warn")
		return false
	end
	if player:GetAttribute("Alive") or not inRound() then
		DataService.Notify(player, "You can only use this while you're a ghost.", "info")
		return false
	end
	p.ReviveTokens = p.ReviveTokens - 1
	DataService.Publish(player)
	local spawn = workspace:FindFirstChild("TownSpawn", true)
	return ReviveService.Revive(player, spawn and (spawn.CFrame + Vector3.new(0, 3, 0)) or nil)
end

function ReviveService.ResetNight()
	medicUsed = {}
end

local function addMedicPrompt(ghost, char)
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	if not hrp then
		return
	end
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Revive " .. ghost.DisplayName
	pp.ObjectText = "Medic"
	pp.HoldDuration = 4
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.Parent = hrp
	pp.Triggered:Connect(function(medic)
		if medic == ghost or not medic:GetAttribute("Alive") then
			return
		end
		if medic:GetAttribute("Role") ~= "Medic" then
			remotes.Notify:FireClient(medic, "Only a Medic can do that.", "warn")
			return
		end
		if medicUsed[medic] then
			remotes.Notify:FireClient(medic, "You've already revived someone tonight.", "warn")
			return
		end
		local mh = medic.Character and medic.Character:FindFirstChild("HumanoidRootPart")
		medicUsed[medic] = true
		if ReviveService.Revive(ghost, mh and (mh.CFrame * CFrame.new(3, 0, 0)) or nil) then
			DataService.Stat(medic, "Revives")
			DataService.Reward(medic, Config.Economy.XP_REVIVE, 10, "Revived a friend")
			DataService.AwardBadge(medic, "Medic")
		end
	end)
end

function ReviveService.Init(deps)
	LifeService = deps.LifeService
	DataService = deps.DataService
	remotes = deps.Remotes
	gameState = deps.GameState
	local function hook(player)
		player.CharacterAdded:Connect(function(char)
			task.wait(0.5)
			if player:GetAttribute("Alive") == false and inRound() then
				addMedicPrompt(player, char)
			end
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
	remotes.UseToken.OnServerEvent:Connect(function(player)
		ReviveService.UseToken(player)
	end)
	remotes.GhostSignal.OnServerEvent:Connect(function(player)
		if player:GetAttribute("Alive") ~= false or not inRound() then
			return
		end
		if os.clock() - (lastSignal[player] or 0) < 15 then
			return
		end
		lastSignal[player] = os.clock()
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			remotes.Fx:FireAllClients("flicker", hrp.Position, 30)
			remotes.Fx:FireAllClients("ghostSignal", hrp.Position, player.DisplayName)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		medicUsed[p] = nil
		lastSignal[p] = nil
	end)
end

return ReviveService
