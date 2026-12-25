-- STAYVILLE: the six houses. Each one is designed separately: its own shape, roof, porch,
-- floor plan, colours and furniture. They all use HouseKit + Furniture, so doors, curtains,
-- lights, hiding spots and tracking work the same everywhere.
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local HK = require(script.Parent:WaitForChild("HouseKit"))
local F = require(script.Parent:WaitForChild("Furniture"))
local Layout = require(script.Parent:WaitForChild("Layout"))

local Houses = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- interior helpers
local function wallX(H, z, x0, x1, fy, doors, color)
	local mid = (x0 + x1) / 2
	local ops = {}
	for _, x in ipairs(doors or {}) do
		table.insert(ops, { x = x - mid, w = 4.4, y0 = 0, y1 = 8.2 })
	end
	Kit.wall(H.furn, "Partition", x1 - x0, 11, 0.5, H:at(mid, fy or 1, z), color, Enum.Material.SmoothPlastic, ops)
	H.doorways = H.doorways or {}
	for _, x in ipairs(doors or {}) do
		Kit.box(H.furn, "DoorwayTrim", Vector3.new(5.2, 0.5, 0.7), H:at(x, (fy or 1) + 8.45, z), HK.C.trim, Enum.Material.Wood)
		table.insert(H.doorways, { x = x, z = z, fy = fy or 1, axis = "z" })
	end
end

local function wallZ(H, x, z0, z1, fy, doors, color)
	local mid = (z0 + z1) / 2
	local ops = {}
	for _, z in ipairs(doors or {}) do
		table.insert(ops, { x = -(z - mid), w = 4.4, y0 = 0, y1 = 8.2 })
	end
	Kit.wall(H.furn, "Partition", z1 - z0, 11, 0.5, H:at(x, fy or 1, mid, 90), color, Enum.Material.SmoothPlastic, ops)
	H.doorways = H.doorways or {}
	for _, z in ipairs(doors or {}) do
		Kit.box(H.furn, "DoorwayTrim", Vector3.new(0.7, 0.5, 5.2), H:at(x, (fy or 1) + 8.45, z), HK.C.trim, Enum.Material.Wood)
		table.insert(H.doorways, { x = x, z = z, fy = fy or 1, axis = "x" })
	end
end

local function put(H, fn, x, z, yaw, fy, ...)
	return fn(H.furn, H:at(x, fy or 1, z, yaw or 0), ...)
end

local function stairs(H, x, z0, fy, steps, run, rise, width, color)
	for i = 1, steps do
		local h = i * rise
		Kit.box(H.furn, "Step", Vector3.new(width, h, run), H:at(x, fy + h / 2, z0 + (i - 0.5) * run), color, Enum.Material.WoodPlanks)
	end
	-- handrail on the open side
	local len = steps * run
	local ang = math.atan(rise / run)
	Kit.box(H.furn, "Handrail", Vector3.new(0.25, 0.25, len / math.cos(ang)), H:at(x + width / 2 + 0.1, fy + steps * rise / 2 + 3, z0 + len / 2) * CFrame.Angles(-ang, 0, 0), HK.C.woodDark, Enum.Material.Wood, { CanCollide = false })
end

local function simpleCar(parent, cf, color)
	local m = Kit.model(parent, "Car")
	Kit.box(m, "Body", Vector3.new(7, 2.4, 15), cf * CFrame.new(0, 2.1, 0), color, Enum.Material.Metal)
	Kit.box(m, "Cabin", Vector3.new(6.4, 2.3, 7), cf * CFrame.new(0, 4.4, 1), color, Enum.Material.Metal)
	Kit.box(m, "Windshield", Vector3.new(6, 1.9, 0.2), cf * CFrame.new(0, 4.4, -2.55), rgb(40, 50, 56), Enum.Material.Glass, { Transparency = 0.3 })
	for _, wx in ipairs({ -3.4, 3.4 }) do
		for _, wz in ipairs({ -4.6, 4.6 }) do
			Kit.cylinder(m, "Wheel", 1.2, 2.8, cf * CFrame.new(wx, 1.4, wz) * CFrame.Angles(0, 0, math.rad(90)), rgb(25, 25, 25), Enum.Material.SmoothPlastic)
		end
	end
	return m
