-- STAYVILLE: building kit for houses and shops.
-- A house is made of "blocks" (rectangular masses with their own walls and roof). Each block side
-- takes a list of openings: doors (real, lockable), windows (glass + frame + curtain you can close),
-- and open passages that join blocks. Inside, rooms are furnished with the furniture functions.
--
-- Local frame of a house: front = -Z (faces the street), width along X.
-- For left/right walls, an opening's `at` is the house-local Z of its centre.
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))

local HK = {}
local T = 0.8
HK.T = T
HK.DOOR_W, HK.DOOR_H = 5, 8.6
local DOOR_W, DOOR_H = HK.DOOR_W, HK.DOOR_H
local WIN_Y0, WIN_Y1 = 3.4, 8

local C = {
	trim = Color3.fromRGB(232, 228, 216),
	glass = Color3.fromRGB(150, 172, 182),
	door = Color3.fromRGB(86, 60, 44),
	dark = Color3.fromRGB(34, 32, 30),
	metal = Color3.fromRGB(150, 150, 155),
	chrome = Color3.fromRGB(200, 200, 205),
	lamp = Color3.fromRGB(255, 208, 150),
	stone = Color3.fromRGB(116, 112, 104),
	white = Color3.fromRGB(236, 234, 228),
	wood = Color3.fromRGB(120, 88, 60),
	woodDark = Color3.fromRGB(84, 62, 46),
	fabric = Color3.fromRGB(120, 98, 82),
	curtain = Color3.fromRGB(168, 140, 120),
}
HK.C = C

local function ghost(parent, name, size, cf, tags, attrs)
	return Kit.box(parent, name, size, cf, C.dark, nil, {
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Tags = tags, Attrs = attrs,
	})
end
HK.ghost = ghost

local function tag(inst, t)
	CollectionService:AddTag(inst, t)
end

---------------------------------------------------------------- house object
local House = {}
House.__index = House

-- opts: siding, sidingMat, interior (wall colour inside), roofColor, trim, abandoned, floorColor
function HK.House(parent, name, cf, opts)
	local self = setmetatable({}, House)
	self.name = name
	self.cf = cf
	self.opts = opts
	self.model = Kit.model(parent, name)
	self.model:SetAttribute("HouseName", name)
	self.furn = Kit.folder(self.model, "Interior")
	self.blocks = {}
	return self
end

-- world CFrame of a house-local point (x, y, z) rotated by yaw degrees
function House:at(x, y, z, yaw)
	return self.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

