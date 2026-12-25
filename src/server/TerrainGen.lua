-- STAYVILLE: real terrain from a height function, written with WriteVoxels.
-- Flat town ground, rolling forest hills that rise toward the edge, a creek with a pebble bed,
-- dirt paths worn into the ground, clearings at the discovery spots, mossy boulders.
-- Everyone else asks TerrainGen.height(x, z) so props and trees sit exactly on the ground.
local Layout = require(script.Parent:WaitForChild("Layout"))

local TerrainGen = {}
local Terrain = workspace.Terrain

local RES = 4
local Y0, Y1 = -24, 60
local MAP = 576 -- half size of the written area
local WATER_TOP = -4

local function smoothstep(e0, e1, x)
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
TerrainGen.smoothstep = smoothstep

local function lerp(a, b, t)
	return a + (b - a) * t
end

---------------------------------------------------------------- path grid (distance to the nearest dirt path)
local CELL = 2
local pathGrid = {}
local function key(ix, iz)
	return ix * 100003 + iz
end
local function stampPaths()
	for _, line in ipairs(Layout.pathLines()) do
		local pts = line.pts
		local reach = line.w / 2 + 6
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local minX = math.floor((math.min(a.X, b.X) - reach) / CELL)
			local maxX = math.ceil((math.max(a.X, b.X) + reach) / CELL)
			local minZ = math.floor((math.min(a.Z, b.Z) - reach) / CELL)
			local maxZ = math.ceil((math.max(a.Z, b.Z) + reach) / CELL)
			for ix = minX, maxX do
				for iz = minZ, maxZ do
					local d = Layout.distToSegment(Vector3.new(ix * CELL, 0, iz * CELL), a, b) - line.w / 2
					local k = key(ix, iz)
					local old = pathGrid[k]
					if d < reach and (old == nil or d < old) then
						pathGrid[k] = d
					end
				end
			end
		end
	end
end

function TerrainGen.pathDist(x, z)
	local d = pathGrid[key(math.floor(x / CELL + 0.5), math.floor(z / CELL + 0.5))]
	return d or math.huge
end

---------------------------------------------------------------- the height function
local function fbm(x, z)
	return math.noise(x / 170, z / 170, 1.3) * 12
		+ math.noise(x / 64, z / 64, 7.1) * 5
		+ math.noise(x / 22, z / 22, 3.7) * 1.4
end

local spotBase = {}

function TerrainGen.height(x, z)
	local wild = smoothstep(0, 75, Layout.townDist(x, z))
	local h = (fbm(x, z) + 5) * wild
	-- roads: flatten a corridor
	local rd = Layout.roadDist(x, z)
	if rd < 16 then
		h = lerp(0, h, smoothstep(3, 16, rd))
	end
	-- discovery clearings
	for name, p in pairs(Layout.SPOTS) do
		local d = math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
		if d < 46 then
			h = lerp(spotBase[name] or h, h, smoothstep(26, 46, d))
		end
	end
	-- paths: a slight worn dip
	local pd = TerrainGen.pathDist(x, z)
	if pd < 4 then
		h = h - 0.7 * (1 - smoothstep(-2, 4, pd))
	end
	-- creek channel
	local cd = Layout.creekDist(x, z)
	if cd < 16 then
		h = lerp(-7.5, h, smoothstep(3, 16, cd))
	end
	-- rising ground at the edge of the world
	local r = math.sqrt((x - Layout.CENTER.X) ^ 2 + (z - Layout.CENTER.Z) ^ 2)
	if r > Layout.BOUNDARY - 40 then
		h = h + smoothstep(Layout.BOUNDARY - 40, Layout.BOUNDARY + 50, r) * 36
	end
	return h
end

---------------------------------------------------------------- materials
local M = Enum.Material
local function surfaceMaterial(x, z, h, slope)
	local cd = Layout.creekDist(x, z)
	if cd < 7 then
		return M.Sand
	elseif cd < 13 then
		return math.noise(x / 9, z / 9, 2) > 0 and M.Mud or M.LeafyGrass
	end
	local pd = TerrainGen.pathDist(x, z)
	if pd < 0.5 then
		return math.noise(x / 7, z / 7, 5) > 0.25 and M.Mud or M.Ground
	elseif pd < 2.5 then
		return M.LeafyGrass
	end
	if slope > 0.75 then
		return M.Rock
	elseif slope > 0.5 then
		return M.Ground
	end
	local sd = Layout.spotDist(x, z)
	if sd < 22 then
		return math.noise(x / 6, z / 6, 8) > 0 and M.Ground or M.LeafyGrass
	end
	local wild = smoothstep(0, 75, Layout.townDist(x, z))
	if wild < 0.15 then
		-- town lawns, with worn dirt here and there
		return math.noise(x / 30, z / 30, 4) > 0.42 and M.Ground or M.Grass
	end
	local n = math.noise(x / 48, z / 48, 9) + math.noise(x / 13, z / 13, 3) * 0.3
	if n > 0.3 then
		return M.Ground       -- needle-covered dirt under the pines
	elseif n < -0.22 then
		return M.LeafyGrass   -- darker undergrowth
	end
	return M.Grass            -- animated grass blades
end