end
Houses.simpleCar = simpleCar

---------------------------------------------------------------- 1. Blue House: Cape Cod with dormers
local function blueHouse(parent, cf)
	local H = HK.House(parent, "Blue House", cf, {
		siding = rgb(93, 122, 153), roofColor = rgb(58, 62, 72), interior = rgb(222, 214, 196),
		curtain = rgb(206, 186, 150), floorColor = rgb(132, 98, 68),
	})
	local inner = rgb(222, 214, 196)
	local main = {
		x = 0, z = 0, w = 34, d = 26,
		front = { { t = "door", name = "Front", at = 0 }, { t = "win", at = -10, shutters = true, shutterColor = rgb(32, 44, 70), flowerBox = true }, { t = "win", at = 10, shutters = true, shutterColor = rgb(32, 44, 70), flowerBox = true } },
		back = { { t = "win", at = -13 }, { t = "win", at = 10, w = 2.5, y0 = 5.5 } },
		left = { { t = "win", at = -6 }, { t = "win", at = 10.5 } },
		right = { { t = "door", name = "Back", at = -6 }, { t = "win", at = 6, w = 2.5, y0 = 5.5 } },
		roof = { kind = "gable", axis = "x", pitch = 42 },
	}
	H:block(main)
	H:dormer(main, -9)
	H:dormer(main, 9)
	H:porch(-13, { x = 0, w = 14, depth = 6, posts = 3, rail = true })

	wallX(H, 1, -16.2, 16.2, 1, { -1, 4 }, inner)
	wallZ(H, 2, 1, 12.2, 1, {}, inner)
	-- living room
	put(H, F.rug, -7, -5.5, 0, 1, 10, 7, rgb(140, 60, 56), rgb(170, 90, 70))
	put(H, F.sofa, -7, -1.2, 0, 1, rgb(120, 130, 150), 7)
	put(H, F.coffeeTable, -7, -6)
	put(H, F.tv, -6.2, -11.2, 180, 1, true)
	put(H, F.armchair, -14, -5, -90, 1, rgb(150, 110, 80))
	put(H, F.floorLamp, -15, -11, 0, 1, true)
	put(H, F.bookshelf, -14, 0, 0, 1, 4)
	F.picture(H.furn, H:at(-7, 7.5, 0.7), 4, 2.6, rgb(120, 150, 120))
	H:examine(F.clock(H.furn, H:at(-1, 8, 0.7)), "The clock says 3:16. It always says 3:16.")
	H:ceilingLight(-7, -5)
	-- kitchen
	put(H, F.kitchen, 11, -0.4, 0, 1, 8, 2, -2)
	put(H, F.fridge, 14.6, -10.9, -90)
	put(H, F.diningSet, 9, -6, 0, 1, 4)
	H:ceilingLight(9, -6)
	-- bedroom
	local under = put(H, F.bed, -11.7, 6.4, -90, 1, true, rgb(70, 90, 130))
	H:hide(under, "UnderBed", Vector3.new(5, 1.4, 7))
	put(H, F.nightstand, -15.2, 11.1, 0, 1, true)
	local ward = put(H, F.wardrobe, 0.45, 9, 90)
	H:hide(ward, "Wardrobe")
	put(H, F.dresser, -7.5, 11.2)
	H:ceilingLight(-7, 7)
	-- bathroom
	local tub = put(H, F.bathtub, 10, 10.6)
	H:hide(tub, "Tub", Vector3.new(5, 2.5, 2.4))
	put(H, F.toilet, 15, 4, 90)
	put(H, F.vanity, 9, 2.15, 180)
	put(H, F.washer, 14.5, 10.5)
	H:ceilingLight(9, 6)
	return H
end

