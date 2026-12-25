-- STAYVILLE: the town plan. One place that every builder reads, so roads, terrain, trees,
-- houses and AI all agree on where things are. North = -Z.
--
--                 forest (well, radio tower up the north path)
--   gas  hardware   DINER   post office  sheriff
--   ============== MAIN STREET (z = -48) ==============
--   ||                                              ||
--   || Blue        park: plaza, gazebo,        Red  ||
--   || Grey        playground, memorial        Mint ||
--   || Cabin                                   Yellow||
--   ===== SOUTH ROAD (z = 130) ======================
--                      || entrance road, south into the forest (sign, wreck, fallen tree)
--   west path -> campsite                 east path -> creek bridge -> car graveyard
local Layout = {}

Layout.CENTER = Vector3.new(0, 0, 40)      -- middle of the map (boundary circle centre)
Layout.BOUNDARY = 470                        -- invisible wall radius, lost in the fog
Layout.TOWN = { x0 = -205, x1 = 205, z0 = -140, z1 = 175 } -- flat town ground

Layout.ROADS = {
	{ name = "Main Street", a = Vector3.new(-165, 0, -48), b = Vector3.new(165, 0, -48), w = 18, kind = "main" },
	{ name = "Oak Lane", a = Vector3.new(-120, 0, -57), b = Vector3.new(-120, 0, 137), w = 14, kind = "lane" },
	{ name = "Birch Lane", a = Vector3.new(120, 0, -57), b = Vector3.new(120, 0, 137), w = 14, kind = "lane" },
	{ name = "South Road", a = Vector3.new(-127, 0, 130), b = Vector3.new(127, 0, 130), w = 14, kind = "lane" },
	{ name = "Route 9", a = Vector3.new(0, 0, 137), b = Vector3.new(0, 0, 205), w = 16, kind = "lane" },
	{ name = "Route 9 (old)", a = Vector3.new(0, 0, 205), b = Vector3.new(0, 0, 470), w = 16, kind = "broken" },
}

-- Houses: side "W" sits west of Oak Lane facing east, "E" sits east of Birch Lane facing west.
Layout.HOUSES = {
	{ id = "Blue", side = "W", z = -4 },
	{ id = "Grey", side = "W", z = 50 },
	{ id = "Cabin", side = "W", z = 104 },
	{ id = "Red", side = "E", z = -4 },
	{ id = "Mint", side = "E", z = 50 },
	{ id = "Yellow", side = "E", z = 112 },
}
Layout.HOUSE_SETBACK = 14 -- from the lane edge to the front wall

-- Main Street buildings (front wall on z = -61, facing south)
Layout.SHOP_FRONT_Z = -61
Layout.SHOPS = {
	{ id = "Hardware", x = -95, w = 34, d = 22 },
	{ id = "Diner", x = 0, w = 60, d = 32 },
	{ id = "PostOffice", x = 66, w = 28, d = 20 },
	{ id = "Sheriff", x = 108, w = 26, d = 22 },
}
Layout.GAS = Vector3.new(-142, 0, -80)

Layout.PARK = { plaza = Vector3.new(0, 0, 32), playground = Vector3.new(-62, 0, 88), gazebo = Vector3.new(62, 0, 86), memorial = Vector3.new(0, 0, 100) }

-- Places to discover in the woods
Layout.SPOTS = {
	Campsite = Vector3.new(-338, 0, 30),
	Well = Vector3.new(-150, 0, -300),
	RadioTower = Vector3.new(135, 0, -345),
	Graveyard = Vector3.new(345, 0, 70),
}

-- Dirt paths into the forest (control points, smoothed by Catmull-Rom)
Layout.PATHS = {
	{ name = "West Path", w = 6, points = { Vector3.new(-150, 0, 23), Vector3.new(-205, 0, 26), Vector3.new(-250, 0, 6), Vector3.new(-292, 0, 36), Vector3.new(-325, 0, 30) } },
	{ name = "North Path", w = 6, points = { Vector3.new(-54, 0, -64), Vector3.new(-56, 0, -140), Vector3.new(-92, 0, -196), Vector3.new(-118, 0, -258), Vector3.new(-146, 0, -290) } },
	{ name = "Tower Path", w = 5, points = { Vector3.new(-140, 0, -306), Vector3.new(-90, 0, -350), Vector3.new(-10, 0, -332), Vector3.new(60, 0, -368), Vector3.new(124, 0, -348) } },
	{ name = "East Path", w = 6, points = { Vector3.new(150, 0, 24), Vector3.new(205, 0, 30), Vector3.new(258, 0, 18), Vector3.new(300, 0, 52), Vector3.new(332, 0, 66) } },
	{ name = "Lost Path", w = 4, points = { Vector3.new(-292, 0, 36), Vector3.new(-310, 0, 110), Vector3.new(-280, 0, 190), Vector3.new(-300, 0, 260) } }, -- goes nowhere
}