---------------------------------------------------------------- write
local function writeChunk(cx0, cz0, size)
	local nx = size / RES
	local ny = (Y1 - Y0) / RES
	-- heights for this chunk plus a 1-column border (for slope)
	local hs = {}
	for i = 0, nx + 1 do
		hs[i] = {}
		for k = 0, nx + 1 do
			local x = cx0 + (i - 1) * RES + RES / 2
			local z = cz0 + (k - 1) * RES + RES / 2
			hs[i][k] = TerrainGen.height(x, z)
		end
	end
	local mats, occs = {}, {}
	for i = 1, nx do
		mats[i], occs[i] = {}, {}
		for j = 1, ny do
			mats[i][j], occs[i][j] = {}, {}
		end
		for k = 1, nx do
			local x = cx0 + (i - 1) * RES + RES / 2
			local z = cz0 + (k - 1) * RES + RES / 2
			local h = hs[i][k]
			local slope = math.max(math.abs(hs[i + 1][k] - hs[i - 1][k]), math.abs(hs[i][k + 1] - hs[i][k - 1])) / (2 * RES)
			local top = surfaceMaterial(x, z, h, slope)
			local creek = Layout.creekDist(x, z) < 9
			for j = 1, ny do
				local yb = Y0 + (j - 1) * RES
				local occ = math.clamp((h - yb) / RES, 0, 1)
				local mat = M.Air
				if occ > 0 then
					if h - yb > RES * 2.5 then
						mat = (h - yb > RES * 4) and M.Rock or M.Ground
					else
						mat = top
					end
				end
				if creek and yb < WATER_TOP and occ < 0.5 then
					mat = M.Water
					occ = 1
				end
				if mat == M.Air then
					occ = 0
				end
				mats[i][j][k] = mat
				occs[i][j][k] = occ
			end
		end
	end
	local region = Region3.new(Vector3.new(cx0, Y0, cz0), Vector3.new(cx0 + size, Y1, cz0 + size))
	Terrain:WriteVoxels(region, RES, mats, occs)
end

function TerrainGen.Build()
	Terrain:Clear()
	stampPaths()
	for name, p in pairs(Layout.SPOTS) do
		local wild = smoothstep(0, 75, Layout.townDist(p.X, p.Z))
		spotBase[name] = (fbm(p.X, p.Z) + 5) * wild
	end
	local size = 128
	for cx = -MAP, MAP - 1, size do
		for cz = -MAP, MAP - 1, size do
			writeChunk(cx, cz + 40, size)
		end
		task.wait()
	end

	-- mossy boulders and rock clusters in the woods (terrain, so they blend with the ground)
	local rng = Random.new(91)
	TerrainGen.boulders = {}
	for _ = 1, 70 do
		local ang = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(230, 440)
		local x = Layout.CENTER.X + math.cos(ang) * r
		local z = Layout.CENTER.Z + math.sin(ang) * r
		if TerrainGen.pathDist(x, z) > 6 and Layout.roadDist(x, z) > 10 and Layout.creekDist(x, z) > 14 and Layout.spotDist(x, z) > 30 then
			local h = TerrainGen.height(x, z)
			local size = rng:NextNumber(3, 7.5)
			local mat = rng:NextNumber() < 0.6 and M.Rock or M.Slate
			Terrain:FillBall(Vector3.new(x, h - size * 0.35, z), size, mat)
			if rng:NextNumber() < 0.6 then
				Terrain:FillBall(Vector3.new(x + size * 0.9, h - size * 0.5, z + size * 0.4), size * 0.6, mat)
			end
			table.insert(TerrainGen.boulders, { pos = Vector3.new(x, h, z), r = size * 1.6 })
		end
	end
	-- creek stones
	for z = Layout.CREEK_Z0 + 20, Layout.CREEK_Z1 - 20, 26 do
		local x = Layout.creekX(z) + rng:NextNumber(-5, 5)
		Terrain:FillBall(Vector3.new(x, -6.5, z), rng:NextNumber(1.6, 3), M.Slate)
	end

	pcall(function()
		Terrain.Decoration = true
	end)
	Terrain.WaterColor = Color3.fromRGB(34, 48, 44)
	Terrain.WaterTransparency = 0.55
	Terrain.WaterReflectance = 0.6
	Terrain.WaterWaveSize = 0.08
	Terrain.WaterWaveSpeed = 6
	Terrain:SetMaterialColor(M.Grass, Color3.fromRGB(74, 104, 50))
	Terrain:SetMaterialColor(M.LeafyGrass, Color3.fromRGB(58, 78, 43))
	Terrain:SetMaterialColor(M.Ground, Color3.fromRGB(98, 78, 56))
	Terrain:SetMaterialColor(M.Mud, Color3.fromRGB(74, 60, 46))
	Terrain:SetMaterialColor(M.Rock, Color3.fromRGB(112, 112, 104))
	Terrain:SetMaterialColor(M.Slate, Color3.fromRGB(92, 96, 90))
	Terrain:SetMaterialColor(M.Sand, Color3.fromRGB(120, 116, 104))
end

-- Fog banks: low places and the forest edge. The client turns these into drifting ground fog.
function TerrainGen.FogPoints()
	local pts = {}
	for z = Layout.CREEK_Z0 + 30, Layout.CREEK_Z1 - 30, 55 do
		table.insert(pts, Vector3.new(Layout.creekX(z), -2, z))
	end
	for i = 0, 27 do
		local a = i / 28 * math.pi * 2
		local x = Layout.CENTER.X + math.cos(a) * 265
		local z = Layout.CENTER.Z + math.sin(a) * 265
		table.insert(pts, Vector3.new(x, TerrainGen.height(x, z) + 1, z))
	end
	for _, p in pairs(Layout.SPOTS) do
		table.insert(pts, Vector3.new(p.X, TerrainGen.height(p.X, p.Z) + 1, p.Z))
	end
	for z = 230, 460, 45 do
		table.insert(pts, Vector3.new(0, 1, z))
	end
	return pts
end

return TerrainGen