---------------------------------------------------------------- 2. Red House: L-shaped farmhouse with a wraparound porch
local function redHouse(parent, cf)
	local H = HK.House(parent, "Red House", cf, {
		siding = rgb(146, 56, 48), roofColor = rgb(52, 48, 48), interior = rgb(230, 220, 196),
		curtain = rgb(232, 224, 200), floorColor = rgb(110, 78, 54),
	})
	local inner = rgb(230, 220, 196)
	local shut = rgb(36, 36, 36)
	H:block({
		x = 0, z = 0, w = 36, d = 24,
		front = { { t = "door", name = "Front", at = -1, hinge = 1, color = rgb(40, 40, 40) }, { t = "win", at = -14, shutters = true, shutterColor = shut }, { t = "win", at = 4, shutters = true, shutterColor = shut }, { t = "win", at = 12, shutters = true, shutterColor = shut } },
		back = { { t = "win", at = -12, w = 2.5, y0 = 5.5 }, { t = "open", at = 9, w = 8, h = 9 } },
		left = { { t = "win", at = -9 }, { t = "win", at = 7, w = 2.5, y0 = 5.5 } },
		right = { { t = "win", at = -8 }, { t = "win", at = 7 } },
		roof = { kind = "gable", axis = "x", pitch = 38 },
	})
	H:block({
		x = 9, z = 21, w = 16, d = 18, skip = { front = true },
		back = { { t = "win", at = 14 } },
		left = { { t = "win", at = 22 } },
		right = { { t = "door", name = "Back", at = 24, hinge = 1 } },
		roof = { kind = "gable", axis = "z", pitch = 38 },
	})
	H:porch(-12, { x = 0, w = 36, depth = 7, posts = 5, rail = true })
	H:chimney(-18.9, -3, 23, rgb(140, 70, 56))

	wallZ(H, -4, -11.2, 11.2, 1, { -4 }, inner)
	wallX(H, 3, -17.2, -4, 1, { -14 }, inner)
	-- parlour with fireplace
	put(H, F.fireplace, -16, -3, -90, 1, true)
	put(H, F.rug, -11, -3, 90, 1, 9, 7, rgb(120, 40, 40), rgb(160, 120, 80))
	put(H, F.sofa, -9.5, -3, 90, 1, rgb(110, 84, 60), 7)
	put(H, F.coffeeTable, -12.5, -3, 90)
	put(H, F.armchair, -13, -9.5, 155, 1, rgb(80, 96, 70))
	put(H, F.bookshelf, -5, 0.5, 90, 1, 4)
	F.picture(H.furn, H:at(-4.3, 7, -9, 90), 3, 4, rgb(90, 70, 50))
	H:ceilingLight(-10.5, -4)
	-- bathroom
	local tub = put(H, F.bathtub, -12, 9.6)
	H:hide(tub, "Tub", Vector3.new(5, 2.5, 2.4))
	put(H, F.toilet, -5.5, 9.8)
	put(H, F.vanity, -8, 4.1, 180)
	H:ceilingLight(-10.5, 7)
	-- kitchen and dining
	put(H, F.kitchen, 0.5, 9.85, 0, 1, 7, 1, -2)
	put(H, F.kitchen, 15.85, 0, 90, 1, 8, nil, nil, { noUpper = false })
	put(H, F.fridge, 15.5, 9.8)
	put(H, F.diningSet, 6, -3, 0, 1, 4, rgb(150, 110, 70))
	put(H, F.plant, 15.5, -10, 0, 1, true)
	H:ceilingLight(6, -3)
	H:ceilingLight(9, 6)
	-- master bedroom in the wing
	local under = put(H, F.bed, 8.5, 24.7, 0, 1, true, rgb(140, 120, 90))
	H:hide(under, "UnderBed", Vector3.new(5, 1.4, 7))
	put(H, F.nightstand, 4.6, 28.3, 0, 1, true)
	put(H, F.nightstand, 12.6, 28.3, 0, 1, false)
	local ward = put(H, F.wardrobe, 3.1, 17, -90)
	H:hide(ward, "Wardrobe")
	put(H, F.dresser, 15.3, 16.5, 90)
	H:ceilingLight(9, 21)
	return H
