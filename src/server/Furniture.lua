-- STAYVILLE: furniture. Every function takes (parent, cf, ...) where cf is the item's footprint
-- centre at floor level and the item "faces" -Z of cf (the side you sit on / use). Its back is +Z.
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))

local F = {}

local WOOD = Color3.fromRGB(122, 88, 60)
local WOOD_DARK = Color3.fromRGB(80, 58, 42)
local WOOD_LIGHT = Color3.fromRGB(176, 140, 102)
local WHITE = Color3.fromRGB(236, 234, 228)
local PORCELAIN = Color3.fromRGB(242, 242, 238)
local METAL = Color3.fromRGB(160, 160, 166)
local DARK = Color3.fromRGB(30, 30, 32)
local LAMP = Color3.fromRGB(255, 210, 150)

local function b(p, name, size, cf, color, mat, extra)
	return Kit.box(p, name, size, cf, color, mat or Enum.Material.SmoothPlastic, extra)
end

local function ellipsoid(p, name, size, cf, color, mat)
	local part = b(p, name, size, cf, color, mat, { CanCollide = false })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- a real seat (players can sit; SocialService adds a "Sit" prompt to every Sittable)
local function seat(p, size, cf, color, mat)
	local s = Kit.part({ ClassName = "Seat", Parent = p, Name = "Seat", Size = size, CFrame = cf, Color = color, Material = mat or Enum.Material.Fabric })
	CollectionService:AddTag(s, "Sittable")
	return s
end
F.seat = seat

local function lamp(part, range, brightness, lit, color)
	if lit then
		local l = Kit.light(part, color or LAMP, range, brightness, { "HouseLight" })
		l.Enabled = false
		part:SetAttribute("Glow", true)
	end
end

---------------------------------------------------------------- living room
function F.rug(p, cf, w, d, color, border)
	b(p, "Rug", Vector3.new(w, 0.08, d), cf * CFrame.new(0, 0.04, 0), color, Enum.Material.Fabric, { CanCollide = false })
	if border then
		b(p, "RugInner", Vector3.new(w - 1.2, 0.09, d - 1.2), cf * CFrame.new(0, 0.045, 0), border, Enum.Material.Fabric, { CanCollide = false })
	end
end

function F.sofa(p, cf, color, width)
	width = width or 7
	b(p, "SofaBase", Vector3.new(width, 1.3, 3), cf * CFrame.new(0, 0.65, 0), color:Lerp(DARK, 0.2), Enum.Material.Fabric)
	b(p, "SofaBack", Vector3.new(width, 2.6, 0.9), cf * CFrame.new(0, 2.1, 1.05), color, Enum.Material.Fabric)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "SofaArm", Vector3.new(0.8, 2.2, 3), cf * CFrame.new(s * (width / 2 - 0.4), 1.4, 0), color, Enum.Material.Fabric)
	end
	local n = width >= 6 and 2 or 1
	for i = 1, n do
		local x = (n == 1) and 0 or ((i - 1.5) * (width - 1.6) / 2)
		seat(p, Vector3.new((width - 1.6) / n - 0.1, 0.6, 2.2), cf * CFrame.new(x, 1.6, -0.3), color, Enum.Material.Fabric)
	end
	-- throw pillow
	b(p, "Pillow", Vector3.new(1.2, 1.2, 0.4), cf * CFrame.new(width / 2 - 1.5, 2.3, 0.4) * CFrame.Angles(math.rad(-15), 0, math.rad(10)), Color3.fromRGB(200, 180, 140), Enum.Material.Fabric, { CanCollide = false })
end

function F.armchair(p, cf, color)
	b(p, "ChairBase", Vector3.new(3, 1.3, 3), cf * CFrame.new(0, 0.65, 0), color:Lerp(DARK, 0.2), Enum.Material.Fabric)
	b(p, "ChairBack", Vector3.new(3, 2.8, 0.8), cf * CFrame.new(0, 2.2, 1.1), color, Enum.Material.Fabric)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "ChairArm", Vector3.new(0.6, 2, 3), cf * CFrame.new(s * 1.2, 1.4, 0), color, Enum.Material.Fabric)
	end
	seat(p, Vector3.new(1.8, 0.5, 2.2), cf * CFrame.new(0, 1.55, -0.3), color, Enum.Material.Fabric)
