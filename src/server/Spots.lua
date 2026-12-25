-- STAYVILLE: places to discover in the woods. Each one rewards exploring with something odd.
--   Campsite   : a tent, a cold fire ring, a thermos that is still warm
--   Well       : an old stone well; something breathes down there
--   RadioTower : a rusted lattice tower with a blinking light and a shack full of static
--   Graveyard  : a clearing full of cars that all arrived the same way you did
--   Bridge     : a footbridge over the creek on the east path
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local Props = require(script.Parent:WaitForChild("Props"))
local Layout = require(script.Parent:WaitForChild("Layout"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))

local Spots = {}
local rng = Random.new(5150)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function examine(part, text)
	part:SetAttribute("ExamineText", text)
	CollectionService:AddTag(part, "Examine")
	return part
end

local function ground(x, z)
	return TerrainGen.height(x, z)
end

local function at(base, dx, dz, yOff, yaw)
	local x, z = base.X + dx, base.Z + dz
	return CFrame.new(x, ground(x, z) + (yOff or 0), z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

local function campsite(f, c)
	-- tent: two sloped panels and a back triangle
	local tentCf = at(c, -6, -4, 0, 20)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(f, "TentPanel", Vector3.new(0.2, 6.4, 8), tentCf * CFrame.new(s * 2.2, 2.4, 0) * CFrame.Angles(0, 0, s * math.rad(-38)), rgb(150, 110, 60), Enum.Material.Fabric)
	end
	Kit.part({ ClassName = "WedgePart", Parent = f, Name = "TentBack", Size = Vector3.new(0.2, 4.6, 3.6), CFrame = tentCf * CFrame.new(0, 2.3, 4) * CFrame.Angles(0, math.rad(90), 0), Color = rgb(140, 100, 56), Material = Enum.Material.Fabric })
	examine(Kit.box(f, "SleepingBag", Vector3.new(2.4, 0.6, 6), tentCf * CFrame.new(0, 0.3, 0), rgb(60, 90, 140), Enum.Material.Fabric, { CanCollide = false }),
		"The sleeping bag is unzipped from the inside. And from the outside.")
	-- fire ring
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		Kit.box(f, "FireStone", Vector3.new(1.2, 0.8, 1.2), at(c, math.cos(a) * 3, math.sin(a) * 3, 0.2) * CFrame.Angles(0, a, 0.2), rgb(110, 106, 100), Enum.Material.Slate)
	end
	for i = 0, 2 do
		Kit.cylinder(f, "CharredLog", 3.4, 0.7, at(c, 0, 0, 0.5, i * 60) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), rgb(30, 26, 24), Enum.Material.Wood)
	end
	-- camping chairs facing the fire
	for _, a in ipairs({ 140, 220 }) do
		local r = math.rad(a)
		local cf = CFrame.lookAt(at(c, math.cos(r) * 7, math.sin(r) * 7, 0).Position, at(c, 0, 0, 0).Position)
		local seat = Kit.part({ ClassName = "Seat", Parent = f, Name = "CampChair", Size = Vector3.new(2.2, 0.3, 2), CFrame = cf * CFrame.new(0, 1.6, 0), Color = rgb(40, 100, 70), Material = Enum.Material.Fabric })
		CollectionService:AddTag(seat, "Sittable")
		Kit.box(f, "ChairBack", Vector3.new(2.2, 2.2, 0.2), cf * CFrame.new(0, 2.7, 1), rgb(40, 100, 70), Enum.Material.Fabric)
	end
	local thermos = Kit.cylinder(f, "Thermos", 1.4, 0.6, at(c, 4, 4, 0.7), rgb(160, 40, 40), Enum.Material.Metal)
	examine(thermos, "The thermos is still warm. The note taped to it says: 'FOR WHOEVER COMES NEXT.'")
	local lantern = Kit.box(f, "Lantern", Vector3.new(0.8, 1.2, 0.8), at(c, 3, 6, 0.6), rgb(255, 200, 120), Enum.Material.Neon, { CanCollide = false })
	local l = Kit.light(lantern, rgb(255, 180, 100), 14, 1, { "NightLight", "Flicker" })
	l.Enabled = false
	-- a clothesline between two trees with a single shirt on it
	Kit.box(f, "Line", Vector3.new(0.1, 0.1, 14), at(c, 9, 0, 6.5), rgb(220, 220, 210), Enum.Material.SmoothPlastic, { CanCollide = false })
	local shirt = Kit.box(f, "Shirt", Vector3.new(0.1, 2.4, 2), at(c, 9, 1, 5.2), rgb(200, 180, 60), Enum.Material.Fabric, { CanCollide = false })
	CollectionService:AddTag(shirt, "Swing")
	for _, dz in ipairs({ -7, 7 }) do
		Kit.cylinder(f, "LinePost", 7, 0.5, at(c, 9, dz, 3.5), rgb(90, 70, 52), Enum.Material.Wood)
	end