end

---------------------------------------------------------------- 3. Mint House: craftsman bungalow, front gable, stone piers
local function mintHouse(parent, cf)
	local H = HK.House(parent, "Mint House", cf, {
		siding = rgb(128, 164, 146), roofColor = rgb(78, 76, 70), interior = rgb(238, 230, 206),
		trim = rgb(236, 228, 206), curtain = rgb(150, 110, 80), floorColor = rgb(140, 104, 70),
	})
	local inner = rgb(238, 230, 206)
	H:block({
		x = 0, z = 0, w = 34, d = 28,
		front = { { t = "door", name = "Front", at = 6, hinge = 1, color = rgb(120, 70, 40) }, { t = "win", at = -8, w = 6 }, { t = "win", at = 13, w = 3 } },
		back = { { t = "door", name = "Back", at = 9.5, hinge = 1 }, { t = "win", at = -4.5 }, { t = "win", at = 2.5, w = 2.5, y0 = 5.5 } },
		left = { { t = "win", at = -11, w = 3 }, { t = "win", at = 10.5 } },
		right = { { t = "win", at = -10 } },
		roof = { kind = "gable", axis = "z", pitch = 26, over = 3 },
	})
	H:porch(-14, { x = 2, w = 16, depth = 7, posts = 2, roof = "gable", stonePiers = true, pitch = 26 })
	H:chimney(-18.9, -4.5, 20, rgb(120, 110, 100))

	wallX(H, 2, -16.2, 16.2, 1, { -9, 2.5, 12.5 }, inner)
	wallZ(H, -2, 2, 13.2, 1, {}, inner)
	wallZ(H, 7, 2, 13.2, 1, {}, inner)
	-- living room
	put(H, F.fireplace, -15, -4.5, -90, 1, true)
	put(H, F.rug, -10, -4.5, 90, 1, 9, 8, rgb(70, 90, 70), rgb(180, 150, 100))
	put(H, F.sofa, -7, -4.5, 90, 1, rgb(150, 120, 80), 7)
	put(H, F.coffeeTable, -10.5, -4.5, 90)
	put(H, F.armchair, -11, -10.5, 146, 1, rgb(110, 60, 50))
	put(H, F.diningSet, 10, -4, 0, 1, 4, rgb(120, 84, 56))
	put(H, F.bookshelf, 15.3, -4, 90, 1, 4)
	put(H, F.floorLamp, 15, 0.5, 0, 1, true)
	put(H, F.plant, -15, -11.5)
	H:examine(F.picture(H.furn, H:at(-1, 7, 1.7), 3.4, 2.4, rgb(200, 180, 150)), "A family photo. Every face has been carefully scratched out.")
	H:ceilingLight(-9, -5)
	H:ceilingLight(9, -5)
	-- bedroom
	local under = put(H, F.bed, -10, 8.7, 0, 1, true, rgb(160, 150, 110))
	H:hide(under, "UnderBed", Vector3.new(5, 1.4, 7))
	put(H, F.nightstand, -14.5, 12.2, 0, 1, true)
	put(H, F.nightstand, -5.5, 12.2, 0, 1, false)
	local ward = put(H, F.wardrobe, -14.9, 4.8, -90)
	H:hide(ward, "Wardrobe")
	H:ceilingLight(-9, 8)
	-- bathroom
	local tub = put(H, F.bathtub, 2.5, 11.6)
	H:hide(tub, "Tub", Vector3.new(5, 2.5, 2.4))
	put(H, F.toilet, 5.75, 7, 90)
	put(H, F.vanity, -0.85, 5, -90)
	H:ceilingLight(2.5, 7)
	-- kitchen
	put(H, F.kitchen, 14.85, 9, 90, 1, 6, 0, 2, { noUpper = false })
	put(H, F.fridge, 8.8, 3.55, 180)
	H:ceilingLight(11.5, 7.5)
	return H
end

