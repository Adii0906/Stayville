-- STAYVILLE: the town itself: streets, sidewalks, Main Street shops, the gas station,
-- the park (plaza, gazebo, playground, memorial), yards, street lamps and signs.
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local HK = require(script.Parent:WaitForChild("HouseKit"))
local F = require(script.Parent:WaitForChild("Furniture"))
local Props = require(script.Parent:WaitForChild("Props"))
local Layout = require(script.Parent:WaitForChild("Layout"))
local Flora = require(script.Parent:WaitForChild("Flora"))
local Houses = require(script.Parent:WaitForChild("Houses"))

local Town = {}
local rng = Random.new(777)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local CONCRETE = rgb(168, 164, 156)
local CURB = rgb(140, 138, 130)

local function examine(part, text)
	part:SetAttribute("ExamineText", text)
	CollectionService:AddTag(part, "Examine")
	return part
end

---------------------------------------------------------------- streets
local function sidewalk(folder, a, b, w)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(Vector3.new(mid.X, 0.2, mid.Z), Vector3.new(b.X, 0.2, b.Z))
	Kit.box(folder, "Sidewalk", Vector3.new(w, 0.4, len), cf, CONCRETE, Enum.Material.Concrete)
	-- expansion joints every 6 studs
	for i = 1, math.floor(len / 6) - 1 do
		Kit.box(folder, "Joint", Vector3.new(w, 0.05, 0.15), cf * CFrame.new(0, 0.21, -len / 2 + i * 6), rgb(130, 128, 122), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
end

local function crosswalk(folder, center, alongX, width)
	for i = -3, 3 do
		local off = i * 1.9
		local pos = alongX and Vector3.new(center.X + off, 0.3, center.Z) or Vector3.new(center.X, 0.3, center.Z + off)
		local size = alongX and Vector3.new(1, 0.04, width) or Vector3.new(width, 0.04, 1)
		Kit.box(folder, "Crosswalk", size, CFrame.new(pos), rgb(220, 220, 214), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.15 })
	end
end

local function stopSign(folder, pos, facing)
	local cf = CFrame.lookAt(pos, pos + facing)
	Kit.box(folder, "SignPole", Vector3.new(0.3, 7, 0.3), cf * CFrame.new(0, 3.5, 0), rgb(150, 150, 154), Enum.Material.Metal)
	local s = Kit.cylinder(folder, "StopSign", 0.15, 2.4, cf * CFrame.new(0, 7.2, -0.2) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-90)), rgb(180, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false })
	local plate = Kit.box(folder, "StopText", Vector3.new(2, 0.8, 0.05), cf * CFrame.new(0, 7.2, -0.3), rgb(180, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 1 })
	Kit.sign(plate, "STOP", rgb(250, 250, 250), Enum.Font.GothamBold)
	return s
end

local function streetName(folder, pos, a, b)
	Kit.box(folder, "NamePole", Vector3.new(0.25, 9, 0.25), CFrame.new(pos + Vector3.new(0, 4.5, 0)), rgb(150, 150, 154), Enum.Material.Metal)
	local s1 = Kit.box(folder, "StreetName", Vector3.new(5, 0.9, 0.1), CFrame.new(pos + Vector3.new(0, 9.2, 0)), rgb(40, 100, 60), Enum.Material.SmoothPlastic, { CanCollide = false })
	Kit.sign(s1, a, rgb(240, 240, 240), Enum.Font.GothamBold)
	local s2 = Kit.box(folder, "StreetName", Vector3.new(0.1, 0.9, 5), CFrame.new(pos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 100, 60), Enum.Material.SmoothPlastic, { CanCollide = false })
	Kit.sign(s2, b, rgb(240, 240, 240), Enum.Font.GothamBold)
end

local function hydrant(folder, pos)
	Kit.cylinder(folder, "Hydrant", 2.2, 1, CFrame.new(pos + Vector3.new(0, 1.1, 0)), rgb(190, 50, 40), Enum.Material.Metal)
	Kit.cylinder(folder, "HydrantCap", 0.5, 1.2, CFrame.new(pos + Vector3.new(0, 2.4, 0)), rgb(190, 50, 40), Enum.Material.Metal)
end

local function trashCan(folder, pos)
	Kit.cylinder(folder, "TrashCan", 3, 2, CFrame.new(pos + Vector3.new(0, 1.5, 0)), rgb(60, 72, 64), Enum.Material.Metal)
end

