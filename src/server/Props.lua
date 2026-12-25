-- STAYVILLE: reusable street and yard props (lamps, power lines, cars, benches, fences, signs).
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))

local Props = {}
local rng = Random.new(4242)

local COL = {
	asphalt = Color3.fromRGB(56, 56, 58),
	asphaltOld = Color3.fromRGB(72, 70, 66),
	crack = Color3.fromRGB(28, 28, 28),
	line = Color3.fromRGB(196, 178, 96),
	curb = Color3.fromRGB(150, 148, 140),
	bark = Color3.fromRGB(70, 54, 42),
	metal = Color3.fromRGB(110, 110, 115),
	wood = Color3.fromRGB(96, 76, 58),
	lamp = Color3.fromRGB(255, 205, 140),
	bush = Color3.fromRGB(52, 74, 46),
}
Props.COL = COL

local function straightRoad(folder, from, to, width, broken, yOffset)
	local ROAD_Y = 0.12 + (yOffset or 0)
	local dir = to - from
	local length = dir.Magnitude
	local seg = 24
	local count = math.max(1, math.floor(length / seg))
	local step = length / count
	local unit = dir.Unit
	for i = 0, count - 1 do
		local c = from + unit * (step * (i + 0.5))
		local cf = CFrame.lookAt(Vector3.new(c.X, ROAD_Y, c.Z), Vector3.new(c.X, ROAD_Y, c.Z) + unit)
		local roll = rng:NextNumber()
		if broken and roll < 0.12 and i > 1 then
			for _ = 1, 5 do
				Kit.box(folder, "Rubble", Vector3.new(rng:NextNumber(2, 5), rng:NextNumber(0.4, 1.1), rng:NextNumber(2, 4)),
					cf * CFrame.new(rng:NextNumber(-width / 2, width / 2), 0.3, rng:NextNumber(-step / 2, step / 2)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), 0),
					COL.asphaltOld, Enum.Material.Asphalt)
			end
		else
			local tilt = CFrame.new()
			if broken and roll < 0.3 then
				tilt = CFrame.Angles(rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.03, 0.03), rng:NextNumber(-0.05, 0.05))
			end
			Kit.box(folder, "Road", Vector3.new(width, 0.3, step + 0.4), cf * tilt, broken and COL.asphaltOld or COL.asphalt, Enum.Material.Asphalt)
			if (not broken) or i % 2 == 0 then
				Kit.box(folder, "Line", Vector3.new(0.5, 0.05, step * 0.5), cf * tilt * CFrame.new(0, 0.17, 0), COL.line, Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = broken and 0.5 or 0.15 })
			end
			if broken then
				for _ = 1, rng:NextInteger(1, 4) do
					Kit.box(folder, "Crack", Vector3.new(rng:NextNumber(0.2, 0.5), 0.06, rng:NextNumber(4, 10)),
						cf * tilt * CFrame.new(rng:NextNumber(-width / 2 + 1, width / 2 - 1), 0.17, rng:NextNumber(-step / 2, step / 2)) * CFrame.Angles(0, rng:NextNumber(-1, 1), 0),
						COL.crack, Enum.Material.SmoothPlastic, { CanCollide = false })
				end
				if rng:NextNumber() < 0.45 then
					Kit.cylinder(folder, "Pothole", 0.08, rng:NextNumber(2.5, 5), cf * tilt * CFrame.new(rng:NextNumber(-width / 2 + 2, width / 2 - 2), 0.17, rng:NextNumber(-step / 2, step / 2)), COL.crack, Enum.Material.Slate, { CanCollide = false })
				end
			end
		end
	end
end

local function streetLamp(folder, pos, faceTo, broken)
	local m = Kit.model(folder, "StreetLamp")
	Kit.cylinder(m, "Pole", 14, 0.7, CFrame.new(pos + Vector3.new(0, 7, 0)), COL.metal, Enum.Material.Metal)
	local dir = (faceTo - pos)
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local armCf = CFrame.lookAt(pos + Vector3.new(0, 14, 0), pos + Vector3.new(0, 14, 0) + dir) * CFrame.new(0, 0, -1.6)
	Kit.box(m, "Arm", Vector3.new(0.4, 0.4, 3.4), armCf, COL.metal, Enum.Material.Metal)
	local head = Kit.box(m, "LampHead", Vector3.new(1.6, 0.6, 1.6), armCf * CFrame.new(0, -0.4, -1.6), COL.lamp, Enum.Material.SmoothPlastic, {
		CanCollide = false, Attrs = { Glow = true },
	})
	if not broken then
		-- a wide warm pool on the road below
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 125
		light.Range = 46
		light.Brightness = 3.4
		light.Color = COL.lamp
		light.Shadows = rng:NextNumber() < 0.5 -- half cast shadows: looks the same, runs much faster
		light.Enabled = false
		light.Parent = head
		CollectionService:AddTag(light, "NightLight")
		CollectionService:AddTag(light, "StreetLight")
		if rng:NextNumber() < 0.4 then
			CollectionService:AddTag(light, "Flicker")
		end
		-- a soft halo around the head, so lamps read from far away in the fog
		local halo = Instance.new("PointLight")
		halo.Range = 9
		halo.Brightness = 0.9
		halo.Color = COL.lamp
		halo.Shadows = false
		halo.Enabled = false
		halo.Parent = head
		CollectionService:AddTag(halo, "NightLight")
		CollectionService:AddTag(halo, "StreetLight")
	end
	return m