---------------------------------------------------------------- 4. Grey House: two-storey Victorian, long abandoned
local function greyHouse(parent, cf)
	local H = HK.House(parent, "Grey House", cf, {
		siding = rgb(118, 118, 114), roofColor = rgb(42, 42, 44), interior = rgb(150, 140, 120),
		trim = rgb(80, 80, 78), floorColor = rgb(92, 72, 56), abandoned = true, ceiling = rgb(160, 152, 138),
	})
	local inner = rgb(150, 140, 120)
	local b = {
		x = 0, z = 0, w = 28, d = 26, floors = 2,
		stairs = { x = -11.25, z0 = -3, z1 = 9.6 },
		front = {
			{ t = "door", name = "Front", at = -4, color = rgb(70, 66, 62) },
			{ t = "win", at = -11, boarded = true, broken = true }, { t = "win", at = 8, y1 = 9.2 },
			{ t = "win", at = -8, floor = 2 }, { t = "win", at = 0, floor = 2, broken = true }, { t = "win", at = 8, floor = 2 },
		},
		back = {
			{ t = "door", name = "Back", at = 8, hinge = 1 }, { t = "win", at = -6, boarded = true },
			{ t = "win", at = -8, floor = 2 }, { t = "win", at = 8, floor = 2, boarded = true },
		},
		left = { { t = "win", at = -5, boarded = true }, { t = "win", at = 6 }, { t = "win", at = 0, floor = 2 } },
		right = { { t = "win", at = -10 }, { t = "win", at = 6 }, { t = "win", at = 0, floor = 2, broken = true } },
		roof = { kind = "gable", axis = "x", pitch = 52 },
	}
	H:block(b)
	H:porch(-13, { x = 0, w = 28, depth = 7, posts = 4, rail = true, broken = true, postColor = rgb(90, 90, 88) })
	H:chimney(14.9, -5.5, 34, rgb(100, 90, 86))
	-- ivy creeping up the front
	for i = 1, 5 do
		Kit.box(H.model, "Ivy", Vector3.new(1.4, 6 + i * 1.6, 0.3), H:at(-13 + i * 0.9, (6 + i * 1.6) / 2, -13.3), rgb(54, 76, 44), Enum.Material.Grass, { CanCollide = false })
	end
	-- iron cresting on the ridge
	local ridgeY = 1 + 2 * 11.6 - 0.6 + 13 * math.tan(math.rad(52)) + 1.9
	for x = -12, 12, 2 do
		Kit.box(H.model, "Cresting", Vector3.new(0.15, 1.6, 0.15), H:at(x, ridgeY, 0), rgb(30, 30, 30), Enum.Material.Metal, { CanCollide = false })
	end

	local storey = 11.6
	local fy2 = 1 + storey
	stairs(H, -11.25, -9, 1, 12, 1.55, storey / 12, 4.2, rgb(96, 74, 56))
	-- ground floor
	wallX(H, 1, -8.6, 13.2, 1, { 2 }, inner)
	local sheet = put(H, F.piano, -4, -0.75)
	H:examine(sheet, "The sheet music is handwritten. The title is your name.")
	put(H, F.dustSheet, 2, -7, 0, 1, Vector3.new(7.5, 3, 3.4))
	put(H, F.dustSheet, 7.5, -9.5, 0, 1, Vector3.new(3.4, 3.6, 3.4))
	put(H, F.fireplace, 12, -5.5, 90, 1, false)
	put(H, F.rug, 3, -5, 0, 1, 9, 6, rgb(80, 50, 46), rgb(100, 70, 56))
	put(H, F.kitchen, 3.5, 9.85, 0, 1, 7, 2, -1.5, { cab = rgb(150, 140, 120), top = rgb(60, 58, 56) })
	put(H, F.fridge, 11.9, 3, 90, 1, rgb(190, 184, 160))
	put(H, F.diningSet, -3, 6, 0, 1, 2, rgb(90, 66, 48))
	Kit.box(H.furn, "TippedChair", Vector3.new(1.8, 0.35, 1.8), H:at(4, 0.9, 5, 30) * CFrame.Angles(math.rad(85), 0, 0), rgb(150, 120, 90), Enum.Material.Wood)
	H:examine(F.clock(H.furn, H:at(-1, 8, -12.1, 180)), "The pendulum is still moving. Nobody has lived here for years.")
	-- upper floor
	wallX(H, 1, -8.6, 13.2, fy2, { -4, 9 }, inner)
	wallZ(H, 6, 1, 12.2, fy2, { 4 }, inner)
	-- child's room (front)
	local u1 = put(H, F.bed, 8.4, -7, 90, fy2, false, rgb(170, 120, 140))
	H:hide(u1, "UnderBed", Vector3.new(3, 1.4, 7))
	put(H, F.toyChest, -3, -11, 0, fy2)
	put(H, F.rug, 2, -6, 0, fy2, 7, 5, rgb(130, 110, 140))
	local w1 = put(H, F.wardrobe, -11.9, -7.5, -90, fy2)
	H:hide(w1, "Wardrobe")
	-- master bedroom (back)
	local u2 = put(H, F.bed, -2, 7.7, 0, fy2, true, rgb(90, 70, 70))
	H:hide(u2, "UnderBed", Vector3.new(5, 1.4, 7))
	put(H, F.nightstand, -6.5, 11.2, 0, fy2, false)
	put(H, F.dresser, 3.5, 11.2, 0, fy2)
	-- bathroom (back right)
	local tub = put(H, F.bathtub, 9.6, 10.6, 0, fy2, true)
	H:hide(tub, "Tub", Vector3.new(5, 2.5, 2.4))
	put(H, F.toilet, 12.2, 3, 90, fy2)
	H:examine(put(H, F.vanity, 12.3, 7.3, 90, fy2), "The mirror is clean. Only the mirror.")
	return H