local function buildStreets(world)
	local roads = Kit.folder(world, "Streets")
	for i, r in ipairs(Layout.ROADS) do
		Props.straightRoad(roads, r.a, r.b, r.w, r.kind == "broken", i * 0.012)
	end
	-- sidewalks
	sidewalk(roads, Vector3.new(-165, 0, -59), Vector3.new(165, 0, -59), 4)
	sidewalk(roads, Vector3.new(-111, 0, -37), Vector3.new(111, 0, -37), 4)
	sidewalk(roads, Vector3.new(-129, 0, -37), Vector3.new(-129, 0, 121), 4)
	sidewalk(roads, Vector3.new(129, 0, -37), Vector3.new(129, 0, 121), 4)
	sidewalk(roads, Vector3.new(-111, 0, -35), Vector3.new(-111, 0, 121), 4)
	sidewalk(roads, Vector3.new(111, 0, -35), Vector3.new(111, 0, 121), 4)
	sidewalk(roads, Vector3.new(-109, 0, 121), Vector3.new(-9, 0, 121), 4)
	sidewalk(roads, Vector3.new(9, 0, 121), Vector3.new(109, 0, 121), 4)
	-- crosswalks and corner signs
	crosswalk(roads, Vector3.new(-120, 0, -37.5), true, 3)
	crosswalk(roads, Vector3.new(120, 0, -37.5), true, 3)
	crosswalk(roads, Vector3.new(0, 0, -48), false, 3)
	stopSign(roads, Vector3.new(-113.5, 0, -36), Vector3.new(0, 0, 1))
	stopSign(roads, Vector3.new(113.5, 0, -36), Vector3.new(0, 0, 1))
	stopSign(roads, Vector3.new(-8, 0, 138), Vector3.new(0, 0, 1))
	streetName(roads, Vector3.new(-111, 0, -35), "MAIN ST", "OAK LN")
	streetName(roads, Vector3.new(111, 0, -35), "MAIN ST", "BIRCH LN")
	streetName(roads, Vector3.new(9, 0, 121), "SOUTH RD", "ROUTE 9")

	-- street lamps (a few dead, some flicker)
	local lamps = Kit.folder(world, "StreetLamps")
	for x = -150, 150, 30 do
		Props.streetLamp(lamps, Vector3.new(x, 0.4, -58.5), Vector3.new(x, 0, -48), false)
		if math.abs(x) < 105 then
			Props.streetLamp(lamps, Vector3.new(x + 15, 0.4, -37.5), Vector3.new(x + 15, 0, -48), x == 30)
		end
	end
	-- bulbs zig-zag across Main Street in front of the diner, lamp to lamp
	for x = -60, 30, 30 do
		Props.bulbString(lamps, Vector3.new(x, 13.2, -58.5), Vector3.new(x + 15, 13.2, -37.5), 9, 2.2)
		Props.bulbString(lamps, Vector3.new(x + 15, 13.2, -37.5), Vector3.new(x + 30, 13.2, -58.5), 9, 2.2)
	end
	for z = -20, 110, 32 do
		Props.streetLamp(lamps, Vector3.new(-129.5, 0.4, z), Vector3.new(-120, 0, z), z == 44)
		Props.streetLamp(lamps, Vector3.new(129.5, 0.4, z + 16), Vector3.new(120, 0, z + 16), false)
	end
	for x = -90, 90, 45 do
		Props.streetLamp(lamps, Vector3.new(x, 0.4, 121.5), Vector3.new(x, 0, 130), false)
	end
	-- hydrants, trash cans, a phone booth
	hydrant(roads, Vector3.new(-40, 0.4, -58))
	hydrant(roads, Vector3.new(90, 0.4, -37.5))
	hydrant(roads, Vector3.new(-129, 0.4, 70))
	trashCan(roads, Vector3.new(-25, 0.4, -59.5))
	trashCan(roads, Vector3.new(40, 0.4, -59.5))
	trashCan(roads, Vector3.new(130, 0.4, 20))
	local booth = Kit.box(roads, "PhoneBooth", Vector3.new(3.2, 8, 3.2), CFrame.new(-60, 4.4, -60), rgb(150, 40, 40), Enum.Material.Metal, { Transparency = 0.1 })
	Kit.box(roads, "PhoneGlass", Vector3.new(2.6, 5, 0.2), CFrame.new(-60, 4.6, -58.35), rgb(170, 190, 200), Enum.Material.Glass, { Transparency = 0.4 })
	examine(booth, "The phone is ringing. When you pick it up, there's only breathing. Then your own voice says hello.")
	-- parked cars along Main Street
	Props.car(roads, CFrame.new(-60, 0.2, -54) * CFrame.Angles(0, math.rad(90), 0), rgb(120, 44, 40), false)
	Props.car(roads, CFrame.new(38, 0.2, -54) * CFrame.Angles(0, math.rad(-90), 0), rgb(70, 92, 112), false)
	Props.car(roads, CFrame.new(-116, 0.2, 60), rgb(180, 170, 140), false)
end

