-- STAYVILLE: the game director. Builds the world, wires every service, runs the round.
--   Lobby (ready up) -> Intro (the drive) -> up to 5 x [Day -> Dusk -> Night -> Dawn]
--   Win by escaping in the repaired truck, or by surviving all 5 nights.
--   Everyone caught = Game Over. Then everything resets and the lobby starts again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local function req(name)
	return require(script.Parent:WaitForChild(name))
end
local WorldBuilder = req("WorldBuilder")
local TerrainGen = req("TerrainGen")
local DayNight = req("DayNight")
local HouseService = req("HouseService")
local LifeService = req("LifeService")
local MonsterService = req("MonsterService")
local SocialService = req("SocialService")
local HideService = req("HideService")
local WatcherService = req("WatcherService")
local ListenerService = req("ListenerService")
local DirectorService = req("DirectorService")
local IntroService = req("IntroService")
local Noise = req("Noise")
local DataService = req("DataService")
local ShopService = req("ShopService")
local ReviveService = req("ReviveService")
local LobbyService = req("LobbyService")
local ItemService = req("ItemService")
local EscapeService = req("EscapeService")
local NoteService = req("NoteService")
local CreatureService = req("CreatureService")
local TownLife = req("TownLife")

---------------------------------------------------------------- shared state and remotes
local gameState = Instance.new("Folder")
gameState.Name = "GameState"
gameState:SetAttribute("Phase", "Loading")
gameState:SetAttribute("Night", 0)
gameState:SetAttribute("NightsTotal", Config.NIGHTS_TO_SURVIVE)
gameState:SetAttribute("PhaseStart", 0)
gameState:SetAttribute("PhaseEnd", 0)
gameState:SetAttribute("AliveCount", 0)
gameState:SetAttribute("PlayerCount", 0)
gameState:SetAttribute("SpeedMult", 1)
gameState.Parent = ReplicatedStorage

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, n in ipairs({ "Notify", "Knock", "Caught", "Sprint", "Banner", "Fx", "Crouch", "LeaveHide", "SkipIntro",
	"Reward", "Ready", "ChooseRole", "BuyCosmetic", "UseToken", "GhostSignal" }) do
	local r = Instance.new("RemoteEvent")
	r.Name = n
	r.Parent = remotes
end
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- build the world
Players.CharacterAutoLoads = false
LifeService.Init(remotes, gameState)