end

function F.coffeeTable(p, cf)
	b(p, "TableTop", Vector3.new(4, 0.3, 2.4), cf * CFrame.new(0, 1.5, 0), WOOD, Enum.Material.Wood)
	for _, x in ipairs({ -1.7, 1.7 }) do
		for _, z in ipairs({ -0.9, 0.9 }) do
			b(p, "Leg", Vector3.new(0.3, 1.35, 0.3), cf * CFrame.new(x, 0.68, z), WOOD_DARK, Enum.Material.Wood)
		end
	end
	b(p, "Magazine", Vector3.new(1.2, 0.06, 1.6), cf * CFrame.new(-0.8, 1.68, 0.2) * CFrame.Angles(0, 0.4, 0), Color3.fromRGB(180, 60, 50), Enum.Material.SmoothPlastic, { CanCollide = false })
	b(p, "Mug", Vector3.new(0.4, 0.5, 0.4), cf * CFrame.new(1, 1.9, -0.3), WHITE, Enum.Material.SmoothPlastic, { CanCollide = false })
end

function F.tv(p, cf, old)
	b(p, "TVStand", Vector3.new(5, 2, 1.8), cf * CFrame.new(0, 1, 0), WOOD_DARK, Enum.Material.Wood)
	if old then
		local set = b(p, "TV", Vector3.new(3.2, 2.6, 2.6), cf * CFrame.new(0, 3.3, 0), Color3.fromRGB(90, 70, 50), Enum.Material.Wood)
		b(p, "Screen", Vector3.new(2.4, 1.9, 0.1), set.CFrame * CFrame.new(-0.2, 0, -1.3), Color3.fromRGB(40, 48, 46), Enum.Material.Glass)
		for _, s in ipairs({ -1, 1 }) do
			b(p, "Antenna", Vector3.new(0.08, 1.8, 0.08), set.CFrame * CFrame.new(s * 0.4, 1.9, 0) * CFrame.Angles(0, 0, s * 0.4), METAL, Enum.Material.Metal, { CanCollide = false })
		end
		return set
	end
	local set = b(p, "TV", Vector3.new(4.4, 2.6, 0.3), cf * CFrame.new(0, 3.4, 0.4), DARK, Enum.Material.SmoothPlastic)
	return set
end