---------------------------------------------------------------- Main Street shops
local function shop(parent, spec, name, opts)
	local cf = Layout.shopCFrame(spec)
	local H = HK.House(parent, name, cf, {
		siding = opts.siding, sidingMat = opts.mat or Enum.Material.Brick, roofColor = rgb(80, 76, 74), trim = opts.trim or rgb(220, 216, 206),
		abandoned = true, floorColor = rgb(120, 110, 100), interior = rgb(190, 180, 160),
	})
	H:block({
		x = 0, z = 0, w = spec.w, d = spec.d, h = 13, noInterior = true,
		front = { { t = "fake", at = opts.doorX or 0, sign = opts.doorSign }, { t = "win", at = -spec.w / 2 + 5.5, w = 7, y0 = 2.4, y1 = 9.5, noCurtain = true }, { t = "win", at = spec.w / 2 - 5.5, w = 7, y0 = 2.4, y1 = 9.5, noCurtain = true, noPeek = true } },
		roof = { kind = "flat" },
	})
	-- big sign on the parapet
	local sign = Kit.box(H.model, "ShopSign", Vector3.new(spec.w - 4, 3, 0.4), H:at(0, 14.6, -spec.d / 2 - 0.3), opts.signBg or rgb(40, 40, 44), Enum.Material.Wood)
	Kit.sign(sign, opts.sign, opts.signColor or rgb(236, 226, 200), opts.font or Enum.Font.Fondamento)
	-- awning
	if opts.awning then
		Kit.box(H.model, "Awning", Vector3.new(spec.w - 2, 0.3, 4), H:at(0, 11.2, -spec.d / 2 - 2) * CFrame.Angles(math.rad(18), 0, 0), opts.awning, Enum.Material.Fabric, { CanCollide = false })
	end
	return H
end

local function buildShops(world)
	local street = Kit.folder(world, "MainStreet")
	local specs = {}
	for _, s in ipairs(Layout.SHOPS) do
		specs[s.id] = s
	end
	-- Hardware store: window full of tools
	local hw = shop(street, specs.Hardware, "Hardware Store", { siding = rgb(150, 90, 70), sign = "HALVORSEN HARDWARE", awning = rgb(40, 80, 60), doorX = 0 })
	for i = 0, 4 do
		Kit.box(hw.furn, "Tool", Vector3.new(0.25, 5, 0.25), hw:at(-11.5 + i * 0.9, 3.5, -9.2) * CFrame.Angles(0, 0, math.rad(-8 + i * 4)), rgb(110, 80, 60), Enum.Material.Wood)
	end
	Kit.box(hw.furn, "PaintCans", Vector3.new(5, 1.4, 1.4), hw:at(11.5, 1.7, -9.2), rgb(200, 190, 60), Enum.Material.Metal)
	examine(Kit.box(hw.furn, "Display", Vector3.new(6, 0.4, 2), hw:at(-11.5, 1.2, -9.2), rgb(120, 100, 80), Enum.Material.Wood),
		"A sign in the window: 'SALE: DEADBOLTS, CHAINS, BOARDS'. Underneath, smaller: 'SOLD OUT'.")
	-- Post office
	local po = shop(street, specs.PostOffice, "Post Office", { siding = rgb(200, 196, 186), mat = Enum.Material.Concrete, sign = "U.S. POST OFFICE", signBg = rgb(40, 60, 100), font = Enum.Font.GothamBold })
	Kit.box(po.furn, "Counter", Vector3.new(12, 3.4, 2), po:at(0, 2.7, 3), rgb(120, 100, 80), Enum.Material.Wood)
	local flag = Kit.box(po.model, "Flagpole", Vector3.new(0.3, 22, 0.3), po:at(11, 11, -14), rgb(200, 200, 204), Enum.Material.Metal)
	Kit.box(po.model, "Flag", Vector3.new(5, 3, 0.1), po:at(13.6, 20, -14), rgb(150, 40, 40), Enum.Material.Fabric, { CanCollide = false })
	local mbox = Kit.box(po.model, "Mailbox", Vector3.new(2, 3.6, 2), po:at(-9, 2.2, -13.2), rgb(40, 60, 110), Enum.Material.Metal)
	examine(mbox, "The mail slot is taped shut. Someone has written on the tape: 'NOTHING GOES OUT'.")
	-- Sheriff's office with the car outside
	local sh = shop(street, specs.Sheriff, "Sheriff's Office", { siding = rgb(170, 160, 140), mat = Enum.Material.Brick, sign = "SHERIFF", signBg = rgb(30, 30, 30), signColor = rgb(230, 190, 80), font = Enum.Font.GothamBold, doorSign = "BACK SOON" })
	Kit.box(sh.furn, "Desk", Vector3.new(6, 2.8, 3), sh:at(-4, 2.4, 0), rgb(110, 80, 56), Enum.Material.Wood)
	local board = Kit.box(sh.furn, "Board", Vector3.new(6, 4, 0.2), sh:at(-4, 6.5, 10), rgb(190, 160, 110), Enum.Material.Wood)
	local police = Props.car(street, CFrame.new(108, 0.2, -54) * CFrame.Angles(0, math.rad(90), 0), rgb(30, 30, 34), false)
	local bar = Kit.box(police, "LightBar", Vector3.new(4, 0.5, 1), police:FindFirstChild("Cabin").CFrame * CFrame.new(0, 1.4, 0), rgb(200, 30, 30), Enum.Material.Neon, { CanCollide = false })
	examine(police:FindFirstChild("Body"), "The keys are in the ignition. The engine starts, and the radio plays the same song from the diner.")
	local _ = board or bar

	-- gas station at the west end of Main Street
	local gas = Kit.folder(street, "GasStation")
	local g = Layout.GAS
	for _, x in ipairs({ -9, 9 }) do
		for _, z in ipairs({ -6, 6 }) do
			Kit.box(gas, "CanopyPost", Vector3.new(1, 13, 1), CFrame.new(g + Vector3.new(x, 6.5, z)), rgb(210, 210, 210), Enum.Material.Metal)
		end
	end
	Kit.box(gas, "Canopy", Vector3.new(24, 1.6, 18), CFrame.new(g + Vector3.new(0, 13.8, 0)), rgb(220, 220, 220), Enum.Material.SmoothPlastic)
	Kit.box(gas, "CanopyStripe", Vector3.new(24.2, 0.6, 18.2), CFrame.new(g + Vector3.new(0, 13.2, 0)), rgb(30, 110, 70), Enum.Material.SmoothPlastic, { CanCollide = false })
	local canopyLight = Kit.box(gas, "CanopyLight", Vector3.new(16, 0.2, 2), CFrame.new(g + Vector3.new(0, 12.9, 0)), rgb(240, 250, 255), Enum.Material.Neon, { CanCollide = false })
	local cl = Kit.light(canopyLight, rgb(220, 240, 255), 30, 1.6, { "NightLight", "Flicker" })
	cl.Enabled = false
	for _, x in ipairs({ -4, 4 }) do
		Kit.box(gas, "PumpBase", Vector3.new(2.6, 0.6, 5), CFrame.new(g + Vector3.new(x, 0.3, 0)), CONCRETE, Enum.Material.Concrete)
		local pump = Kit.box(gas, "Pump", Vector3.new(1.8, 5, 2.6), CFrame.new(g + Vector3.new(x, 3.1, 0)), rgb(200, 60, 50), Enum.Material.Metal)
		Kit.box(gas, "PumpFace", Vector3.new(1.9, 1.4, 1.8), CFrame.new(g + Vector3.new(x, 4, 0)), rgb(240, 240, 230), Enum.Material.SmoothPlastic, { CanCollide = false })
		if x < 0 then
			examine(pump, "The dial reads 0.99 a gallon. The tank underneath is dry.")
		end
	end
	local priceSign = Kit.box(gas, "PriceSign", Vector3.new(7, 5, 0.6), CFrame.new(g + Vector3.new(-12, 10, 13)) * CFrame.Angles(0, math.rad(180), 0), rgb(30, 110, 70), Enum.Material.SmoothPlastic)
	Kit.sign(priceSign, "GAS  .99", rgb(250, 240, 200), Enum.Font.GothamBold)
	Kit.box(gas, "PricePole", Vector3.new(0.6, 8, 0.6), CFrame.new(g + Vector3.new(-12, 4, 13)), rgb(150, 150, 150), Enum.Material.Metal)
	Kit.box(gas, "Forecourt", Vector3.new(30, 0.3, 26), CFrame.new(g + Vector3.new(0, 0.1, 2)), rgb(120, 118, 114), Enum.Material.Concrete)
	Props.car(gas, CFrame.new(g + Vector3.new(4, 0.2, 9)) * CFrame.Angles(0, 0.2, 0), rgb(150, 140, 100), true)