local errors = {}
local function safe(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		local msg = name .. ": " .. tostring(err)
		warn("[Stayville] FAILED " .. msg)
		table.insert(errors, msg)
		gameState:SetAttribute("BuildError", table.concat(errors, "\n"))
	end
end

local t0 = os.clock()
safe("World", function()
	local _, buildErrors = WorldBuilder.Build()
	for _, e in ipairs(buildErrors or {}) do
		table.insert(errors, e)
	end
	if #errors > 0 then
		gameState:SetAttribute("BuildError", table.concat(errors, "\n"))
	end
end)
print(("[Stayville] world built in %.2fs"):format(os.clock() - t0))

local roundOver, roundResult, escapees = false, nil, {}

local deps = {
	HouseService = HouseService, LifeService = LifeService, MonsterService = MonsterService,
	HideService = HideService, WatcherService = WatcherService, ListenerService = ListenerService,
	DataService = DataService, ReviveService = ReviveService, ItemService = ItemService,
	Remotes = remotes, GameState = gameState,
	Ground = function(x, z)
		return math.max(TerrainGen.height(x, z), 0)
	end,
	OnEscape = function(riders)
		if not roundOver then
			escapees = riders
			roundResult = "Escaped"
			roundOver = true
		end
	end,
}

safe("DayNight", function() DayNight.Init(gameState) end)
safe("Houses", function() HouseService.Init(remotes) end)
safe("Hiding", function()
	HideService.Init(remotes)
	LifeService.SetHideService(HideService)
end)
safe("Data", function() DataService.Init(remotes) end)
safe("Smiler", function()
	MonsterService.Init(deps)
	HouseService.SetCloseBlocker(MonsterService.BlocksDoor)
end)
safe("Watcher", function() WatcherService.Init(deps) end)
safe("Listener", function() ListenerService.Init(deps) end)
safe("Creatures", function() CreatureService.Init(deps) end)
safe("Director", function() DirectorService.Init(deps) end)
safe("Social", function() SocialService.Init(remotes) end)
safe("Intro", function() IntroService.Init(deps) end)
safe("Items", function() ItemService.Init(deps) end)
safe("Escape", function() EscapeService.Init(deps) end)
safe("Notes", function() NoteService.Init(deps) end)
safe("Revive", function() ReviveService.Init(deps) end)
safe("Shop", function() ShopService.Init(deps) end)
safe("Lobby", function() LobbyService.Init(deps) end)
safe("TownLife", function() TownLife.Init(deps) end)

LifeService.OnCatch(function(player, model)
	pcall(CreatureService.OnCatch, player, model)
	pcall(EscapeService.DropParts, player)
	pcall(DataService.Stat, player, "Deaths")
	DirectorService.Relief(40)
end)
LifeService.OnAllDead(function()
	if not roundOver then
		roundOver = true
		roundResult = "GameOver"
	end
end)

Players.CharacterAutoLoads = true
for _, p in ipairs(Players:GetPlayers()) do
	if not p.Character then
		task.spawn(function()
			p:LoadCharacter()
		end)
	end
end
print("[Stayville] ready" .. (#errors > 0 and (" with " .. #errors .. " error(s), see above") or ""))

---------------------------------------------------------------- helpers
local function banner(title, sub, style)
	remotes.Banner:FireAllClients(title, sub or "", style or "info")
end

local function playAll(key)
	local id = Config.SOUNDS[key]
	if id and id ~= "" then
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = 0.8
		s.Parent = workspace
		s:Play()
		task.delay(15, function()
			s:Destroy()
		end)
	end
end

local function waitPhase(duration)
	local endT = os.clock() + duration
	while os.clock() < endT do
		if roundOver then
			return false
		end
		task.wait(0.2)
	end
	return not roundOver
end

local function scale(seconds)
	if Config.DEBUG_FAST then
		return math.max(4, math.floor(seconds / 4))
	end
	return seconds
end

local function setPhase(phase, duration, night)
	DayNight.SetPhase(phase, duration, night)
	pcall(DirectorService.OnPhase, phase)
end

local function clearCreatures()
	MonsterService.Despawn()
	CreatureService.DespawnAll()
	WatcherService.Hide()
end

local function everyoneAlive(fn)
	for _, p in ipairs(LifeService.AliveList()) do
		pcall(fn, p)
	end
end

---------------------------------------------------------------- the round
local function runLobby()
	setPhase("Lobby", 0, 0)
	HouseService.ResetAll()
	clearCreatures()
	ItemService.ResetRound()
	Noise.Source("jukebox", nil)
	LifeService.ReviveAll()
	LobbyService.Run(function(phase, seconds)
		setPhase(phase, seconds, 0)
	end)
end

local function runIntro()
	if not Config.INTRO.ENABLED then
		return
	end
	task.wait(0.5)
	IntroService.Begin()
	setPhase("Intro", Config.INTRO.LENGTH, 0)
	waitPhase(Config.INTRO.LENGTH)
	IntroService.Finish()
end

local function runRound()
	roundOver, roundResult, escapees = false, nil, {}
	HouseService.ResetAll()
	clearCreatures()
	CreatureService.ResetRound()
	ItemService.ResetRound()
	EscapeService.ResetRound()
	pcall(TownLife.ResetRound)
	for _, p in ipairs(Players:GetPlayers()) do
		DataService.Stat(p, "Rounds")
		p:SetAttribute("Marked", 0)
	end

	local DF = Config.Difficulty
	for n = 1, Config.NIGHTS_TO_SURVIVE do
		local dayScale = DF.DAY_SCALE[math.clamp(n, 1, #DF.DAY_SCALE)]
		-- DAY: explore, gather, fix the truck
		ItemService.NewDay(#Players:GetPlayers())
		setPhase("Day", scale(Config.DAY * dayScale), n)
		if n == 1 then
			banner("DAY 1", "Find the 4 truck parts. Get to a house before dark.", "day")
		else
			banner("DAY " .. n, "You made it. Tonight will be worse.", "day")
		end
		local okEv, evTitle, evSub = pcall(TownLife.NewDay, n)
		if okEv and evTitle then
			task.delay(5, function()
				if not roundOver then
					banner(evTitle, evSub, "event")
				end
			end)
		end
		if not waitPhase(scale(Config.DAY * dayScale)) then
			break
		end
		-- DUSK: the bell, and a stranger on the road
		setPhase("Dusk", scale(Config.DUSK), n)
		playAll("Bell")
		banner("THE BELL", "Get inside. Lock the doors (F). Close the curtains (Q).", "dusk")
		MonsterService.SpawnDisguised()
		if not waitPhase(scale(Config.DUSK)) then
			break
		end
		-- NIGHT
		local nightLen = scale(Config.NIGHT)
		deps.NightLength = nightLen
		setPhase("Night", nightLen, n)
		playAll("NightSting")
		local sub = (n == DF.BOSS_NIGHT) and "Listen for the bells." or "Don't open the door. Don't make a sound."
		banner("NIGHT " .. n, sub, "night")
		MonsterService.Reveal()
		ReviveService.ResetNight()
		CreatureService.StartNight(n)
		if not waitPhase(nightLen) then
			break
		end
		-- DAWN
		setPhase("Dawn", scale(Config.DAWN), n)
		MonsterService.Retreat()
		CreatureService.EndNight()
		WatcherService.Hide()
		ItemService.ClearCharms()
		banner("DAWN", "They're leaving... for now.", "dawn")
		everyoneAlive(function(p)
			local mult = TownLife.XPMult()
			DataService.Reward(p, Config.Economy.XP_NIGHT * mult, Config.Economy.COINS_NIGHT * mult, "Survived night " .. n .. (mult > 1 and " (blackout x2)" or ""))
			DataService.Stat(p, "Nights")
			DataService.AwardBadge(p, "FirstNight")
		end)
		if not waitPhase(scale(Config.DAWN)) then
			break
		end
		MonsterService.Despawn()
		CreatureService.DespawnAll()
	end

	if not roundOver then
		roundResult = "Win"
	end
	roundOver = true
	clearCreatures()
	local night = gameState:GetAttribute("Night") or 0
	if roundResult == "Escaped" then
		setPhase("Escaped", Config.END_SCREEN, night)
		local names = {}
		for _, p in ipairs(escapees) do
			table.insert(names, p.DisplayName)
			DataService.Reward(p, Config.Economy.XP_ESCAPE, Config.Economy.COINS_ESCAPE, "Escaped Stayville")
			DataService.Stat(p, "Escapes")
			DataService.AwardBadge(p, "Escaped")
		end
		banner("ESCAPED", (#names > 0 and table.concat(names, ", ") or "Someone") .. " drove out of Stayville. For now.", "win")
		playAll("TruckStart")
	elseif roundResult == "Win" then
		setPhase("Win", Config.END_SCREEN, night)
		everyoneAlive(function(p)
			DataService.Reward(p, Config.Economy.XP_SURVIVE_ALL, Config.Economy.COINS_SURVIVE_ALL, "Survived all 5 nights")
			DataService.AwardBadge(p, "AllFive")
		end)
		banner("YOU SURVIVED", Config.NIGHTS_TO_SURVIVE .. " nights in Stayville. The road is still gone.", "win")
	else
		setPhase("GameOver", Config.END_SCREEN, night)
		banner("EVERYONE WAS TAKEN", "Night " .. night .. ". Stayville keeps its guests.", "gameover")
	end
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(DataService.Save, p)
	end
	task.wait(Config.END_SCREEN)
end

task.spawn(function()
	while true do
		local ok, err = pcall(function()
			runLobby()
			runIntro()
			runRound()
		end)
		if not ok then
			warn("[Stayville] round error: " .. tostring(err))
			clearCreatures()
			task.wait(3)
		end
	end
end)
