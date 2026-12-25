-- STAYVILLE: the forest. Five tree species, undergrowth, fallen trees, mushrooms and ferns.
-- Each species has a few hand-shaped template variants. Templates are built once (foliage merged
-- into a single union where possible) and then cloned, scaled and rotated. That keeps the part
-- count low while every tree still looks different.
--
-- HYBRID ASSETS: put Models into ServerStorage > StayvilleAssets > Trees (any free
-- Toolbox trees work). If that folder has models, they are mixed into the forest automatically.
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Layout = require(script.Parent:WaitForChild("Layout"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))
local Kit = require(script.Parent:WaitForChild("BuildKit"))

local Flora = {}
local rng = Random.new(2027)

local BARK = Color3.fromRGB(74, 58, 46)
local BARK_DARK = Color3.fromRGB(58, 46, 38)
local BARK_GREY = Color3.fromRGB(104, 98, 90)
local BIRCH = Color3.fromRGB(222, 218, 206)
local NEEDLES = { Color3.fromRGB(36, 62, 44), Color3.fromRGB(44, 70, 48), Color3.fromRGB(32, 54, 40) }
local LEAVES = { Color3.fromRGB(78, 104, 52), Color3.fromRGB(92, 112, 56), Color3.fromRGB(70, 92, 50) }
local BIRCH_LEAVES = { Color3.fromRGB(124, 140, 64), Color3.fromRGB(140, 146, 70) }

---------------------------------------------------------------- shape helpers
local function cyl(parent, len, dia, cf, color, mat)
	return Kit.cylinder(parent, "Wood", len, dia, cf, color, mat or Enum.Material.Wood, { CanCollide = false })
end

-- ellipsoid (a block with a sphere mesh: any proportions)
local function blob(parent, size, cf, color, mat)
	local p = Kit.box(parent, "Leaves", size, cf, color, mat or Enum.Material.LeafyGrass, { CanCollide = false, CastShadow = true })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- a cone-like tier: a ring of wedges around the trunk (reads as a spruce tier from every angle)
local function tier(parts, parent, y, radius, height, color, twist)
	local n = 6
	for i = 0, n - 1 do
		local a = twist + i / n * math.pi * 2
		-- wedge: tall at its back (+Z). Back faces the trunk, slope runs down and out.
		local w = Kit.part({
			ClassName = "WedgePart", Parent = parent, Name = "Needles",
			Size = Vector3.new(radius * 1.05, height, radius),
			CFrame = CFrame.new(0, y + height / 2, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radius / 2),
			Color = color, Material = Enum.Material.LeafyGrass, CanCollide = false,
		})
		table.insert(parts, w)
	end
end