end

-- a sagging string of warm bulbs between two points; every 3rd bulb gives real light
local function bulbString(folder, a, b, count, sag)
	local m = Kit.model(folder, "BulbString")
	sag = sag or 2.5
	local prev
	for i = 0, count do
		local t = i / count
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		if prev then
			local mid = (prev + p) / 2
			Kit.box(m, "Wire", Vector3.new(0.08, 0.08, (p - prev).Magnitude), CFrame.lookAt(mid, p), Color3.fromRGB(20, 20, 20), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false })
		end
		if i > 0 and i < count then
			local bulb = Kit.part({ Parent = m, Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = CFrame.new(p - Vector3.new(0, 0.3, 0)), Color = Color3.fromRGB(255, 196, 120), Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, Attrs = { Glow = true } })
			if i % 3 == 0 then
				local l = Instance.new("PointLight")
				l.Range = 12
				l.Brightness = 0.8
				l.Color = Color3.fromRGB(255, 190, 120)
				l.Enabled = false
				l.Parent = bulb
				CollectionService:AddTag(l, "NightLight")
				CollectionService:AddTag(l, "StreetLight")
			else
				-- dummy light so the bulb still turns neon with the others
				local l = Instance.new("PointLight")
				l.Range = 0.1
				l.Brightness = 0
				l.Enabled = false
				l.Parent = bulb
				CollectionService:AddTag(l, "NightLight")
				CollectionService:AddTag(l, "StreetLight")
			end
		end
		prev = p
	end
	return m
end
Props.bulbString = bulbString

local function powerPole(folder, pos)
	Kit.cylinder(folder, "PowerPole", 22, 1.1, CFrame.new(pos + Vector3.new(0, 11, 0)) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-3, 3))), COL.bark, Enum.Material.Wood)
	Kit.box(folder, "CrossArm", Vector3.new(8, 0.6, 0.6), CFrame.lookAt(pos + Vector3.new(0, 20, 0), Vector3.new(0, 20, 0)), COL.bark, Enum.Material.Wood)
	return pos + Vector3.new(0, 20.3, 0)
end

