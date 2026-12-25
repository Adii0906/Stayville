-- Minimal Roblox API mock for offline logic tests (not shipped with the game).
local M = {}
local unpack = table.unpack or unpack

-------------------------------------------------- math types
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z); if m == 0 then return Vector3.new(0,0,0) end return Vector3.new(v.X / m, v.Y / m, v.Z / m) end
	return V3[k]
end
Vector3 = {}
function Vector3.new(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __v3 = true }, V3) end
V3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return Vector3.new(b.X * a, b.Y * a, b.Z * a) end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) if type(b) == "number" then return Vector3.new(a.X / b, a.Y / b, a.Z / b) end return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(v) return ("(%.2f, %.2f, %.2f)"):format(v.X, v.Y, v.Z) end
function V3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V3.Cross(a, b) return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V3.Lerp(a, b, t) return a + (b - a) * t end

local CF = {}
CFrame = {}
local function mk(p, r) -- r = {rx,ry,rz, ux,uy,uz, bx,by,bz} columns right, up, back
	-- keep the columns unit length (Roblox CFrames are orthonormal; avoids float drift)
	local out = {}
	for c = 0, 2 do
		local x, y, z = r[c * 3 + 1], r[c * 3 + 2], r[c * 3 + 3]
		local m = math.sqrt(x * x + y * y + z * z)
		if m > 0 then x, y, z = x / m, y / m, z / m end
		out[c * 3 + 1], out[c * 3 + 2], out[c * 3 + 3] = x, y, z
	end
	return setmetatable({ p = p, r = out, __cf = true }, CF)
end
local I = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function rot(r, v) -- R * v
	return Vector3.new(r[1] * v.X + r[4] * v.Y + r[7] * v.Z, r[2] * v.X + r[5] * v.Y + r[8] * v.Z, r[3] * v.X + r[6] * v.Y + r[9] * v.Z)
