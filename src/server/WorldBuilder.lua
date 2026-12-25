-- STAYVILLE: builds the whole world at server start, in order:
--   terrain -> forest templates -> town (streets, shops, park, houses, yards) -> diner
--   -> discoveries in the woods -> forest -> fog banks -> AI nodes -> boundary
local Layout = require(script.Parent:WaitForChild("Layout"))
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))
local Flora = require(script.Parent:WaitForChild("Flora"))
local Town = require(script.Parent:WaitForChild("Town"))
local Diner = require(script.Parent:WaitForChild("Diner"))
local Spots = require(script.Parent:WaitForChild("Spots"))

local WorldBuilder = {}

local function node(folder, pos, tag)
	local y = TerrainGen.height(pos.X, pos.Z)
	return Kit.box(folder, tag, Vector3.new(1, 1, 1), CFrame.new(pos.X, y + 2, pos.Z), Color3.new(1, 0, 0), nil, {
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Tags = { tag },
	})
end

local function buildNodes(world, houses)
	local nodes = Kit.folder(world, "AINodes")
	-- streets
	for x = -150, 150, 40 do
		node(nodes, Vector3.new(x, 0, -48), "WanderNode")
	end
	for z = -20, 120, 35 do
		node(nodes, Vector3.new(-120, 0, z), "WanderNode")
		node(nodes, Vector3.new(120, 0, z), "WanderNode")
	end
	for x = -90, 90, 45 do
		node(nodes, Vector3.new(x, 0, 130), "WanderNode")
	end
	-- park
	local c = Layout.PARK.plaza
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		node(nodes, c + Vector3.new(math.sin(a) * 30, 0, math.cos(a) * 30), "WanderNode")
	end
	node(nodes, Layout.PARK.playground + Vector3.new(0, 0, -14), "WanderNode")
	node(nodes, Layout.PARK.gazebo + Vector3.new(0, 0, -16), "WanderNode")
	-- behind and between the houses (where you don't want to see something standing)
	for _, H in ipairs(houses) do
		local back, left = 0, 0
		for _, b in ipairs(H.blocks) do
			back = math.max(back, b.z + b.d / 2)
			left = math.min(left, b.x - b.w / 2)
		end
		node(nodes, H:at(0, 0, back + 9).Position, "WanderNode")
		node(nodes, H:at(left - 8, 0, 0).Position, "WanderNode")
	end
	-- along the paths, and the forest edge where it comes out of the trees
	for _, line in ipairs(Layout.pathLines()) do
		for i = 6, #line.pts, 10 do
			node(nodes, line.pts[i], "WanderNode")
		end
	end
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2 + 0.2
		local p = Layout.CENTER + Vector3.new(math.cos(a) * 250, 0, math.sin(a) * 250)
		if TerrainGen.pathDist(p.X, p.Z) > 3 and Layout.roadDist(p.X, p.Z) > 6 and Layout.creekDist(p.X, p.Z) > 12 then
			node(nodes, p, "MonsterSpawn")
		end
	end
end

local function buildBoundary(world)
	local b = Kit.folder(world, "Boundary")
	local n = 56
	local r = Layout.BOUNDARY
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		local p = Layout.CENTER + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local len = 2 * math.pi * r / n + 2
		Kit.box(b, "Wall", Vector3.new(len, 200, 4), CFrame.lookAt(Vector3.new(p.X, 80, p.Z), Vector3.new(Layout.CENTER.X, 80, Layout.CENTER.Z)), Color3.new(0, 0, 0), nil, { Transparency = 1, CanQuery = false })
	end
end

local function buildFog(world)
	local f = Kit.folder(world, "FogBanks")
	for _, p in ipairs(TerrainGen.FogPoints()) do
		Kit.box(f, "FogBank", Vector3.new(40, 2, 40), CFrame.new(p), Color3.new(1, 1, 1), nil, {
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Tags = { "FogBank" },
		})
	end
end

function WorldBuilder.Build()
	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	local world = Kit.folder(workspace, "World")
	local t = os.clock()
	local errors = {}
	local houses = {}
	-- each step runs on its own: one failure doesn't take the whole town down with it
	local function step(name, fn)
		local ok, err = pcall(fn)
		if ok then
			print(("[Stayville] %s (%.1fs)"):format(name, os.clock() - t))
		else
			local msg = name .. ": " .. tostring(err)
			warn("[Stayville] FAILED " .. msg)
			table.insert(errors, msg)
		end
	end
	step("terrain", function()
		TerrainGen.Build()
	end)
	step("tree templates", function()
		Flora.Init()
	end)
	step("town", function()
		houses = Town.Build(world)
	end)
	step("diner", function()
		Diner.Build(Kit.folder(world, "Diner"))
	end)
	step("discoveries", function()
		Spots.Build(world)
	end)
	step("forest", function()
		Flora.Build(world)
	end)
	step("fog", function()
		buildFog(world)
	end)
	step("ai nodes", function()
		buildNodes(world, houses)
	end)
	WorldBuilder.houses = houses
	step("boundary", function()
		buildBoundary(world)
	end)
	return world, errors
end

return WorldBuilder