local function tryUnion(parts, name, color)
	if #parts < 2 then
		return parts[1]
	end
	local ok, union = pcall(function()
		return parts[1]:UnionAsync({ table.unpack(parts, 2) }, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok and union then
		union.Name = name
		union.UsePartColor = true
		union.Color = color
		union.Material = Enum.Material.LeafyGrass
		union.CanCollide = false
		union.Anchored = true
		union.Parent = parts[1].Parent
		for _, p in ipairs(parts) do
			p:Destroy()
		end
		return union
	end
	return nil -- keep the loose parts
end

---------------------------------------------------------------- species
local function spruce(folder, height, slender)
	local m = Kit.model(folder, "Spruce")
	local trunk = cyl(m, height, 1.4 + height * 0.03, CFrame.new(0, height / 2 - 0.5, 0), BARK_DARK)
	trunk.CanCollide = true
	local color = NEEDLES[rng:NextInteger(1, #NEEDLES)]
	local parts = {}
	local tiers = 6
	local base = height * 0.22
	for t = 0, tiers - 1 do
		local f = t / tiers
		local radius = (1 - f) * height * 0.21 * slender + 1.2
		local y = base + f * (height - base) * 0.92
		tier(parts, m, y, radius, height * 0.2, color, rng:NextNumber(0, 1))
	end
	tryUnion(parts, "Needles", color)
	m.PrimaryPart = trunk
	return m
end

local function birch(folder, height)
	local m = Kit.model(folder, "Birch")
	local lean = CFrame.Angles(rng:NextNumber(-0.06, 0.06), 0, rng:NextNumber(-0.06, 0.06))
	local trunk = cyl(m, height, 1.1, lean * CFrame.new(0, height / 2 - 0.5, 0), BIRCH, Enum.Material.SmoothPlastic)
	trunk.CanCollide = true
	-- dark bark marks
	for i = 1, 4 do
		Kit.box(m, "Mark", Vector3.new(1.15, 0.25, 0.5), lean * CFrame.new(0, i * height / 6, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * CFrame.new(0, 0, 0.35), Color3.fromRGB(40, 38, 36), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
	end
	local color = BIRCH_LEAVES[rng:NextInteger(1, #BIRCH_LEAVES)]
	for i = 1, 4 do
		local y = height * (0.55 + i * 0.1)
		local off = Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
		blob(m, Vector3.new(rng:NextNumber(6, 9), rng:NextNumber(5, 7), rng:NextNumber(6, 9)), lean * CFrame.new(off + Vector3.new(0, y, 0)), color)
	end
	m.PrimaryPart = trunk
	return m
end

local function oak(folder, height)
	local m = Kit.model(folder, "Oak")
	local trunk = cyl(m, height * 0.6, 2.6, CFrame.new(0, height * 0.3 - 0.5, 0), BARK)
	trunk.CanCollide = true
	local color = LEAVES[rng:NextInteger(1, #LEAVES)]
	local arms = 3
	for i = 1, arms do
		local yaw = i / arms * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local tilt = math.rad(rng:NextNumber(30, 50))
		local len = height * rng:NextNumber(0.35, 0.5)
		local start = CFrame.new(0, height * 0.5, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt)
		cyl(m, len, 1.2, start * CFrame.new(0, len / 2, 0), BARK)
		local tip = (start * CFrame.new(0, len, 0)).Position
		blob(m, Vector3.new(rng:NextNumber(10, 14), rng:NextNumber(7, 9), rng:NextNumber(10, 14)), CFrame.new(tip + Vector3.new(0, 1.5, 0)), color)
	end
	blob(m, Vector3.new(14, 9, 14), CFrame.new(0, height * 0.86, 0), color)
	m.PrimaryPart = trunk
	return m
end

local function snag(folder, height)
	local m = Kit.model(folder, "DeadTree")
	local lean = CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1))
	local trunk = cyl(m, height, 1.7, lean * CFrame.new(0, height / 2 - 0.5, 0), BARK_GREY)
	trunk.CanCollide = true
	-- splintered top
	Kit.part({ ClassName = "WedgePart", Parent = m, Name = "Splinter", Size = Vector3.new(1.2, 2.4, 1.2), CFrame = lean * CFrame.new(0, height + 0.6, 0), Color = BARK_GREY, Material = Enum.Material.Wood, CanCollide = false })
	for i = 1, 5 do
		local len = rng:NextNumber(4, 8)
		local start = lean * CFrame.new(0, height * (0.35 + i * 0.11), 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(40, 75)))
		Kit.box(m, "Branch", Vector3.new(0.45, len, 0.45), start * CFrame.new(0, len / 2, 0), BARK_GREY, Enum.Material.Wood, { CanCollide = false })
	end
	m.PrimaryPart = trunk
	return m
end

---------------------------------------------------------------- undergrowth
local function fern(folder)
	local m = Kit.model(folder, "Fern")
	local color = Color3.fromRGB(rng:NextInteger(64, 84), rng:NextInteger(98, 116), rng:NextInteger(46, 58))
	local parts = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local frond = Kit.box(m, "Frond", Vector3.new(0.9, 0.12, 3.6), CFrame.Angles(0, a, 0) * CFrame.new(0, 0.9, -1.6) * CFrame.Angles(math.rad(28), 0, 0), color, Enum.Material.LeafyGrass, { CanCollide = false, CastShadow = false })
		table.insert(parts, frond)
	end
	local u = tryUnion(parts, "Fern", color)
	m.PrimaryPart = u or parts[1]
	return m
end

local function mushrooms(folder)
	local m = Kit.model(folder, "Mushrooms")
	local red = rng:NextNumber() < 0.3
	local first
	for _ = 1, 3 do
		local x, z = rng:NextNumber(-1.2, 1.2), rng:NextNumber(-1.2, 1.2)
		local h = rng:NextNumber(0.5, 1.1)
		local stem = Kit.cylinder(m, "Stem", h, 0.28, CFrame.new(x, h / 2, z), Color3.fromRGB(226, 216, 196), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
		first = first or stem
		blob(m, Vector3.new(0.9, 0.45, 0.9) * rng:NextNumber(0.8, 1.3), CFrame.new(x, h, z), red and Color3.fromRGB(170, 50, 40) or Color3.fromRGB(150, 110, 76), Enum.Material.SmoothPlastic)
	end
	m.PrimaryPart = first
	return m
end

local function fallenTree(folder)
	local m = Kit.model(folder, "FallenTree")
	local len = rng:NextNumber(18, 30)
	local trunk = cyl(m, len, 2.2, CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), BARK)
	trunk.CanCollide = true
	-- moss along the top, a root plate at one end, a few broken branch stubs
	Kit.box(m, "Moss", Vector3.new(len * 0.7, 0.3, 1.2), CFrame.new(0, 2.15, 0), Color3.fromRGB(78, 100, 52), Enum.Material.LeafyGrass, { CanCollide = false })
	blob(m, Vector3.new(1.4, 6, 6), CFrame.new(len / 2, 2.2, 0), Color3.fromRGB(86, 70, 54), Enum.Material.Ground)
	for i = 1, 3 do
		Kit.box(m, "Stub", Vector3.new(0.5, 2.5, 0.5), CFrame.new(-len / 2 + i * len / 4, 2.4, 0) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), 0, rng:NextNumber(-0.5, 0.5)), BARK, Enum.Material.Wood, { CanCollide = false })
	end
	m.PrimaryPart = trunk
	return m
end

local function stump(folder)
	local m = Kit.model(folder, "Stump")
	local s = Kit.cylinder(m, "Stump", 2.2, 3, CFrame.new(0, 1.1, 0), BARK, Enum.Material.Wood)
	Kit.cylinder(m, "Rings", 0.1, 2.7, CFrame.new(0, 2.25, 0), Color3.fromRGB(176, 140, 100), Enum.Material.Wood, { CanCollide = false })
	m.PrimaryPart = s
	return m
end

---------------------------------------------------------------- template library
local templates = {}
local function buildTemplates(store)
	local function add(kind, model)
		templates[kind] = templates[kind] or {}
		model.Parent = store
		table.insert(templates[kind], model)
	end
	for _ = 1, 4 do
		add("spruce", spruce(store, rng:NextNumber(30, 44), rng:NextNumber(0.85, 1.1)))
	end
	for _ = 1, 2 do
		add("sapling", spruce(store, rng:NextNumber(10, 15), 1))
	end
	for _ = 1, 3 do
		add("birch", birch(store, rng:NextNumber(24, 32)))
	end
	for _ = 1, 3 do
		add("oak", oak(store, rng:NextNumber(20, 26)))
	end
	for _ = 1, 3 do
		add("snag", snag(store, rng:NextNumber(16, 26)))
	end
	for _ = 1, 3 do
		add("fern", fern(store))
	end
	for _ = 1, 3 do
		add("mushrooms", mushrooms(store))
	end
	for _ = 1, 2 do
		add("fallen", fallenTree(store))
	end
	add("stump", stump(store))

	-- hybrid: the creator's own models
	local assets = ServerStorage:FindFirstChild("StayvilleAssets")
	if assets then
		for kind, folderName in pairs({ custom_tree = "Trees" }) do
			local f = assets:FindFirstChild(folderName)
			if f then
				for _, mdl in ipairs(f:GetChildren()) do
					if mdl:IsA("Model") then
						templates[kind] = templates[kind] or {}
						table.insert(templates[kind], mdl)
					end
				end
			end
		end
		if templates.custom_tree then
			print(("[Stayville] using %d custom tree models"):format(#templates.custom_tree))
		end
	end
end

local placedCount = 0
local function place(kind, parent, x, z, scale, yaw, sink, groundY)
	local list = templates[kind]
	if not list or #list == 0 then
		return nil
	end
	local m = list[rng:NextInteger(1, #list)]:Clone()
	if scale and scale ~= 1 then
		pcall(function()
			m:ScaleTo(scale)
		end)
	end
	local y = groundY or TerrainGen.height(x, z)
	local cf, size = m:GetBoundingBox()
	local bottom = cf.Position.Y - size.Y / 2
	local pivot = m:GetPivot()
	local lift = (pivot.Position.Y - bottom) - (sink or 0.6)
	m:PivotTo(CFrame.new(x, y + lift, z) * CFrame.Angles(0, yaw or rng:NextNumber(0, math.pi * 2), 0) * (pivot - pivot.Position))
	m.Parent = parent
	placedCount = placedCount + 1
	return m
end

---------------------------------------------------------------- where things grow
local blocked = {} -- extra keep-out circles (buildings in the woods, etc.)
function Flora.Block(pos, radius)
	table.insert(blocked, { pos = pos, r = radius })
end

local function freeSpot(x, z, pad)
	if Layout.inTown(x, z, -10) then
		return false
	end
	if Layout.roadDist(x, z) < 6 + pad then
		return false
	end
	if TerrainGen.pathDist(x, z) < 2.5 + pad then
		return false
	end
	if Layout.creekDist(x, z) < 10 + pad then
		return false
	end
	if Layout.spotDist(x, z) < 24 + pad then
		return false
	end
	local r = math.sqrt((x - Layout.CENTER.X) ^ 2 + (z - Layout.CENTER.Z) ^ 2)
	if r > Layout.BOUNDARY + 30 then
		return false
	end
	for _, b in ipairs(TerrainGen.boulders or {}) do
		if (Vector3.new(x, 0, z) - Vector3.new(b.pos.X, 0, b.pos.Z)).Magnitude < b.r then
			return false
		end
	end
	for _, b in ipairs(blocked) do
		if (Vector3.new(x, 0, z) - Vector3.new(b.pos.X, 0, b.pos.Z)).Magnitude < b.r then
			return false
		end
	end
	return true
end

-- which tree grows here: pines dominate the north and hills, birch groves near water,
-- oaks near town, dead trees around the graveyard and the well.
local function speciesAt(x, z)
	local n = math.noise(x / 120, z / 120, 17)
	local cd = Layout.creekDist(x, z)
	local sd, spot = Layout.spotDist(x, z)
	if (spot == "Graveyard" or spot == "Well") and sd < 90 and rng:NextNumber() < 0.45 then
		return "snag"
	end
	if cd < 60 and rng:NextNumber() < 0.55 then
		return "birch"
	end
	if Layout.townDist(x, z) < 45 and rng:NextNumber() < 0.45 then
		return "oak"
	end
	if n > 0.18 then
		return rng:NextNumber() < 0.7 and "birch" or "spruce"
	elseif n < -0.25 then
		return rng:NextNumber() < 0.15 and "snag" or "spruce"
	end
	local r = rng:NextNumber()
	if r < 0.62 then
		return "spruce"
	elseif r < 0.8 then
		return "oak"
	elseif r < 0.9 then
		return "birch"
	end
	return "snag"
end

function Flora.Init()
	if next(templates) then
		return
	end
	-- build in the workspace (solid modelling is happiest there), far below the map, then store
	local store = Instance.new("Folder")
	store.Name = "FloraTemplates"
	store.Parent = workspace
	buildTemplates(store)
	for _, list in pairs(templates) do
		for _, m in ipairs(list) do
			if m.Parent == store then
				m:PivotTo(m:GetPivot() + Vector3.new(0, -2000, 0))
			end
		end
	end
	store.Parent = ServerStorage
end

function Flora.Build(world)
	Flora.Init()

	local forest = Kit.folder(world, "Forest")
	local trees = Kit.folder(forest, "Trees")
	local ground = Kit.folder(forest, "Undergrowth")
	local useCustom = templates.custom_tree and #templates.custom_tree > 0

	-- jittered grid; density varies with noise so there are thickets and little clearings
	local CELLSZ = 21
	local half = Layout.BOUNDARY + 30
	for gx = -half, half, CELLSZ do
		for gz = -half + Layout.CENTER.Z, half + Layout.CENTER.Z, CELLSZ do
			local x = gx + rng:NextNumber(-6, 6)
			local z = gz + rng:NextNumber(-6, 6)
			local density = 0.72 + math.noise(x / 80, z / 80, 31) * 0.48
			-- thicker right at the town edge: a wall of trees
			local td = Layout.townDist(x, z)
			if td < 50 then
				density = density + 0.25
			end
			if rng:NextNumber() < density and freeSpot(x, z, 2) then
				local kind = speciesAt(x, z)
				if useCustom and rng:NextNumber() < 0.6 then
					place("custom_tree", trees, x, z, rng:NextNumber(0.85, 1.2))
				else
					local scale = rng:NextNumber(0.8, 1.25)
					if kind == "spruce" and rng:NextNumber() < 0.18 then
						kind = "sapling"
					end
					place(kind, trees, x, z, scale)
				end
			end
			-- undergrowth layer
			if rng:NextNumber() < 0.28 then
				local ux, uz = x + rng:NextNumber(-7, 7), z + rng:NextNumber(-7, 7)
				if freeSpot(ux, uz, 0) then
					local r = rng:NextNumber()
					if r < 0.48 then
						place("fern", ground, ux, uz, rng:NextNumber(0.8, 1.4), nil, 0.2)
					elseif r < 0.72 then
						place("fern", ground, ux, uz, rng:NextNumber(0.7, 1.15), nil, 0.2)
					elseif r < 0.88 then
						place("mushrooms", ground, ux, uz, 1, nil, 0.05)
					elseif r < 0.95 then
						place("fallen", ground, ux, uz, rng:NextNumber(0.8, 1.1), nil, 0.6)
					else
						place("stump", ground, ux, uz, rng:NextNumber(0.8, 1.2), nil, 0.3)
					end
				end
			end
		end
		task.wait()
	end

	-- path edges: ferns and mushrooms lining the trails make them feel walked
	for _, line in ipairs(Layout.pathLines()) do
		for i = 1, #line.pts, 3 do
			local p = line.pts[i]
			local side = (i % 2 == 0) and 1 or -1
			local nx, nz = p.X + side * (line.w / 2 + 2.5) + rng:NextNumber(-1, 1), p.Z + rng:NextNumber(-2, 2)
			if rng:NextNumber() < 0.5 and not Layout.inTown(nx, nz, -5) then
				place(rng:NextNumber() < 0.7 and "fern" or "mushrooms", ground, nx, nz, rng:NextNumber(0.8, 1.2), nil, 0.1)
			end
		end
	end
	print(("[Stayville] forest: %d plants placed"):format(placedCount))
end

-- a single tree for the town (park oaks, yard trees)
function Flora.Tree(parent, kind, x, z, scale)
	return place(kind, parent, x, z, scale or 1)
end

-- a plant at an exact ground height (used off the main terrain, e.g. the intro road)
function Flora.PlaceAt(parent, kind, x, y, z, scale, sink)
	return place(kind, parent, x, z, scale or 1, nil, sink, y)
end

function Flora.Templates()
	return templates
end

return Flora
