-- STAYVILLE: decides which creatures come out each night, and how hard the night is.
--   creatures = BASE[night] + 1 per PER_EXTRA_PLAYERS extra players + adaptive (+1 after an easy
--   night, -1 after a brutal one), capped at MAX. The Smiler is always one of them.
--   Speed scales per night. Night 5 brings the Wedding Party halfway through.
-- It also fills the bestiary: you "meet" every creature that was out on a night you survived,
-- and the one that caught you.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local DF = Config.Difficulty
local NC = require(script.Parent:WaitForChild("NightCreatures"))

local CreatureService = {}
local deps
local active = {}       -- ids out tonight
local lastNight = {}
local adapt = 0
local deathsTonight = 0
local aliveAtStart = 0

-- id -> controller
local function controllers()
	return {
		Listener = deps.ListenerService,
		Mimic = NC.Mimic,
		Crawler = NC.Crawler,
		Lantern = NC.LanternLady,
		Twins = NC.Twins,
		Dogs = NC.HollowDogs,
	}
end

function CreatureService.Plan(night, playerCount)
	local base = DF.BASE[math.clamp(night, 1, #DF.BASE)]
	local extra = math.floor(math.max(0, playerCount - 1) / DF.PER_EXTRA_PLAYERS)
	local total = math.clamp(base + extra + (DF.ADAPT and adapt or 0), 1, DF.MAX)
	local others = total - 1 -- the Smiler is always out
	local pool = { "Mimic", "Crawler", "Lantern", "Twins", "Dogs" }
	if night >= Config.Listener.FROM_NIGHT then
		table.insert(pool, "Listener")
	end
	-- prefer creatures that weren't out last night, so every night feels new
	local fresh, stale = {}, {}
	for _, id in ipairs(pool) do
		if lastNight[id] then
			table.insert(stale, id)
		else
			table.insert(fresh, id)
		end
	end
	local function shuffle(t)
		for i = #t, 2, -1 do
			local j = math.random(1, i)
			t[i], t[j] = t[j], t[i]
		end
	end
	shuffle(fresh)
	shuffle(stale)
	local picks = {}
	for _, id in ipairs(fresh) do
		if #picks < others then
			table.insert(picks, id)
		end
	end
	for _, id in ipairs(stale) do
		if #picks < others then
			table.insert(picks, id)
		end
	end
	return picks
end

function CreatureService.StartNight(night)
	local players = #Players:GetPlayers()
	deps.GameState:SetAttribute("SpeedMult", DF.SPEED[math.clamp(night, 1, #DF.SPEED)])
	local picks = CreatureService.Plan(night, players)
	active = {}
	lastNight = {}
	deathsTonight = 0
	aliveAtStart = #deps.LifeService.AliveList()
	local ctl = controllers()
	for i, id in ipairs(picks) do
		active[id] = true
		lastNight[id] = true
		-- they don't all arrive at once
		task.delay((i - 1) * math.random(8, 16), function()
			if deps.GameState:GetAttribute("Phase") == "Night" and active[id] then
				local ok, err = pcall(ctl[id].Spawn)
				if not ok then
					warn("[Stayville] could not spawn " .. id .. ": " .. tostring(err))
				end
			end
		end)
	end
	deps.GameState:SetAttribute("Tonight", table.concat(picks, ","))
	print(("[Stayville] night %d: Smiler + %s (speed x%.1f)"):format(night, table.concat(picks, ", "), DF.SPEED[math.clamp(night, 1, #DF.SPEED)]))
	if night == DF.BOSS_NIGHT then
		local half = (deps.NightLength or Config.NIGHT) * 0.45
		task.delay(half, function()
			if deps.GameState:GetAttribute("Phase") == "Night" then
				active.Wedding = true
				NC.WeddingParty.Spawn()
			end
		end)
	end
	return picks
end

function CreatureService.OnCatch(player, model)
	deathsTonight = deathsTonight + 1
	local id = model and model:GetAttribute("Creature")
	if id and deps.DataService then
		deps.DataService.Discover(player, id)
	end
end

-- dawn: everyone still alive has met tonight's creatures; tune the next night
function CreatureService.EndNight()
	local ctl = controllers()
	for id in pairs(active) do
		if ctl[id] then
			pcall(ctl[id].Retreat)
		end
	end
	NC.WeddingParty.Despawn()
	for _, p in ipairs(deps.LifeService.AliveList()) do
		deps.DataService.Discover(p, "Smiler")
		for id in pairs(active) do
			deps.DataService.Discover(p, id)
		end
		if (p:GetAttribute("Marked") or 0) > 0 then
			deps.DataService.Discover(p, "Watcher")
		end
	end
	if DF.ADAPT then
		if deathsTonight == 0 then
			adapt = math.min(adapt + 1, 1)
		elseif aliveAtStart > 0 and deathsTonight >= math.ceil(aliveAtStart / 2) then
			adapt = math.max(adapt - 1, -1)
		end
	end
end

function CreatureService.DespawnAll()
	for _, c in pairs(controllers()) do
		pcall(c.Despawn)
	end
	NC.WeddingParty.Despawn()
	active = {}
end

function CreatureService.ResetRound()
	CreatureService.DespawnAll()
	adapt = 0
	lastNight = {}
end

function CreatureService.Init(d)
	deps = d
	require(script.Parent:WaitForChild("CreatureKit")).Init(d)
end

return CreatureService