end

---------------------------------------------------------------- park
local function gazebo(folder, center)
	local m = Kit.model(folder, "Gazebo")
	local white = rgb(236, 234, 226)
	Kit.cylinder(m, "Platform", 1.2, 20, CFrame.new(center + Vector3.new(0, 0.6, 0)), rgb(150, 120, 90), Enum.Material.WoodPlanks)
	Kit.box(m, "Steps", Vector3.new(5, 0.6, 2), CFrame.new(center + Vector3.new(0, 0.3, -10.6)), rgb(150, 120, 90), Enum.Material.WoodPlanks)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local p = center + Vector3.new(math.sin(a) * 9, 0, math.cos(a) * 9)
		Kit.cylinder(m, "Post", 9, 0.7, CFrame.new(p + Vector3.new(0, 5.7, 0)), white, Enum.Material.Wood)
		-- railing between posts except at the entrance (south side faces the plaza)
		local a2 = (i + 1) / 8 * math.pi * 2 + math.pi / 8
		local p2 = center + Vector3.new(math.sin(a2) * 9, 0, math.cos(a2) * 9)
		local mid = (p + p2) / 2
		if not (mid.Z < center.Z - 7) then
			Kit.box(m, "Rail", Vector3.new(0.3, 0.3, (p2 - p).Magnitude), CFrame.lookAt(mid + Vector3.new(0, 4.2, 0), p2 + Vector3.new(0, 4.2, 0)), white, Enum.Material.Wood)
			-- bench inside along this side
			local inward = (center - mid).Unit
			local seat = Kit.part({ ClassName = "Seat", Parent = m, Name = "Bench", Size = Vector3.new(5, 0.4, 1.4), CFrame = CFrame.lookAt(mid + inward * 1.2 + Vector3.new(0, 2.6, 0), mid + inward * 5 + Vector3.new(0, 2.6, 0)), Color = rgb(140, 110, 80), Material = Enum.Material.WoodPlanks })
			CollectionService:AddTag(seat, "Sittable")
		end
	end
	-- tiered roof
	for i, r in ipairs({ 22, 16, 10, 4 }) do
		Kit.cylinder(m, "RoofTier", 1.2, r, CFrame.new(center + Vector3.new(0, 10.4 + i * 1.1, 0)), rgb(70, 90, 76), Enum.Material.Slate)
	end
	Kit.cylinder(m, "Finial", 2, 0.4, CFrame.new(center + Vector3.new(0, 16.6, 0)), rgb(190, 170, 100), Enum.Material.Metal)
	local lamp = Kit.box(m, "GazeboLamp", Vector3.new(1, 1.4, 1), CFrame.new(center + Vector3.new(0, 9.4, 0)), rgb(255, 210, 150), Enum.Material.SmoothPlastic, { CanCollide = false, Attrs = { Glow = true } })
	local l = Kit.light(lamp, rgb(255, 210, 150), 20, 1.4, { "NightLight", "Flicker" })
	l.Enabled = false
	return m