end

---------------------------------------------------------------- 5. Yellow House: long low ranch with a carport
local function yellowHouse(parent, cf)
	local H = HK.House(parent, "Yellow House", cf, {
		siding = rgb(214, 186, 96), roofColor = rgb(96, 76, 58), interior = rgb(236, 230, 214),
		curtain = rgb(120, 150, 170), floorColor = rgb(150, 120, 86),
	})
	local inner = rgb(236, 230, 214)
	H:block({
		x = 0, z = 0, w = 46, d = 22,
		front = { { t = "door", name = "Front", at = -6, color = rgb(70, 110, 90) }, { t = "win", at = -15, w = 9, y0 = 3.6, y1 = 8.4 }, { t = "win", at = 6 }, { t = "win", at = 16 } },
		back = { { t = "win", at = -16 }, { t = "win", at = -2, w = 2.5, y0 = 5.5 }, { t = "win", at = 6 } },
		left = { { t = "win", at = -5 } },
		right = { { t = "door", name = "Back", at = 4, hinge = 1 }, { t = "win", at = -5, w = 5 } },
		roof = { kind = "gable", axis = "x", pitch = 20, over = 2.4 },
	})
	-- brick wainscot across the front
	local brick = rgb(150, 84, 64)
	Kit.box(H.model, "Brick", Vector3.new(14.5, 3.4, 0.4), H:at(-15.75, 2.7, -11.2), brick, Enum.Material.Brick)
	Kit.box(H.model, "Brick", Vector3.new(26.5, 3.4, 0.4), H:at(9.75, 2.7, -11.2), brick, Enum.Material.Brick)
	-- carport on the right
	for _, z in ipairs({ -10, 10 }) do
		Kit.box(H.model, "CarportPost", Vector3.new(0.8, 10, 0.8), H:at(36.6, 5, z), HK.C.trim, Enum.Material.Wood)
	end
	Kit.box(H.model, "CarportRoof", Vector3.new(15, 0.6, 24), H:at(30, 10.4, 0) * CFrame.Angles(0, 0, math.rad(-4)), rgb(96, 76, 58), Enum.Material.Slate)
	Kit.box(H.model, "CarportSlab", Vector3.new(14, 0.3, 22), H:at(30, 0.15, 0), rgb(150, 146, 140), Enum.Material.Concrete)
	simpleCar(H.model, H:at(32.8, 0.3, 0, 180), rgb(110, 130, 120))

	wallX(H, 1, -22.2, 22.2, 1, { -11, -3, 8, 18 }, inner)
	wallZ(H, -8, 1, 10.2, 1, {}, inner)
	wallZ(H, 2, 1, 10.2, 1, {}, inner)
	wallZ(H, 14, 1, 10.2, 1, {}, inner)
	-- living room
	put(H, F.rug, -17.5, -5, 0, 1, 10, 7, rgb(180, 150, 90), rgb(200, 180, 120))
	put(H, F.sofa, -17.5, -1.4, 0, 1, rgb(120, 140, 110), 7)
	put(H, F.tv, -17.5, -9.1, 180, 1, false)
	put(H, F.coffeeTable, -17.5, -5.2)
	put(H, F.armchair, -21, -5, -90, 1, rgb(170, 120, 70))
	put(H, F.floorLamp, -21.5, -9.4, 0, 1, true)
	put(H, F.plant, -1.5, -9.2)
	H:ceilingLight(-11, -4.5)
	-- kitchen / dining
	put(H, F.kitchen, 20.85, -5.5, 90, 1, 6.4, 0, 2.6, { noUpper = true })
	put(H, F.fridge, 20.9, -0.9, 90)
	put(H, F.diningSet, 10, -4.6, 0, 1, 4, rgb(200, 170, 120))
	H:examine(F.picture(H.furn, H:at(4, 6.5, 0.7), 2, 2.6, rgb(250, 245, 230)), "A calendar. Every day is crossed out, all the way to the end of the year. Then it starts again.")
	H:ceilingLight(11, -4.5)
	-- master bedroom
	local under = put(H, F.bed, -17.7, 6, -90, 1, true, rgb(180, 120, 80))
	H:hide(under, "UnderBed", Vector3.new(5, 1.4, 7))
	put(H, F.nightstand, -21.2, 9.4, 0, 1, true)
	local ward = put(H, F.wardrobe, -9.55, 6.5, 90)
	H:hide(ward, "Wardrobe")
	H:ceilingLight(-15, 5.5)
	-- bathroom
	local tub = put(H, F.bathtub, -3, 8.6)
	H:hide(tub, "Tub", Vector3.new(5, 2.5, 2.4))
	put(H, F.toilet, 0.75, 4, 90)
	put(H, F.vanity, -6.85, 4.5, -90)
	H:ceilingLight(-3, 5.5)
	-- kid's room
	local u2 = put(H, F.bed, 9.25, 7.5, 90, 1, false, rgb(90, 130, 190))
	H:hide(u2, "UnderBed", Vector3.new(3, 1.4, 7))
	put(H, F.desk, 4.6, 9, 0, 1, true)
	put(H, F.toyChest, 12.4, 2.4, 180)
	H:ceilingLight(8, 5.5)
	-- utility room
	put(H, F.washer, 17, 9)
	put(H, F.coatRack, 21, 8.5)
	local pantry = put(H, F.wardrobe, 15.4, 4.8, -90, 1, rgb(200, 196, 186))
	H:hide(pantry, "Closet")
	H:ceilingLight(18, 5.5)
	return H