---------------------------------------------------------------- windows and doors
function House:door(wallCf, x, outward, hingeSide, doorName, color)
	local door = Kit.model(self.model, doorName .. "Door")
	local panelCf = wallCf * CFrame.new(x, DOOR_H / 2 + 0.05, 0)
	local panel = Kit.box(door, "Panel", Vector3.new(DOOR_W - 0.3, DOOR_H - 0.1, 0.35), panelCf, color or C.door, Enum.Material.Wood, {
		Tags = { "Door" },
		Attrs = { House = self.name, DoorName = doorName, Open = false, Locked = false },
	})
	-- raised panels and a small window, welded so they swing with the door
	local function deco(size, offset, col, mat, transp)
		local d = Kit.box(door, "Deco", size, panelCf * offset, col, mat, { Anchored = false, CanCollide = false, Massless = true, Transparency = transp or 0, CanQuery = false })
		local w = Instance.new("WeldConstraint")
		w.Part0 = panel
		w.Part1 = d
		w.Parent = d
		return d
	end
	for _, side in ipairs({ -1, 1 }) do
		deco(Vector3.new(0.3, 0.3, 0.5), CFrame.new(-hingeSide * 1.75, -0.4, side * 0.3), C.chrome, Enum.Material.Metal)
		deco(Vector3.new(3.2, 2.6, 0.08), CFrame.new(0, -2, side * 0.2), (color or C.door):Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Wood)
	end
	deco(Vector3.new(2.6, 1.6, 0.4), CFrame.new(0, 2.6, 0), C.glass, Enum.Material.Glass, 0.4)
	ghost(door, "Hinge", Vector3.new(0.2, 0.2, 0.2), wallCf * CFrame.new(x + hingeSide * (DOOR_W - 0.3) / 2, DOOR_H / 2, 0))
	ghost(door, "Outside", Vector3.new(1, 1, 1), wallCf * CFrame.new(x, 0.5, -outward * 4.5))
	ghost(door, "Inside", Vector3.new(1, 1, 1), wallCf * CFrame.new(x, 0.5, outward * 4.5))
	-- frame
	local trim = self.opts.trim or C.trim
	Kit.box(self.model, "DoorFrame", Vector3.new(DOOR_W + 1, 0.6, T + 0.3), wallCf * CFrame.new(x, DOOR_H + 0.3, 0), trim, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(self.model, "DoorFrame", Vector3.new(0.5, DOOR_H, T + 0.3), wallCf * CFrame.new(x + s * (DOOR_W / 2 + 0.25), DOOR_H / 2, 0), trim, Enum.Material.Wood)
	end
	-- door mat outside
	Kit.box(self.model, "DoorMat", Vector3.new(3.6, 0.1, 2), wallCf * CFrame.new(x, 0.05, -outward * 1.8), Color3.fromRGB(110, 80, 60), Enum.Material.Fabric, { CanCollide = false })
	return door
end

-- a door that never opens (closed shops)
function House:fakeDoor(wallCf, x, outward, color, signText)
	local panel = Kit.box(self.model, "ClosedDoor", Vector3.new(DOOR_W - 0.3, DOOR_H - 0.1, 0.35), wallCf * CFrame.new(x, DOOR_H / 2 + 0.05, 0), color or C.door, Enum.Material.Wood)
	Kit.box(self.model, "DoorGlass", Vector3.new(3, 3, 0.4), panel.CFrame * CFrame.new(0, 1.6, 0), Color3.fromRGB(30, 34, 36), Enum.Material.Glass, { Transparency = 0.2 })
	local sign = Kit.box(self.model, "ClosedSign", Vector3.new(2.4, 1, 0.1), panel.CFrame * CFrame.new(0, 1.2, -outward * 0.25), Color3.fromRGB(240, 230, 200), Enum.Material.SmoothPlastic, { CanCollide = false })
	local gui = Kit.sign(sign, signText or "CLOSED", Color3.fromRGB(150, 30, 30), Enum.Font.SpecialElite)
	if outward < 0 then
		gui.Parent.Face = Enum.NormalId.Back
	end
	panel:SetAttribute("ExamineText", "Locked. Through the glass, the calendar on the wall is on the same day as the one in the diner.")
	tag(panel, "Examine")
	return panel
end

-- w: width, y0/y1: bottom/top (wall-local), o: options { shutters, boarded, flowerBox, noCurtain, noPeek }
function House:window(wallCf, x, outward, w, y0, y1, o)
	o = o or {}
	local cy, h = (y0 + y1) / 2, y1 - y0
	local trim = self.opts.trim or C.trim
	local glass = Kit.box(self.model, "Glass", Vector3.new(w, h, 0.2), wallCf * CFrame.new(x, cy, 0), C.glass, Enum.Material.Glass, {
		CanQuery = false, Transparency = o.broken and 1 or 0.45, CastShadow = false,
		Tags = (not (o.broken or self.opts.abandoned)) and { "WindowGlass" } or nil,
	})
	Kit.box(self.model, "Sill", Vector3.new(w + 1, 0.4, T + 0.7), wallCf * CFrame.new(x, y0 - 0.2, 0), trim, Enum.Material.Wood)
	Kit.box(self.model, "Head", Vector3.new(w + 1, 0.5, T + 0.4), wallCf * CFrame.new(x, y1 + 0.25, 0), trim, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(self.model, "Jamb", Vector3.new(0.4, h, T + 0.35), wallCf * CFrame.new(x + s * (w / 2 + 0.2), cy, 0), trim, Enum.Material.Wood)
	end
	Kit.box(self.model, "Mullion", Vector3.new(0.2, h, 0.3), wallCf * CFrame.new(x, cy, 0), trim, Enum.Material.Wood, { CanQuery = false })
	Kit.box(self.model, "Transom", Vector3.new(w, 0.2, 0.3), wallCf * CFrame.new(x, cy + h * 0.15, 0), trim, Enum.Material.Wood, { CanQuery = false })
	if o.shutters then
		for _, s in ipairs({ -1, 1 }) do
			Kit.box(self.model, "Shutter", Vector3.new(w * 0.42, h + 0.4, 0.2), wallCf * CFrame.new(x + s * (w / 2 + w * 0.21 + 0.4), cy, -outward * (T / 2 + 0.15)), o.shutterColor or C.dark, Enum.Material.Wood)
		end
	end
	if o.flowerBox then
		Kit.box(self.model, "FlowerBox", Vector3.new(w, 0.9, 1), wallCf * CFrame.new(x, y0 - 0.8, -outward * (T / 2 + 0.6)), C.woodDark, Enum.Material.Wood)
		for i = -1, 1 do
			local flower = Kit.box(self.model, "Flowers", Vector3.new(w * 0.28, 0.8, 0.7), wallCf * CFrame.new(x + i * w * 0.3, y0 - 0.1, -outward * (T / 2 + 0.6)), ({ Color3.fromRGB(190, 70, 80), Color3.fromRGB(230, 200, 90), Color3.fromRGB(180, 120, 200) })[i + 2], Enum.Material.Grass, { CanCollide = false })
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = flower
		end
	end
	if o.boarded then
		for i, ang in ipairs({ 11, -8, 5 }) do
			Kit.box(self.model, "Board", Vector3.new(w + 1.4, 0.75, 0.25), wallCf * CFrame.new(x, y0 + i * h / 4, -outward * (T / 2 + 0.2)) * CFrame.Angles(0, 0, math.rad(ang)), Color3.fromRGB(100, 82, 62), Enum.Material.WoodPlanks)
		end
	end
	if not o.noPeek and (o.floor or 1) == 1 then
		ghost(self.model, "PeekPoint", Vector3.new(1, 1, 1), wallCf * CFrame.new(x, 0.5, -outward * 2.8), { "PeekPoint" }, { House = self.name })
	end
	-- curtain on the inside: closed curtains block the monsters' sight
	if not o.noCurtain and not self.opts.abandoned then
		local curtainCf = wallCf * CFrame.new(x, cy + 0.2, outward * (T / 2 + 0.25))
		for _, s in ipairs({ -1, 1 }) do
			Kit.box(self.model, "Drape", Vector3.new(0.7, h + 0.8, 0.25), curtainCf * CFrame.new(s * (w / 2 + 0.1), 0, 0), self.opts.curtain or C.curtain, Enum.Material.Fabric, { CanCollide = false })
		end
		Kit.box(self.model, "CurtainRod", Vector3.new(w + 2, 0.2, 0.2), curtainCf * CFrame.new(0, h / 2 + 0.6, 0), C.metal, Enum.Material.Metal, { CanCollide = false })
		local curtain = Kit.box(self.model, "Curtain", Vector3.new(w + 0.4, h + 0.6, 0.15), curtainCf, self.opts.curtain or C.curtain, Enum.Material.Fabric, {
			CanCollide = false, Transparency = 1, CanQuery = false,
			Tags = { "Curtain" }, Attrs = { House = self.name, Closed = false },
		})
		return glass, curtain
	end
	return glass
end

---------------------------------------------------------------- blocks
-- b = { x, z, w, d, h = 11, y = 1, floors = 1, front/back/left/right = {openings}, skip = {side=true},
--       roof = { kind = "gable"/"shed"/"flat"/"none", axis = "x"/"z", pitch = 35, over = 1.6, color },
--       interiorColor, stairs = { x, z, dir } }
local SIDES = { "front", "back", "left", "right" }

function House:sideFrame(b, side, floorY)
	local bcf = self.cf * CFrame.new(b.x, floorY, b.z)
	if side == "front" then
		return bcf * CFrame.new(0, 0, -b.d / 2 + T / 2), b.w, 1, function(at) return at - b.x end
	elseif side == "back" then
		return bcf * CFrame.new(0, 0, b.d / 2 - T / 2), b.w, -1, function(at) return at - b.x end
	elseif side == "left" then
		return bcf * CFrame.new(-b.w / 2 + T / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0), b.d - 2 * T, 1, function(at) return -(at - b.z) end
	end
	return bcf * CFrame.new(b.w / 2 - T / 2, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), b.d - 2 * T, 1, function(at) return at - b.z end
end

function House:block(b)
	b.h = b.h or 11
	b.y = b.y or 1
	b.floors = b.floors or 1
	table.insert(self.blocks, b)
	local o = self.opts
	local siding = b.siding or o.siding
	local mat = b.sidingMat or o.sidingMat or Enum.Material.WoodPlanks
	local inner = b.interiorColor or o.interior or Color3.fromRGB(214, 204, 184)
	local storey = b.h + 0.6

	-- foundation and floors
	Kit.box(self.model, "Foundation", Vector3.new(b.w + 0.6, b.y + 1.5, b.d + 0.6), self:at(b.x, (b.y - 1.5) / 2, b.z), o.foundation or C.stone, Enum.Material.Cobblestone)
	for f = 1, b.floors do
		local fy = b.y + (f - 1) * storey
		local floorColor = o.floorColor or Color3.fromRGB(122, 90, 64)
		if f == 1 or not b.stairs then
			Kit.box(self.model, "Floor", Vector3.new(b.w - 0.2, 0.3, b.d - 0.2), self:at(b.x, fy - 0.15, b.z), floorColor, Enum.Material.WoodPlanks)
		else
			-- upper floor with a hole over the stairs
			local s = b.stairs
			local hx0, hx1 = s.x - 2.6, s.x + 2.6
			local hz0, hz1 = s.z0, s.z1
			local x0, x1 = b.x - b.w / 2 + 0.1, b.x + b.w / 2 - 0.1
			local z0, z1 = b.z - b.d / 2 + 0.1, b.z + b.d / 2 - 0.1
			local function slab(ax0, ax1, az0, az1)
				if ax1 - ax0 > 0.1 and az1 - az0 > 0.1 then
					Kit.box(self.model, "Floor", Vector3.new(ax1 - ax0, 0.6, az1 - az0), self:at((ax0 + ax1) / 2, fy - 0.3, (az0 + az1) / 2), floorColor, Enum.Material.WoodPlanks)
				end
			end
			slab(x0, hx0, z0, z1)
			slab(hx1, x1, z0, z1)
			slab(hx0, hx1, z0, hz0)
			slab(hx0, hx1, hz1, z1)
			-- railing around the stairwell
			Kit.box(self.model, "Rail", Vector3.new(0.3, 3, hz1 - hz0), self:at(hx1 + 0.15, fy + 1.5, (hz0 + hz1) / 2), C.woodDark, Enum.Material.Wood)
		end
		-- ceiling of this floor (the next floor sits on it)
		if f == b.floors then
			Kit.box(self.model, "Ceiling", Vector3.new(b.w, 0.4, b.d), self:at(b.x, fy + b.h + 0.2, b.z), o.ceiling or Color3.fromRGB(222, 216, 204), Enum.Material.SmoothPlastic)
		end
		-- walls
		for _, side in ipairs(SIDES) do
			if not (b.skip and b.skip[side]) then
				local wcf, len, outward, toX = self:sideFrame(b, side, fy)
				local ops = {}
				local list = b[side] or {}
				for _, op in ipairs(list) do
					if (op.floor or 1) == f then
						local x = toX(op.at)
						if op.t == "door" or op.t == "fake" then
							table.insert(ops, { x = x, w = DOOR_W, y0 = 0, y1 = DOOR_H })
						elseif op.t == "win" then
							table.insert(ops, { x = x, w = op.w or 4, y0 = op.y0 or WIN_Y0, y1 = op.y1 or WIN_Y1 })
						elseif op.t == "open" then
							table.insert(ops, { x = x, w = op.w, y0 = 0, y1 = op.h or 9 })
						end
					end
				end
				local segs = Kit.wall(self.model, "Wall", len, b.h, T, wcf, siding, mat, ops)
				-- inside skin (wallpaper / paint) on every solid piece
				for _, seg in ipairs(segs) do
					Kit.box(self.furn, "WallInside", Vector3.new(seg.Size.X, seg.Size.Y, 0.1), seg.CFrame * CFrame.new(0, 0, outward * (T / 2 + 0.05)), inner, Enum.Material.SmoothPlastic, { CanCollide = false })
					if b.logs then
						self:logCourses(seg, outward)
					end
				end
				for _, op in ipairs(list) do
					if (op.floor or 1) == f then
						local x = toX(op.at)
						if op.t == "door" then
							self:door(wcf, x, outward, op.hinge or -1, op.name, op.color)
						elseif op.t == "fake" then
							self:fakeDoor(wcf, x, outward, op.color, op.sign)
						elseif op.t == "win" then
							self:window(wcf, x, outward, op.w or 4, op.y0 or WIN_Y0, op.y1 or WIN_Y1, op)
						end
					end
				end
			end
		end
		-- tracking volume for this floor
		if not b.noInterior then ghost(self.model, "Interior", Vector3.new(b.w - 2 * T, b.h, b.d - 2 * T), self:at(b.x, fy + b.h / 2, b.z), { "HouseInterior" }, { House = self.name, Floor = f }) end
	end
	-- corner boards
	local top = b.y + b.floors * storey - 0.6
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			if not b.logs then
				Kit.box(self.model, "Corner", Vector3.new(0.7, top - b.y, 0.7), self:at(b.x + sx * b.w / 2, (b.y + top) / 2, b.z + sz * b.d / 2), o.trim or C.trim, Enum.Material.Wood)
			end
		end
	end
	if b.roof and b.roof.kind ~= "none" then
		self:roof(b, top)
	end
end

-- horizontal log courses on the outside of a wall piece (log cabin)
function House:logCourses(seg, outward)
	local n = math.floor(seg.Size.Y / 1.4)
	for i = 0, n - 1 do
		local y = -seg.Size.Y / 2 + 0.7 + i * 1.4
		if y + 0.7 <= seg.Size.Y / 2 + 0.01 then
			Kit.cylinder(self.model, "Log", seg.Size.X, 1.45, seg.CFrame * CFrame.new(0, y, -outward * (T / 2)) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(116 - (i % 2) * 10, 82 - (i % 2) * 6, 56), Enum.Material.Wood, { CanCollide = false })
		end
	end
end

---------------------------------------------------------------- roofs
function House:roof(b, wallTop)
	local r = b.roof
	local color = r.color or self.opts.roofColor or Color3.fromRGB(60, 60, 64)
	local over = r.over or 1.6
	local siding = b.siding or self.opts.siding
	local mat = b.logs and Enum.Material.Wood or (b.sidingMat or self.opts.sidingMat or Enum.Material.WoodPlanks)
	local rmat = r.material or Enum.Material.Slate
	local base = self.cf * CFrame.new(b.x, wallTop, b.z)
	local span, length = b.d, b.w
	if r.axis == "z" then
		base = base * CFrame.Angles(0, math.rad(90), 0)
		span, length = b.w, b.d
	end
	if r.kind == "gable" then
		local pitch = math.rad(r.pitch or 35)
		local run = span / 2 + over
		local rise = (span / 2) * math.tan(pitch)
		local len = run / math.cos(pitch)
		local eaveY = -over * math.tan(pitch)
		local midY = (eaveY + rise) / 2 + 0.45
		for _, s in ipairs({ -1, 1 }) do
			Kit.box(self.model, "Roof", Vector3.new(length + 2 * (r.overEnds or 1.2), 0.8, len), base * CFrame.new(0, midY, s * run / 2) * CFrame.Angles(s * pitch, 0, 0), color, rmat)
			-- fascia board along the eave
			Kit.box(self.model, "Fascia", Vector3.new(length + 2 * (r.overEnds or 1.2), 0.6, 0.3), base * CFrame.new(0, eaveY + 0.1, s * (run - 0.05)), self.opts.trim or C.trim, Enum.Material.Wood)
		end
		Kit.box(self.model, "Ridge", Vector3.new(length + 2 * (r.overEnds or 1.2) + 0.2, 0.7, 1.2), base * CFrame.new(0, rise + 0.75, 0), color:Lerp(Color3.new(0, 0, 0), 0.2), rmat)
		-- gable triangles (wedges are tall at their back, +Z)
		if not r.noGables then
			for _, sx in ipairs({ -1, 1 }) do
				if not (r.skipEnd and r.skipEnd == sx) then
					local x = sx * (length / 2 - T / 2)
					Kit.part({ ClassName = "WedgePart", Parent = self.model, Name = "Gable", Size = Vector3.new(T, rise, span / 2), CFrame = base * CFrame.new(x, rise / 2, -span / 4), Color = siding, Material = mat })
					Kit.part({ ClassName = "WedgePart", Parent = self.model, Name = "Gable", Size = Vector3.new(T, rise, span / 2), CFrame = base * CFrame.new(x, rise / 2, span / 4) * CFrame.Angles(0, math.pi, 0), Color = siding, Material = mat })
					-- attic vent
					Kit.box(self.model, "Vent", Vector3.new(T + 0.2, 1.6, 1.6), base * CFrame.new(x, rise * 0.45, 0) * CFrame.Angles(math.rad(45), 0, 0), C.dark, Enum.Material.SmoothPlastic)
				end
			end
		end
		b.rise = rise
		b.pitch = pitch
		return rise
	elseif r.kind == "shed" then
		local pitch = math.rad(r.pitch or 12)
		local len = (span + 2 * over) / math.cos(pitch)
		local rise = span * math.tan(pitch)
		Kit.box(self.model, "Roof", Vector3.new(length + 2.4, 0.7, len), base * CFrame.new(0, rise / 2 + 0.4, 0) * CFrame.Angles(-pitch, 0, 0), color, rmat)
		return rise
	elseif r.kind == "flat" then
		Kit.box(self.model, "Roof", Vector3.new(length + 1, 0.8, span + 1), base * CFrame.new(0, 0.4, 0), color, Enum.Material.Concrete)
		for _, s in ipairs({ -1, 1 }) do
			Kit.box(self.model, "Parapet", Vector3.new(length + 1, 2.2, 0.8), base * CFrame.new(0, 1.5, s * (span / 2 + 0.1)), siding, mat)
			Kit.box(self.model, "Parapet", Vector3.new(0.8, 2.2, span + 1), base * CFrame.new(s * (length / 2 + 0.1), 1.5, 0), siding, mat)
		end
		return 2
	end
	return 0
end

-- a dormer sitting on the front slope of a gable block (axis x)
function House:dormer(b, x)
	local pitch, rise = b.pitch, b.rise
	if not pitch then
		return
	end
	local wallTop = b.y + b.floors * (b.h + 0.6) - 0.6
	local zFront = b.z - b.d / 4
	local y = wallTop + rise / 2
	local cf = self:at(b.x + x, y, zFront)
	Kit.box(self.model, "Dormer", Vector3.new(5, 5, 5), cf, b.siding or self.opts.siding, self.opts.sidingMat or Enum.Material.WoodPlanks)
	Kit.box(self.model, "DormerGlass", Vector3.new(2.6, 2.6, 0.2), cf * CFrame.new(0, 0, -2.55), C.glass, Enum.Material.Glass, { Transparency = 0.3, CanQuery = false })
	Kit.box(self.model, "DormerTrim", Vector3.new(3.2, 3.2, 0.1), cf * CFrame.new(0, 0, -2.5), self.opts.trim or C.trim, Enum.Material.Wood)
	local rc = self.opts.roofColor or Color3.fromRGB(60, 60, 64)
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(self.model, "DormerRoof", Vector3.new(4.2, 0.5, 6), cf * CFrame.new(s * 1.6, 3.1, 0) * CFrame.Angles(0, 0, s * math.rad(-38)), rc, Enum.Material.Slate)
	end
end

function House:chimney(x, z, height, color)
	Kit.box(self.model, "Chimney", Vector3.new(3.2, height, 3.2), self:at(x, height / 2, z), color or Color3.fromRGB(128, 72, 60), Enum.Material.Brick)
	Kit.box(self.model, "ChimneyCap", Vector3.new(3.8, 0.6, 3.8), self:at(x, height + 0.3, z), C.stone, Enum.Material.Concrete)
end

-- porch on the front (local -Z) of the house. o: { x, w, depth, y, roof = "shed"/"gable", posts, rail, broken, postColor }
function House:porch(frontZ, o)
	local y = o.y or 1
	local depth = o.depth or 7
	local zc = frontZ - depth / 2
	Kit.box(self.model, "PorchDeck", Vector3.new(o.w, 0.5, depth), self:at(o.x, y - 0.25, zc), Color3.fromRGB(128, 100, 74), Enum.Material.WoodPlanks)
	Kit.box(self.model, "PorchSkirt", Vector3.new(o.w, y - 0.5, depth), self:at(o.x, (y - 0.5) / 2, zc), Color3.fromRGB(90, 76, 60), Enum.Material.WoodPlanks)
	Kit.box(self.model, "PorchStep", Vector3.new(5, y / 2, 1.6), self:at(o.x, y / 4, frontZ - depth - 0.8), C.stone, Enum.Material.Concrete)
	local posts = o.posts or 3
	local postH = o.postH or 9
	for i = 0, posts - 1 do
		local px = o.x - o.w / 2 + 0.6 + i * (o.w - 1.2) / math.max(posts - 1, 1)
		if o.stonePiers then
			Kit.box(self.model, "Pier", Vector3.new(1.8, 3, 1.8), self:at(px, y + 1.5, frontZ - depth + 0.7), C.stone, Enum.Material.Cobblestone)
			Kit.box(self.model, "Post", Vector3.new(1.1, postH - 3, 1.1), self:at(px, y + 3 + (postH - 3) / 2, frontZ - depth + 0.7), o.postColor or C.trim, Enum.Material.Wood)
		else
			Kit.cylinder(self.model, "Post", postH, 0.8, self:at(px, y + postH / 2, frontZ - depth + 0.7), o.postColor or C.trim, Enum.Material.Wood)
		end
	end
	if o.rail then
		for _, s in ipairs({ -1, 1 }) do
			local segW = o.w / 2 - 3
			if not (o.broken and s == 1) then
				Kit.box(self.model, "Rail", Vector3.new(segW, 0.3, 0.3), self:at(o.x + s * (o.w / 4 + 1.5), y + 3, frontZ - depth + 0.7), o.postColor or C.trim, Enum.Material.Wood)
				for k = 0, math.floor(segW / 1.2) do
					local bx = o.x + s * (3 + k * 1.2)
					Kit.box(self.model, "Baluster", Vector3.new(0.2, 3, 0.2), self:at(bx, y + 1.5, frontZ - depth + 0.7), o.postColor or C.trim, Enum.Material.Wood)
				end
			end
		end
	end
	local rc = self.opts.roofColor or Color3.fromRGB(60, 60, 64)
	if o.roof == "gable" then
		local pb = { x = o.x, z = zc, w = o.w + 0.4, d = depth + 1, y = y, floors = 1, h = postH, roof = { kind = "gable", axis = "z", pitch = o.pitch or 30, over = 0.8, overEnds = 0.6 } }
		self:roof(pb, y + postH)
	else
		Kit.box(self.model, "PorchRoof", Vector3.new(o.w + 1, 0.5, depth + 1.5), self:at(o.x, y + postH + 0.5, zc - 0.4) * CFrame.Angles(math.rad(-9), 0, 0), rc, Enum.Material.Slate)
	end
	Kit.box(self.model, "PorchBeam", Vector3.new(o.w, 0.6, 0.6), self:at(o.x, y + postH, frontZ - depth + 0.7), o.postColor or C.trim, Enum.Material.Wood)
	-- porch light
	local lamp = Kit.box(self.model, "PorchLamp", Vector3.new(0.8, 1.1, 0.8), self:at(o.x - 3.8, y + 7.6, frontZ - 0.6), C.lamp, Enum.Material.SmoothPlastic, { CanCollide = false, Attrs = { Glow = true } })
	if not self.opts.abandoned then
		local l = Kit.light(lamp, C.lamp, 18, 1.3, { "HouseLight", "Flicker" })
		l.Enabled = false
	end
end

---------------------------------------------------------------- lights and markers
function House:ceilingLight(x, z, floorY, range)
	local fy = floorY or 1
	local h = 11
	local lamp = Kit.box(self.furn, "CeilingLamp", Vector3.new(1.8, 0.5, 1.8), self:at(x, fy + h - 0.5, z), C.lamp, Enum.Material.SmoothPlastic, { CanCollide = false, Attrs = { Glow = true } })
	Kit.box(self.furn, "LampCord", Vector3.new(0.1, 0.4, 0.1), self:at(x, fy + h - 0.05, z), C.dark, nil, { CanCollide = false })
	if not self.opts.abandoned then
		local l = Kit.light(lamp, C.lamp, range or 22, 1.4, { "HouseLight" })
		l.Enabled = false
	end
end

-- hiding spot marker: Kind = Wardrobe / UnderBed / Tub / Closet / Pantry
function House:hide(cf, kind, size)
	return ghost(self.furn, "HidingSpot", size or Vector3.new(3, 4, 3), cf, { "HidingSpot" }, { House = self.name, Kind = kind })
end

-- something you can look at (E: examine)
function House:examine(part, text)
	part:SetAttribute("ExamineText", text)
	tag(part, "Examine")
end

return HK