local function wire(folder, a, b)
	local mid = (a + b) / 2 - Vector3.new(0, 1.4, 0)   -- a little sag
	for _, seg in ipairs({ { a, mid }, { mid, b } }) do
		local p0, p1 = seg[1], seg[2]
		Kit.box(folder, "Wire", Vector3.new(0.12, 0.12, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), Color3.fromRGB(20, 20, 20), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
	end
end

local function car(folder, cf, color, wrecked)
	local m = Kit.model(folder, wrecked and "WreckedCar" or "OldCar")
	local tilt = wrecked and CFrame.Angles(math.rad(rng:NextNumber(-4, 4)), 0, math.rad(rng:NextNumber(-6, 6))) or CFrame.new()
	local base = cf * tilt
	-- the body rides on the wheels (lift), wheels stick out past the body so they read as wheels
	local lift = base * CFrame.new(0, 0.8, 0)
	Kit.box(m, "Body", Vector3.new(7, 2.6, 15), lift * CFrame.new(0, 2.2, 0), color, Enum.Material.Metal)
	Kit.box(m, "Cabin", Vector3.new(6.4, 2.4, 7), lift * CFrame.new(0, 4.6, 1), color, Enum.Material.Metal)
	Kit.box(m, "Windshield", Vector3.new(6, 2, 0.2), lift * CFrame.new(0, 4.6, -2.55), Color3.fromRGB(40, 50, 55), Enum.Material.Glass, { Transparency = wrecked and 0.75 or 0.35 })
	Kit.box(m, "Bumper", Vector3.new(7.2, 0.8, 0.6), lift * CFrame.new(0, 1.3, -7.6), COL.metal, Enum.Material.Metal)
	Kit.box(m, "Bumper", Vector3.new(7.2, 0.8, 0.6), lift * CFrame.new(0, 1.3, 7.6), COL.metal, Enum.Material.Metal)
	Kit.box(m, "Chassis", Vector3.new(6, 0.5, 12), base * CFrame.new(0, 1.35, 0), Color3.fromRGB(30, 30, 32), Enum.Material.Metal, { CanCollide = false })
	for _, wx in ipairs({ -3.6, 3.6 }) do
		for _, wz in ipairs({ -4.6, 4.6 }) do
			local flat = wrecked and rng:NextNumber() < 0.5
			local r = flat and 1.2 or 1.5
			Kit.cylinder(m, "Wheel", 1.1, r * 2, base * CFrame.new(wx, flat and 1.05 or r, wz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic)
			Kit.cylinder(m, "Hubcap", 0.12, r, base * CFrame.new(wx + (wx > 0 and 0.56 or -0.56), flat and 1.05 or r, wz) * CFrame.Angles(0, 0, math.rad(90)), wrecked and Color3.fromRGB(110, 80, 60) or Color3.fromRGB(185, 185, 190), Enum.Material.Metal, { CanCollide = false })
		end
	end
	if wrecked then
		Kit.box(m, "Rust", Vector3.new(3, 0.1, 4), lift * CFrame.new(1, 3.52, -4), Color3.fromRGB(110, 60, 35), Enum.Material.CorrodedMetal, { CanCollide = false })
	end
	return m
end

local function bench(folder, cf)
	local seat = Kit.part({ ClassName = "Seat", Parent = folder, Name = "Bench", Size = Vector3.new(6, 0.4, 1.8), CFrame = cf * CFrame.new(0, 1.6, 0), Color = COL.wood, Material = Enum.Material.WoodPlanks })
	CollectionService:AddTag(seat, "Sittable")
	Kit.box(folder, "BenchBack", Vector3.new(6, 1.8, 0.3), cf * CFrame.new(0, 2.9, 0.8), COL.wood, Enum.Material.WoodPlanks)
	for _, s in ipairs({ -2.5, 2.5 }) do
		Kit.box(folder, "BenchLeg", Vector3.new(0.3, 1.6, 1.6), cf * CFrame.new(s, 0.8, 0), COL.metal, Enum.Material.Metal)
	end
end

local function fenceRun(folder, a, b, broken)
	local dir = b - a
	local n = math.floor(dir.Magnitude / 4)
	for i = 0, n do
		if not (broken and rng:NextNumber() < 0.18) then
			local p = a + dir * (i / math.max(n, 1))
			Kit.box(folder, "Picket", Vector3.new(0.6, 3.6, 0.3), CFrame.lookAt(p + Vector3.new(0, 1.8, 0), p + Vector3.new(0, 1.8, 0) + dir.Unit) * CFrame.Angles(0, math.rad(90), broken and math.rad(rng:NextNumber(-12, 12)) or 0), Color3.fromRGB(222, 216, 200), Enum.Material.Wood)
		end
	end
	for _, y in ipairs({ 1.2, 2.8 }) do
		Kit.box(folder, "Rail", Vector3.new(0.3, 0.4, dir.Magnitude), CFrame.lookAt((a + b) / 2 + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)), Color3.fromRGB(222, 216, 200), Enum.Material.Wood)
	end
end

local function mailbox(folder, pos, name)
	Kit.box(folder, "MailPost", Vector3.new(0.5, 3.6, 0.5), CFrame.new(pos + Vector3.new(0, 1.8, 0)), COL.wood, Enum.Material.Wood)
	local box = Kit.box(folder, "Mailbox", Vector3.new(1.4, 1.3, 2.4), CFrame.new(pos + Vector3.new(0, 4.1, 0)), Color3.fromRGB(70, 70, 76), Enum.Material.Metal)
	box:SetAttribute("Owner", name)
end

local function playground(folder, center)
	-- swing set facing the square
	local frameColor = Color3.fromRGB(140, 50, 45)
	for _, s in ipairs({ -6, 6 }) do
		for _, lean in ipairs({ -1, 1 }) do
			Kit.box(folder, "SwingLeg", Vector3.new(0.5, 10.5, 0.5), CFrame.new(center + Vector3.new(s, 5, lean * 1.8)) * CFrame.Angles(math.rad(lean * 20), 0, 0), frameColor, Enum.Material.Metal)
		end
	end
	Kit.box(folder, "SwingBar", Vector3.new(13, 0.5, 0.5), CFrame.new(center + Vector3.new(0, 10, 0)), frameColor, Enum.Material.Metal)
	for _, x in ipairs({ -3, 3 }) do
		for _, side in ipairs({ -0.9, 0.9 }) do
			Kit.box(folder, "Chain", Vector3.new(0.1, 7, 0.1), CFrame.new(center + Vector3.new(x + side, 6.5, 0)), COL.metal, Enum.Material.Metal, { CanCollide = false })
		end
		local seat = Kit.box(folder, "SwingSeat", Vector3.new(2.4, 0.3, 1.2), CFrame.new(center + Vector3.new(x, 3, 0)), Color3.fromRGB(40, 40, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
		CollectionService:AddTag(seat, "Swing")   -- the client sways these on their own at night
	end
	-- slide
	Kit.box(folder, "SlideLadder", Vector3.new(2.4, 7, 0.4), CFrame.new(center + Vector3.new(14, 3.5, 4)) * CFrame.Angles(math.rad(-15), 0, 0), frameColor, Enum.Material.Metal)
	Kit.box(folder, "SlideTop", Vector3.new(3, 0.4, 3), CFrame.new(center + Vector3.new(14, 7, 5.5)), frameColor, Enum.Material.Metal)
	Kit.box(folder, "Slide", Vector3.new(2.6, 0.3, 12), CFrame.new(center + Vector3.new(14, 3.7, 11.5)) * CFrame.Angles(math.rad(-32), 0, 0), Color3.fromRGB(200, 170, 60), Enum.Material.SmoothPlastic)
end

local function waterTower(folder, pos)
	local m = Kit.model(folder, "WaterTower")
	for _, off in ipairs({ Vector3.new(-6, 0, -6), Vector3.new(6, 0, -6), Vector3.new(-6, 0, 6), Vector3.new(6, 0, 6) }) do
		Kit.box(m, "Leg", Vector3.new(1.2, 40, 1.2), CFrame.new(pos + off + Vector3.new(0, 20, 0)), COL.metal, Enum.Material.CorrodedMetal)
	end
	Kit.cylinder(m, "Tank", 16, 20, CFrame.new(pos + Vector3.new(0, 47, 0)), Color3.fromRGB(150, 150, 145), Enum.Material.CorrodedMetal)
	Kit.cylinder(m, "Cap", 3, 14, CFrame.new(pos + Vector3.new(0, 56.5, 0)), Color3.fromRGB(120, 120, 118), Enum.Material.CorrodedMetal)
	local plate = Kit.box(m, "Name", Vector3.new(14, 4, 0.2), CFrame.lookAt(pos + Vector3.new(0, 47, 0), Vector3.new(0, 47, 0)) * CFrame.new(0, 0, -10.05), Color3.fromRGB(150, 150, 145), Enum.Material.CorrodedMetal, { Transparency = 1, CanCollide = false })
	Kit.sign(plate, "STAYVILLE", Color3.fromRGB(70, 66, 60), Enum.Font.Fondamento)
end

local function welcomeSign(folder, pos, facing)
	local cf = CFrame.lookAt(pos, pos + facing)
	for _, s in ipairs({ -6, 6 }) do
		Kit.box(folder, "SignPost", Vector3.new(0.8, 9, 0.8), cf * CFrame.new(s, 4.5, 0), COL.wood, Enum.Material.Wood)
	end
	local board = Kit.box(folder, "WelcomeSign", Vector3.new(15, 5, 0.6), cf * CFrame.new(0, 7, 0), Color3.fromRGB(222, 214, 190), Enum.Material.Wood)
	Kit.sign(board, "WELCOME TO STAYVILLE", Color3.fromRGB(60, 50, 40), Enum.Font.Fondamento)
	local sub = Kit.box(folder, "WelcomeSub", Vector3.new(15, 1.4, 0.2), cf * CFrame.new(0, 4.6, -0.3), Color3.fromRGB(222, 214, 190), Enum.Material.Wood, { Transparency = 1, CanCollide = false })
	Kit.sign(sub, "Population: you", Color3.fromRGB(110, 40, 40), Enum.Font.Fondamento)
end

local function fallenTree(folder, pos)
	-- lies across the south road: the way out is blocked
	Kit.cylinder(folder, "FallenTrunk", 46, 3.2, CFrame.new(pos + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, math.rad(78), 0) * CFrame.Angles(0, 0, math.rad(90)), COL.bark, Enum.Material.Wood)
	for i = 1, 5 do
		Kit.box(folder, "FallenBranch", Vector3.new(0.6, 7, 0.6), CFrame.new(pos + Vector3.new(-18 + i * 7, 4, rng:NextNumber(-2, 2))) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.8, 0.8)), COL.bark, Enum.Material.Wood, { CanCollide = false })
	end
	Kit.cylinder(folder, "Stump", 5, 3.6, CFrame.new(pos + Vector3.new(-22, 2.5, -4)), COL.bark, Enum.Material.Wood)
end


Props.straightRoad = straightRoad
Props.streetLamp = streetLamp
Props.powerPole = powerPole
Props.wire = wire
Props.car = car
Props.bench = bench
Props.fenceRun = fenceRun
Props.mailbox = mailbox
Props.playground = playground
Props.waterTower = waterTower
Props.welcomeSign = welcomeSign
Props.fallenTree = fallenTree
return Props
