-- STAYVILLE: the opening drive.
-- The server builds a separate forest road far outside the map (hidden in fog) with a car, signs,
-- a figure in the trees, a wreck that looks exactly like your car, and a tree waiting to fall.
-- Every client plays the same cinematic in sync with the server clock (Intro.client).
-- Meanwhile the players' characters wait, frozen, next to the same car parked on Route 9 in town:
-- when the cinematic ends, that's where they "get out".
-- Skipping is allowed once you've seen it (remembered in a DataStore when available).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local IntroPath = require(Shared:WaitForChild("IntroPath"))
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local Props = require(script.Parent:WaitForChild("Props"))
local Flora = require(script.Parent:WaitForChild("Flora"))
local WatcherService = require(script.Parent:WaitForChild("WatcherService"))

local IntroService = {}
local I = Config.INTRO

local remotes, gameState
local store
local seenMemory = {}
local frozen = {}

local CAR_COLOR = Color3.fromRGB(74, 96, 118)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- the car (used on the intro road and parked in town)
function IntroService.BuildCar(parent, cf, parked)
	local m = Instance.new("Model")
	m.Name = parked and "YourCar" or "IntroCar"
	local root = Kit.box(m, "Root", Vector3.new(1, 1, 1), cf * CFrame.new(0, 0.5, 0), rgb(0, 0, 0), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	-- everything except the wheels rides LIFT studs higher, so the car sits ON its wheels
	local LIFT = 0.9
	local function b(name, size, off, color, mat, extra)
		return Kit.box(m, name, size, cf * CFrame.new(0, LIFT, 0) * off, color, mat or Enum.Material.Metal, extra)
	end
	local glass = rgb(40, 54, 62)
	b("Body", Vector3.new(7, 2.3, 16), CFrame.new(0, 2.05, 0), CAR_COLOR)
	b("Hood", Vector3.new(6.8, 0.5, 4.4), CFrame.new(0, 3.35, -5.6), CAR_COLOR)
	b("Roof", Vector3.new(6.6, 0.4, 9.6), CFrame.new(0, 6.3, 1.6), CAR_COLOR)
	b("Trim", Vector3.new(7.1, 0.25, 16.1), CFrame.new(0, 2.6, 0), rgb(170, 160, 140), Enum.Material.Wood, { CanCollide = false })
	for _, x in ipairs({ -3.2, 3.2 }) do
		for _, z in ipairs({ -3.2, 1.6, 6.2 }) do
			b("Pillar", Vector3.new(0.3, 3, 0.3), CFrame.new(x, 4.75, z), CAR_COLOR)
		end
		b("SideGlass", Vector3.new(0.1, 2.7, 9.2), CFrame.new(x, 4.75, 1.5), glass, Enum.Material.Glass, { Transparency = 0.55, CanCollide = false })
	end
	b("Windshield", Vector3.new(6.2, 3.2, 0.15), CFrame.new(0, 4.75, -3.5) * CFrame.Angles(math.rad(-25), 0, 0), glass, Enum.Material.Glass, { Transparency = 0.75, CanCollide = false })
	b("RearGlass", Vector3.new(6.2, 2.8, 0.15), CFrame.new(0, 4.75, 6.35), glass, Enum.Material.Glass, { Transparency = 0.5, CanCollide = false })
	b("Bumper", Vector3.new(7.2, 0.7, 0.6), CFrame.new(0, 1.2, -8.1), rgb(180, 180, 185))
	b("Bumper", Vector3.new(7.2, 0.7, 0.6), CFrame.new(0, 1.2, 8.1), rgb(180, 180, 185))
	for _, x in ipairs({ -2.6, 2.6 }) do
		local hl = b("Headlight", Vector3.new(1.2, 0.7, 0.2), CFrame.new(x, 2.3, -8.05), rgb(255, 246, 220), Enum.Material.Neon, { CanCollide = false })
		if not parked then
			local beam = Instance.new("SpotLight")
			beam.Face = Enum.NormalId.Front
			beam.Range = 60
			beam.Angle = 50
			beam.Brightness = 3
			beam.Color = rgb(255, 240, 210)
			beam.Shadows = true
			beam.Parent = hl
		end
		b("Taillight", Vector3.new(1, 0.6, 0.2), CFrame.new(x, 2.4, 8.05), rgb(200, 30, 30), Enum.Material.Neon, { CanCollide = false })
	end
	-- wheels: radius 1.5, bottom exactly on the road, sticking out past the body so you can see them
	for _, x in ipairs({ -3.55, 3.55 }) do
		for _, z in ipairs({ -5, 5 }) do
			Kit.cylinder(m, "Wheel", 1.1, 3, cf * CFrame.new(x, 1.5, z) * CFrame.Angles(0, 0, math.rad(90)), rgb(22, 22, 22), Enum.Material.SmoothPlastic)
			Kit.cylinder(m, "Hubcap", 0.12, 1.5, cf * CFrame.new(x + (x > 0 and 0.56 or -0.56), 1.5, z) * CFrame.Angles(0, 0, math.rad(90)), rgb(190, 190, 195), Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- underside, so you never see through the gap
	b("Chassis", Vector3.new(6.2, 0.4, 13), CFrame.new(0, 0.85 - LIFT + 0.6, 0), rgb(30, 30, 32), Enum.Material.Metal, { CanCollide = false })
	-- interior
	b("Dashboard", Vector3.new(6.4, 1.1, 1.4), CFrame.new(0, 3.9, -2.7), rgb(40, 36, 34), Enum.Material.SmoothPlastic, { CanCollide = false })
	b("RadioGlow", Vector3.new(1, 0.35, 0.1), CFrame.new(0.4, 4.1, -2.0), rgb(255, 170, 80), Enum.Material.Neon, { CanCollide = false })
	Kit.cylinder(m, "SteeringWheel", 0.2, 1.6, cf * CFrame.new(-1.5, 4.3 + LIFT, -1.8) * CFrame.Angles(math.rad(-60), 0, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-90)), rgb(30, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false })
	for _, x in ipairs({ -1.5, 1.5 }) do
		b("FrontSeat", Vector3.new(2.4, 1, 2.4), CFrame.new(x, 2.9, -0.4), rgb(110, 84, 64), Enum.Material.Fabric, { CanCollide = false })
		b("SeatBack", Vector3.new(2.4, 2.6, 0.5), CFrame.new(x, 4.4, 0.9), rgb(110, 84, 64), Enum.Material.Fabric, { CanCollide = false })
	end
	b("RearSeat", Vector3.new(6, 1, 2.4), CFrame.new(0, 2.9, 3.2), rgb(110, 84, 64), Enum.Material.Fabric, { CanCollide = false })
	b("RearSeatBack", Vector3.new(6, 2.6, 0.5), CFrame.new(0, 4.4, 4.5), rgb(110, 84, 64), Enum.Material.Fabric, { CanCollide = false })
	b("Luggage", Vector3.new(5, 1.6, 2.2), CFrame.new(0, 3.8, 6.4), rgb(120, 76, 54), Enum.Material.Fabric, { CanCollide = false })
	if not parked then
		-- the friends riding along (silhouettes; the camera sits in the driver's seat)
		for _, s in ipairs({ { 1.5, -0.2 }, { -1.4, 3.3 }, { 1.4, 3.3 } }) do
			b("PassengerBody", Vector3.new(1.6, 1.8, 1), CFrame.new(s[1], 4.1, s[2]), rgb(50, 50, 60), Enum.Material.Fabric, { CanCollide = false })
			local head = b("PassengerHead", Vector3.new(1, 1.15, 1), CFrame.new(s[1], 5.45, s[2]), rgb(200, 160, 130), Enum.Material.SmoothPlastic, { CanCollide = false })
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = head
		end
	else
		-- doors left open: everyone got out in a hurry
		for _, s in ipairs({ -1, 1 }) do
			b("OpenDoor", Vector3.new(0.3, 2.6, 3.4), CFrame.new(s * 3.6, 3.2, -1.4) * CFrame.Angles(0, s * math.rad(-55), 0) * CFrame.new(0, 0, 1.4), CAR_COLOR)
		end
	end
	m.PrimaryPart = root
	m.Parent = parent
	return m
end

---------------------------------------------------------------- the road outside town
local function welcome(folder, f, side, text, facingBack)
	local pos = IntroPath.CFrameAt(f, side, 0).Position
	local _, dir = IntroPath.At(f)
	local cf = CFrame.lookAt(pos, pos - dir) -- face oncoming traffic
	for _, s in ipairs({ -6, 6 }) do
		Kit.box(folder, "SignPost", Vector3.new(0.8, 9, 0.8), cf * CFrame.new(s, 4.5, 0), rgb(96, 76, 58), Enum.Material.Wood)
	end
	local board = Kit.box(folder, "WelcomeSign", Vector3.new(15, 5, 0.6), cf * CFrame.new(0, 7, 0), rgb(222, 214, 190), Enum.Material.Wood)
	Kit.sign(board, text, rgb(60, 50, 40), Enum.Font.Fondamento)
	local sub = Kit.box(folder, "WelcomeSub", Vector3.new(15, 1.4, 0.2), cf * CFrame.new(0, 4.6, -0.35), rgb(222, 214, 190), Enum.Material.Wood, { Transparency = 1, CanCollide = false })
	Kit.sign(sub, "Population: you", rgb(110, 40, 40), Enum.Font.Fondamento)
	return board
end

local function buildRoad(world)
	local folder = Kit.folder(world, "IntroRoad")
	local T = workspace.Terrain
	local len = IntroPath.Length()
	local rng = Random.new(31337)
	-- ground: a long strip of grass terrain under the road with rolling banks
	local steps = math.floor(len / 40)
	for i = 0, steps do
		local f = i / steps
		local cf = IntroPath.CFrameAt(f, 0, 0)
		T:FillBlock(cf * CFrame.new(0, -6, 0), Vector3.new(240, 12, 52), Enum.Material.Grass)
		T:FillBlock(cf * CFrame.new(0, -0.6, 0), Vector3.new(26, 1.4, 50), Enum.Material.Ground)
		for _, s in ipairs({ -1, 1 }) do
			if rng:NextNumber() < 0.7 then
				T:FillBall((cf * CFrame.new(s * rng:NextNumber(55, 110), -rng:NextNumber(8, 16), 0)).Position, rng:NextNumber(18, 30), Enum.Material.LeafyGrass)
			end
		end
	end
	-- the road itself: older and more broken the further you go
	local segs = math.floor(len / 20)
	for i = 0, segs - 1 do
		local f0, f1 = i / segs, (i + 1) / segs
		local a = IntroPath.At(f0)
		local b = IntroPath.At(f1)
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(Vector3.new(mid.X, 0.15, mid.Z), Vector3.new(b.X, 0.15, b.Z))
		local old = f0 > 0.5
		Kit.box(folder, "Road", Vector3.new(16, 0.3, (b - a).Magnitude + 0.3), cf, old and rgb(72, 70, 66) or rgb(58, 58, 60), Enum.Material.Asphalt)
		if i % 2 == 0 then
			Kit.box(folder, "Line", Vector3.new(0.4, 0.05, (b - a).Magnitude * 0.5), cf * CFrame.new(0, 0.17, 0), rgb(200, 180, 90), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = old and 0.5 or 0.1 })
		end
		if old and rng:NextNumber() < 0.4 then
			Kit.box(folder, "Crack", Vector3.new(0.3, 0.06, rng:NextNumber(4, 9)), cf * CFrame.new(rng:NextNumber(-5, 5), 0.17, 0) * CFrame.Angles(0, rng:NextNumber(-0.8, 0.8), 0), rgb(28, 28, 28), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
	-- trees on both sides, getting closer to the road as you go
	local trees = Kit.folder(folder, "Trees")
	local kinds = { "spruce", "spruce", "spruce", "birch", "oak", "snag" }
	for d = 8, len - 8, 15 do
		local f = d / len
		for _, s in ipairs({ -1, 1 }) do
			for row = 1, 3 do
				local closeness = 1 - f * 0.35
				local off = s * (13 + (row - 1) * 16 * closeness + rng:NextNumber(0, 8))
				local p = IntroPath.CFrameAt(f, off, 0).Position + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
				if not (math.abs(f - I.TREE) < 0.02 and s == 1 and row == 1) then
					Flora.PlaceAt(trees, kinds[rng:NextInteger(1, #kinds)], p.X, 0, p.Z, rng:NextNumber(0.85, 1.25))
				end
			end
		end
	end
	-- mileage sign
	local ms = IntroPath.CFrameAt(I.SIGN_MILES, 11, 0)
	local _, dir = IntroPath.At(I.SIGN_MILES)
	local mcf = CFrame.lookAt(ms.Position, ms.Position - dir)
	Kit.box(folder, "SignPole", Vector3.new(0.4, 7, 0.4), mcf * CFrame.new(0, 3.5, 0), rgb(150, 150, 154), Enum.Material.Metal)
	local miles = Kit.box(folder, "MileSign", Vector3.new(7, 3, 0.2), mcf * CFrame.new(0, 7.2, 0), rgb(30, 100, 60), Enum.Material.SmoothPlastic)
	Kit.sign(miles, "STAYVILLE  3", rgb(240, 240, 240), Enum.Font.GothamBold)
	-- the figure in the trees
	local fcf = IntroPath.CFrameAt(I.FIGURE, -26, 0)
	local figure = WatcherService.BuildBody(folder, CFrame.lookAt(fcf.Position, IntroPath.CFrameAt(I.FIGURE, 0, 0).Position))
	figure.Name = "IntroFigure"
	-- the signs that repeat
	welcome(folder, I.WELCOME_1, 12, "WELCOME TO STAYVILLE")
	welcome(folder, I.WELCOME_2, 12, "WELCOME TO STAYVILLE")
	welcome(folder, I.WELCOME_BACK, 12, "WELCOME BACK")
	-- a wreck on the shoulder: same model and colour as your car
	IntroService.BuildCar(folder, IntroPath.CFrameAt(I.WRECK, -13, 0.1) * CFrame.Angles(0, math.rad(12), math.rad(4)), true).Name = "Wreck"
	-- the tree that falls (the client animates it)
	local tcf = IntroPath.CFrameAt(I.TREE, 12, 0)
	local fall = Kit.model(folder, "FallingTree")
	local base = Kit.box(fall, "Base", Vector3.new(1, 1, 1), tcf, rgb(0, 0, 0), nil, { Transparency = 1, CanCollide = false })
	Kit.cylinder(fall, "Trunk", 38, 2.6, tcf * CFrame.new(0, 19, 0), rgb(70, 56, 44), Enum.Material.Wood)
	for i = 1, 5 do
		local tier = Kit.box(fall, "Needles", Vector3.new(14 - i * 2, 4, 14 - i * 2), tcf * CFrame.new(0, 16 + i * 4, 0) * CFrame.Angles(0, i * 0.5, 0), rgb(38, 62, 44), Enum.Material.LeafyGrass, { CanCollide = false })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = tier
	end
	fall.PrimaryPart = base
	-- the car
	IntroService.BuildCar(folder, IntroPath.CFrameAt(0, 0, 0.3), false)
	-- low fog along the road
	for d = 30, len, 90 do
		Kit.box(folder, "FogBank", Vector3.new(60, 2, 60), IntroPath.CFrameAt(d / len, 0, 1), rgb(255, 255, 255), nil, {
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Tags = { "FogBank" },
		})
	end
	return folder
end

---------------------------------------------------------------- arrival in town
local ARRIVAL = CFrame.lookAt(Vector3.new(4, 0.3, 214), Vector3.new(4, 0.3, 190))

function IntroService.ArrivalSpot(i)
	local row = math.floor((i - 1) / 4)
	local col = (i - 1) % 4
	return (ARRIVAL * CFrame.new(-6 + col * 4, 3, -12 - row * 4)).Position
end

local function freeze(player, on)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	hrp.Anchored = on
	frozen[player] = on or nil
end

---------------------------------------------------------------- seen-the-intro memory
local function loadSeen(player)
	local seen = seenMemory[player.UserId] == true
	if store and player.UserId > 0 then
		local ok, value = pcall(function()
			return store:GetAsync("intro_" .. player.UserId)
		end)
		if ok and value then
			seen = true
		end
	end
	player:SetAttribute("SeenIntro", seen)
end

local function markSeen(player)
	if player:GetAttribute("SeenIntro") then
		return
	end
	player:SetAttribute("SeenIntro", true)
	seenMemory[player.UserId] = true
	if store and player.UserId > 0 then
		task.spawn(function()
			pcall(function()
				store:SetAsync("intro_" .. player.UserId, true)
			end)
		end)
	end
end

---------------------------------------------------------------- the round hooks
-- Called when the Intro phase begins: everyone waits beside the parked car, frozen.
function IntroService.Begin()
	for i, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("IntroSkipped", false)
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.lookAt(IntroService.ArrivalSpot(i), IntroService.ArrivalSpot(i) + Vector3.new(0, 0, -10))
			freeze(p, true)
		end
	end
end

-- Called when the intro is over: everyone steps out.
function IntroService.Finish()
	for _, p in ipairs(Players:GetPlayers()) do
		freeze(p, false)
		markSeen(p)
	end
end

function IntroService.Init(deps)
	remotes = deps.Remotes
	gameState = deps.GameState
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("StayvilleProgress_v1")
	end)
	store = ok and ds or nil

	local world = workspace:FindFirstChild("World") or workspace
	buildRoad(world)
	local parked = IntroService.BuildCar(world, ARRIVAL, true)
	parked:FindFirstChild("Body"):SetAttribute("ExamineText", "Your car. The engine won't turn over. The fuel gauge reads full. There's a fifth seatbelt buckled in the back, with nobody in it.")
	CollectionService:AddTag(parked:FindFirstChild("Body"), "Examine")

	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(loadSeen, p)
	end
	Players.PlayerAdded:Connect(function(p)
		loadSeen(p)
	end)
	Players.PlayerRemoving:Connect(function(p)
		frozen[p] = nil
	end)
	remotes.SkipIntro.OnServerEvent:Connect(function(player)
		if gameState:GetAttribute("Phase") ~= "Intro" then
			return
		end
		if not player:GetAttribute("SeenIntro") then
			return -- the first time, everyone watches it
		end
		player:SetAttribute("IntroSkipped", true)
		freeze(player, false)
	end)
	-- a character that spawns during the intro waits with the others
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function()
			if gameState:GetAttribute("Phase") == "Intro" and not p:GetAttribute("IntroSkipped") then
				task.wait(0.2)
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					hrp.CFrame = CFrame.new(IntroService.ArrivalSpot(#Players:GetPlayers()))
					freeze(p, true)
				end
			end
		end)
	end)
end

return IntroService