end

local function well(f, c)
	local base = at(c, 0, 0, 0)
	-- stone ring made of blocks
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		Kit.box(f, "WellStone", Vector3.new(2, 3.2, 1.2), base * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.6, -3.3), rgb(120 + (i % 3) * 8, 116, 106), Enum.Material.Cobblestone)
	end
	local hole = Kit.cylinder(f, "WellDark", 0.2, 6, base * CFrame.new(0, 0.6, 0), rgb(6, 6, 6), Enum.Material.SmoothPlastic, { CanCollide = true })
	examine(hole, "You drop a pebble. It never hits the bottom. Something down there breathes in, slowly.")
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(f, "WellPost", Vector3.new(0.7, 8, 0.7), base * CFrame.new(s * 3.6, 4, 0), rgb(90, 70, 52), Enum.Material.Wood)
		Kit.box(f, "WellRoof", Vector3.new(4.2, 0.4, 9), base * CFrame.new(s * 1.8, 8.8, 0) * CFrame.Angles(0, 0, s * math.rad(-30)), rgb(70, 56, 44), Enum.Material.WoodPlanks)
	end
	Kit.cylinder(f, "Crank", 7.6, 0.5, base * CFrame.new(0, 6.8, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), rgb(80, 64, 50), Enum.Material.Wood)
	Kit.box(f, "Rope", Vector3.new(0.15, 4, 0.15), base * CFrame.new(0, 4.8, 0), rgb(160, 140, 100), Enum.Material.Fabric, { CanCollide = false })
	Kit.box(f, "Bucket", Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(4.6, 0.6, 2), rgb(110, 110, 110), Enum.Material.CorrodedMetal)
	-- ring of small stones laid out on the ground around it
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		Kit.box(f, "MarkerStone", Vector3.new(0.7, 0.5, 0.7), at(c, math.cos(a) * 11, math.sin(a) * 11, 0.1), rgb(200, 196, 186), Enum.Material.Slate, { CanCollide = false })
	end
end

