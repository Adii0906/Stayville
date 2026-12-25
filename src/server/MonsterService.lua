-- STAYVILLE: the Smiler. One monster, full state machine.
--
--   Wander ──sees someone outside──► Stare? ──► Chase ──close + clear line──► Catch
--     │                                          │ lost them
--     │                                          ▼
--     │                                        Search ──nothing──► Wander
--     │ every so often / saw someone in a window
--     ▼
--   ChooseHouse ─► Approach door ─► Knock ─► TryHandle ─ unlocked ─► opens it ─► Enter ─► Chase
--                                               │ locked
--                                               ├─► Peek through a window ─► back to a door
--                                               ├─► FakeLeave (walks off, waits, comes back fast)
--                                               └─► tries the other door
--   Dawn ─► Retreat to the trees ─► gone
--
-- A door opened by anyone while it is knocking = it walks straight in. While it stands in a
-- doorway nobody can shut that door. It sees through windows, not through walls or bushes.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local M = Config.Monster

local MonsterService = {}

local HouseService, LifeService, HideService, DataService, remotes, gameState
local mon = nil          -- the live monster record (nil during the day)
local houseCooldown = {} -- houseName -> os.clock() it may be visited again

local ANIMS = {
	idle = "rbxassetid://507766666",
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
}

---------------------------------------------------------------- helpers
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function flatDist(a, b)
	return (flat(a) - flat(b)).Magnitude
end

