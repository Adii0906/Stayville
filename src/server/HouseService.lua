-- STAYVILLE: doors (open / close / lock) and house tracking (who is inside which house).
--   E on a door : open or close
--   F on a door : lock or unlock. Only from inside, only while closed.
--   A locked door can't be opened from outside (it rattles). Opening it from inside unlocks it.
-- The monster uses the same functions (Open, Rattle, Knock), so everything players see is real.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Noise = require(script.Parent:WaitForChild("Noise"))

local HouseService = {}

local doors = {}        -- list of door records
local byPanel = {}      -- panel -> record
local houses = {}       -- houseName -> { name, interior = {parts}, doors = {records}, peeks = {parts} }
local remotes
local closeBlocker -- function(rec) -> true if something is standing in the doorway
local OPEN_ANGLE = math.rad(100)
local SWING_TIME = 0.45

local function playSound(parent, key, volume)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.8
	s.RollOffMaxDistance = 90
	s.Parent = parent
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(10, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end
HouseService.PlaySound = playSound

local function isAlive(player)
	return player:GetAttribute("Alive") == true
end

local function notify(player, text, kind)
	if remotes and player then
		remotes.Notify:FireClient(player, text, kind or "info")
	end
end

local function updatePrompts(rec)
	rec.usePrompt.ActionText = rec.open and "Close" or "Open"
	rec.lockPrompt.ActionText = rec.locked and "Unlock" or "Lock"
	rec.lockPrompt.Enabled = not rec.open
	rec.panel:SetAttribute("Open", rec.open)
	rec.panel:SetAttribute("Locked", rec.locked)
end

local function swing(rec, open)
	if rec.tween then
		rec.tween:Cancel()
	end
	local goal = open and rec.openCf or rec.closedCf
	rec.tween = TweenService:Create(rec.panel, TweenInfo.new(SWING_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal })
	rec.tween:Play()
end

---------------------------------------------------------------- public API
function HouseService.SetOpen(rec, open, who)
	if rec.open == open then
		return
	end
	rec.open = open
	if open then
		rec.locked = false
	end
	rec.lastChange = os.clock()
	rec.lastBy = who
	swing(rec, open)
	playSound(rec.panel, open and "DoorOpen" or "DoorClose", 0.9)
	if who ~= "monster" then
		Noise.Emit(rec.panel.Position, Config.NOISE.DOOR, "door")
	end
	updatePrompts(rec)
end

function HouseService.SetLocked(rec, locked)
	if rec.open then
		return false
	end
	rec.locked = locked
	playSound(rec.panel, "Lock", 0.7)
	updatePrompts(rec)
	return true
end

function HouseService.Rattle(rec)
	playSound(rec.panel, "Rattle", 1)
	Noise.Emit(rec.panel.Position, Config.NOISE.RATTLE, "rattle")
	-- a little shake on the panel so people inside see it
	task.spawn(function()
		for i = 1, 6 do
			if rec.open then
				break
			end
			local off = (i % 2 == 0) and 0.04 or -0.04
			rec.panel.CFrame = rec.closedCf * CFrame.Angles(0, off, 0)
			task.wait(0.05)
		end
		if not rec.open then
			rec.panel.CFrame = rec.closedCf
		end
	end)
end

function HouseService.Knock(rec)
	playSound(rec.panel, "Knock", 1)
	if remotes then
		remotes.Knock:FireAllClients(rec.house, rec.name, rec.panel.Position)
	end
end

function HouseService.GetHouse(name)
	return houses[name]
end

function HouseService.GetHouses()
	return houses
end

function HouseService.GetDoors()
	return doors
end

-- Players currently inside a house (alive only)
function HouseService.Occupants(houseName)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("House") == houseName and isAlive(p) then
			table.insert(list, p)
		end
	end
	return list
end

-- Is a world position inside any house? Returns the house name or nil.
function HouseService.HouseAt(pos)
	for name, h in pairs(houses) do
		for _, vol in ipairs(h.interior) do
			local lp = vol.CFrame:PointToObjectSpace(pos)
			local half = vol.Size / 2
			if math.abs(lp.X) <= half.X and math.abs(lp.Y) <= half.Y + 1 and math.abs(lp.Z) <= half.Z then
				return name
			end
		end
	end
	return nil
end

function HouseService.ResetAll()
	for _, c in ipairs(CollectionService:GetTagged("Curtain")) do
		HouseService.SetCurtain(c, false)
	end
	for _, rec in ipairs(doors) do
		rec.open = false
		rec.locked = false
		if rec.tween then
			rec.tween:Cancel()
		end
		rec.panel.CFrame = rec.closedCf
		updatePrompts(rec)
	end
end

---------------------------------------------------------------- setup
local function makePrompt(panel, key, action, holdTime)
	local pp = Instance.new("ProximityPrompt")
	pp.KeyboardKeyCode = key
	pp.ActionText = action
	pp.ObjectText = "Door"
	pp.HoldDuration = holdTime or 0
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Default
	pp.Parent = panel
	return pp
end

local function registerDoor(panel)
	local model = panel.Parent
	local hinge = model:FindFirstChild("Hinge")
	local outside = model:FindFirstChild("Outside")
	local inside = model:FindFirstChild("Inside")
	if not (hinge and outside and inside) then
		warn("[Stayville] door is missing Hinge/Outside/Inside: " .. panel:GetFullName())
		return
	end
	local closedCf = panel.CFrame
	local pivot = CFrame.new(hinge.Position) * (closedCf - closedCf.Position)
	local offset = pivot:Inverse() * closedCf
	-- swing inward: pick whichever rotation puts the panel closer to the Inside marker
	local candA = pivot * CFrame.Angles(0, OPEN_ANGLE, 0) * offset
	local candB = pivot * CFrame.Angles(0, -OPEN_ANGLE, 0) * offset
	local openCf = candA
	if (candB.Position - inside.Position).Magnitude < (candA.Position - inside.Position).Magnitude then
		openCf = candB
	end

	local houseName = panel:GetAttribute("House")
	local rec = {
		panel = panel, model = model, house = houseName, name = panel:GetAttribute("DoorName"),
		closedCf = closedCf, openCf = openCf, outside = outside, inside = inside,
		open = false, locked = false, lastUse = 0, lastChange = 0,
	}
	rec.usePrompt = makePrompt(panel, Enum.KeyCode.E, "Open")
	rec.usePrompt.ObjectText = houseName .. " - " .. rec.name .. " door"
	rec.lockPrompt = makePrompt(panel, Enum.KeyCode.F, "Lock", 0.35)
	rec.lockPrompt.ObjectText = "Lock"
	rec.lockPrompt.UIOffset = Vector2.new(0, 72)

	rec.usePrompt.Triggered:Connect(function(player)
		if not isAlive(player) then
			return
		end
		if os.clock() - rec.lastUse < 0.35 then
			return
		end
		rec.lastUse = os.clock()
		local inHouse = player:GetAttribute("House") == houseName
		if rec.open then
			if closeBlocker and closeBlocker(rec) then
				notify(player, "Something is holding the door open!", "danger")
				return
			end
			HouseService.SetOpen(rec, false, player)
		elseif rec.locked and not inHouse then
			HouseService.Rattle(rec)
			notify(player, "It's locked from the inside.", "warn")
		else
			HouseService.SetOpen(rec, true, player)
		end
	end)
	rec.lockPrompt.Triggered:Connect(function(player)
		if not isAlive(player) or rec.open then
			return
		end
		if player:GetAttribute("House") ~= houseName then
			notify(player, "You can only lock it from the inside.", "warn")
			HouseService.Rattle(rec)
			return
		end
		HouseService.SetLocked(rec, not rec.locked)
		notify(player, rec.locked and (rec.name .. " door locked.") or (rec.name .. " door unlocked."), rec.locked and "good" or "warn")
	end)

	updatePrompts(rec)
	table.insert(doors, rec)
	byPanel[panel] = rec
	houses[houseName] = houses[houseName] or { name = houseName, interior = {}, doors = {}, peeks = {} }
	table.insert(houses[houseName].doors, rec)
end

---------------------------------------------------------------- curtains
local function setCurtain(curtain, closed)
	curtain:SetAttribute("Closed", closed)
	curtain.Transparency = closed and 0 or 1
	curtain.CanQuery = closed -- closed curtains block the monsters' line of sight
end
HouseService.SetCurtain = setCurtain

local function registerCurtain(curtain)
	local pp = Instance.new("ProximityPrompt")
	pp.KeyboardKeyCode = Enum.KeyCode.Q
	pp.ActionText = "Close curtains"
	pp.ObjectText = "Window"
	pp.MaxActivationDistance = 7
	pp.RequiresLineOfSight = false
	pp.Parent = curtain
	pp.Triggered:Connect(function(player)
		if player:GetAttribute("House") ~= curtain:GetAttribute("House") then
			return
		end
		local closed = not curtain:GetAttribute("Closed")
		setCurtain(curtain, closed)
		pp.ActionText = closed and "Open curtains" or "Close curtains"
	end)
	curtain:GetAttributeChangedSignal("Closed"):Connect(function()
		pp.ActionText = curtain:GetAttribute("Closed") and "Open curtains" or "Close curtains"
	end)
end

function HouseService.Init(remoteFolder)
	remotes = remoteFolder
	for _, c in ipairs(CollectionService:GetTagged("Curtain")) do
		registerCurtain(c)
	end
	for _, vol in ipairs(CollectionService:GetTagged("HouseInterior")) do
		local name = vol:GetAttribute("House")
		houses[name] = houses[name] or { name = name, interior = {}, doors = {}, peeks = {} }
		table.insert(houses[name].interior, vol)
	end
	for _, panel in ipairs(CollectionService:GetTagged("Door")) do
		registerDoor(panel)
	end
	for _, peek in ipairs(CollectionService:GetTagged("PeekPoint")) do
		local h = houses[peek:GetAttribute("House")]
		if h then
			table.insert(h.peeks, peek)
		end
	end
	for name, h in pairs(houses) do
		h.center = h.interior[1] and h.interior[1].Position or Vector3.new()
	end

	-- house tracking loop: sets player attribute "House" ("" = outside)
	task.spawn(function()
		while true do
			for _, p in ipairs(Players:GetPlayers()) do
				local char = p.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local name = ""
				if hrp then
					name = HouseService.HouseAt(hrp.Position) or ""
				end
				if p:GetAttribute("House") ~= name then
					p:SetAttribute("House", name)
				end
			end
			task.wait(0.25)
		end
	end)

	local count = 0
	for _ in pairs(houses) do
		count = count + 1
	end
	print(("[Stayville] HouseService ready: %d buildings, %d doors"):format(count, #doors))
end

function HouseService.SetCloseBlocker(fn)
	closeBlocker = fn
end

function HouseService.RecordFor(panel)
	return byPanel[panel]
end

return HouseService