local function radioTower(f, c)
	local base = at(c, 0, 0, 0)
	local h = 70
	local rust = rgb(130, 76, 50)
	-- four legs leaning in, cross bracing every 10 studs
	local legs = {}
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local bottom = base * CFrame.new(math.cos(a) * 6, 0, math.sin(a) * 6)
		local top = base * CFrame.new(math.cos(a) * 1.4, h, math.sin(a) * 1.4)
		local mid = (bottom.Position + top.Position) / 2
		Kit.box(f, "TowerLeg", Vector3.new(0.6, 0.6, (top.Position - bottom.Position).Magnitude), CFrame.lookAt(mid, top.Position), rust, Enum.Material.CorrodedMetal)
		legs[i + 1] = { bottom = bottom.Position, top = top.Position }
	end
	for y = 8, h - 6, 10 do
		local t = y / h
		for i = 1, 4 do
			local a = legs[i].bottom:Lerp(legs[i].top, t)
			local b = legs[i % 4 + 1].bottom:Lerp(legs[i % 4 + 1].top, t)
			Kit.box(f, "Brace", Vector3.new(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rust, Enum.Material.CorrodedMetal, { CanCollide = false })
		end
	end
	local beacon = Kit.ball(f, "Beacon", 1.6, base.Position + Vector3.new(0, h + 1, 0), rgb(255, 40, 40), Enum.Material.Neon, { CanCollide = false })
	CollectionService:AddTag(beacon, "Blink")
	local bl = Kit.light(beacon, rgb(255, 40, 40), 30, 2)
	bl.Shadows = false
	-- the shack
	local shack = at(c, 12, 8, 0, -30)
	Kit.box(f, "ShackFloor", Vector3.new(10, 1, 8), shack * CFrame.new(0, 0.5, 0), rgb(110, 100, 90), Enum.Material.Concrete)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(f, "ShackWall", Vector3.new(0.6, 8, 8), shack * CFrame.new(s * 4.7, 4.5, 0), rgb(150, 150, 140), Enum.Material.CorrodedMetal)
	end
	Kit.box(f, "ShackWall", Vector3.new(10, 8, 0.6), shack * CFrame.new(0, 4.5, 3.7), rgb(150, 150, 140), Enum.Material.CorrodedMetal)
	Kit.box(f, "ShackWall", Vector3.new(3, 8, 0.6), shack * CFrame.new(-3.5, 4.5, -3.7), rgb(150, 150, 140), Enum.Material.CorrodedMetal)
	Kit.box(f, "ShackWall", Vector3.new(3, 8, 0.6), shack * CFrame.new(3.5, 4.5, -3.7), rgb(150, 150, 140), Enum.Material.CorrodedMetal)
	Kit.box(f, "ShackRoof", Vector3.new(11, 0.5, 9), shack * CFrame.new(0, 8.7, 0) * CFrame.Angles(math.rad(6), 0, 0), rgb(110, 110, 104), Enum.Material.CorrodedMetal)
	Kit.box(f, "RadioDesk", Vector3.new(6, 3, 2.4), shack * CFrame.new(0, 2.5, 2.2), rgb(90, 70, 52), Enum.Material.Wood)
	local radio = Kit.box(f, "Radio", Vector3.new(3, 1.6, 1.6), shack * CFrame.new(0, 4.8, 2.4), rgb(60, 60, 56), Enum.Material.Metal)
	local dial = Kit.box(f, "Dial", Vector3.new(1.2, 0.5, 0.05), shack * CFrame.new(0.4, 5, 1.58), rgb(255, 180, 80), Enum.Material.Neon, { CanCollide = false })
	local _ = dial
	examine(radio, "Static. Then a voice, very faint, reading a list of names. Yours is next.")
	local chair = Kit.part({ ClassName = "Seat", Parent = f, Name = "RadioChair", Size = Vector3.new(1.8, 0.3, 1.8), CFrame = shack * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi, 0), Color = rgb(70, 70, 70), Material = Enum.Material.Metal })
	CollectionService:AddTag(chair, "Sittable")
end