end
local function rotT(r, v) -- R^T * v
	return Vector3.new(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function mulR(a, b)
	local c1 = rot(a, Vector3.new(b[1], b[2], b[3]))
	local c2 = rot(a, Vector3.new(b[4], b[5], b[6]))
	local c3 = rot(a, Vector3.new(b[7], b[8], b[9]))
	return { c1.X, c1.Y, c1.Z, c2.X, c2.Y, c2.Z, c3.X, c3.Y, c3.Z }
end
function CFrame.new(x, y, z)
	if type(x) == "table" then return mk(x, I) end
	return mk(Vector3.new(x or 0, y or 0, z or 0), I)
end
function CFrame.Angles(ax, ay, az)
	local cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
	local Rx = { 1, 0, 0, 0, cx, sx, 0, -sx, cx }
	local Ry = { cy, 0, -sy, 0, 1, 0, sy, 0, cy }
	local Rz = { cz, sz, 0, -sz, cz, 0, 0, 0, 1 }
	return mk(Vector3.new(), mulR(mulR(Rx, Ry), Rz))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.lookAt(pos, target)
	local back = (pos - target).Unit
	if back.Magnitude == 0 then back = Vector3.new(0, 0, 1) end
	local right = Vector3.new(0, 1, 0):Cross(back)
	if right.Magnitude < 1e-6 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local up = back:Cross(right)
	if M.nanCheck and (right.X ~= right.X or back.X ~= back.X or up.X ~= up.X) then print("NaN lookAt", tostring(pos), tostring(target), debug.traceback()) error("nan") end
	return mk(pos, { right.X, right.Y, right.Z, up.X, up.Y, up.Z, back.X, back.Y, back.Z })
end
CF.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "X" then return c.p.X end
	if k == "Y" then return c.p.Y end
	if k == "Z" then return c.p.Z end
	if k == "LookVector" then return Vector3.new(-c.r[7], -c.r[8], -c.r[9]) end
	if k == "RightVector" then return Vector3.new(c.r[1], c.r[2], c.r[3]) end
	if k == "UpVector" then return Vector3.new(c.r[4], c.r[5], c.r[6]) end
	return CF[k]
end
CF.__mul = function(a, b)
	if b.__v3 then return a.p + rot(a.r, b) end
	return mk(a.p + rot(a.r, b.p), mulR(a.r, b.r))
end
CF.__add = function(a, v) return mk(a.p + v, a.r) end
CF.__sub = function(a, v) return mk(a.p - v, a.r) end
function CF.Inverse(c)
	local rt = { c.r[1], c.r[4], c.r[7], c.r[2], c.r[5], c.r[8], c.r[3], c.r[6], c.r[9] }
	return mk(-rot(rt, c.p), rt)
end
function CF.PointToObjectSpace(c, v) return rotT(c.r, v - c.p) end
function CF.PointToWorldSpace(c, v) return c * v end

Color3 = {}
function Color3.new(r, g, b) local c = { R = r, G = g, B = b }; c.Lerp = function(self, o, t) return Color3.new(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end; return c end
function Color3.fromRGB(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
Vector2 = { new = function(x, y) return { X = x, Y = y } end }
UDim = { new = function(a, b) return { a, b } end }
UDim2 = { new = function(...) return { ... } end, fromScale = function(...) return { ... } end, fromOffset = function(...) return { ... } end }
NumberSequence = { new = function(...) return { ... } end }
NumberSequenceKeypoint = { new = function(...) return { ... } end }
TweenInfo = { new = function(...) return { ... } end }
function math.clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
math.noise = function(x, y, z)
	return math.sin(x * 1.7 + (y or 0) * 2.3 + (z or 0) * 0.7) * 0.35 + math.sin(x * 0.6 - (y or 0) * 1.1) * 0.15
end

Random = { new = function(seed)
	local s = seed or 1
	local function nxt() s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 end
	return { NextNumber = function(_, a, b) if a then return a + (b - a) * nxt() end return nxt() end,
		NextInteger = function(_, a, b) return a + math.floor(nxt() * (b - a + 1)) end }
end }

Enum = setmetatable({}, { __index = function(_, cat)
	return setmetatable({}, { __index = function(_, item) return "Enum." .. cat .. "." .. item end })
end })

-------------------------------------------------- signals
local function Signal()
	local s = { fns = {} }
	function s:Connect(fn) table.insert(self.fns, fn); return { Disconnect = function() end } end
	function s:Fire(...) for _, fn in ipairs(self.fns) do fn(...) end end
	function s:Wait() return coroutine.yield() end
	return s
end
M.Signal = Signal

-------------------------------------------------- instances
local Inst = {}
local tags = {}
local CLASS_BASES = {
	Part = { BasePart = true }, WedgePart = { BasePart = true }, SpawnLocation = { BasePart = true, Part = true },
	PointLight = { Light = true }, SpotLight = { Light = true }, Seat = { BasePart = true, Part = true },
	UnionOperation = { BasePart = true }, Model = { PVInstance = true },
}
local function newInstance(class)
	local o = { __props = { ClassName = class, Name = class, Size = Vector3.new(4, 1, 2), Position = Vector3.new(), CFrame = CFrame.new() }, __children = {}, __attrs = {}, __class = class, __signals = {} }
	return setmetatable(o, Inst)
end
Inst.__index = function(o, k)
	local m = rawget(Inst, k)
	if m then return m end
	local props = rawget(o, "__props")
	if k == "Parent" then return props.Parent end
	if k == "Position" and props.CFrame then return props.CFrame.Position end
	if props[k] ~= nil then return props[k] end
	for _, c in ipairs(rawget(o, "__children")) do if c.Name == k then return c end end
	if k == "Triggered" or k == "Changed" or k == "CharacterAdded" or k == "CharacterRemoving" or k == "Activated" or k == "OnServerEvent" or k == "OnClientEvent" or k == "Ended" or k == "PlayerAdded" or k == "PlayerRemoving" or k == "PromptButtonHoldBegan" or k == "PromptButtonHoldEnded" then
		local sigs = rawget(o, "__signals"); sigs[k] = sigs[k] or Signal(); return sigs[k]
	end
	return nil
end
Inst.__newindex = function(o, k, v)
	local props = rawget(o, "__props")
	if k == "Parent" then
		local old = props.Parent
		if old then
			local ch = rawget(old, "__children")
			for i, c in ipairs(ch) do if c == o then table.remove(ch, i) break end end
		end
		props.Parent = v
		if v then table.insert(rawget(v, "__children"), o) end
		return
	end
	if (k == "CFrame" or k == "Position") and M.nanCheck then
		local pp = k == "CFrame" and v.p or v
		local bad = pp.X ~= pp.X
		if k == "CFrame" then for _, x in ipairs(v.r) do if x ~= x then bad = true end end end
		if bad then print("NaN SET on", o.Name, debug.traceback()) error("nan") end
	end
	if k == "Position" then props.CFrame = mk(v, props.CFrame and props.CFrame.r or I); return end
	if k == "CFrame" and props.__assembly then
		-- move welded parts too
		local old = props.CFrame
		for _, p in ipairs(props.__assembly) do
			local rel = old:Inverse() * p.CFrame
			rawget(p, "__props").CFrame = v * rel
		end
	end
	props[k] = v
end
function Inst.IsA(o, c) return o.__class == c or (CLASS_BASES[o.__class] and CLASS_BASES[o.__class][c]) or c == "Instance" end
function Inst.GetChildren(o) local t = {} for i, c in ipairs(o.__children) do t[i] = c end return t end
function Inst.GetDescendants(o)
	local t = {}
	local function rec(x) for _, c in ipairs(x.__children) do table.insert(t, c); rec(c) end end
	rec(o); return t
end
function Inst.FindFirstChild(o, n, rec) for _, c in ipairs(o.__children) do if c.Name == n then return c end end if rec then for _, c in ipairs(o.__children) do local f = Inst.FindFirstChild(c, n, true) if f then return f end end end return nil end
function Inst.WaitForChild(o, n) local c = o:FindFirstChild(n); if not c then error("WaitForChild would hang: " .. n .. " in " .. o.Name) end return c end
function Inst.FindFirstChildOfClass(o, cls) for _, c in ipairs(o.__children) do if c.__class == cls then return c end end return nil end
function Inst.Destroy(o) o.Parent = nil; o.__props.Destroyed = true end
function Inst.SetAttribute(o, k, v) o.__attrs[k] = v end
function Inst.GetAttribute(o, k) return o.__attrs[k] end
function Inst.GetAttributeChangedSignal(o) return Signal() end
function Inst.GetPropertyChangedSignal(o) return Signal() end
function Inst.IsDescendantOf(o, a) local p = o.Parent while p do if p == a then return true end p = p.Parent end return false end
function Inst.GetFullName(o) return o.Name end
function Inst.Clone(o)
	local c = newInstance(o.__class)
	for k, v in pairs(o.__props) do if k ~= "Parent" and k ~= "__assembly" then c.__props[k] = v end end
	for k, v in pairs(o.__attrs) do c.__attrs[k] = v end
	local primary = o.__props.PrimaryPart
	for _, ch in ipairs(o.__children) do
		local cc = ch:Clone()
		cc.Parent = c
		if ch == primary then c.__props.PrimaryPart = cc end
	end
	return c
end
function Inst.PivotTo(o, cf)
	local root = o:FindFirstChild("HumanoidRootPart") or o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart")
	if root then
		local old = root.CFrame
		for _, d in ipairs(o:GetDescendants()) do if d:IsA("BasePart") then
			local nc = cf * (old:Inverse() * d.CFrame)
			if M.nanCheck and nc.p.X ~= nc.p.X then print("NaN PIVOT on", o.Name, d.Name, tostring(cf.p), tostring(old.p), table.concat(cf.r, ","), "|", table.concat(old.r, ","), "|", tostring(d.CFrame.p), table.concat(d.CFrame.r, ",")) error("nan") end
			d.__props.CFrame = nc
		end end
	end
end
function Inst.Play() end
function Inst.FindFirstAncestorWhichIsA(o, cls) local p = o.Parent while p do if p:IsA(cls) then return p end p = p.Parent end return nil end
function Inst.UnionAsync(o, others)
	M.unions = (M.unions or 0) + 1
	local u = Instance.new("UnionOperation")
	u.CFrame = o.CFrame; u.Size = o.Size
	return u
end
function Inst.GetPivot(o)
	local r = o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart")
	return r and r.CFrame or CFrame.new()
end
function Inst.FindFirstChildWhichIsA(o, cls) for _, c in ipairs(o.__children) do if c:IsA(cls) then return c end end return nil end
function Inst.GetBoundingBox(o)
	local mn, mx
	for _, d in ipairs(o:GetDescendants()) do
		if d:IsA("BasePart") then
			local p, h = d.CFrame.Position, d.Size / 2
			local a, b = p - h, p + h
			if not mn then mn, mx = a, b else
				mn = Vector3.new(math.min(mn.X, a.X), math.min(mn.Y, a.Y), math.min(mn.Z, a.Z))
				mx = Vector3.new(math.max(mx.X, b.X), math.max(mx.Y, b.Y), math.max(mx.Z, b.Z))
			end
		end
	end
	if not mn then return CFrame.new(), Vector3.new() end
	return CFrame.new((mn + mx) / 2), mx - mn
end
function Inst.ScaleTo() end
function Inst.Sit() end
function Inst.FireAllClients() end
function Inst.FireClient() end
function Inst.FireServer() end
function Inst.Stop() end
function Inst.SetNetworkOwner() end
function Inst.SetStateEnabled() end
function Inst.LoadAnimation() return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, IsPlaying = false } end
-- Humanoid:MoveTo simulation: teleport toward the goal by WalkSpeed * 0.1
function Inst.MoveTo(h, goal)
	local model = h.Parent
	local hrp = model and model:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local pos = hrp.CFrame.Position
	local d = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
	local step = (h.WalkSpeed or 16) * 0.1
	local move = d.Magnitude <= step and d or d.Unit * step
	M.blockMove = M.blockMove or function() return false end
	if M.blockMove(pos + move) then move = Vector3.new() end
	if M.groundY then
		local np = pos + move
		local wantY = M.groundY(np.X, np.Z) + 3
		if M.indoorY and M.indoorY(np) then wantY = M.indoorY(np) end
		move = move + Vector3.new(0, wantY - pos.Y, 0)
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then part.__props.CFrame = part.CFrame + move end
	end
	hrp.__props.AssemblyLinearVelocity = move * 10
end
Instance = { new = function(class, parent)
	local o = newInstance(class)
	if class == "Part" or class == "WedgePart" or class == "SpawnLocation" then o.__props.Transparency = 0 end
	if class == "WeldConstraint" then
		-- record welds so CFrame moves carry the welded part
		local w = o
		setmetatable(w, { __index = Inst.__index, __newindex = function(t, k, v)
			Inst.__newindex(t, k, v)
			if k == "Part1" and t.Part0 then
				local p0 = rawget(t.Part0, "__props")
				p0.__assembly = p0.__assembly or {}
				table.insert(p0.__assembly, v)
			end
		end })
	end
	if parent then o.Parent = parent end
	return o
end }

-------------------------------------------------- services
local services = {}
game = newInstance("DataModel")
local function svc(name)
	if not services[name] then
		local s = newInstance(name)
		s.Name = name
		s.Parent = game
		services[name] = s
	end
	return services[name]
end
function game.GetService(_, name) return svc(name) end
workspace = svc("Workspace")
local terrain = newInstance("Terrain"); terrain.Name = "Terrain"; terrain.Parent = workspace
local TERRAIN_OK = { Air=1, Asphalt=1, Basalt=1, Brick=1, Cobblestone=1, Concrete=1, CrackedLava=1, Glacier=1, Grass=1, Ground=1, Ice=1, LeafyGrass=1, Limestone=1, Mud=1, Pavement=1, Rock=1, Salt=1, Sand=1, Sandstone=1, Slate=1, Snow=1, Water=1, WoodPlanks=1 }
local function checkMat(m) local n = tostring(m):gsub("Enum.Material.", ""); assert(TERRAIN_OK[n], "Invalid terrain material: " .. n) end
terrain.Clear = function() end
terrain.FillBlock = function(_, cf, size, mat) checkMat(mat) end
terrain.FillBall = function(_, pos, r, mat) checkMat(mat) end
terrain.SetMaterialColor = function(_, mat) checkMat(mat) end
M.voxelWrites = 0
function terrain.WriteVoxels(_, region, res, mats, occs)
	local size = region.max - region.min
	local nx, ny, nz = size.X / res, size.Y / res, size.Z / res
	assert(#mats == nx and #occs == nx, "WriteVoxels x size " .. #mats .. " vs " .. nx)
	assert(#mats[1] == ny and #mats[1][1] == nz, "WriteVoxels y/z size")
	for i = 1, nx do for j = 1, ny do for k = 1, nz do
		assert(mats[i][j][k] ~= nil and occs[i][j][k] ~= nil, "hole in voxel arrays")
	end end end
	local VALID = { Air=1, Asphalt=1, Basalt=1, Brick=1, Cobblestone=1, Concrete=1, CrackedLava=1, Glacier=1, Grass=1, Ground=1, Ice=1, LeafyGrass=1, Limestone=1, Mud=1, Pavement=1, Rock=1, Salt=1, Sand=1, Sandstone=1, Slate=1, Snow=1, Water=1, WoodPlanks=1 }
	for i = 1, nx do for j = 1, ny do for k = 1, nz do
		local name = tostring(mats[i][j][k]):gsub("Enum.Material.", "")
		assert(VALID[name], "Invalid terrain material: " .. name)
	end end end
	M.voxelWrites = M.voxelWrites + 1
end
Region3 = { new = function(a, b) return { min = a, max = b } end }
M.now = 0
function workspace.GetServerTimeNow() return M.now end
function workspace.Raycast(_, from, dir, params) return M.raycast and M.raycast(from, dir, params) or nil end
RaycastParams = { new = function() return {} end }

local CS = svc("CollectionService")
function CS.AddTag(_, inst, tag) tags[tag] = tags[tag] or {}; table.insert(tags[tag], inst) end
function CS.GetTagged(_, tag) local t = {} for _, i in ipairs(tags[tag] or {}) do if not i.__props.Destroyed then table.insert(t, i) end end return t end
function CS.GetInstanceAddedSignal() return Signal() end
function CS.HasTag(_, inst, tag) for _, i in ipairs(tags[tag] or {}) do if i == inst then return true end end return false end

local TS = svc("TweenService")
function TS.Create(_, inst, info, goal)
	return { Play = function() for k, v in pairs(goal) do inst[k] = v end end, Cancel = function() end }
end

game.BindToClose = function() end
local PPS = svc("ProximityPromptService")
PPS.PromptButtonHoldBegan = Signal(); PPS.PromptButtonHoldEnded = Signal(); PPS.PromptTriggered = Signal(); PPS.PromptShown = Signal()
local MPS = svc("MarketplaceService")
MPS.PromptGamePassPurchaseFinished = Signal(); MPS.PromptProductPurchaseFinished = Signal()
function MPS.UserOwnsGamePassAsync() return false end
local BS = svc("BadgeService")
function BS.AwardBadge() return true end
function BS.UserHasBadgeAsync() return false end
local DSS = svc("DataStoreService")
function DSS.GetDataStore() error("DataStore not available in tests") end
local PFS = svc("PathfindingService")
function PFS.CreatePath()
	local path = { Status = "Enum.PathStatus.Success" }
	function path.ComputeAsync(self, a, b)
		self.wps = { { Position = a }, { Position = (a + b) / 2 }, { Position = b } }
	end
	function path.GetWaypoints(self) return self.wps end
	return path
end

local Players = svc("Players")
M.players = {}
function Players.GetPlayerFromCharacter(_, c) for _, p in ipairs(M.players) do if p.Character == c then return p end end return nil end
function Players.GetPlayers() local t = {} for i, p in ipairs(M.players) do t[i] = p end return t end
function Players.CreateHumanoidModelFromDescription()
	local model = Instance.new("Model")
	local function part(n, y)
		local p = Instance.new("Part"); p.Name = n; p.Size = Vector3.new(2, 2, 1); p.CFrame = CFrame.new(0, y, 0); p.Parent = model; return p
	end
	part("HumanoidRootPart", 3); part("UpperTorso", 3.5); part("Head", 5.5)
	local hum = Instance.new("Humanoid"); hum.Parent = model; hum.WalkSpeed = 16
	return model
end

function M.makePlayer(name, pos)
	local p = newInstance("Player"); p.Name = name; p.DisplayName = name
	local char = Instance.new("Model"); char.Name = name
	local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.CFrame = CFrame.new(pos); hrp.Parent = char
	hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	p.UserId = -(#M.players + 1)
	p.Parent = game:GetService("Players")
	local hum = Instance.new("Humanoid"); hum.Health = 100; hum.WalkSpeed = 16; hum.Parent = char
	p.Character = char
	char.Parent = workspace
	function p.LoadCharacter() end
	table.insert(M.players, p)
	return p
end

-------------------------------------------------- task
M.threads = {}
task = {}
function task.spawn(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(err) end
	if coroutine.status(co) ~= "dead" then table.insert(M.threads, co) end
	return co
end
function task.wait(t) if coroutine.isyieldable() then coroutine.yield() end return t end
function task.delay(t, fn, ...) if not M.realDelay then return nil end local args = {...} return task.spawn(function() for _ = 1, math.max(1, math.ceil((t or 0) / 0.1)) do coroutine.yield() end fn(table.unpack(args)) end) end
function task.defer(fn, ...) if not M.realDelay then return nil end local args = {...} return task.spawn(function() coroutine.yield() fn(table.unpack(args)) end) end
function wait() end
os.clock = function() return M.now end

M.tags = tags
return M
