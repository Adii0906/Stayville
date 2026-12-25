-- STAYVILLE: saved progress. Level, XP, coins, bestiary, notes found, cosmetics, stats, badges,
-- daily reward streak, revive tokens. Saved with DataStoreService (auto-save every 90 s, on leave
-- and on shutdown). In Studio without API access it works from memory for the session.
-- Everything the client needs is mirrored to player attributes (they replicate automatically).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lore = require(Shared:WaitForChild("Lore"))

local DataService = {}

local store
local profiles = {}
local remotes
local KEY = "p_"

local function defaultProfile()
	return {
		Level = 1, XP = 0, Coins = 0, Role = "Mechanic",
		Owned = { Warm = true }, Light = "Warm",
		Bestiary = {}, Notes = {}, Badges = {},
		Stats = { Nights = 0, Escapes = 0, Deaths = 0, Revives = 0, Rounds = 0 },
		DailyDay = 0, DailyStreak = 0, ReviveTokens = 0, Purchases = {},
	}
end

local function merge(base, saved)
	for k, v in pairs(saved or {}) do
		if type(v) == "table" and type(base[k]) == "table" then
			merge(base[k], v)
		else
			base[k] = v
		end
	end
	return base
end

local function keysCsv(t)
	local list = {}
	for k, v in pairs(t) do
		if v then
			table.insert(list, k)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- mirror the profile onto attributes the UI reads
local function publish(player)
	local p = profiles[player]
	if not p then
		return
	end
	player:SetAttribute("Level", p.Level)
	player:SetAttribute("XP", p.XP)
	player:SetAttribute("XPNext", Config.XPForLevel(p.Level))
	player:SetAttribute("Coins", p.Coins)
	player:SetAttribute("Role", p.Role)
	player:SetAttribute("Light", p.Light)
	player:SetAttribute("Owned", keysCsv(p.Owned))
	player:SetAttribute("Bestiary", keysCsv(p.Bestiary))
	player:SetAttribute("NotesFound", keysCsv(p.Notes))
	player:SetAttribute("ReviveTokens", p.ReviveTokens)
	player:SetAttribute("DailyStreak", p.DailyStreak)
	player:SetAttribute("StatNights", p.Stats.Nights)
	player:SetAttribute("StatEscapes", p.Stats.Escapes)
	-- the Roblox player list (Tab) shows level and escapes
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	for _, pair in ipairs({ { "Level", p.Level }, { "Escapes", p.Stats.Escapes or 0 } }) do
		local v = ls:FindFirstChild(pair[1])
		if not v then
			v = Instance.new("IntValue")
			v.Name = pair[1]
			v.Parent = ls
		end
		v.Value = pair[2]
	end
end
DataService.Publish = publish

function DataService.Get(player)
	return profiles[player]
end

---------------------------------------------------------------- saving
local function save(player)
	local p = profiles[player]
	if not p or not store or player.UserId <= 0 then
		return
	end
	local ok, err = pcall(function()
		store:UpdateAsync(KEY .. player.UserId, function()
			return p
		end)
	end)
	if not ok then
		warn("[Stayville] save failed for " .. player.Name .. ": " .. tostring(err))
	end
end
DataService.Save = save

local function load(player)
	local p = defaultProfile()
	if store and player.UserId > 0 then
		local ok, data = pcall(function()
			return store:GetAsync(KEY .. player.UserId)
		end)
		if ok and type(data) == "table" then
			merge(p, data)
		end
	end
	profiles[player] = p
	publish(player)
	return p
end

---------------------------------------------------------------- rewards
function DataService.Notify(player, text, kind)
	if remotes then
		remotes.Notify:FireClient(player, text, kind or "good")
	end
end

function DataService.AwardBadge(player, key)
	local p = profiles[player]
	local id = Config.Badges[key]
	if not p or p.Badges[key] then
		return
	end
	p.Badges[key] = true
	if id and id ~= 0 and player.UserId > 0 then
		task.spawn(function()
			pcall(function()
				BadgeService:AwardBadge(player.UserId, id)
			end)
		end)
	end
end

function DataService.AddCoins(player, amount)
	local p = profiles[player]
	if not p then
		return
	end
	if amount > 0 and player:GetAttribute("VIP") then
		amount = math.floor(amount * (1 + Config.Economy.VIP_BONUS))
	end
	p.Coins = math.max(0, p.Coins + amount)
	publish(player)
end

function DataService.AddXP(player, amount, reason)
	local p = profiles[player]
	if not p then
		return
	end
	p.XP = p.XP + amount
	local leveled = false
	while p.XP >= Config.XPForLevel(p.Level) do
		p.XP = p.XP - Config.XPForLevel(p.Level)
		p.Level = p.Level + 1
		leveled = true
	end
	publish(player)
	if remotes then
		remotes.Reward:FireClient(player, amount, reason or "", leveled and p.Level or nil)
	end
	if leveled then
		for _, r in ipairs(Config.Roles) do
			if r.level == p.Level then
				DataService.Notify(player, "New role unlocked: " .. r.id .. "!", "good")
			end
		end
	end