function F.bookshelf(p, cf, w)
	w = w or 4
	b(p, "ShelfBack", Vector3.new(w, 7, 0.2), cf * CFrame.new(0, 3.5, 0.6), WOOD_DARK, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "ShelfSide", Vector3.new(0.25, 7, 1.4), cf * CFrame.new(s * (w / 2 - 0.12), 3.5, 0), WOOD_DARK, Enum.Material.Wood)
	end
	local colors = { Color3.fromRGB(140, 50, 44), Color3.fromRGB(46, 70, 110), Color3.fromRGB(70, 100, 60), Color3.fromRGB(180, 150, 90), Color3.fromRGB(90, 60, 100) }
	for i = 0, 3 do
		local y = 0.2 + i * 1.75
		b(p, "Shelf", Vector3.new(w - 0.3, 0.15, 1.3), cf * CFrame.new(0, y, 0), WOOD_DARK, Enum.Material.Wood)
		if i < 3 then
			-- a row of books (two blocks of colour read as many spines from a distance)
			b(p, "Books", Vector3.new(w * 0.45, 1.2, 1), cf * CFrame.new(-w * 0.22, y + 0.68, 0), colors[(i % 5) + 1], Enum.Material.SmoothPlastic, { CanCollide = false })
			b(p, "Books", Vector3.new(w * 0.3, 1.05, 1), cf * CFrame.new(w * 0.2, y + 0.6, 0), colors[((i + 2) % 5) + 1], Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
end

function F.fireplace(p, cf, lit)
	local brick = Color3.fromRGB(136, 74, 60)
	b(p, "Hearth", Vector3.new(7, 0.4, 2.6), cf * CFrame.new(0, 0.2, -0.6), Color3.fromRGB(110, 106, 100), Enum.Material.Slate)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "FireplaceSide", Vector3.new(1.6, 4.6, 1.6), cf * CFrame.new(s * 2.4, 2.3, 0.4), brick, Enum.Material.Brick)
	end
	b(p, "FireplaceTop", Vector3.new(6.4, 1.4, 1.6), cf * CFrame.new(0, 5.3, 0.4), brick, Enum.Material.Brick)
	b(p, "Mantle", Vector3.new(7.2, 0.4, 2), cf * CFrame.new(0, 6.2, 0.2), WOOD_DARK, Enum.Material.Wood)
	b(p, "Chimney", Vector3.new(4.5, 4.8, 1), cf * CFrame.new(0, 8.8, 0.7), brick, Enum.Material.Brick)
	b(p, "Firebox", Vector3.new(3.2, 3.6, 0.3), cf * CFrame.new(0, 1.8, 1), Color3.fromRGB(26, 20, 18), Enum.Material.Slate)
	for i = -1, 1, 2 do
		Kit.cylinder(p, "FireLog", 2.4, 0.6, cf * CFrame.new(0, 0.7, 0.3 + i * 0.2) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), WOOD_DARK, Enum.Material.Wood)
	end
	local ember = b(p, "Embers", Vector3.new(1.8, 0.4, 0.8), cf * CFrame.new(0, 1.2, 0.3), Color3.fromRGB(255, 120, 40), lit and Enum.Material.Neon or Enum.Material.Slate, { CanCollide = false })
	if lit then
		local l = Kit.light(ember, Color3.fromRGB(255, 140, 70), 16, 1.8, { "HouseLight", "Flicker" })
		l.Enabled = false
	end
	-- mantle clock and candlesticks
	b(p, "MantleClock", Vector3.new(1, 1.2, 0.6), cf * CFrame.new(0, 7, 0.2), WOOD, Enum.Material.Wood, { CanCollide = false })
	for _, s in ipairs({ -1, 1 }) do
		b(p, "Candle", Vector3.new(0.25, 1, 0.25), cf * CFrame.new(s * 2.5, 6.9, 0.2), WHITE, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
end

function F.floorLamp(p, cf, lit)
	Kit.cylinder(p, "LampBase", 0.2, 1.4, cf * CFrame.new(0, 0.1, 0), DARK, Enum.Material.Metal)
	Kit.cylinder(p, "LampPole", 5, 0.2, cf * CFrame.new(0, 2.6, 0), METAL, Enum.Material.Metal, { CanCollide = false })
	local shade = Kit.cylinder(p, "LampShade", 1.4, 1.8, cf * CFrame.new(0, 5.4, 0), Color3.fromRGB(236, 216, 180), Enum.Material.Fabric, { CanCollide = false })
	lamp(shade, 14, 1, lit)
end

function F.tableLamp(p, cf, lit)
	Kit.cylinder(p, "LampBase", 0.8, 0.5, cf * CFrame.new(0, 0.4, 0), Color3.fromRGB(150, 120, 90), Enum.Material.SmoothPlastic, { CanCollide = false })
	local shade = Kit.cylinder(p, "LampShade", 0.9, 1.2, cf * CFrame.new(0, 1.2, 0), Color3.fromRGB(236, 216, 180), Enum.Material.Fabric, { CanCollide = false })
	lamp(shade, 10, 0.9, lit)
end

function F.plant(p, cf, big)
	local s = big and 1.4 or 1
	Kit.cylinder(p, "Pot", 1.2 * s, 1.2 * s, cf * CFrame.new(0, 0.6 * s, 0), Color3.fromRGB(150, 84, 60), Enum.Material.SmoothPlastic)
	ellipsoid(p, "Foliage", Vector3.new(2, 2.6, 2) * s, cf * CFrame.new(0, 2.2 * s, 0), Color3.fromRGB(70, 110, 60), Enum.Material.Grass)
end

-- wall-mounted: cf sits on the wall surface, picture faces -Z
function F.picture(p, cf, w, h, color)
	b(p, "Frame", Vector3.new(w + 0.4, h + 0.4, 0.15), cf, WOOD_DARK, Enum.Material.Wood, { CanCollide = false })
	return b(p, "Picture", Vector3.new(w, h, 0.05), cf * CFrame.new(0, 0, -0.1), color, Enum.Material.SmoothPlastic, { CanCollide = false })
end

function F.clock(p, cf)
	local face = Kit.cylinder(p, "Clock", 0.2, 1.6, cf * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-90)), WHITE, Enum.Material.SmoothPlastic, { CanCollide = false })
	b(p, "Hand", Vector3.new(0.08, 0.6, 0.05), cf * CFrame.new(0, 0.25, -0.12), DARK, nil, { CanCollide = false })
	b(p, "Hand", Vector3.new(0.45, 0.08, 0.05), cf * CFrame.new(0.2, 0, -0.12), DARK, nil, { CanCollide = false })
	return face
