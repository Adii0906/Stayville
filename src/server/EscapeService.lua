-- STAYVILLE: the way out. An old truck sits behind the gas station with its hood up.
-- Four parts are hidden around town and the woods (a different set of places every round, at
-- least two of them out in the forest). Carry each one back and install it (Mechanics are
-- faster). With all four in, hold the ignition: it's loud, and everything hears it.
-- Everyone near the truck when it starts escapes.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local E = Config.Escape
local Layout = require(script.Parent:WaitForChild("Layout"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local Noise = require(script.Parent:WaitForChild("Noise"))

local EscapeService = {}
local DataService, HouseService, remotes, gameState
local truck, engine, installPrompt, startPrompt
local installed = {}
local folder
local onEscape

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- the truck
local TRUCK_CF = CFrame.lookAt(Layout.GAS + Vector3.new(17, 0, -4), Layout.GAS + Vector3.new(17, 0, 10))

local function buildTruck(world)
	local m = Kit.model(world, "OldTruck")
	local cf = TRUCK_CF
	local rust = rgb(120, 80, 60)
	local paint = rgb(90, 110, 100)
	local function b(name, size, off, color, mat, extra)
		return Kit.box(m, name, size, cf * off, color, mat or Enum.Material.CorrodedMetal, extra)
	end
	b("Chassis", Vector3.new(7, 1.2, 17), CFrame.new(0, 1.6, 0), rgb(50, 46, 44))
	b("Cab", Vector3.new(7, 4.4, 6), CFrame.new(0, 4.4, -1), paint)
	b("CabGlass", Vector3.new(6.2, 2, 0.15), CFrame.new(0, 5.4, -4.05), rgb(40, 50, 56), Enum.Material.Glass, { Transparency = 0.4 })
	b("Hood", Vector3.new(7, 1.6, 5), CFrame.new(0, 3.2, -6.5), paint)
	-- hood propped open
	b("HoodLid", Vector3.new(6.6, 0.25, 4.8), CFrame.new(0, 6, -6.2) * CFrame.Angles(math.rad(55), 0, 0), paint)
	b("BedFloor", Vector3.new(7, 0.6, 7), CFrame.new(0, 2.5, 5.2), rust)
	for _, s in ipairs({ -1, 1 }) do
		b("BedSide", Vector3.new(0.3, 2, 7), CFrame.new(s * 3.35, 3.6, 5.2), rust)
	end
	b("Tailgate", Vector3.new(7, 2, 0.3), CFrame.new(0, 3.6, 8.7), rust)
	for _, x in ipairs({ -3.4, 3.4 }) do
		for _, z in ipairs({ -6, 5 }) do
			Kit.cylinder(m, "Wheel", 1.3, 3, cf * CFrame.new(x, 1.5, z) * CFrame.Angles(0, 0, math.rad(90)), rgb(25, 25, 25), Enum.Material.SmoothPlastic)
		end
	end
	engine = b("Engine", Vector3.new(4, 1.4, 3), CFrame.new(0, 4.1, -6.5), rgb(60, 60, 62), Enum.Material.Metal)
	-- four empty sockets that fill up as parts go in
	for i, name in ipairs(E.PARTS) do
		local slot = b("Slot_" .. name, Vector3.new(0.8, 0.5, 0.8), CFrame.new(-1.5 + (i - 1), 5, -6.5), rgb(30, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false })
		slot:SetAttribute("PartName", name)
	end
	local sign = Kit.box(m, "Note", Vector3.new(2, 1.4, 0.1), cf * CFrame.new(0, 5.4, -4.15), rgb(240, 236, 220), Enum.Material.SmoothPlastic, { CanCollide = false })
	Kit.sign(sign, "NEEDS PARTS", rgb(120, 30, 30), Enum.Font.SpecialElite)
	sign:SetAttribute("ExamineText", "Scrawled on the note: battery, fuel, fuse box, spark plugs. 'Then drive. Don't stop for the sign.'")
	CollectionService:AddTag(sign, "Examine")
	return m
end

local function countInstalled()
	local n = 0
	for _ in pairs(installed) do
		n = n + 1
	end
	return n
end

local function refresh()
	local n = countInstalled()
	gameState:SetAttribute("PartsInstalled", n)
	gameState:SetAttribute("PartsTotal", #E.PARTS)
	if truck then
		for _, name in ipairs(E.PARTS) do
			local slot = truck:FindFirstChild("Slot_" .. name)
			if slot then
				slot.Color = installed[name] and rgb(240, 190, 80) or rgb(30, 30, 30)
				slot.Material = installed[name] and Enum.Material.Neon or Enum.Material.SmoothPlastic
			end
		end
	end
	if startPrompt then
		startPrompt.Enabled = n >= #E.PARTS
	end
end

local function carriedPart(player)
	for _, holder in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("EscapePart") then
					return t
				end
			end
		end
	end
	return nil
end

---------------------------------------------------------------- parts lying around
local function makePartTool(name)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = "Take it to the old truck behind the gas station"
	tool.CanBeDropped = false
	tool:SetAttribute("EscapePart", true)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = Vector3.new(1, 1, 1)
	h.Color = rgb(240, 190, 80)
	h.Material = Enum.Material.Metal
	h.CanCollide = false
	h.Massless = true
	h.Parent = tool
	return tool
end

local function spawnPart(name, pos)
	local p = Instance.new("Part")
	p.Name = "TruckPart"
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(1.6, 1.6, 1.6)
	p.Material = Enum.Material.Neon
	p.Color = rgb(240, 190, 80)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	p:SetAttribute("PartName", name)
	p.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 200, 90)
	light.Range = 10
	light.Brightness = 1
	light.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 26)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.MaxDistance = 70
	bb.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = name
	t.TextScaled = true
	t.Font = Enum.Font.SpecialElite
	t.TextColor3 = rgb(255, 210, 120)
	t.TextStrokeTransparency = 0.4
	t.Parent = bb
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Take " .. name
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.HoldDuration = 0.5
	pp.Parent = p
	pp.Triggered:Connect(function(player)
		if player:GetAttribute("Alive") ~= true or not p.Parent then
			return
		end
		if carriedPart(player) then
			remotes.Notify:FireClient(player, "You can only carry one truck part at a time.", "warn")
			return
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			makePartTool(name).Parent = backpack
			p:Destroy()
			DataService.Reward(player, Config.Economy.XP_PART, Config.Economy.COINS_PART, "Found a truck part")
			remotes.Notify:FireAllClients(player.DisplayName .. " found the " .. name:lower() .. ".", "good")
			Noise.Emit(pos, 25, "part")
		end
	end)
	CollectionService:AddTag(p, "TruckPart")
end

-- every round the parts are hidden in a different set of places
local function candidates()
	local S = Layout.SPOTS
	local function ground(v, dx, dz)
		local x, z = v.X + (dx or 0), v.Z + (dz or 0)
		return Vector3.new(x, TerrainGen.height(x, z), z)
	end
	local forest = {
		ground(S.Campsite, 4, 6), ground(S.Well, 5, 0), ground(S.RadioTower, 12, 8), ground(S.Graveyard, 0, 34),
		Vector3.new(4, 0.5, 300),
	}
	local town = {}
	for name, h in pairs(HouseService.GetHouses()) do
		local vol = h.interior[#h.interior]
		if vol then
			table.insert(town, vol.Position - Vector3.new(0, vol.Size.Y / 2 - 0.5, 0) + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
		end
	end
	table.insert(town, Layout.PARK.gazebo + Vector3.new(0, 1.3, 0))
	table.insert(town, Layout.PARK.memorial + Vector3.new(4, 0, 4))
	return forest, town
end

local function shuffle(t)
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

function EscapeService.ResetRound()
	installed = {}
	for _, p in ipairs(CollectionService:GetTagged("TruckPart")) do
		p:Destroy()
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		local t = carriedPart(pl)
		while t do
			t:Destroy()
			t = carriedPart(pl)
		end
	end
	local forest, town = candidates()
	shuffle(forest)
	shuffle(town)
	local places = { forest[1], forest[2], town[1], town[2] }
	for i, name in ipairs(shuffle({ table.unpack(E.PARTS) })) do
		spawnPart(name, places[i])
	end
	refresh()
end

-- a player died carrying a part: it falls where they stood
function EscapeService.DropParts(player)
	local t = carriedPart(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	while t do
		local name = t.Name
		t:Destroy()
		if hrp then
			spawnPart(name, hrp.Position - Vector3.new(0, 2.5, 0))
		end
		t = carriedPart(player)
	end
end

function EscapeService.Installed()
	return countInstalled()
end

function EscapeService.Init(deps)
	DataService = deps.DataService
	HouseService = deps.HouseService
	remotes = deps.Remotes
	gameState = deps.GameState
	onEscape = deps.OnEscape
	folder = Instance.new("Folder")
	folder.Name = "TruckParts"
	folder.Parent = workspace
	truck = buildTruck(workspace:FindFirstChild("World") or workspace)

	installPrompt = Instance.new("ProximityPrompt")
	installPrompt.ActionText = "Install part"
	installPrompt.ObjectText = "Old truck"
	installPrompt.HoldDuration = E.INSTALL_TIME
	installPrompt.MaxActivationDistance = 9
	installPrompt.RequiresLineOfSight = false
	installPrompt.Parent = engine
	installPrompt:SetAttribute("MechanicHold", 1.5) -- the Mechanic's client shortens the hold (Menu.client)
	installPrompt.Triggered:Connect(function(player)
		local t = carriedPart(player)
		if not t then
			remotes.Notify:FireClient(player, "You need a part. " .. (#E.PARTS - countInstalled()) .. " still missing.", "info")
			return
		end
		installed[t.Name] = true
		remotes.Notify:FireAllClients(t.Name .. " installed (" .. countInstalled() .. "/" .. #E.PARTS .. ").", "good")
		t:Destroy()
		refresh()
		Noise.Emit(engine.Position, 35, "install")
	end)

	startPrompt = Instance.new("ProximityPrompt")
	startPrompt.ActionText = "Start the truck"
	startPrompt.ObjectText = "Everyone nearby escapes"
	startPrompt.KeyboardKeyCode = Enum.KeyCode.F
	startPrompt.HoldDuration = E.START_TIME
	startPrompt.MaxActivationDistance = 10
	startPrompt.RequiresLineOfSight = false
	startPrompt.Enabled = false
	startPrompt.UIOffset = Vector2.new(0, 72)
	startPrompt.Parent = engine
	startPrompt.PromptButtonHoldBegan:Connect(function()
		-- cranking the engine is loud
		Noise.Emit(engine.Position, 160, "engine")
		remotes.Fx:FireAllClients("truckCrank", engine.Position)
	end)
	startPrompt.Triggered:Connect(function(player)
		if countInstalled() < #E.PARTS or player:GetAttribute("Alive") ~= true then
			return
		end
		local riders = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if p:GetAttribute("Alive") and hrp and (hrp.Position - engine.Position).Magnitude < E.RADIUS then
				table.insert(riders, p)
			end
		end
		startPrompt.Enabled = false
		if onEscape then
			task.spawn(onEscape, riders)
		end
	end)
	refresh()
end

return EscapeService
