-- STAYVILLE: shared building blocks for the night creatures: bodies, movement, senses, catching.
-- Each creature module (Mimic, Crawler, Lantern Lady, Twins, Hollow Dogs, Wedding Party) only
-- describes its own look and its own rules; everything below is common.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Layout = require(script.Parent:WaitForChild("Layout"))

local K = {}
K.deps = nil

function K.Init(deps)
	K.deps = deps
end

function K.rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

function K.hrpOf(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

function K.flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

function K.flatDist(a, b)
	return (K.flat(a) - K.flat(b)).Magnitude
end

function K.pick(list)
	if #list == 0 then
		return nil
	end
	return list[math.random(1, #list)]
end

function K.speedMult()
	return K.deps.GameState:GetAttribute("SpeedMult") or 1
end

-- living players who are not hidden; filter(p, hrp) optional
function K.targets(filter)
	local out = {}
	for _, p in ipairs(K.deps.LifeService.AliveList()) do
		if not K.deps.HideService.IsHidden(p) then
			local hrp = K.hrpOf(p)
			if hrp and (not filter or filter(p, hrp)) then
				table.insert(out, p)
			end
		end
	end
	return out
end

function K.outside(p)
	return (p:GetAttribute("House") or "") == ""
end

function K.nearest(pos, list)
	local best, bestD
	for _, p in ipairs(list) do
		local d = (K.hrpOf(p).Position - pos).Magnitude
		if not bestD or d < bestD then
			best, bestD = p, d
		end
	end
	return best, bestD
end

---------------------------------------------------------------- line of sight
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
function K.clear(from, to, ignoreModel)
	local list = { ignoreModel }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, m in ipairs(CollectionService:GetTagged("Creature")) do
		table.insert(list, m)
	end
	rayParams.FilterDescendantsInstances = list
	return workspace:Raycast(from, to - from, rayParams) == nil
end

---------------------------------------------------------------- bodies
-- parts = { { name, size, offset (CFrame from the root), color, material, collide } ... }
-- opts = { creature = "Id", dangerous = bool, humanoid = bool, hip = number, root = Vector3, anchored = bool }
function K.body(name, parts, opts)
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = opts.root or Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = opts.humanoid == true
	root.Anchored = opts.anchored == true
	root.CFrame = CFrame.new(0, opts.rootY or 3, 0)
	root.Parent = m
	for _, spec in ipairs(parts) do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = spec[2]
		p.CFrame = root.CFrame * spec[3]
		p.Color = spec[4]
		p.Material = spec[5] or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.Anchored = opts.anchored == true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if spec[6] == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = m
		if not opts.anchored then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
	local hum
	if opts.humanoid then
		hum = Instance.new("Humanoid")
		hum.HipHeight = opts.hip or 2
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.MaxHealth = 1e9
		hum.Health = 1e9
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum.AutoJumpEnabled = false
		hum.Parent = m
		for _, st in ipairs({ Enum.HumanoidStateType.Dead, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.Seated }) do
			hum:SetStateEnabled(st, false)
		end
	end
	m.PrimaryPart = root
	m:SetAttribute("Creature", opts.creature)
	m:SetAttribute("Dangerous", opts.dangerous ~= false)
	CollectionService:AddTag(m, "Creature")
	return m, hum, root
end

function K.place(model, pos, lookAt)
	local cf = lookAt and CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z)) or CFrame.new(pos)
	model:PivotTo(cf)
	if not model.Parent then
		model.Parent = workspace
	end
	local root = model.PrimaryPart
	if root and not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
end

-- anchored creatures glide: step toward a point at speed (studs/s) for dt seconds
function K.glide(model, target, speed, dt, keepY)
	local pivot = model:GetPivot()
	local pos = pivot.Position
	local goal = Vector3.new(target.X, keepY or target.Y, target.Z)
	local delta = goal - pos
	local dist = delta.Magnitude
	if dist < 0.05 then
		return true
	end
	local step = math.min(dist, speed * dt)
	local newPos = pos + delta.Unit * step
	local flatDir = Vector3.new(delta.X, 0, delta.Z)
	if flatDir.Magnitude > 0.05 then
		model:PivotTo(CFrame.lookAt(newPos, newPos + flatDir))
	else
		model:PivotTo(CFrame.new(newPos) * (pivot - pivot.Position))
	end
	return step >= dist - 0.01
end

---------------------------------------------------------------- humanoid movement with pathfinding
function K.nav(rec, params)
	rec.path = PathfindingService:CreatePath(params or { AgentRadius = 2, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
	rec.navState = { t = 0, check = 0, stuck = 0 }
end

function K.go(rec, goal, repath, arrive)
	local n = rec.navState
	local pos = rec.hrp.Position
	if K.flatDist(pos, goal) < (arrive or 3) then
		rec.hum:MoveTo(pos)
		return true
	end
	if not n.goal or (n.goal - goal).Magnitude > 5 or os.clock() - n.t > (repath or 2) then
		n.goal, n.t, n.wps, n.i = goal, os.clock(), nil, 1
		local ok = pcall(function()
			rec.path:ComputeAsync(pos, goal)
		end)
		if ok and rec.path.Status == Enum.PathStatus.Success then
			n.wps = rec.path:GetWaypoints()
			n.i = math.min(2, #n.wps)
		end
	end
	if n.wps and n.i <= #n.wps then
		local wp = n.wps[n.i]
		if K.flatDist(pos, wp.Position) < 3 then
			n.i = n.i + 1
			wp = n.wps[n.i]
		end
		rec.hum:MoveTo(wp and wp.Position or goal)
	else
		rec.hum:MoveTo(goal)
	end
	if os.clock() - n.check > 1.2 then
		if n.last and (pos - n.last).Magnitude < 1 then
			n.stuck = n.stuck + 1
			n.goal = nil
			rec.hum:MoveTo(pos + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8)))
		else
			n.stuck = 0
		end
		n.last, n.check = pos, os.clock()
	end
	return false
end

---------------------------------------------------------------- catching
-- same side of the walls (never through a window)
function K.sameSide(pos, player)
	local hs = K.deps.HouseService
	return (hs.HouseAt(pos) or "") == (player:GetAttribute("House") or "")
end

function K.catch(rec, player)
	if not player or player:GetAttribute("Alive") ~= true then
		return false
	end
	return K.deps.LifeService.Catch(player, rec.model)
end

---------------------------------------------------------------- speech, sound
function K.speech(head)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Speech"
	bb.Size = UDim2.fromOffset(280, 56)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.MaxDistance = 80
	bb.Parent = head
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.SpecialElite
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(245, 238, 225)
	t.TextStrokeTransparency = 0.2
	t.Text = ""
	t.Parent = bb
	return t
end

function K.say(label, text, seconds)
	if not label then
		return
	end
	label.Text = text
	local token = (label:GetAttribute("Token") or 0) + 1
	label:SetAttribute("Token", token)
	task.delay(seconds or 3, function()
		if label.Parent and label:GetAttribute("Token") == token then
			label.Text = ""
		end
	end)
end

function K.sound(parent, key, looped, volume)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped or false
	s.Volume = volume or 0.8
	s.RollOffMaxDistance = 100
	s.Parent = parent
	return s
end

function K.fxAll(kind, a, b)
	K.deps.Remotes.Fx:FireAllClients(kind, a, b)
end

---------------------------------------------------------------- places
function K.spawns()
	local out = {}
	for _, n in ipairs(CollectionService:GetTagged("MonsterSpawn")) do
		table.insert(out, n.Position)
	end
	return out
end

function K.townNodes()
	local out = {}
	for _, n in ipairs(CollectionService:GetTagged("WanderNode")) do
		if Layout.inTown(n.Position.X, n.Position.Z, 0) then
			table.insert(out, n.Position)
		end
	end
	return out
end

function K.inTown(pos, pad)
	return Layout.inTown(pos.X, pos.Z, pad or 0)
end

-- run a creature's brain at 10 Hz until rec.dead; errors are reported, never fatal
function K.loop(rec, update)
	task.spawn(function()
		while not rec.dead do
			local ok, err = pcall(update, 0.1)
			if not ok then
				warn("[Stayville] " .. tostring(rec.model and rec.model.Name) .. " error: " .. tostring(err))
				task.wait(1)
			end
			task.wait(0.1)
		end
	end)
end

function K.remove(rec)
	if not rec or rec.dead then
		return
	end
	rec.dead = true
	if rec.model then
		rec.model:Destroy()
	end
	if rec.models then
		for _, m in ipairs(rec.models) do
			m:Destroy()
		end
	end
end

return K
