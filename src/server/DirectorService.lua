-- STAYVILLE: the fear director. It decides WHEN things happen, so nights have rhythm:
-- quiet, then build-up (a flicker, footsteps behind you, a knock somewhere else, a figure in the
-- trees), then an encounter, then relief. It never adds extra jumpscares: the only jumpscare in
-- the game is getting caught. It reads the creatures' state so it backs off during and right
-- after a chase.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local D = Config.Director

local DirectorService = {}

local deps
local nextEvent = 0
local quietUntil = 0
local lastStinger = 0
local lastByPlayer = {}

local function hrpOf(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function pick(list)
	return list[math.random(1, #list)]
end

local function alive()
	return deps.LifeService.AliveList()
end

-- quiet time after anything big
function DirectorService.Relief(seconds)
	quietUntil = math.max(quietUntil, os.clock() + (seconds or D.RELIEF_AFTER_CHASE))
end

local HUNTING = { Chase = true, Hunt = true }
local function chaseActive()
	for _, m in ipairs(CollectionService:GetTagged("Creature")) do
		if m.Parent and m:GetAttribute("Dangerous") and HUNTING[m:GetAttribute("State") or ""] then
			return true
		end
	end
	return false
end

local function fx(player, kind, data)
	deps.Remotes.Fx:FireClient(player, kind, data)
end

---------------------------------------------------------------- the events
local EVENTS = {}

-- footsteps behind someone who is outside and alone
EVENTS.steps = function(phase)
	local candidates = {}
	for _, p in ipairs(alive()) do
		if (p:GetAttribute("House") or "") == "" and not p:GetAttribute("Hidden") then
			local hrp = hrpOf(p)
			local alone = true
			for _, q in ipairs(alive()) do
				local h2 = hrpOf(q)
				if q ~= p and h2 and (h2.Position - hrp.Position).Magnitude < 40 then
					alone = false
				end
			end
			if alone then
				table.insert(candidates, p)
			end
		end
	end
	if #candidates == 0 then
		return false
	end
	fx(pick(candidates), "steps")
	return true
end

-- the lights near someone stutter
EVENTS.flicker = function()
	local list = alive()
	if #list == 0 then
		return false
	end
	local p = pick(list)
	deps.Remotes.Fx:FireAllClients("flicker", hrpOf(p).Position, 70)
	return true
end

-- knocking at a house nobody is in (heard by people nearby)
EVENTS.distantKnock = function()
	local houses = deps.HouseService.GetHouses()
	local empty = {}
	for name, h in pairs(houses) do
		if #deps.HouseService.Occupants(name) == 0 and #h.doors > 0 then
			table.insert(empty, h)
		end
	end
	if #empty == 0 then
		return false
	end
	local h = pick(empty)
	local door = pick(h.doors)
	deps.Remotes.Fx:FireAllClients("knockFar", door.panel.Position, h.name)
	return true
end

-- a sound from the trees
EVENTS.forest = function()
	local spawns = CollectionService:GetTagged("MonsterSpawn")
	if #spawns == 0 then
		return false
	end
	deps.Remotes.Fx:FireAllClients("forest", pick(spawns).Position)
	return true
end

-- the Watcher shows itself to someone (marked people more often)
EVENTS.watcher = function()
	local list = {}
	for _, p in ipairs(alive()) do
		if not p:GetAttribute("Hidden") then
			local weight = 1 + (p:GetAttribute("Marked") or 0)
			for _ = 1, weight do
				table.insert(list, p)
			end
		end
	end
	if #list == 0 then
		return false
	end
	return deps.WatcherService.Appear(pick(list))
end

-- a whisper when you're hiding (you're not as alone as you think)
EVENTS.whisper = function()
	for _, p in ipairs(alive()) do
		if p:GetAttribute("Hidden") then
			fx(p, "whisper")
			return true
		end
	end
	return false
end

local WEIGHTS = {
	Day = { watcher = 3, forest = 2, steps = 1 },
	Dusk = { watcher = 4, flicker = 2, distantKnock = 2, steps = 2 },
	Night = { watcher = 3, flicker = 3, distantKnock = 2, steps = 3, forest = 2, whisper = 1 },
}

local function choose(phase)
	local w = WEIGHTS[phase]
	if not w then
		return nil
	end
	local bag = {}
	for name, n in pairs(w) do
		for _ = 1, n do
			table.insert(bag, name)
		end
	end
	return pick(bag)
end

local function schedule(phase)
	if phase == "Day" then
		nextEvent = os.clock() + math.random(D.DAY_EVENT_MIN, D.DAY_EVENT_MAX)
	else
		nextEvent = os.clock() + math.random(D.NIGHT_EVENT_MIN, D.NIGHT_EVENT_MAX)
	end
end

---------------------------------------------------------------- music sting: rare, only when something actually starts
function DirectorService.Stinger(player)
	if os.clock() - lastStinger < D.STINGER_COOLDOWN then
		return
	end
	lastStinger = os.clock()
	if player then
		fx(player, "stinger")
	else
		deps.Remotes.Fx:FireAllClients("stinger")
	end
end

function DirectorService.OnPhase(phase)
	schedule(phase)
	if phase == "Dusk" then
		-- the first sign of the night: everyone sees the lights stutter at once
		task.delay(6, function()
			deps.Remotes.Fx:FireAllClients("flicker", Vector3.new(0, 0, 40), 400)
		end)
	end
end

function DirectorService.Init(d)
	deps = d
	local wasChasing = false
	task.spawn(function()
		while true do
			task.wait(1)
			local phase = deps.GameState:GetAttribute("Phase")
			local chasing = chaseActive()
			if chasing and not wasChasing then
				DirectorService.Stinger()
			end
			if wasChasing and not chasing then
				DirectorService.Relief()
			end
			wasChasing = chasing
			if WEIGHTS[phase] and not chasing and os.clock() > quietUntil and os.clock() > nextEvent then
				local ok, res = pcall(function()
					local name = choose(phase)
					return name and EVENTS[name](phase)
				end)
				if not ok then
					warn("[Stayville] director event error: " .. tostring(res))
				end
				schedule(phase)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastByPlayer[p] = nil
	end)
end

return DirectorService
