-- STAYVILLE: the lobby. Solo or full party, nobody waits long:
--   countdown starts at LOBBY_COUNTDOWN; someone joining bumps it back up to at least
--   LOBBY_JOIN_RESET; when everyone presses READY it drops to LOBBY_ALL_READY.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local LobbyService = {}
local remotes, gameState
local endsAt = 0
local active = false

local function allReady()
	local list = Players:GetPlayers()
	if #list == 0 then
		return false
	end
	for _, p in ipairs(list) do
		if not p:GetAttribute("Ready") then
			return false
		end
	end
	return true
end

local function publish()
	gameState:SetAttribute("PhaseEnd", workspace:GetServerTimeNow() + math.max(0, endsAt - os.clock()))
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Ready") then
			n = n + 1
		end
	end
	gameState:SetAttribute("ReadyCount", n)
end

-- Runs the countdown. setPhase(name, seconds) is the director's phase setter.
function LobbyService.Run(setPhase)
	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("Ready", false)
	end
	while #Players:GetPlayers() == 0 do
		task.wait(0.5)
	end
	active = true
	endsAt = os.clock() + Config.LOBBY_COUNTDOWN
	setPhase("Lobby", Config.LOBBY_COUNTDOWN)
	publish()
	while os.clock() < endsAt do
		if #Players:GetPlayers() == 0 then
			active = false
			return LobbyService.Run(setPhase)
		end
		if allReady() then
			endsAt = math.min(endsAt, os.clock() + Config.LOBBY_ALL_READY)
		end
		publish()
		task.wait(0.25)
	end
	active = false
	gameState:SetAttribute("ReadyCount", 0)
end

function LobbyService.Init(deps)
	remotes = deps.Remotes
	gameState = deps.GameState
	local lastReady = {}
	remotes.Ready.OnServerEvent:Connect(function(player, on)
		local now = os.clock()
		if now - (lastReady[player] or 0) < 0.2 then
			return
		end
		lastReady[player] = now
		if gameState:GetAttribute("Phase") == "Lobby" then
			player:SetAttribute("Ready", on == true)
		end
	end)
	Players.PlayerAdded:Connect(function(player)
		player:SetAttribute("Ready", false)
		if active then
			endsAt = math.max(endsAt, os.clock() + Config.LOBBY_JOIN_RESET)
		end
	end)
end

return LobbyService