local function pick(list)
	return list[math.random(1, #list)]
end

local function night()
	return gameState:GetAttribute("Night") or 1
end

local function hrpOf(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

---------------------------------------------------------------- the body
local function makeFace(head, disguised)
	local old = head:FindFirstChild("face")
	if old then
		old:Destroy()
	end
	local prev = head:FindFirstChild("Grin")
	if prev then
		prev:Destroy()
	end
	if disguised then
		-- an ordinary, friendly face. Almost.
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Grin"
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(200, 200)
		gui.LightInfluence = 1
		gui.Parent = head
		for _, x in ipairs({ 0.36, 0.64 }) do
			local eye = Instance.new("Frame")
			eye.AnchorPoint = Vector2.new(0.5, 0.5)
			eye.Position = UDim2.fromScale(x, 0.4)
			eye.Size = UDim2.fromScale(0.07, 0.09)
			eye.BackgroundColor3 = Color3.fromRGB(20, 16, 14)
			eye.BorderSizePixel = 0
			eye.Parent = gui
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = eye
		end
		local mouth = Instance.new("Frame")
		mouth.AnchorPoint = Vector2.new(0.5, 0.5)
		mouth.Position = UDim2.fromScale(0.5, 0.66)
		mouth.Size = UDim2.fromScale(0.3, 0.035)
		mouth.BackgroundColor3 = Color3.fromRGB(90, 40, 40)
		mouth.BorderSizePixel = 0
		mouth.Parent = gui
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Grin"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(200, 200)
	gui.LightInfluence = 0.6
	gui.Parent = head
	local function blob(name, pos, size, color, round)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = pos
		f.Size = size
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round or 0.5, 0)
		c.Parent = f
		return f
	end
	-- wide, unblinking eyes
	for _, x in ipairs({ 0.33, 0.67 }) do
		local eye = blob("Eye", UDim2.fromScale(x, 0.36), UDim2.fromScale(0.17, 0.19), Color3.fromRGB(12, 10, 10))
		local shine = blob("Shine", UDim2.fromScale(0.62, 0.32), UDim2.fromScale(0.22, 0.22), Color3.fromRGB(240, 240, 240))
		shine.Parent = eye
	end
	-- the grin: far too wide, far too many teeth
	local mouth = blob("Mouth", UDim2.fromScale(0.5, 0.7), UDim2.fromScale(0.84, 0.22), Color3.fromRGB(25, 8, 10), 0.45)
	for i = 0, 9 do
		local tooth = Instance.new("Frame")
		tooth.BorderSizePixel = 0
		tooth.BackgroundColor3 = Color3.fromRGB(236, 230, 210)
		tooth.AnchorPoint = Vector2.new(0.5, 0)
		tooth.Position = UDim2.fromScale(0.08 + i * 0.093, 0.08)
		tooth.Size = UDim2.fromScale(0.075, 0.42)
		tooth.Parent = mouth
	end
end

local function makeSpeech(head)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Speech"
	bb.Size = UDim2.fromOffset(300, 64)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Parent = head
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.SpecialElite
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(245, 238, 225)
	t.TextStrokeTransparency = 0.2
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.Text = ""
	t.Parent = bb
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
	limit.Parent = t
	return t
end

local function fallbackRig()
	-- used only if the avatar service is unavailable (rare). Plain welded body, no animation.
	local model = Instance.new("Model")
	local function p(name, size, offset, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.CFrame = CFrame.new(offset)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end
	local suit = Color3.fromRGB(34, 34, 40)
	local hrp = p("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 4.5, 0), suit)
	hrp.Transparency = 1
	local torso = p("UpperTorso", Vector3.new(2.2, 2.6, 1.1), Vector3.new(0, 4.8, 0), suit)
	local head = p("Head", Vector3.new(1.6, 1.8, 1.4), Vector3.new(0, 7, 0), Color3.fromRGB(226, 220, 208))
	local legs = p("Legs", Vector3.new(2, 3.4, 1), Vector3.new(0, 1.9, 0), suit)
	for _, part in ipairs({ torso, head, legs }) do
		local w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = part
		w.Parent = part
		part.CanCollide = (part == legs)
	end
	local hum = Instance.new("Humanoid")
	hum.HipHeight = 0.1
	hum.Parent = model
	model.PrimaryPart = hrp
	return model
end

local function customSmilerRig()
	local asset = ServerStorage:FindFirstChild("Stayville_Verity_Smiler", true)
	local inner = asset and asset:FindFirstChild("VerityMonster", true)
	if not (inner and inner:IsA("Model")) then
		return nil
	end
	local model = inner:Clone()
	model.Name = "Monster"
	model:ScaleTo(model:GetScale() * 0.82)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	local head = model:FindFirstChild("Head")
	if not hum or not hrp then
		model:Destroy()
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = d.Name == "LowerTorso" or d.Name:match("Leg")
			d.Massless = d.Name ~= "LowerTorso"
		end
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.AutoJumpEnabled = false
	hum.WalkSpeed = M.WANDER_SPEED
	model.PrimaryPart = hrp
	model:SetAttribute("IsMonster", true)
	model:SetAttribute("Creature", "Smiler")
	model:SetAttribute("Dangerous", true)
	return model, hum, hrp, head
end

local function buildRig(disguised)
	if not disguised then
		local customModel, customHum, customHrp, customHead = customSmilerRig()
		if customModel then
			return customModel, customHum, customHrp, customHead
		end
	end
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale = 1.22
	desc.WidthScale = 0.82
	desc.DepthScale = 0.85
	desc.HeadScale = 1.05
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local pale = Color3.fromRGB(226, 220, 208)
	local suit = Color3.fromRGB(34, 34, 40)
	local shirt = disguised and Color3.fromRGB(96, 116, 140) or suit
	local pants = disguised and Color3.fromRGB(70, 64, 60) or suit
	desc.HeadColor = disguised and Color3.fromRGB(214, 190, 170) or pale
	desc.TorsoColor = shirt
	desc.LeftArmColor = shirt
	desc.RightArmColor = shirt
	desc.LeftLegColor = pants
	desc.RightLegColor = pants
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[Stayville] avatar rig failed, using fallback monster body: " .. tostring(model))
		model = fallbackRig()
	end
	model.Name = "Monster"
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")

	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.AutoJumpEnabled = false
	hum.WalkSpeed = M.WANDER_SPEED
	for _, st in ipairs({ Enum.HumanoidStateType.Dead, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.Swimming, Enum.HumanoidStateType.Seated }) do
		hum:SetStateEnabled(st, false)
	end

	-- a red tie on the dark suit
	local upper = model:FindFirstChild("UpperTorso")
	if upper then
		local tie = Instance.new("Part")
		tie.Name = "Tie"
		tie.Size = Vector3.new(0.35, 1.3, 0.1)
		tie.Color = Color3.fromRGB(130, 20, 25)
		tie.Material = Enum.Material.Fabric
		tie.CanCollide = false
		tie.Massless = true
		tie.CFrame = upper.CFrame * CFrame.new(0, 0.1, -upper.Size.Z / 2 - 0.05)
		local w = Instance.new("WeldConstraint")
		w.Part0 = upper
		w.Part1 = tie
		w.Parent = tie
		tie.Parent = model
	end
	if head then
		makeFace(head, disguised)
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 240, 220)
		glow.Range = 9
		glow.Brightness = 0.6
		glow.Shadows = false
		glow.Parent = head
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = true
		end
	end
	model:SetAttribute("IsMonster", true)
	model:SetAttribute("Creature", "Smiler")
	model:SetAttribute("Dangerous", not disguised)
	CollectionService:AddTag(model, "Monster")
	CollectionService:AddTag(model, "Creature")
	if disguised then
		hum.DisplayName = "Stranger"
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 40
		local tie = model:FindFirstChild("Tie")
		if tie then
			tie.Transparency = 1
		end
		local glow = head and head:FindFirstChildOfClass("PointLight")
		if glow then
			glow.Enabled = false
		end
	end
	return model, hum, hrp, head
end

---------------------------------------------------------------- record
local function newMonster(disguised)
	local model, hum, hrp, head = buildRig(disguised)
	local rec = {
		model = model, hum = hum, hrp = hrp, head = head or hrp,
		state = "Idle", data = {}, stateStart = os.clock(),
		target = nil, lastSeenPos = nil, lastSeenTime = 0,
		nav = { goal = nil, waypoints = nil, index = 0, lastCompute = 0, lastPos = nil, lastCheck = 0, stuck = 0, nudgeUntil = 0 },
		path = PathfindingService:CreatePath({
			AgentRadius = 2, AgentHeight = 7, AgentCanJump = false, AgentCanClimb = false,
			WaypointSpacing = 5, Costs = { Water = 30 },
		}),
		speech = head and makeSpeech(head) or nil,
		speechToken = 0,
		lastWanderLine = 0,
		lastStare = {},
		tracks = {},
		alive = true,
		disguised = disguised or false,
	}
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	for key, id in pairs(ANIMS) do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Movement
			rec.tracks[key] = track
		end
	end
	-- footsteps (optional sound)
	if Config.SOUNDS.Footstep ~= "" then
		local s = Instance.new("Sound")
		s.Name = "Steps"
		s.SoundId = Config.SOUNDS.Footstep
		s.Looped = true
		s.Volume = 0.7
		s.RollOffMaxDistance = 70
		s.Parent = hrp
		rec.steps = s
	end
	return rec
end

local function say(text, duration)
	if not mon or not mon.speech then
		return
	end
	mon.speechToken = mon.speechToken + 1
	local token = mon.speechToken
	mon.speech.Text = text
	task.delay(duration or 3, function()
		if mon and mon.speechToken == token and mon.speech then
			mon.speech.Text = ""
		end
	end)
end

local currentAnim
local function animate()
	local v = mon.hrp.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local want = "idle"
	if speed > 1 then
		want = (mon.hum.WalkSpeed >= 14) and "run" or "walk"
	end
	if want ~= currentAnim then
		for key, tr in pairs(mon.tracks) do
			if key == want then
				tr:Play(0.25)
			elseif tr.IsPlaying then
				tr:Stop(0.25)
			end
		end
		currentAnim = want
	end
	local tr = mon.tracks[want]
	if tr then
		if want == "walk" then
			tr:AdjustSpeed(math.clamp(speed / 10, 0.5, 1.5))
		elseif want == "run" then
			tr:AdjustSpeed(math.clamp(speed / 17, 0.7, 1.5))
		end
	end
	if mon.steps then
		if speed > 1 and not mon.steps.IsPlaying then
			mon.steps:Play()
		elseif speed <= 1 and mon.steps.IsPlaying then
			mon.steps:Stop()
		end
	end
end

local function setSpeed(base)
	mon.hum.WalkSpeed = base + (night() - 1) * M.SPEED_PER_NIGHT
end

local function stop()
	mon.hum:MoveTo(mon.hrp.Position)
end

local function face(pos)
	local p = mon.hrp.Position
	local look = Vector3.new(pos.X, p.Y, pos.Z)
	if (look - p).Magnitude > 0.1 then
		mon.hrp.CFrame = CFrame.lookAt(p, look)
	end
end

---------------------------------------------------------------- movement
local function computePath(goal)
	local nav = mon.nav
	nav.lastCompute = os.clock()
	nav.goal = goal
	nav.waypoints = nil
	local ok = pcall(function()
		mon.path:ComputeAsync(mon.hrp.Position, goal)
	end)
	if ok and mon and mon.path.Status == Enum.PathStatus.Success then
		nav.waypoints = mon.path:GetWaypoints()
		nav.index = math.min(2, #nav.waypoints)
	end
end

local function resetNav()
	mon.nav.goal = nil
	mon.nav.waypoints = nil
	mon.nav.stuck = 0
end

-- Move toward goal. Returns true once within arriveDist.
local function navigate(goal, repathEvery, arriveDist)
	local nav = mon.nav
	arriveDist = arriveDist or 3.5
	local pos = mon.hrp.Position
	if flatDist(pos, goal) <= arriveDist then
		stop()
		return true
	end
	if os.clock() < nav.nudgeUntil then
		return false
	end
	if not nav.goal or (nav.goal - goal).Magnitude > 4 or os.clock() - nav.lastCompute > (repathEvery or 3) then
		computePath(goal)
		if not mon then
			return false
		end
	end
	local wps = nav.waypoints
	if wps and nav.index <= #wps then
		local wp = wps[nav.index]
		if flatDist(pos, wp.Position) < 3 then
			nav.index = nav.index + 1
			wp = wps[nav.index]
		end
		mon.hum:MoveTo(wp and wp.Position or goal)
	else
		mon.hum:MoveTo(goal)
	end
	-- stuck detection: barely moved for 1.2 s -> sidestep and repath
	if os.clock() - nav.lastCheck > 1.2 then
		if nav.lastPos and (pos - nav.lastPos).Magnitude < 1.2 and mon.hum.WalkSpeed > 0 then
			nav.stuck = nav.stuck + 1
			nav.goal = nil
			local side = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
			mon.hum:MoveTo(pos + side)
			nav.nudgeUntil = os.clock() + 0.6
		else
			nav.stuck = 0
		end
		nav.lastPos = pos
		nav.lastCheck = os.clock()
	end
	return false
end

-- Straight-line move (used when the target is in plain sight, and through doorways)
local function moveDirect(goal)
	mon.hum:MoveTo(goal)
end

---------------------------------------------------------------- senses
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function refreshRayFilter()
	local list = { mon.model }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function eye()
	return mon.head.Position
end

-- clear line from the monster's eyes to a point (windows don't block; walls, doors, bushes do)
local function clearLine(toPos)
	local from = eye()
	local dir = toPos - from
	local hit = workspace:Raycast(from, dir, rayParams)
	return hit == nil
end

local function canSee(player)
	local hrp = hrpOf(player)
	if not hrp then
		return false
	end
	local from = eye()
	local to = hrp.Position + Vector3.new(0, 1, 0)
	local offset = to - from
	local dist = offset.Magnitude
	if dist > M.SIGHT_RANGE then
		return false
	end
	local forward = mon.hrp.CFrame.LookVector
	local inFov = forward:Dot(offset.Unit) >= math.cos(math.rad(M.SIGHT_FOV / 2))
	local heard = dist <= M.HEAR_RANGE
	if player:GetAttribute("Sprinting") and dist <= M.SPRINT_HEAR_RANGE and player:GetAttribute("House") == "" then
		heard = true
	end
	if dist <= M.HEAR_RANGE * 0.6 then
		return true -- right next to it: it knows
	end
	if not inFov and not heard then
		return false
	end
	if clearLine(to) or clearLine(hrp.Position + Vector3.new(0, 2.5, 0)) then
		return true
	end
	-- heard but not seen: only counts for sprinting outdoors
	return heard and player:GetAttribute("Sprinting") == true and player:GetAttribute("House") == ""
end

local function monsterHouse()
	return HouseService.HouseAt(mon.hrp.Position)
end

-- nearest player the monster can perceive right now
local function perceive()
	refreshRayFilter()
	local best, bestD
	local mine = monsterHouse()
	for _, p in ipairs(LifeService.AliveList()) do
		local h = p:GetAttribute("House")
		local ignored = h ~= "" and h ~= mine and (houseCooldown[h] or 0) > os.clock()
		if mon.disguised or (HideService and HideService.IsHidden(p)) then
			ignored = true
		end
		if not ignored and canSee(p) then
			local d = (hrpOf(p).Position - mon.hrp.Position).Magnitude
			if not bestD or d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best, bestD
end

---------------------------------------------------------------- state machine
local States = {}
local setState

setState = function(name, data)
	mon.state = name
	mon.data = data or {}
	mon.stateStart = os.clock()
	mon.model:SetAttribute("State", name)
	resetNav()
	if States[name] and States[name].enter then
		States[name].enter(mon.data)
	end
end

local function elapsed()
	return os.clock() - mon.stateStart
end

local function nearestDoor(house, fromPos)
	local best, bestD
	-- charmed doors are passed by (unless every door is charmed)
	for _, rec in ipairs(house.doors) do
		if not rec.panel:GetAttribute("Charmed") then
			local d = (rec.outside.Position - fromPos).Magnitude
			if not bestD or d < bestD then
				best, bestD = rec, d
			end
		end
	end
	if best then
		return best
	end
	for _, rec in ipairs(house.doors) do
		local d = (rec.outside.Position - fromPos).Magnitude
		if not bestD or d < bestD then
			best, bestD = rec, d
		end
	end
	return best
end

local function otherDoor(house, door)
	for _, rec in ipairs(house.doors) do
		if rec ~= door then
			return rec
		end
	end
	return door
end

-- someone has been seen: decide between chasing and going to their house
local function react(player, dist)
	local theirHouse = player:GetAttribute("House")
	if theirHouse ~= "" and theirHouse ~= monsterHouse() then
		if (houseCooldown[theirHouse] or 0) > os.clock() then
			return false -- it promised to come back later; it ignores that house for now
		end
		local h = HouseService.GetHouse(theirHouse)
		if h then
			say("I see you in there.", 2.5)
			setState("Approach", { house = h, door = nearestDoor(h, mon.hrp.Position), reason = "saw" })
			return
		end
	end
	mon.target = player
	mon.lastSeenPos = hrpOf(player).Position
	mon.lastSeenTime = os.clock()
	local last = mon.lastStare[player] or 0
	if dist > 45 and theirHouse == "" and os.clock() - last > 40 and math.random() < 0.35 then
		mon.lastStare[player] = os.clock()
		setState("Stare", { target = player })
	else
		say(pick(Config.CHASE_LINES), 2)
		setState("Chase", { target = player })
	end
end

---- Wander
States.Wander = {
	enter = function(d)
		d.houseTimer = os.clock() + math.random(14, 26) - night() * 2
		d.goal = nil
		d.pauseUntil = 0
	end,
	update = function(d)
		setSpeed(M.WANDER_SPEED)
		local seen, dist = perceive()
		if seen then
			return react(seen, dist)
		end
		-- head for a house now and then, sooner if everyone is indoors
		if os.clock() > d.houseTimer then
			local anyoneOutside = false
			for _, p in ipairs(LifeService.AliveList()) do
				if p:GetAttribute("House") == "" then
					anyoneOutside = true
				end
			end
			if not anyoneOutside or math.random() < 0.3 then
				return setState("ChooseHouse")
			end
			d.houseTimer = os.clock() + 10
		end
		if os.clock() < d.pauseUntil then
			return
		end
		if not d.goal then
			local nodes = CollectionService:GetTagged("WanderNode")
			local alive = LifeService.AliveList()
			-- drift toward a random survivor who is outside (it is hunting, not strolling)
			local outside = {}
			for _, p in ipairs(alive) do
				if p:GetAttribute("House") == "" and not (HideService and HideService.IsHidden(p)) then
					for _ = 0, math.min(p:GetAttribute("Marked") or 0, 3) do
						table.insert(outside, p)
					end
				end
			end
			if #outside > 0 and math.random() < 0.6 then
				local tp = hrpOf(pick(outside)).Position
				local best, bestD
				for _, n in ipairs(nodes) do
					local dd = (n.Position - tp).Magnitude
					if not bestD or dd < bestD then
						best, bestD = n, dd
					end
				end
				d.goal = best and best.Position or tp
			elseif #nodes > 0 then
				d.goal = pick(nodes).Position
			else
				d.goal = Vector3.new(math.random(-80, 80), 0, math.random(-80, 80))
			end
		end
		if navigate(d.goal, 4) or mon.nav.stuck > 4 then
			d.goal = nil
			d.pauseUntil = os.clock() + math.random(10, 30) / 10
			if os.clock() - mon.lastWanderLine > 18 and math.random() < 0.4 then
				mon.lastWanderLine = os.clock()
				say(pick(Config.WANDER_LINES), 3)
			end
		end
	end,
}

---- Stare: stops dead and watches you. Then it runs.
States.Stare = {
	enter = function(d)
		stop()
		d.length = math.random(18, 30) / 10
		say("...", d.length)
	end,
	update = function(d)
		local hrp = hrpOf(d.target)
		if not hrp or not LifeService.IsAlive(d.target) then
			return setState("Wander")
		end
		face(hrp.Position)
		stop()
		if elapsed() > d.length then
			mon.target = d.target
			mon.lastSeenPos = hrp.Position
			mon.lastSeenTime = os.clock()
			say(pick(Config.CHASE_LINES), 2)
			return setState("Chase", { target = d.target })
		end
	end,
}

---- Chase
States.Chase = {
	enter = function(d)
		d.lastRetarget = 0
	end,
	update = function(d)
		setSpeed(M.CHASE_SPEED)
		local target = d.target
		local hrp = hrpOf(target)
		if not hrp or not LifeService.IsAlive(target) then
			return setState("Wander")
		end
		if HideService and HideService.IsHidden(target) then
			local spot = HideService.SpotOf(target)
			if os.clock() - mon.lastSeenTime < 1.6 and spot then
				-- it watched you climb in
				return setState("CheckHide", { target = target, spot = spot })
			end
			say("Where did you go?", 2.5)
			return setState("Search", { spot = mon.lastSeenPos or hrp.Position })
		end
		refreshRayFilter()
		local visible = canSee(target)
		local pos = hrp.Position
		if visible then
			mon.lastSeenPos = pos
			mon.lastSeenTime = os.clock()
		end
		-- they got into a house: go to the door they used
		local theirHouse = target:GetAttribute("House")
		if theirHouse ~= "" and theirHouse ~= d.house and theirHouse ~= monsterHouse() then
			local h = HouseService.GetHouse(theirHouse)
			if h then
				say("I SAW you go in there.", 2.5)
				return setState("Approach", { house = h, door = nearestDoor(h, mon.lastSeenPos or mon.hrp.Position), reason = "chase" })
			end
		end
		-- switch to someone much closer if they're in view
		if os.clock() - d.lastRetarget > 1 then
			d.lastRetarget = os.clock()
			local other, od = perceive()
			if other and other ~= target and od < (pos - mon.hrp.Position).Magnitude * 0.6 then
				d.target = other
				return
			end
		end
		local dist = (pos - mon.hrp.Position).Magnitude
		-- catch only when both are on the same side of the walls (never through a window)
		if dist <= M.CATCH_RANGE and clearLine(pos) and (monsterHouse() or "") == theirHouse then
			return setState("Catch", { target = target })
		end
		if visible and dist < 30 then
			mon.nav.goal = nil
			moveDirect(pos)
		elseif os.clock() - mon.lastSeenTime < M.LOSE_TIME then
			-- keep going to where they were (it "remembers" for a few seconds, then predicts a bit)
			navigate(visible and pos or mon.lastSeenPos, 0.5, 2)
		else
			say("Where did you go?", 2.5)
			return setState("Search", { spot = mon.lastSeenPos })
		end
	end,
}

---- Search
States.Search = {
	enter = function(d)
		d.phase = "goto"
		d.points = {}
		for _ = 1, 3 do
			table.insert(d.points, d.spot + Vector3.new(math.random(-18, 18), 0, math.random(-18, 18)))
		end
		d.i = 1
	end,
	update = function(d)
		setSpeed(M.SEARCH_SPEED)
		local seen, dist = perceive()
		if seen then
			return react(seen, dist)
		end
		if d.phase == "goto" then
			if navigate(d.spot, 2) or elapsed() > 10 then
				d.phase = "look"
				d.lookStart = os.clock()
				if math.random() < 0.5 then
					say("I know you're close...", 3)
				end
			end
		else
			local p = d.points[d.i]
			if p and (navigate(p, 3, 4) or mon.nav.stuck > 3) then
				d.i = d.i + 1
			end
			if os.clock() - d.lookStart > M.SEARCH_TIME or not p then
				return setState("Wander")
			end
		end
	end,
}

---- ChooseHouse
States.ChooseHouse = {
	update = function()
		local houses = HouseService.GetHouses()
		local weighted = {}
		local all = {}
		for name, h in pairs(houses) do
			table.insert(all, h)
			if (houseCooldown[name] or 0) < os.clock() then
				local n = 0
				for _, occ in ipairs(HouseService.Occupants(name)) do
					n = n + 1 + (occ:GetAttribute("Marked") or 0)
				end
				for _ = 1, n * 3 do
					table.insert(weighted, h)
				end
			end
		end
		local h
		if #weighted > 0 then
			h = pick(weighted)
		elseif #all > 0 then
			h = pick(all)
		end
		if not h then
			return setState("Wander")
		end
		mon.visit = { house = h.name, attempts = 0 }
		setState("Approach", { house = h, door = nearestDoor(h, mon.hrp.Position), reason = "visit" })
	end,
}

---- Approach a door
States.Approach = {
	enter = function(d)
		if not mon.visit or mon.visit.house ~= d.house.name then
			mon.visit = { house = d.house.name, attempts = 0 }
		end
	end,
	update = function(d)
		setSpeed(d.reason == "chase" and M.CHASE_SPEED or (d.reason == "return" and M.SEARCH_SPEED or M.WANDER_SPEED + 2))
		-- an easier meal walking around outside?
		if d.reason ~= "chase" then
			local seen, dist = perceive()
			if seen and seen:GetAttribute("House") == "" then
				return react(seen, dist)
			end
		end
		local door = d.door
		if door.panel:GetAttribute("Charmed") then
			local alt = nearestDoor(d.house, mon.hrp.Position)
			if alt and not alt.panel:GetAttribute("Charmed") then
				d.door = alt
				door = alt
			else
				say("...not this house.", 2.5)
				houseCooldown[d.house.name] = os.clock() + 60
				return setState("Wander")
			end
		end
		if navigate(door.outside.Position, 2, 2.5) then
			face(door.panel.Position)
			if door.open then
				return setState("Enter", { house = d.house, door = door })
			end
			return setState("Knock", { house = d.house, door = door })
		end
		-- door opened while it was on its way: run for it
		if door.open and (door.outside.Position - mon.hrp.Position).Magnitude < 25 then
			setSpeed(M.CHASE_SPEED)
		end
		if elapsed() > 30 or mon.nav.stuck > 5 then
			return setState("Wander")
		end
	end,
}

---- Knock
States.Knock = {
	enter = function(d)
		stop()
		d.length = math.random(M.KNOCK_MIN, M.KNOCK_MAX) - (night() - 1)
		d.nextKnock = 0
		d.count = 0
		d.emptySince = nil
	end,
	update = function(d)
		local door = d.door
		face(door.panel.Position)
		stop()
		if door.open then
			say("Thank you.", 2)
			return setState("Enter", { house = d.house, door = door })
		end
		-- something tastier right behind it?
		local seen, dist = perceive()
		if seen and seen:GetAttribute("House") == "" and dist < 40 then
			return react(seen, dist)
		end
		if os.clock() >= d.nextKnock then
			d.count = d.count + 1
			d.nextKnock = os.clock() + M.KNOCK_INTERVAL + math.random() * 0.8
			HouseService.Knock(door)
			if d.count % 2 == 1 then
				say(pick(mon.disguised and Config.DISGUISE_LINES or Config.KNOCK_LINES), M.KNOCK_INTERVAL * 1.6)
			end
		end
		if #HouseService.Occupants(d.house.name) == 0 then
			d.emptySince = d.emptySince or os.clock()
			if os.clock() - d.emptySince > 4 then
				return setState("TryHandle", { house = d.house, door = door })
			end
		end
		if elapsed() > d.length then
			if mon.disguised then
				say("Oh well. Maybe later.", 2.5)
				return setState("Stranger")
			end
			return setState("TryHandle", { house = d.house, door = door })
		end
	end,
}

---- TryHandle: the moment of truth
States.TryHandle = {
	enter = function(d)
		d.step = 0
		d.t = os.clock()
	end,
	update = function(d)
		if mon.disguised then
			return setState("Stranger")
		end
		local door = d.door
		face(door.panel.Position)
		stop()
		if door.open then
			return setState("Enter", { house = d.house, door = door })
		end
		if not door.locked then
			HouseService.SetOpen(door, true, "monster")
			say("Oh. It was open.", 2.5)
			return setState("Enter", { house = d.house, door = door })
		end
		if d.step < 2 then
			if os.clock() >= d.t then
				HouseService.Rattle(door)
				d.step = d.step + 1
				d.t = os.clock() + 0.9
			end
			return
		end
		mon.visit = mon.visit or { house = d.house.name, attempts = 0 }
		mon.visit.attempts = mon.visit.attempts + 1
		local occupied = #HouseService.Occupants(d.house.name) > 0
		if mon.visit.attempts >= 3 or not occupied then
			houseCooldown[d.house.name] = os.clock() + 35 - night() * 4
			mon.visit = nil
			say(occupied and "I'll be back for you." or "Hm.", 2.5)
			return setState("Wander")
		end
		local r = math.random()
		if r < M.PEEK_CHANCE and #d.house.peeks > 0 then
			return setState("Peek", { house = d.house })
		elseif r < M.PEEK_CHANCE + M.FAKE_LEAVE_CHANCE then
			return setState("FakeLeave", { house = d.house })
		elseif r < M.PEEK_CHANCE + M.FAKE_LEAVE_CHANCE + M.BACK_DOOR_CHANCE then
			say("Maybe the other door...", 2.5)
			return setState("Approach", { house = d.house, door = otherDoor(d.house, door), reason = "return" })
		end
		return setState("Knock", { house = d.house, door = door })
	end,
}

---- Peek: face pressed to a window
States.Peek = {
	enter = function(d)
		-- the window nearest to someone inside, if possible
		local occ = HouseService.Occupants(d.house.name)
		local target = occ[1] and hrpOf(occ[1])
		local best, bestD
		for _, pp in ipairs(d.house.peeks) do
			local dd = target and (pp.Position - target.Position).Magnitude or math.random()
			if not bestD or dd < bestD then
				best, bestD = pp, dd
			end
		end
		d.point = best
		d.arrived = nil
	end,
	update = function(d)
		setSpeed(M.SEARCH_SPEED)
		if not d.point then
			return setState("Knock", { house = d.house, door = nearestDoor(d.house, mon.hrp.Position) })
		end
		if not d.arrived then
			if navigate(d.point.Position, 2, 2) then
				d.arrived = os.clock()
				say("I can see you.", 3)
			elseif elapsed() > 20 or mon.nav.stuck > 4 then
				return setState("Approach", { house = d.house, door = nearestDoor(d.house, mon.hrp.Position), reason = "return" })
			end
			return
		end
		stop()
		face(d.house.center)
		if os.clock() - d.arrived > 6 then
			return setState("Approach", { house = d.house, door = nearestDoor(d.house, mon.hrp.Position), reason = "return" })
		end
	end,
}

---- FakeLeave: walks away, waits in the dark, comes back fast
States.FakeLeave = {
	enter = function(d)
		local away = flat(mon.hrp.Position - d.house.center)
		if away.Magnitude < 1 then
			away = Vector3.new(1, 0, 0)
		end
		d.spot = mon.hrp.Position + away.Unit * 45
		d.waiting = nil
		say("Fine. I'll go.", 2.5)
	end,
	update = function(d)
		setSpeed(M.WANDER_SPEED)
		-- anyone stepping outside now is in big trouble
		local seen, dist = perceive()
		if seen and seen:GetAttribute("House") == "" then
			say("There you are.", 2)
			return react(seen, dist)
		end
		if not d.waiting then
			if navigate(d.spot, 3, 4) or elapsed() > 12 or mon.nav.stuck > 3 then
				d.waiting = os.clock()
				d.length = math.random(6, 11)
			end
			return
		end
		stop()
		face(d.house.center)
		if os.clock() - d.waiting > d.length then
			local door = pick(d.house.doors)
			return setState("Approach", { house = d.house, door = door, reason = "return" })
		end
	end,
}

---- Enter: through the open door, then hunt whoever is inside
States.Enter = {
	enter = function(d)
		d.step = "outside"
	end,
	update = function(d)
		setSpeed(M.CHASE_SPEED)
		local door = d.door
		if d.step == "outside" then
			if navigate(door.outside.Position, 1, 2.5) or elapsed() > 6 then
				d.step = "through"
				d.t = os.clock()
			end
			return
		end
		if d.step == "through" then
			moveDirect(door.inside.Position)
			if flatDist(mon.hrp.Position, door.inside.Position) < 2.5 or os.clock() - d.t > 3 then
				d.step = "inside"
			end
			return
		end
		if mon.disguised then
			say("Thank you. I'll just wait here, if that's all right.", 3.5)
			return setState("Guest", { house = d.house })
		end
		-- inside: nearest occupant (hidden ones are safe unless it saw them)
		local best, bestD
		for _, p in ipairs(HouseService.Occupants(d.house.name)) do
			local dd = HideService and HideService.IsHidden(p) and math.huge or (hrpOf(p).Position - mon.hrp.Position).Magnitude
			if not bestD or dd < bestD then
				best, bestD = p, dd
			end
		end
		if best and bestD < math.huge then
			mon.target = best
			mon.lastSeenPos = hrpOf(best).Position
			mon.lastSeenTime = os.clock()
			say("Found you.", 2)
			return setState("Chase", { target = best, house = d.house.name })
		end
		-- they slipped out: hunt around the house
		return setState("Search", { spot = d.house.center })
	end,
}

---- Stranger: (dusk) it looks like a lost traveller and only wants to talk
States.Stranger = {
	enter = function(d)
		d.nextLine = os.clock() + 2
	end,
	update = function(d)
		setSpeed(M.WANDER_SPEED)
		-- find someone to talk to
		local best, bestD
		for _, p in ipairs(LifeService.AliveList()) do
			local dd = (hrpOf(p).Position - mon.hrp.Position).Magnitude
			if dd < 160 and (not bestD or dd < bestD) then
				best, bestD = p, dd
			end
		end
		if not best then
			d.goal = d.goal or pick(CollectionService:GetTagged("WanderNode")).Position
			if navigate(d.goal, 4) then
				d.goal = nil
			end
			return
		end
		local house = best:GetAttribute("House")
		if house ~= "" then
			-- they went inside: knock, politely
			local h = HouseService.GetHouse(house)
			if h and (houseCooldown[house] or 0) < os.clock() then
				houseCooldown[house] = os.clock() + 40
				return setState("Approach", { house = h, door = nearestDoor(h, mon.hrp.Position), reason = "visit" })
			end
		end
		local tp = hrpOf(best).Position
		if bestD > 9 then
			navigate(tp, 1, 7)
		else
			stop()
			face(tp)
			if os.clock() > d.nextLine then
				d.nextLine = os.clock() + math.random(5, 8)
				say(pick(Config.DISGUISE_LINES), 3.5)
			end
		end
	end,
}

---- Guest: someone let it in. It waits, smiling, for the dark.
States.Guest = {
	update = function(d)
		stop()
		local occ = HouseService.Occupants(d.house.name)
		if occ[1] then
			face(hrpOf(occ[1]).Position)
		end
		if math.random() < 0.01 then
			say(pick({ "Nice and cosy.", "Not long now.", "Don't mind me." }), 2.5)
		end
	end,
}

---- CheckHide: it saw where you went
States.CheckHide = {
	enter = function(d)
		d.arrived = nil
	end,
	update = function(d)
		setSpeed(M.SEARCH_SPEED)
		local spot = d.spot
		if not spot or not spot.Parent then
			return setState("Wander")
		end
		local front = HideService.ExitCFrame(spot).Position
		if not d.arrived then
			if navigate(front, 1, 2.5) or elapsed() > 12 then
				d.arrived = os.clock()
				say("I know you're in there.", 3)
			end
			return
		end
		stop()
		face(spot.Position)
		if os.clock() - d.arrived > 2.6 then
			local stillThere = HideService.SpotOf(d.target) == spot
			local chance = 0.45 + 0.1 * night()
			if stillThere and math.random() < chance then
				HideService.Leave(d.target)
				return setState("Catch", { target = d.target })
			end
			say(stillThere and "...Hm. Must have been the wind." or "Hm.", 2.5)
			houseCooldown[HouseService.HouseAt(spot.Position) or ""] = os.clock() + 25
			return setState("Wander")
		end
	end,
}

---- Catch
States.Catch = {
	enter = function(d)
		stop()
		local hrp = hrpOf(d.target)
		if hrp then
			face(hrp.Position)
		end
		LifeService.Catch(d.target, mon.model)
		say("Got you.", 2.5)
	end,
	update = function()
		stop()
		if elapsed() > M.CATCH_PAUSE then
			return setState("Wander")
		end
	end,
}

---- Retreat at dawn
States.Retreat = {
	enter = function(d)
		local best, bestD
		for _, n in ipairs(CollectionService:GetTagged("MonsterSpawn")) do
			local dd = (n.Position - mon.hrp.Position).Magnitude
			if not bestD or dd < bestD then
				best, bestD = n, dd
			end
		end
		d.goal = best and best.Position or (mon.hrp.Position + Vector3.new(0, 0, 200))
		say("See you tonight.", 3)
	end,
	update = function(d)
		setSpeed(M.SEARCH_SPEED)
		if navigate(d.goal, 4, 4) or elapsed() > 25 then
			MonsterService.Despawn()
		end
	end,
}

---------------------------------------------------------------- lifecycle
local function brain(rec)
	while mon == rec and rec.alive do
		local ok, err = pcall(function()
			local st = States[mon.state]
			if st and st.update then
				st.update(mon.data)
			end
			if mon then
				animate()
			end
		end)
		if not ok then
			warn("[Stayville] monster brain error in state " .. tostring(rec.state) .. ": " .. tostring(err))
			if mon == rec then
				setState("Wander")
			end
		end
		task.wait(0.1)
	end
end

function MonsterService.Spawn()
	if mon then
		MonsterService.Despawn()
	end
	local rec = newMonster()
	mon = rec
	-- come out of the trees far from everyone
	local spawns = CollectionService:GetTagged("MonsterSpawn")
	local choice
	local alive = LifeService.AliveList()
	local shuffled = {}
	for _, s in ipairs(spawns) do
		table.insert(shuffled, s)
	end
	for i = #shuffled, 2, -1 do
		local j = math.random(1, i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end
	for _, s in ipairs(shuffled) do
		local ok = true
		for _, p in ipairs(alive) do
			if (hrpOf(p).Position - s.Position).Magnitude < 90 then
				ok = false
			end
		end
		if ok then
			choice = s
			break
		end
	end
	choice = choice or shuffled[1]
	local pos = choice and choice.Position or Vector3.new(0, 4, 230)
	rec.model:PivotTo(CFrame.lookAt(pos + Vector3.new(0, 4, 0), Vector3.new(0, pos.Y + 4, 0)))
	rec.model.Parent = workspace
	pcall(function()
		rec.hrp:SetNetworkOwner(nil)
	end)
	setState("Wander")
	task.spawn(brain, rec)
	print("[Stayville] the monster is out")
end

-- Dusk: it walks into town looking like a lost traveller
function MonsterService.SpawnDisguised()
	if mon then
		MonsterService.Despawn()
	end
	local rec = newMonster(true)
	mon = rec
	-- it comes in along the road, like everyone else did
	local pos = Vector3.new(-6, 4, 200)
	rec.model:PivotTo(CFrame.lookAt(pos, Vector3.new(-6, 4, 150)))
	rec.model.Parent = workspace
	pcall(function()
		rec.hrp:SetNetworkOwner(nil)
	end)
	setState("Stranger")
	task.spawn(brain, rec)
	print("[Stayville] a stranger walks into town")
end

-- Night: the face changes
function MonsterService.Reveal()
	if not mon then
		return MonsterService.Spawn()
	end
	if not mon.disguised then
		return
	end
	mon.disguised = false
	local suit = Color3.fromRGB(34, 34, 40)
	for _, name in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }) do
		local p = mon.model:FindFirstChild(name)
		if p then
			p.Color = suit
		end
	end
	if mon.head then
		mon.head.Color = Color3.fromRGB(226, 220, 208)
		makeFace(mon.head, false)
		local glow = mon.head:FindFirstChildOfClass("PointLight")
		if glow then
			glow.Enabled = true
		end
	end
	local tie = mon.model:FindFirstChild("Tie")
	if tie then
		tie.Transparency = 0
	end
	mon.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	mon.model:SetAttribute("Dangerous", true)
	local wasGuest = mon.state == "Guest"
	if wasGuest then
		say("Thank you for letting me in.", 3)
		local house = mon.data.house
		if DataService then
			for _, p in ipairs(HouseService.Occupants(house.name)) do
				DataService.AwardBadge(p, "LetStrangerIn")
			end
		end
		local best, bestD
		for _, p in ipairs(HouseService.Occupants(house.name)) do
			local dd = (hrpOf(p).Position - mon.hrp.Position).Magnitude
			if not bestD or dd < bestD then
				best, bestD = p, dd
			end
		end
		if best then
			mon.target = best
			mon.lastSeenPos = hrpOf(best).Position
			mon.lastSeenTime = os.clock()
			return setState("Chase", { target = best, house = house.name })
		end
	end
	say("It's dark now.", 3)
	setState("Wander")
end

function MonsterService.Disguised()
	return mon ~= nil and mon.disguised
end

function MonsterService.Retreat()
	if mon and mon.state ~= "Retreat" then
		setState("Retreat")
	end
end

function MonsterService.Despawn()
	if not mon then
		return
	end
	local rec = mon
	mon = nil
	rec.alive = false
	currentAnim = nil
	if rec.model then
		rec.model:Destroy()
	end
	houseCooldown = {}
end

function MonsterService.Model()
	return mon and mon.model
end

-- Used by HouseService: nobody can shut a door the monster is standing in.
function MonsterService.BlocksDoor(rec)
	if not mon then
		return false
	end
	local p = mon.hrp.Position
	return (p - rec.panel.Position).Magnitude < 6.5 or (p - rec.inside.Position).Magnitude < 3.5 or (p - rec.outside.Position).Magnitude < 3.5
end

function MonsterService.Init(deps)
	HouseService = deps.HouseService
	LifeService = deps.LifeService
	HideService = deps.HideService
	DataService = deps.DataService
	remotes = deps.Remotes
	gameState = deps.GameState
end

return MonsterService