-- The creek on the east side of the woods
function Layout.creekX(z)
	return 262 + 22 * math.sin(z / 70) + 6 * math.sin(z / 23)
end
Layout.CREEK_Z0, Layout.CREEK_Z1 = -470, 480

---------------------------------------------------------------- helpers
function Layout.houseCFrame(h, depth)
	if h.side == "W" then
		local x = -127 - Layout.HOUSE_SETBACK - depth / 2
		return CFrame.lookAt(Vector3.new(x, 0, h.z), Vector3.new(x + 10, 0, h.z))
	end
	local x = 127 + Layout.HOUSE_SETBACK + depth / 2
	return CFrame.lookAt(Vector3.new(x, 0, h.z), Vector3.new(x - 10, 0, h.z))
end

function Layout.shopCFrame(s)
	local z = Layout.SHOP_FRONT_Z - s.d / 2
	return CFrame.lookAt(Vector3.new(s.x, 0, z), Vector3.new(s.x, 0, z + 10))
end

-- Catmull-Rom through the control points
function Layout.smoothPath(points, step)
	local out = {}
	local n = #points
	for i = 1, n - 1 do
		local p0 = points[math.max(1, i - 1)]
		local p1 = points[i]
		local p2 = points[i + 1]
		local p3 = points[math.min(n, i + 2)]
		local segLen = (p2 - p1).Magnitude
		local steps = math.max(2, math.floor(segLen / (step or 4)))
		for s = 0, steps - 1 do
			local t = s / steps
			local t2, t3 = t * t, t * t * t
			local v = (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
			table.insert(out, v)
		end
	end
	table.insert(out, points[n])
	return out
end

local function distToSegment(p, a, b)
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local len2 = ab.X * ab.X + ab.Z * ab.Z
	local t = 0
	if len2 > 0 then
		t = math.clamp((ap.X * ab.X + ap.Z * ab.Z) / len2, 0, 1)
	end
	local cx, cz = a.X + ab.X * t, a.Z + ab.Z * t
	return math.sqrt((p.X - cx) ^ 2 + (p.Z - cz) ^ 2)
end
Layout.distToSegment = distToSegment

-- distance from (x, z) to the nearest road centre line, minus half its width (<= 0 means on the road)
function Layout.roadDist(x, z)
	local p = Vector3.new(x, 0, z)
	local best = math.huge
	for _, r in ipairs(Layout.ROADS) do
		local d = distToSegment(p, r.a, r.b) - r.w / 2
		if d < best then
			best = d
		end
	end
	return best
end

-- smoothed path polylines (cached)
local pathCache
function Layout.pathLines()
	if not pathCache then
		pathCache = {}
		for _, p in ipairs(Layout.PATHS) do
			table.insert(pathCache, { name = p.name, w = p.w, pts = Layout.smoothPath(p.points, 4) })
		end
	end
	return pathCache
end

function Layout.pathDist(x, z)
	local p = Vector3.new(x, 0, z)
	local best = math.huge
	for _, line in ipairs(Layout.pathLines()) do
		local pts = line.pts
		for i = 1, #pts - 1 do
			local a = pts[i]
			if math.abs(a.X - x) < 40 and math.abs(a.Z - z) < 40 then
				local d = distToSegment(p, a, pts[i + 1]) - line.w / 2
				if d < best then
					best = d
				end
			end
		end
	end
	return best
end

function Layout.inTown(x, z, pad)
	pad = pad or 0
	local t = Layout.TOWN
	return x > t.x0 - pad and x < t.x1 + pad and z > t.z0 - pad and z < t.z1 + pad
end

-- how far outside the flat town rectangle (0 inside)
function Layout.townDist(x, z)
	local t = Layout.TOWN
	local dx = math.max(t.x0 - x, 0, x - t.x1)
	local dz = math.max(t.z0 - z, 0, z - t.z1)
	return math.sqrt(dx * dx + dz * dz)
end

function Layout.spotDist(x, z)
	local best, which = math.huge, nil
	for name, p in pairs(Layout.SPOTS) do
		local d = math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
		if d < best then
			best, which = d, name
		end
	end
	return best, which
end

function Layout.creekDist(x, z)
	if z < Layout.CREEK_Z0 or z > Layout.CREEK_Z1 then
		return math.huge
	end
	return math.abs(x - Layout.creekX(z))
end

return Layout