end

---------------------------------------------------------------- 6. Brown Cabin: log walls, stone chimney, front gable
local function cabin(parent, cf)
	local H = HK.House(parent, "Brown Cabin", cf, {
		siding = rgb(110, 78, 54), sidingMat = Enum.Material.Wood, roofColor = rgb(64, 72, 58), interior = rgb(150, 110, 76),
		trim = rgb(86, 62, 44), curtain = rgb(150, 60, 50), floorColor = rgb(110, 80, 56), foundation = rgb(110, 106, 98),
	})
	local inner = rgb(150, 110, 76)
	H:block({
		x = 0, z = 0, w = 26, d = 22, logs = true,
		front = { { t = "door", name = "Front", at = 0 }, { t = "win", at = -8 }, { t = "win", at = 8 } },
		back = { { t = "door", name = "Back", at = 4 }, { t = "win", at = -6 } },
		left = { { t = "win", at = -8 } },
		right = { { t = "win", at = -4, w = 4 }, { t = "win", at = 5 } },
		roof = { kind = "gable", axis = "z", pitch = 40, material = Enum.Material.WoodPlanks },
	})
	H:porch(-11, { x = 0, w = 14, depth = 6, posts = 2, rail = true, postColor = rgb(96, 70, 50) })
	-- stone chimney
	Kit.box(H.model, "Chimney", Vector3.new(4, 26, 4), H:at(-15, 13, -4), rgb(120, 116, 108), Enum.Material.Cobblestone)
	-- antlers over the door
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(H.model, "Antler", Vector3.new(0.3, 2, 0.3), H:at(s * 0.8, 11.4, -11.5) * CFrame.Angles(0, 0, s * -0.6), rgb(220, 210, 190), Enum.Material.SmoothPlastic, { CanCollide = false })
	end

	wallX(H, 2, -12.2, 12.2, 1, { -6, 4 }, inner)
	wallZ(H, -1, 2, 10.2, 1, {}, inner)
	wallZ(H, 7.5, 2, 10.2, 1, { 6 }, inner)
	-- main room
	put(H, F.fireplace, -11, -4, -90, 1, true)
	put(H, F.rug, -6, -4, 90, 1, 8, 6, rgb(100, 60, 40), rgb(140, 100, 60))
	put(H, F.sofa, -5, -4, 90, 1, rgb(120, 70, 50), 7)
	put(H, F.coffeeTable, -8, -4, 90)
	put(H, F.armchair, -8, -8.5, 150, 1, rgb(90, 80, 60))
	put(H, F.kitchen, 10.85, -3.5, 90, 1, 7, 0, 2.5, { noUpper = true, cab = rgb(120, 86, 60), top = rgb(90, 80, 70) })
	put(H, F.diningSet, 5, -6.5, 0, 1, 2, rgb(110, 80, 56))
	H:examine(F.picture(H.furn, H:at(5, 6.5, 1.7), 3, 2, rgb(60, 80, 60)), "A painting of this cabin. In the window, someone is standing exactly where you are.")
	H:ceilingLight(-5, -4)
	H:ceilingLight(6, -4)
	-- bedroom
	local under = put(H, F.bed, -8.2, 6, -90, 1, false, rgb(140, 50, 44))
	H:hide(under, "UnderBed", Vector3.new(3, 1.4, 7))
	local ward = put(H, F.wardrobe, -2.55, 7, 90)
	H:hide(ward, "Wardrobe")
	H:ceilingLight(-6, 6)
	-- mudroom and tiny bathroom
	local pantry = put(H, F.wardrobe, 0.55, 5, -90, 1, rgb(110, 80, 56))
	H:hide(pantry, "Closet")
	put(H, F.coatRack, 5.8, 3)
	put(H, F.toilet, 11, 9.2)
	put(H, F.vanity, 11.3, 4.5, 90)
	H:ceilingLight(3, 6)
	H:ceilingLight(10, 6)
	return H
end

local BUILDERS = {
	Blue = { fn = blueHouse, d = 26 },
	Red = { fn = redHouse, d = 24 },
	Mint = { fn = mintHouse, d = 28 },
	Grey = { fn = greyHouse, d = 26 },
	Yellow = { fn = yellowHouse, d = 22 },
	Cabin = { fn = cabin, d = 22 },
}

function Houses.Build(parent)
	local list = {}
	for _, h in ipairs(Layout.HOUSES) do
		local def = BUILDERS[h.id]
		local cf = Layout.houseCFrame(h, def.d)
		local house = def.fn(parent, cf)
		house.layout = h
		house.depth = def.d
		table.insert(list, house)
	end
	return list
end

return Houses