end

local function picnicTable(folder, cf)
	Kit.box(folder, "PicnicTop", Vector3.new(7, 0.4, 3), cf * CFrame.new(0, 3, 0), rgb(130, 100, 70), Enum.Material.WoodPlanks)
	for _, z in ipairs({ -2.6, 2.6 }) do
		local s = Kit.part({ ClassName = "Seat", Parent = folder, Name = "PicnicBench", Size = Vector3.new(7, 0.35, 1.2), CFrame = cf * CFrame.new(0, 1.8, z) * CFrame.Angles(0, z < 0 and math.pi or 0, 0), Color = rgb(130, 100, 70), Material = Enum.Material.WoodPlanks })
		CollectionService:AddTag(s, "Sittable")
	end
	for _, x in ipairs({ -2.8, 2.8 }) do
		Kit.box(folder, "PicnicLeg", Vector3.new(0.4, 3, 6), cf * CFrame.new(x, 1.4, 0), rgb(100, 76, 54), Enum.Material.Wood)
	end
end

local function footpath(folder, a, b, w)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	Kit.box(folder, "Footpath", Vector3.new(w or 5, 0.3, len), CFrame.lookAt(Vector3.new(mid.X, 0.12, mid.Z), Vector3.new(b.X, 0.12, b.Z)), rgb(176, 168, 152), Enum.Material.Pavement)
end