local function graveyard(f, c)
	-- cars of every colour, parked neatly in rows, overgrown
	local colors = { rgb(120, 40, 40), rgb(60, 80, 110), rgb(150, 140, 110), rgb(60, 90, 60), rgb(110, 110, 116), rgb(150, 100, 60), rgb(40, 40, 44), rgb(180, 170, 150) }
	local n = 0
	for row = -1, 1 do
		for col = -2, 2 do
			if rng:NextNumber() < 0.8 then
				n = n + 1
				local cf = at(c, col * 10 + rng:NextNumber(-1, 1), row * 18 + rng:NextNumber(-1, 1), 0.2, rng:NextNumber(-12, 12))
				local car = Props.car(f, cf, colors[(n % #colors) + 1], true)
				if n == 3 then
					examine(car:FindFirstChild("Body"), "The plates on every car in this clearing are from different states. The odometers all stopped on the same number.")
				end
				-- moss on the roof
				Kit.box(f, "Moss", Vector3.new(5, 0.2, 5), cf * CFrame.new(0, 6.5, 1), rgb(70, 96, 50), Enum.Material.LeafyGrass, { CanCollide = false })
			end
		end
	end
	-- a station wagon with luggage still strapped to the roof
	local wagon = Props.car(f, at(c, 0, 34, 0.2, 90), rgb(90, 110, 130), true)
	local bags = Kit.box(f, "Luggage", Vector3.new(5, 1.6, 4), wagon:FindFirstChild("Cabin").CFrame * CFrame.new(0, 2, 0), rgb(110, 70, 50), Enum.Material.Fabric)
	examine(bags, "Suitcases, packed for a short trip. A child's drawing in a side pocket: this clearing, and a lot of little stick people.")
end

local function bridge(f)
	-- where the East Path crosses the creek
	local zc = 20
	local x = Layout.creekX(zc)
	local hW = TerrainGen.height(x - 16, zc)
	local hE = TerrainGen.height(x + 16, zc)
	local y = math.max(hW, hE) + 0.4
	local cf = CFrame.new(x, y, zc) * CFrame.Angles(0, math.rad(90), 0)
	Kit.box(f, "BridgeDeck", Vector3.new(5.5, 0.6, 34), cf, rgb(110, 86, 64), Enum.Material.WoodPlanks)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(f, "BridgeRail", Vector3.new(0.3, 0.3, 34), cf * CFrame.new(s * 2.6, 3, 0), rgb(90, 70, 52), Enum.Material.Wood)
		for k = -4, 4 do
			Kit.box(f, "BridgePost", Vector3.new(0.4, 3.4, 0.4), cf * CFrame.new(s * 2.6, 1.4, k * 4), rgb(90, 70, 52), Enum.Material.Wood)
		end
	end
	-- ramps down to the ground on each side
	for _, s in ipairs({ -1, 1 }) do
		local gx = x + s * 21
		local gy = TerrainGen.height(gx, zc)
		local a = Vector3.new(x + s * 17, y, zc)
		local b = Vector3.new(gx, gy + 0.2, zc)
		Kit.box(f, "BridgeRamp", Vector3.new(5.5, 0.6, (b - a).Magnitude + 0.5), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, 0), rgb(110, 86, 64), Enum.Material.WoodPlanks)
	end
end

function Spots.Build(world)
	local root = Kit.folder(world, "Discoveries")
	local S = Layout.SPOTS
	campsite(Kit.folder(root, "Campsite"), S.Campsite)
	well(Kit.folder(root, "Well"), S.Well)
	radioTower(Kit.folder(root, "RadioTower"), S.RadioTower)
	graveyard(Kit.folder(root, "Graveyard"), S.Graveyard)
	bridge(Kit.folder(root, "Bridge"))
	-- trail markers where paths leave town
	for _, line in ipairs(Layout.pathLines()) do
		local p = line.pts[math.min(4, #line.pts)]
		if not Layout.inTown(p.X, p.Z, -20) then
			local y = TerrainGen.height(p.X, p.Z)
			Kit.box(root, "TrailMarker", Vector3.new(0.5, 4, 0.5), CFrame.new(p.X + line.w / 2 + 1, y + 2, p.Z), rgb(110, 86, 64), Enum.Material.Wood)
			Kit.box(root, "TrailRibbon", Vector3.new(0.6, 0.4, 0.6), CFrame.new(p.X + line.w / 2 + 1, y + 3.6, p.Z), rgb(220, 120, 40), Enum.Material.Fabric, { CanCollide = false })
		end
	end
end

return Spots