end

function F.piano(p, cf)
	b(p, "PianoBody", Vector3.new(6, 4.4, 2.2), cf * CFrame.new(0, 2.2, 0.4), DARK, Enum.Material.SmoothPlastic)
	b(p, "Keys", Vector3.new(5.2, 0.2, 0.9), cf * CFrame.new(0, 2.6, -0.9), WHITE, Enum.Material.SmoothPlastic)
	b(p, "KeyShelf", Vector3.new(5.6, 0.6, 1), cf * CFrame.new(0, 2.2, -0.9), DARK, Enum.Material.SmoothPlastic)
	seat(p, Vector3.new(3, 0.5, 1.3), cf * CFrame.new(0, 1.7, -2.4) * CFrame.Angles(0, math.pi, 0), DARK, Enum.Material.SmoothPlastic)
	return b(p, "SheetMusic", Vector3.new(1.4, 1, 0.05), cf * CFrame.new(0, 3.4, -0.65) * CFrame.Angles(math.rad(-12), 0, 0), WHITE, Enum.Material.SmoothPlastic, { CanCollide = false })
end

-- a dust sheet thrown over furniture (abandoned house)
function F.dustSheet(p, cf, size)
	ellipsoid(p, "DustSheet", size, cf * CFrame.new(0, size.Y / 2, 0), Color3.fromRGB(214, 208, 194), Enum.Material.Fabric).CanCollide = true
end

---------------------------------------------------------------- dining and kitchen
function F.diningSet(p, cf, chairs, tableColor)
	local tc = tableColor or WOOD
	b(p, "DiningTop", Vector3.new(5, 0.3, 3.2), cf * CFrame.new(0, 2.8, 0), tc, Enum.Material.Wood)
	for _, x in ipairs({ -2.2, 2.2 }) do
		for _, z in ipairs({ -1.3, 1.3 }) do
			b(p, "Leg", Vector3.new(0.3, 2.65, 0.3), cf * CFrame.new(x, 1.33, z), tc:Lerp(DARK, 0.3), Enum.Material.Wood)
		end
	end
	local spots = { { -1.2, -2.3, 180 }, { 1.2, -2.3, 180 }, { -1.2, 2.3, 0 }, { 1.2, 2.3, 0 } }
	for i = 1, math.min(chairs or 4, 4) do
		local s = spots[i]
		local ccf = cf * CFrame.new(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3]), 0)
		seat(p, Vector3.new(1.8, 0.35, 1.8), ccf * CFrame.new(0, 1.8, 0), WOOD_LIGHT, Enum.Material.Wood)
		b(p, "ChairBack", Vector3.new(1.8, 2.2, 0.25), ccf * CFrame.new(0, 3, 0.8), WOOD_LIGHT, Enum.Material.Wood)
		for _, lx in ipairs({ -0.7, 0.7 }) do
			b(p, "ChairLeg", Vector3.new(0.2, 1.7, 0.2), ccf * CFrame.new(lx, 0.85, 0), WOOD_DARK, Enum.Material.Wood, { CanCollide = false })
		end
	end
	-- place settings and a vase
	b(p, "Plate", Vector3.new(0.9, 0.06, 0.9), cf * CFrame.new(-1.2, 3, -0.8), WHITE, nil, { CanCollide = false })
	b(p, "Plate", Vector3.new(0.9, 0.06, 0.9), cf * CFrame.new(1.2, 3, 0.8), WHITE, nil, { CanCollide = false })
	Kit.cylinder(p, "Vase", 1, 0.6, cf * CFrame.new(0, 3.45, 0), Color3.fromRGB(70, 90, 120), Enum.Material.Glass, { CanCollide = false })