local function buildPark(world)
	local park = Kit.folder(world, "Park")
	local P = Layout.PARK
	local c = P.plaza
	-- public social firepit with sitable benches
	local fire = c + Vector3.new(0, 0, 26)
	Kit.cylinder(park, "FireRing", 0.6, 8, CFrame.new(fire + Vector3.new(0, 0.3, 0)), rgb(92, 70, 56), Enum.Material.Rock)
	Kit.cylinder(park, "FireAsh", 0.45, 6.4, CFrame.new(fire + Vector3.new(0, 0.7, 0)), rgb(38, 34, 30), Enum.Material.Basalt)
	for i = 0, 5 do
		local a = math.rad(i * 60)
		local pos = fire + Vector3.new(math.sin(a) * 8.5, 0.3, math.cos(a) * 8.5)
		Props.bench(park, CFrame.lookAt(pos, fire))
	end
	-- public gathering spot: a ring of genuine seats around a controlled fire
	local fire = c + Vector3.new(0, 0, 26)
	Kit.cylinder(park, "FireRing", 0.6, 8, CFrame.new(fire + Vector3.new(0, 0.3, 0)), rgb(92, 70, 56), Enum.Material.Rock)
	Kit.cylinder(park, "FireAsh", 0.45, 6.4, CFrame.new(fire + Vector3.new(0, 0.7, 0)), rgb(38, 34, 30), Enum.Material.Basalt)
	for i = 0, 5 do
		local a = math.rad(i * 60)
		local pos = fire + Vector3.new(math.sin(a) * 8.5, 0.3, math.cos(a) * 8.5)
		Props.bench(park, CFrame.lookAt(pos, fire))
	end
	-- plaza
	Kit.cylinder(park, "Plaza", 0.35, 48, CFrame.new(c + Vector3.new(0, 0.15, 0)), rgb(150, 142, 130), Enum.Material.Cobblestone)
	Kit.cylinder(park, "PlazaRim", 0.5, 50, CFrame.new(c + Vector3.new(0, 0.05, 0)), CURB, Enum.Material.Concrete)
	-- the old oak in the middle: dead, enormous, a rope hanging from one branch
	local tree = Kit.model(park, "TownTree")
	Kit.cylinder(tree, "Planter", 1.6, 12, CFrame.new(c + Vector3.new(0, 0.9, 0)), CURB, Enum.Material.Brick)
	Kit.cylinder(tree, "Trunk", 22, 3.4, CFrame.new(c + Vector3.new(0, 11, 0)), rgb(88, 80, 72), Enum.Material.Wood)
	for i = 1, 8 do
		local yaw = i / 8 * 6.28
		local len = rng:NextNumber(9, 13)
		Kit.box(tree, "Branch", Vector3.new(0.9, len, 0.9), CFrame.new(c + Vector3.new(0, 14 + i * 0.9, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(40, 65))) * CFrame.new(0, len / 2, 0), rgb(88, 80, 72), Enum.Material.Wood, { CanCollide = false })
	end
	local rope = Kit.box(tree, "Rope", Vector3.new(0.2, 6, 0.2), CFrame.new(c + Vector3.new(6.5, 17.5, 0)), rgb(150, 130, 100), Enum.Material.Fabric, { CanCollide = false })
	CollectionService:AddTag(rope, "Swing")
	examine(tree:FindFirstChild("Trunk"), "Initials carved all over the trunk. Hundreds of them. Some are so fresh the sap is still wet.")
	-- benches facing the tree
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		local pos = c + Vector3.new(math.sin(a) * 18, 0.3, math.cos(a) * 18)
		Props.bench(park, CFrame.lookAt(pos, Vector3.new(c.X, 0.3, c.Z)) * CFrame.Angles(0, math.pi, 0))
	end
	-- bell post (rings at dusk) and notice board
	local post = Kit.model(park, "BellPost")
	local bp = c + Vector3.new(-14, 0, -12)
	Kit.box(post, "Post", Vector3.new(1, 14, 1), CFrame.new(bp + Vector3.new(0, 7, 0)), rgb(96, 76, 58), Enum.Material.Wood)
	Kit.box(post, "Beam", Vector3.new(5, 0.8, 0.8), CFrame.new(bp + Vector3.new(1.6, 13.6, 0)), rgb(96, 76, 58), Enum.Material.Wood)
	local bell = Kit.ball(post, "Bell", 2.6, bp + Vector3.new(3.4, 11.8, 0), rgb(150, 120, 60), Enum.Material.Metal)
	examine(bell, "Nobody rings it. It rings anyway, every evening, right before dark.")
	local nb = Kit.box(park, "NoticeBoard", Vector3.new(7, 4.5, 0.4), CFrame.lookAt(c + Vector3.new(0, 3.6, -22), c + Vector3.new(0, 3.6, 0)), rgb(120, 92, 64), Enum.Material.WoodPlanks)
	Kit.sign(nb, "STAY INSIDE AFTER DARK", rgb(230, 220, 200), Enum.Font.SpecialElite)
	examine(nb, "Under the big letters, dozens of notes pinned on top of each other. LOCK BOTH DOORS. DON'T ANSWER. IT KNOWS YOUR NAMES.")
	-- footpaths
	footpath(park, Vector3.new(0, 0, -35), c + Vector3.new(0, 0, -24), 5)
	footpath(park, c + Vector3.new(0, 0, 24), Vector3.new(0, 0, 119), 5)
	footpath(park, Vector3.new(-109, 0, c.Z), c + Vector3.new(-24, 0, 0), 5)
	footpath(park, c + Vector3.new(24, 0, 0), Vector3.new(109, 0, c.Z), 5)
	footpath(park, c + Vector3.new(-17, 0, 17), P.playground + Vector3.new(12, 0, -10), 4)
	footpath(park, c + Vector3.new(17, 0, 17), P.gazebo + Vector3.new(-8, 0, -8), 4)
	-- park lamps along the paths
	for _, pos in ipairs({ Vector3.new(4, 0, -10), Vector3.new(4, 0, 74), Vector3.new(-60, 0, 28), Vector3.new(60, 0, 36), Vector3.new(-34, 0, 60), Vector3.new(36, 0, 62) }) do
		Props.streetLamp(park, pos, pos + Vector3.new(-3, 0, 0), false)
	end
	-- playground and gazebo
	Props.playground(park, P.playground)
	local mgr = Kit.cylinder(park, "MerryGoRound", 0.5, 8, CFrame.new(P.playground + Vector3.new(-4, 0.6, 16)), rgb(60, 110, 160), Enum.Material.Metal)
	mgr:SetAttribute("SpinSpeed", 0.25)
	CollectionService:AddTag(mgr, "Spin")
	Kit.box(park, "Sandbox", Vector3.new(10, 0.8, 10), CFrame.new(P.playground + Vector3.new(16, 0.4, 16)), rgb(140, 110, 80), Enum.Material.Wood)
	Kit.box(park, "Sand", Vector3.new(9, 0.82, 9), CFrame.new(P.playground + Vector3.new(16, 0.42, 16)), rgb(210, 190, 150), Enum.Material.Sand, { CanCollide = false })
	examine(Kit.box(park, "Bucket", Vector3.new(1, 1, 1), CFrame.new(P.playground + Vector3.new(15, 1.3, 15)), rgb(230, 70, 60), Enum.Material.SmoothPlastic), "A child's bucket. The sand inside is shaped into a perfect little house. With the door open.")
	gazebo(park, P.gazebo)
	-- warm bulbs strung around the gazebo: the one cosy spot in town
	for i = 0, 7 do
		local a0 = i / 8 * math.pi * 2 + math.pi / 8
		local a1 = (i + 1) / 8 * math.pi * 2 + math.pi / 8
		Props.bulbString(park, P.gazebo + Vector3.new(math.sin(a0) * 9.4, 9.6, math.cos(a0) * 9.4), P.gazebo + Vector3.new(math.sin(a1) * 9.4, 9.6, math.cos(a1) * 9.4), 4, 0.7)
	end
	picnicTable(park, CFrame.new(P.gazebo + Vector3.new(-20, 0, 6)))
	picnicTable(park, CFrame.new(P.gazebo + Vector3.new(18, 0, 18)) * CFrame.Angles(0, 0.5, 0))
	-- memorial and flagpole
	local m = P.memorial
	Kit.box(park, "MemorialBase", Vector3.new(6, 1.4, 6), CFrame.new(m + Vector3.new(0, 0.7, 0)), rgb(130, 126, 120), Enum.Material.Granite)
	local obelisk = Kit.box(park, "Obelisk", Vector3.new(2.6, 10, 2.6), CFrame.new(m + Vector3.new(0, 6.4, 0)), rgb(160, 156, 150), Enum.Material.Granite)
	examine(obelisk, "IN MEMORY OF THOSE WHO STAYED. The list of names goes all the way down and around the stone. The last few are blank, waiting.")
	Kit.box(park, "Flagpole", Vector3.new(0.3, 24, 0.3), CFrame.new(m + Vector3.new(9, 12, 0)), rgb(200, 200, 204), Enum.Material.Metal)
	local flag = Kit.box(park, "Flag", Vector3.new(5, 3, 0.1), CFrame.new(m + Vector3.new(11.6, 21.5, 0)), rgb(130, 40, 40), Enum.Material.Fabric, { CanCollide = false })
	CollectionService:AddTag(flag, "Swing")
	-- trees and hedges in the park
	for _, pos in ipairs({ Vector3.new(-85, 0, -10), Vector3.new(-90, 0, 50), Vector3.new(85, 0, -12), Vector3.new(92, 0, 40), Vector3.new(-30, 0, 108), Vector3.new(34, 0, 106), Vector3.new(-78, 0, 108) }) do
		Flora.Tree(park, rng:NextNumber() < 0.7 and "oak" or "birch", pos.X, pos.Z, rng:NextNumber(0.9, 1.15))
	end
	for _, h in ipairs({ { -100, -24, 18 }, { 100, -24, 18 }, { -100, 112, 18 }, { 100, 112, 18 } }) do
		F.ellipsoid(park, "Hedge", Vector3.new(h[3], 4, 4), CFrame.new(h[1], 1.8, h[2]), rgb(60, 88, 52), Enum.Material.LeafyGrass).CanCollide = true
	end
	-- where everyone appears
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "TownSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 6)
	spawn.CFrame = CFrame.new(0, 0.4, 60)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = park
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	-- water tower behind the east houses
	Props.waterTower(park, Vector3.new(185, 0, -112))