end

function DataService.Reward(player, xp, coins, reason)
	if coins and coins ~= 0 then
		DataService.AddCoins(player, coins)
	end
	if xp and xp ~= 0 then
		DataService.AddXP(player, xp, reason)
	end
end

function DataService.Stat(player, name, delta)
	local p = profiles[player]
	if p then
		p.Stats[name] = (p.Stats[name] or 0) + (delta or 1)
		publish(player)
	end
end

-- first time meeting a creature: it goes in the journal
function DataService.Discover(player, creatureId)
	local p = profiles[player]
	if not p or p.Bestiary[creatureId] or not Lore.Creature(creatureId) then
		return
	end
	p.Bestiary[creatureId] = true
	publish(player)
	DataService.Notify(player, "Journal: " .. Lore.Creature(creatureId).name .. " added.", "info")
	DataService.AddXP(player, Config.Economy.XP_BESTIARY, "New journal entry")
	local count = 0
	for _ in pairs(p.Bestiary) do
		count = count + 1
	end
	if count >= #Lore.CREATURES then
		DataService.AwardBadge(player, "Bestiary")
	end
end

function DataService.FoundNote(player, id)
	local p = profiles[player]
	if not p or p.Notes[id] then
		return false
	end
	p.Notes[id] = true
	publish(player)
	DataService.Reward(player, Config.Economy.XP_NOTE, Config.Economy.COINS_NOTE, "Found a note")
	local count = 0
	for _ in pairs(p.Notes) do
		count = count + 1
	end
	if count >= #Lore.NOTES then
		DataService.AwardBadge(player, "AllNotes")
	end
	return true
end

function DataService.SetRole(player, role)
	local p = profiles[player]
	if not p then
		return false
	end
	for _, r in ipairs(Config.Roles) do
		if r.id == role and p.Level >= r.level then
			p.Role = role
			publish(player)
			return true
		end
	end
	return false
end

function DataService.Buy(player, id)
	local p = profiles[player]
	if not p then
		return
	end
	for _, c in ipairs(Config.Shop.COSMETICS) do
		if c.id == id then
			if p.Owned[id] then
				p.Light = id
				publish(player)
				return
			end
			if c.price < 0 then
				if player:GetAttribute("VIP") then
					p.Owned[id] = true
					p.Light = id
					publish(player)
				else
					DataService.Notify(player, "VIP only.", "warn")
				end
				return
			end
			if p.Coins >= c.price then
				p.Coins = p.Coins - c.price
				p.Owned[id] = true
				p.Light = id
				publish(player)
				DataService.Notify(player, "Bought: " .. c.name, "good")
			else
				DataService.Notify(player, "Not enough coins.", "warn")
			end
			return
		end
	end
end

---------------------------------------------------------------- daily reward
local function daily(player)
	local p = profiles[player]
	local today = math.floor(os.time() / 86400)
	if p.DailyDay == today then
		return
	end
	if p.DailyDay == today - 1 then
		p.DailyStreak = math.min(p.DailyStreak + 1, #Config.Economy.DAILY)
	else
		p.DailyStreak = 1
	end
	p.DailyDay = today
	local coins = Config.Economy.DAILY[p.DailyStreak]
	p.Coins = p.Coins + coins
	if p.DailyStreak == #Config.Economy.DAILY then
		p.ReviveTokens = p.ReviveTokens + 1
	end
	publish(player)
	task.delay(4, function()
		if player.Parent then
			DataService.Notify(player, ("Daily reward, day %d: +%d coins%s"):format(p.DailyStreak, coins, p.DailyStreak == #Config.Economy.DAILY and " and a free revive!" or ""), "good")
		end
	end)
end

function DataService.Init(remoteFolder)
	remotes = remoteFolder
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("StayvilleProfiles_v1")
	end)
	store = ok and ds or nil
	local function join(player)
		load(player)
		daily(player)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(join, p)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
	end)
	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do
			save(p)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(90)
			for _, p in ipairs(Players:GetPlayers()) do
				task.spawn(save, p)
			end
		end
	end)
	remotes.ChooseRole.OnServerEvent:Connect(function(player, role)
		if type(role) == "string" then
			if not DataService.SetRole(player, role) then
				DataService.Notify(player, "That role is still locked.", "warn")
			end
		end
	end)
	remotes.BuyCosmetic.OnServerEvent:Connect(function(player, id)
		if type(id) == "string" then
			DataService.Buy(player, id)
		end
	end)
end

return DataService