end

-- counter run along X, back against the wall (+Z). sinkAt / stoveAt are X offsets.
function F.kitchen(p, cf, len, sinkAt, stoveAt, colors)
	local cab = (colors and colors.cab) or Color3.fromRGB(210, 204, 190)
	local top = (colors and colors.top) or Color3.fromRGB(70, 70, 72)
	b(p, "Cabinets", Vector3.new(len, 3, 2.2), cf * CFrame.new(0, 1.5, 0), cab, Enum.Material.Wood)
	b(p, "Countertop", Vector3.new(len + 0.2, 0.25, 2.4), cf * CFrame.new(0, 3.12, -0.05), top, Enum.Material.Granite)
	b(p, "Backsplash", Vector3.new(len, 1.6, 0.15), cf * CFrame.new(0, 4, 1.05), Color3.fromRGB(226, 226, 220), Enum.Material.Marble, { CanCollide = false })
	if not (colors and colors.noUpper) then
		b(p, "UpperCabinets", Vector3.new(len, 2.2, 1.3), cf * CFrame.new(0, 6.4, 0.5), cab, Enum.Material.Wood)
	end
	-- cabinet doors (dark seams)
	local n = math.floor(len / 2)
	for i = 1, n - 1 do
		b(p, "Seam", Vector3.new(0.08, 2.6, 0.05), cf * CFrame.new(-len / 2 + i * len / n, 1.5, -1.12), cab:Lerp(DARK, 0.4), nil, { CanCollide = false })
	end
	if sinkAt then
		b(p, "Sink", Vector3.new(2.4, 0.2, 1.4), cf * CFrame.new(sinkAt, 3.26, -0.1), METAL, Enum.Material.Metal, { CanCollide = false })
		b(p, "Faucet", Vector3.new(0.2, 1, 0.2), cf * CFrame.new(sinkAt, 3.8, 0.6), METAL, Enum.Material.Metal, { CanCollide = false })
		b(p, "Spout", Vector3.new(0.2, 0.2, 0.7), cf * CFrame.new(sinkAt, 4.25, 0.35), METAL, Enum.Material.Metal, { CanCollide = false })
	end
	if stoveAt then
		b(p, "Stove", Vector3.new(2.8, 3.1, 2.3), cf * CFrame.new(stoveAt, 1.55, -0.02), WHITE, Enum.Material.SmoothPlastic)
		b(p, "StoveWindow", Vector3.new(1.8, 1, 0.05), cf * CFrame.new(stoveAt, 1.6, -1.17), DARK, Enum.Material.Glass, { CanCollide = false })
		for _, x in ipairs({ -0.7, 0.7 }) do
			for _, z in ipairs({ -0.5, 0.5 }) do
				Kit.cylinder(p, "Burner", 0.06, 0.8, cf * CFrame.new(stoveAt + x, 3.13, z), DARK, Enum.Material.Metal, { CanCollide = false })
			end
		end
		b(p, "Kettle", Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(stoveAt - 0.7, 3.55, -0.5), Color3.fromRGB(190, 60, 50), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
end

function F.fridge(p, cf, color)
	local body = b(p, "Fridge", Vector3.new(3, 6.8, 2.6), cf * CFrame.new(0, 3.4, 0), color or Color3.fromRGB(222, 222, 216), Enum.Material.SmoothPlastic)
	b(p, "FridgeSeam", Vector3.new(3, 0.08, 0.05), cf * CFrame.new(0, 4.6, -1.32), DARK, nil, { CanCollide = false })
	b(p, "Handle", Vector3.new(0.15, 1.6, 0.2), cf * CFrame.new(1.1, 5.4, -1.4), METAL, Enum.Material.Metal, { CanCollide = false })
	b(p, "Handle", Vector3.new(0.15, 1.6, 0.2), cf * CFrame.new(1.1, 3.4, -1.4), METAL, Enum.Material.Metal, { CanCollide = false })
	-- a child's drawing held by a magnet
	b(p, "Drawing", Vector3.new(1, 1.2, 0.04), cf * CFrame.new(-0.5, 5.4, -1.33), Color3.fromRGB(250, 246, 230), nil, { CanCollide = false })
	return body
end

---------------------------------------------------------------- bedroom
-- headboard at +Z. Returns a CFrame for the "under the bed" hiding spot.
function F.bed(p, cf, double, blanket)
	local w = double and 5.6 or 3.6
	b(p, "BedFrame", Vector3.new(w + 0.4, 1.4, 8), cf * CFrame.new(0, 1.3, 0), WOOD_DARK, Enum.Material.Wood)
	for _, x in ipairs({ -w / 2, w / 2 }) do
		for _, z in ipairs({ -3.8, 3.8 }) do
			b(p, "BedLeg", Vector3.new(0.4, 0.7, 0.4), cf * CFrame.new(x, 0.35, z), WOOD_DARK, Enum.Material.Wood)
		end
	end
	b(p, "Headboard", Vector3.new(w + 0.6, 4.5, 0.5), cf * CFrame.new(0, 2.25, 4.1), WOOD_DARK, Enum.Material.Wood)
	b(p, "Mattress", Vector3.new(w, 0.9, 7.6), cf * CFrame.new(0, 2.4, 0), WHITE, Enum.Material.Fabric)
	b(p, "Blanket", Vector3.new(w + 0.2, 0.3, 5.4), cf * CFrame.new(0, 2.95, -1.1), blanket or Color3.fromRGB(110, 60, 70), Enum.Material.Fabric, { CanCollide = false })
	b(p, "BlanketFold", Vector3.new(w + 0.2, 0.35, 0.8), cf * CFrame.new(0, 3.05, 1.6), WHITE, Enum.Material.Fabric, { CanCollide = false })
	local pillows = double and { -1.3, 1.3 } or { 0 }
	for _, x in ipairs(pillows) do
		ellipsoid(p, "Pillow", Vector3.new(2.2, 0.8, 1.3), cf * CFrame.new(x, 3.1, 2.9), WHITE, Enum.Material.Fabric)
	end
	return cf * CFrame.new(0, 0.7, 0)
end

function F.nightstand(p, cf, lit)
	b(p, "Nightstand", Vector3.new(1.8, 2.4, 1.8), cf * CFrame.new(0, 1.2, 0), WOOD, Enum.Material.Wood)
	b(p, "Drawer", Vector3.new(1.4, 0.7, 0.05), cf * CFrame.new(0, 1.7, -0.92), WOOD_DARK, nil, { CanCollide = false })
	F.tableLamp(p, cf * CFrame.new(0, 2.4, 0), lit)
end

-- returns the CFrame of the inside (hiding spot)
function F.wardrobe(p, cf, color)
	local c = color or WOOD_DARK
	b(p, "WardrobeBack", Vector3.new(4.4, 8, 0.3), cf * CFrame.new(0, 4, 1.15), c, Enum.Material.Wood)
	b(p, "WardrobeTop", Vector3.new(4.4, 0.4, 2.6), cf * CFrame.new(0, 7.8, 0), c, Enum.Material.Wood)
	b(p, "WardrobeBottom", Vector3.new(4.4, 0.4, 2.6), cf * CFrame.new(0, 0.2, 0), c, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "WardrobeSide", Vector3.new(0.3, 8, 2.6), cf * CFrame.new(s * 2.05, 4, 0), c, Enum.Material.Wood)
		b(p, "WardrobeDoor", Vector3.new(2.05, 7.2, 0.2), cf * CFrame.new(s * 1.05, 4, -1.2), c:Lerp(Color3.new(1, 1, 1), 0.06), Enum.Material.Wood)
		b(p, "Knob", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(s * 0.25, 4, -1.35), METAL, Enum.Material.Metal, { CanCollide = false })
	end
	return cf * CFrame.new(0, 3.5, 0)
end

function F.dresser(p, cf)
	b(p, "Dresser", Vector3.new(4.5, 3.4, 1.8), cf * CFrame.new(0, 1.7, 0), WOOD, Enum.Material.Wood)
	for i = 0, 2 do
		b(p, "DrawerLine", Vector3.new(4.3, 0.06, 0.05), cf * CFrame.new(0, 0.8 + i * 1.05, -0.92), WOOD_DARK, nil, { CanCollide = false })
	end
	b(p, "Mirror", Vector3.new(3, 3, 0.15), cf * CFrame.new(0, 5.2, 0.7), Color3.fromRGB(190, 200, 205), Enum.Material.Glass, { Reflectance = 0.4, CanCollide = false })
	b(p, "JewelryBox", Vector3.new(0.9, 0.5, 0.6), cf * CFrame.new(1.2, 3.65, 0), Color3.fromRGB(110, 40, 50), nil, { CanCollide = false })
end

function F.desk(p, cf, lit)
	b(p, "DeskTop", Vector3.new(4.6, 0.3, 2.2), cf * CFrame.new(0, 2.8, 0), WOOD, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		b(p, "DeskSide", Vector3.new(0.3, 2.65, 2.2), cf * CFrame.new(s * 2.15, 1.33, 0), WOOD_DARK, Enum.Material.Wood)
	end
	seat(p, Vector3.new(1.7, 0.35, 1.7), cf * CFrame.new(0, 1.8, -1.8) * CFrame.Angles(0, math.pi, 0), WOOD_LIGHT, Enum.Material.Wood)
	b(p, "Notebook", Vector3.new(1.2, 0.1, 1.5), cf * CFrame.new(-0.6, 3, -0.1), Color3.fromRGB(50, 80, 120), nil, { CanCollide = false })
	F.tableLamp(p, cf * CFrame.new(1.6, 2.95, 0.4), lit)
end

function F.toyChest(p, cf)
	b(p, "ToyChest", Vector3.new(3, 1.8, 1.8), cf * CFrame.new(0, 0.9, 0), Color3.fromRGB(90, 130, 170), Enum.Material.Wood)
	ellipsoid(p, "Ball", Vector3.new(1, 1, 1), cf * CFrame.new(1.8, 0.5, -0.8), Color3.fromRGB(220, 70, 60), Enum.Material.SmoothPlastic)
	b(p, "Bear", Vector3.new(0.9, 1.2, 0.7), cf * CFrame.new(-0.6, 2.4, 0), Color3.fromRGB(150, 110, 70), Enum.Material.Fabric, { CanCollide = false })
end

---------------------------------------------------------------- bathroom
function F.toilet(p, cf)
	b(p, "ToiletBowl", Vector3.new(1.6, 1.6, 2), cf * CFrame.new(0, 0.8, -0.2), PORCELAIN, Enum.Material.SmoothPlastic)
	b(p, "ToiletTank", Vector3.new(1.8, 1.8, 0.8), cf * CFrame.new(0, 2.3, 0.75), PORCELAIN, Enum.Material.SmoothPlastic)
	b(p, "ToiletSeat", Vector3.new(1.7, 0.15, 1.9), cf * CFrame.new(0, 1.65, -0.2), PORCELAIN, Enum.Material.SmoothPlastic, { CanCollide = false })
end

function F.vanity(p, cf)
	b(p, "Vanity", Vector3.new(3, 2.8, 1.8), cf * CFrame.new(0, 1.4, 0), WHITE, Enum.Material.Wood)
	b(p, "Basin", Vector3.new(1.8, 0.2, 1.2), cf * CFrame.new(0, 2.9, -0.1), PORCELAIN, Enum.Material.SmoothPlastic, { CanCollide = false })
	b(p, "Faucet", Vector3.new(0.2, 0.7, 0.2), cf * CFrame.new(0, 3.2, 0.6), METAL, Enum.Material.Metal, { CanCollide = false })
	return b(p, "Mirror", Vector3.new(2.6, 3, 0.15), cf * CFrame.new(0, 5.4, 0.85), Color3.fromRGB(190, 200, 205), Enum.Material.Glass, { Reflectance = 0.5, CanCollide = false })
end

-- along X, back against the wall. Returns the hiding spot CFrame (in the tub, behind the curtain).
function F.bathtub(p, cf, clawfoot)
	b(p, "Tub", Vector3.new(6, 2.2, 2.8), cf * CFrame.new(0, clawfoot and 1.6 or 1.1, 0), PORCELAIN, Enum.Material.SmoothPlastic)
	b(p, "TubInside", Vector3.new(5.2, 0.1, 2), cf * CFrame.new(0, clawfoot and 2.72 or 2.22, 0), Color3.fromRGB(214, 220, 224), Enum.Material.SmoothPlastic, { CanCollide = false })
	if clawfoot then
		for _, x in ipairs({ -2.5, 2.5 }) do
			for _, z in ipairs({ -1, 1 }) do
				b(p, "Claw", Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(x, 0.25, z), Color3.fromRGB(170, 140, 70), Enum.Material.Metal)
			end
		end
	end
	b(p, "CurtainRod", Vector3.new(6.2, 0.15, 0.15), cf * CFrame.new(0, 7.4, -1.4), METAL, Enum.Material.Metal, { CanCollide = false })
	b(p, "ShowerCurtain", Vector3.new(4.2, 5, 0.1), cf * CFrame.new(-0.9, 4.8, -1.4), Color3.fromRGB(200, 214, 220), Enum.Material.Fabric, { CanCollide = false, Transparency = 0.15 })
	b(p, "ShowerHead", Vector3.new(0.5, 0.3, 0.8), cf * CFrame.new(2.6, 6.6, 1), METAL, Enum.Material.Metal, { CanCollide = false })
	return cf * CFrame.new(0, 2.5, 0)
end

function F.washer(p, cf)
	b(p, "Washer", Vector3.new(2.6, 3.4, 2.4), cf * CFrame.new(0, 1.7, 0), WHITE, Enum.Material.SmoothPlastic)
	Kit.cylinder(p, "WasherDoor", 0.1, 1.6, cf * CFrame.new(0, 1.7, -1.22) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-90)), Color3.fromRGB(60, 70, 80), Enum.Material.Glass, { CanCollide = false })
end

function F.coatRack(p, cf)
	Kit.cylinder(p, "RackPole", 6, 0.3, cf * CFrame.new(0, 3, 0), WOOD_DARK, Enum.Material.Wood)
	b(p, "Coat", Vector3.new(1.4, 3, 0.8), cf * CFrame.new(0.4, 3.8, 0), Color3.fromRGB(90, 80, 60), Enum.Material.Fabric, { CanCollide = false })
	b(p, "Hat", Vector3.new(1.1, 0.5, 1.1), cf * CFrame.new(-0.3, 6.1, 0), DARK, Enum.Material.Fabric, { CanCollide = false })
end

F.ellipsoid = ellipsoid
return F