end

---------------------------------------------------------------- yards
local FRONT_DOOR = { Blue = 0, Red = -1, Mint = 6, Grey = -4, Yellow = -6, Cabin = 0 }
local PORCH = { Blue = 6, Red = 7, Mint = 7, Grey = 7, Yellow = 0, Cabin = 6 }
local WIDTH = { Blue = 34, Red = 36, Mint = 34, Grey = 28, Yellow = 46, Cabin = 26 }

local function buildYards(world, houses)
	local yards = Kit.folder(world, "Yards")
	for _, H in ipairs(houses) do
		local id = H.layout.id
		local d = H.depth
		local doorX = FRONT_DOOR[id]
		local w = WIDTH[id]
		local frontZ = -d / 2 - PORCH[id]
		local laneZ = -d / 2 - Layout.HOUSE_SETBACK
		-- walkway from the sidewalk to the steps
		local a = H:at(doorX, 0, laneZ + 0.5)
		local b = H:at(doorX, 0, frontZ - 1.5)
		footpath(yards, a.Position, b.Position, 4)
		-- mailbox by the sidewalk
		local mb = H:at(doorX + 4, 0, laneZ + 1.2)
		Props.mailbox(yards, mb.Position, H.name)
		if id == "Blue" or id == "Yellow" then
			local z = laneZ + 2
			Props.fenceRun(yards, H:at(-w / 2, 0, z).Position, H:at(doorX - 2.5, 0, z).Position, false)
			Props.fenceRun(yards, H:at(doorX + 2.5, 0, z).Position, H:at(w / 2 + (id == "Yellow" and -2 or 0), 0, z).Position, false)
		end
		if id == "Grey" then
			Props.fenceRun(yards, H:at(-w / 2, 0, laneZ + 2).Position, H:at(w / 2, 0, laneZ + 2).Position, true)
			Props.car(yards, H:at(w / 2 + 8, 0.2, 2, 10), rgb(90, 96, 80), true)
			examine(Kit.box(yards, "ForSale", Vector3.new(3, 2, 0.2), H:at(-8, 3.4, laneZ + 4), rgb(240, 236, 220), Enum.Material.Wood), "FOR SALE. The phone number is just the number 9, over and over.")
			Kit.box(yards, "ForSalePost", Vector3.new(0.3, 3.5, 0.3), H:at(-8, 1.6, laneZ + 4), rgb(120, 100, 80), Enum.Material.Wood)
		end
		if id == "Red" then
			-- empty doghouse, chain to nothing
			local dh = Kit.box(yards, "Doghouse", Vector3.new(4, 3.6, 4), H:at(w / 2 + 6, 1.8, 6), rgb(150, 60, 50), Enum.Material.WoodPlanks)
			Kit.box(yards, "DoghouseRoof", Vector3.new(4.6, 0.4, 4.6), H:at(w / 2 + 6, 3.8, 6), rgb(60, 50, 50), Enum.Material.Slate)
			Kit.box(yards, "Chain", Vector3.new(0.2, 0.2, 5), H:at(w / 2 + 6, 0.2, 1), rgb(150, 150, 150), Enum.Material.Metal, { CanCollide = false })
			examine(dh, "A bowl of fresh water. A chain with an open collar at the end.")
		end
		if id == "Mint" then
			local tree = Flora.Tree(yards, "oak", H:at(-w / 2 + 2, 0, -d / 2 - 9).Position.X, H:at(-w / 2 + 2, 0, -d / 2 - 9).Position.Z, 1)
			local _ = tree
			-- tire swing
			local swing = Kit.cylinder(yards, "TireSwing", 1, 3, H:at(-w / 2 + 5, 3, -d / 2 - 9) * CFrame.Angles(0, 0, math.rad(90)), rgb(30, 30, 30), Enum.Material.Fabric, { CanCollide = false })
			CollectionService:AddTag(swing, "Swing")
		end
		if id == "Yellow" then
			-- a kid's bike dropped on the lawn
			local bike = Kit.model(yards, "Bike")
			for _, x in ipairs({ -1.6, 1.6 }) do
				Kit.cylinder(bike, "BikeWheel", 0.2, 2.4, H:at(10 + x, 0.25, -d / 2 - 6) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(30, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false })
			end
			Kit.box(bike, "BikeFrame", Vector3.new(3.4, 0.25, 0.25), H:at(10, 0.4, -d / 2 - 6), rgb(200, 50, 60), Enum.Material.Metal, { CanCollide = false })
		end
		if id == "Cabin" then
			for k = 0, 8 do
				Kit.cylinder(yards, "Firewood", 4, 1.1, H:at(w / 2 + 2.5, 0.6 + math.floor(k / 3), -4 + (k % 3) * 1.2) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 80, 56), Enum.Material.Wood)
			end
			local stump = Kit.cylinder(yards, "ChopBlock", 2, 2.6, H:at(w / 2 + 6, 1, 4), rgb(110, 80, 56), Enum.Material.Wood)
			Kit.box(yards, "Axe", Vector3.new(0.25, 3, 0.25), H:at(w / 2 + 6, 3, 4) * CFrame.Angles(0, 0, 0.5), rgb(120, 90, 60), Enum.Material.Wood, { CanCollide = false })
			examine(stump, "The axe is stuck deep in the block. Whoever was chopping stopped mid-swing.")
		end
		-- a trash can by every house
		trashCan(yards, H:at(w / 2 - 2, 0, -d / 2 - 3).Position)
	end
