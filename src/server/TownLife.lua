-- STAYVILLE: the things that make the town feel alive (and wrong).
--   The road home : walk or drive far enough out and you end up walking back INTO town.
--   Wind chimes   : every porch has chimes. They ring when something is close to that house.
--   Daily events  : from day 2, each day brings one: a supply crate, the diner radio,
--                   a blackout night (double XP) or a thick fog.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local Layout = require(script.Parent:WaitForChild("Layout"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))
local Kit = require(script.Parent:WaitForChild("BuildKit"))

local TownLife = {}
local deps, remotes, gameState
local lastEvent = nil

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function hrpOf(p)
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function ground(x, z)
	return math.max(TerrainGen.height(x, z), 0)
end

---------------------------------------------------------------- the road that brings you back
local ROAD_LOOP_Z = 395            -- past here on Route 9, you're "leaving"
local EDGE = Layout.BOUNDARY - 30   -- past here anywhere else, the woods turn you around
local cooldown = {}

local LINES = {
	road = { "The road curves... and there's the town again.", "You walked straight. You're sure you walked straight.", "WELCOME BACK, says the sign." },
	woods = { "The trees thin out... and you're walking into town from the other side.", "You never turned around. Did you?", "The forest doesn't end. It just brings you back." },
}

local function loopBack(player, hrp, kind)
	cooldown[player] = os.clock() + 4
	remotes.Fx:FireClient(player, "loopback", LINES[kind][math.random(1, #LINES[kind])])
	task.delay(0.45, function()
		if not hrp.Parent or player:GetAttribute("Alive") ~= true then
			return
		end
		local target, look
		if kind == "road" then
			target = Vector3.new(hrp.Position.X * 0.3, 3.5, 232)
			look = Vector3.new(target.X, 3.5, 150)
		else
			local c = Layout.CENTER
			local away = Vector3.new(hrp.Position.X - c.X, 0, hrp.Position.Z - c.Z)
			if away.Magnitude < 1 then
				away = Vector3.new(1, 0, 0)
			end
			local p = c - away.Unit * (Layout.BOUNDARY - 90) -- the opposite side of the map
			target = Vector3.new(p.X, ground(p.X, p.Z) + 4, p.Z)
			look = Vector3.new(c.X, target.Y, c.Z)
		end
		hrp.AssemblyLinearVelocity = Vector3.new()
		hrp.CFrame = CFrame.lookAt(target, look)
		if deps.DataService then
			deps.DataService.Stat(player, "Loops")
		end
	end)
end

local function checkLoops()
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = hrpOf(p)
		if hrp and p:GetAttribute("Alive") == true and (cooldown[p] or 0) < os.clock() and not hrp.Anchored then
			local pos = hrp.Position
			local r = Vector3.new(pos.X - Layout.CENTER.X, 0, pos.Z - Layout.CENTER.Z).Magnitude
			if pos.Z > ROAD_LOOP_Z and math.abs(pos.X) < 40 then
				loopBack(p, hrp, "road")
			elseif r > EDGE then
				loopBack(p, hrp, "woods")
			end
		end
	end
end

---------------------------------------------------------------- porch wind chimes
local chimes = {} -- { pos, house, nextRing }

local function buildChimes()
	local HS = deps.HouseService
	for name, h in pairs(HS.GetHouses()) do
		local door = h.doors and h.doors[1]
		if door and door.outside then
			local base = door.outside.Position + Vector3.new(0, 6.6, 0)
			local m = Kit.model(workspace, "WindChime")
			Kit.box(m, "ChimeTop", Vector3.new(1.4, 0.15, 1.4), CFrame.new(base), rgb(120, 92, 64), Enum.Material.Wood, { CanCollide = false, CanQuery = false })
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2
				local len = 1.2 + i * 0.25
				local tube = Kit.cylinder(m, "ChimeTube", len, 0.14, CFrame.new(base + Vector3.new(math.cos(a) * 0.45, -0.2 - len / 2, math.sin(a) * 0.45)), rgb(186, 182, 170), Enum.Material.Metal, { CanCollide = false, CanQuery = false })
				CollectionService:AddTag(tube, "Swing")
			end
			table.insert(chimes, { pos = base, house = name, nextRing = 0 })
		end
	end
end

local function checkChimes()
	local phase = gameState:GetAttribute("Phase")
	if phase ~= "Night" and phase ~= "Dusk" then
		return
	end
	local creatures = {}
	for _, m in ipairs(CollectionService:GetTagged("Creature")) do
		if m.Parent and m:GetAttribute("Dangerous") then
			local ok, pivot = pcall(function()
				return m:GetPivot().Position
			end)
			if ok and pivot.Y > -100 then
				table.insert(creatures, pivot)
			end
		end
	end
	for _, c in ipairs(chimes) do
		if os.clock() > c.nextRing then
			for _, pos in ipairs(creatures) do
				if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(c.pos.X, 0, c.pos.Z)).Magnitude < 28 then
					c.nextRing = os.clock() + 9
					remotes.Fx:FireAllClients("chime", c.pos, c.house)
					break
				end
			end
		end
	end
end

---------------------------------------------------------------- daily events
local function landmark(pos)
	local best, bd = "somewhere in town", math.huge
	local function try(name, p)
		local d = (Vector3.new(p.X, 0, p.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
		if d < bd then
			best, bd = name, d
		end
	end
	local names = { Campsite = "the old campsite", Well = "the well in the woods", RadioTower = "the radio tower", Graveyard = "the car graveyard" }
	for k, p in pairs(Layout.SPOTS) do
		try(names[k] or k, p)
	end
	try("the gazebo", Layout.PARK.gazebo)
	try("the memorial", Layout.PARK.memorial)
	try("the playground", Layout.PARK.playground)
	try("the gas station", Layout.GAS)
	for name, h in pairs(deps.HouseService.GetHouses()) do
		if h.center then
			try("the " .. name, h.center)
		end
	end
	try("the end of the old road", Vector3.new(4, 0, 300))
	return best
end

local EVENTS = {}

EVENTS.Supply = function()
	local nodes = CollectionService:GetTagged("WanderNode")
	local spot = (#nodes > 0) and nodes[math.random(1, #nodes)].Position or Layout.PARK.plaza
	local g = ground(spot.X, spot.Z)
	local crate = Kit.box(workspace, "SupplyCrate", Vector3.new(3.4, 2.6, 3.4), CFrame.new(spot.X, g + 1.3, spot.Z) * CFrame.Angles(0, math.random() * 3, 0), rgb(120, 96, 60), Enum.Material.WoodPlanks, { Tags = { "EventProp" } })
	local flare = Kit.box(workspace, "Flare", Vector3.new(0.4, 0.4, 0.4), crate.CFrame * CFrame.new(0, 1.6, 0), rgb(255, 60, 40), Enum.Material.Neon, { CanCollide = false, Tags = { "EventProp" } })
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 70, 50)
	l.Range = 26
	l.Brightness = 3
	l.Parent = flare
	local fire = Instance.new("Smoke")
	fire.Color = rgb(255, 120, 100)
	fire.Opacity = 0.15
	fire.RiseVelocity = 6
	fire.Size = 2
	fire.Parent = flare
	if deps.ItemService and deps.ItemService.SpawnPickup then
		for _, item in ipairs({ "Battery", "Charm", "Boards", "Flashlight" }) do
			pcall(deps.ItemService.SpawnPickup, item, crate.Position + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
		end
	end
	return "SUPPLY CRATE", "Something dropped a crate near " .. landmark(spot) .. ". Look for the red flare."
end

EVENTS.Radio = function()
	local parts = CollectionService:GetTagged("TruckPart")
	local hint
	if #parts > 0 then
		local p = parts[math.random(1, #parts)]
		if p:IsA("BasePart") then
			hint = "\"...left the " .. (p:GetAttribute("PartName") or "part") .. " near " .. landmark(p.Position) .. "... don't go after dark...\""
		end
	end
	hint = hint or "\"...if you can hear this... don't let them in. Whatever they sound like...\""
	task.delay(4, function()
		remotes.Notify:FireAllClients("The diner radio, between the static: " .. hint, "examine")
		remotes.Fx:FireAllClients("radio")
	end)
	return "THE RADIO", "The radio in the diner is playing a voice. Go and listen."
end

EVENTS.Blackout = function()
	gameState:SetAttribute("Blackout", true)
	return "BLACKOUT", "The power's going out tonight. No streetlights. Survive it for double XP."
end

EVENTS.Fog = function()
	gameState:SetAttribute("Event", "Fog")
	return "THE FOG", "A thick fog rolled in off the creek. Stay close to each other."
end

local ORDER = { "Supply", "Radio", "Blackout", "Fog" }

function TownLife.ClearEvent()
	gameState:SetAttribute("Event", "")
	gameState:SetAttribute("Blackout", false)
	for _, p in ipairs(CollectionService:GetTagged("EventProp")) do
		p:Destroy()
	end
end

-- call at the start of each day; returns title, subtitle (or nil on day 1)
function TownLife.NewDay(day)
	TownLife.ClearEvent()
	if day < 2 then
		return nil
	end
	local options = {}
	for _, e in ipairs(ORDER) do
		if e ~= lastEvent then
			table.insert(options, e)
		end
	end
	local pick = options[math.random(1, #options)]
	lastEvent = pick
	gameState:SetAttribute("Event", pick)
	local ok, title, sub = pcall(EVENTS[pick])
	if not ok then
		warn("[Stayville] event " .. pick .. " error: " .. tostring(title))
		return nil
	end
	return title, sub
end

function TownLife.XPMult()
	return gameState:GetAttribute("Blackout") and 2 or 1
end

function TownLife.ResetRound()
	lastEvent = nil
	TownLife.ClearEvent()
end

function TownLife.Init(d)
	deps = d
	remotes = d.Remotes
	gameState = d.GameState
	gameState:SetAttribute("Event", "")
	gameState:SetAttribute("Blackout", false)
	pcall(buildChimes)
	Players.PlayerRemoving:Connect(function(p)
		cooldown[p] = nil
	end)
	task.spawn(function()
		while true do
			pcall(checkLoops)
			pcall(checkChimes)
			task.wait(0.3)
		end
	end)
end

return TownLife