end

---------------------------------------------------------------- the road out
local function buildRoute9(world)
	local f = Kit.folder(world, "Route9")
	Props.welcomeSign(f, Vector3.new(14, 0, 232), Vector3.new(0, 0, 1))
	Props.car(f, CFrame.new(4, 0.2, 300) * CFrame.Angles(0, math.rad(14), 0), rgb(60, 72, 96), true)
	Props.fallenTree(f, Vector3.new(0, 0, 392))
	-- power line running beside the road
	local tops = {}
	for z = 150, 450, 42 do
		table.insert(tops, Props.powerPole(f, Vector3.new(-13, 0, z)))
	end
	for i = 1, #tops - 1 do
		if i ~= 4 then
			Props.wire(f, tops[i], tops[i + 1])
		end
	end
	-- a billboard just outside town
	local bb = Kit.box(f, "Billboard", Vector3.new(22, 9, 0.6), CFrame.new(-24, 14, 260) * CFrame.Angles(0, math.rad(160), 0), rgb(230, 222, 200), Enum.Material.Wood)
	Kit.sign(bb, "STAYVILLE - YOU'RE HOME NOW", rgb(70, 60, 50), Enum.Font.Fondamento)
	for _, s in ipairs({ -7, 7 }) do
		Kit.box(f, "BillboardLeg", Vector3.new(0.8, 12, 0.8), CFrame.new(-24, 0, 260) * CFrame.Angles(0, math.rad(160), 0) * CFrame.new(s, 6, 0.6), rgb(90, 70, 52), Enum.Material.Wood)
	end
	-- mile marker that counts the wrong way
	local mm = Kit.box(f, "MileMarker", Vector3.new(1.2, 3, 0.3), CFrame.new(10, 1.5, 340), rgb(40, 110, 60), Enum.Material.SmoothPlastic)
	examine(mm, "Mile 0. The one before it said mile 0 too.")
end

---------------------------------------------------------------- build
function Town.Build(world)
	buildStreets(world)
	buildShops(world)
	buildPark(world)
	local houseFolder = Kit.folder(world, "Houses")
	local houses = Houses.Build(houseFolder)
	buildYards(world, houses)
	buildRoute9(world)
	return houses
end

return Town
