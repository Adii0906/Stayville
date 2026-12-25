-- STAYVILLE: the Listener. Blind, low to the ground, faster than you can run. It lives in the
-- woods and hunts by sound: sprinting, slamming doors, the diner bell, the jukebox.
-- Walk and it might hear you up close. Crouch (C) and you are silent. Stand still and it will
-- pass right by you. It cannot open doors: if the noise came from inside a house it claws at the
-- walls for a while, then goes back to the trees.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local L = Config.Listener
local N = Config.NOISE
local Noise = require(script.Parent:WaitForChild("Noise"))

local ListenerService = {}

local HouseService, LifeService, HideService, remotes, gameState
local mon -- live record

local function night()
	return gameState:GetAttribute("Night") or 1
end

local function hrpOf(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------- body: pale, long, eyeless, on all fours
local function buildBody()
	local m = Instance.new("Model")
	m.Name = "Listener"
	local skin = Color3.fromRGB(196, 186, 172)
	local function part(name, size, cf, color, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color or skin
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.Massless = true
		p.Parent = m
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2.4, 1.6, 4.4), CFrame.new(0, 2.4, 0))
	root.Transparency = 1
	root.CanCollide = true
	root.Massless = false
	local torso = part("Torso", Vector3.new(2.2, 1.4, 4.6), CFrame.new(0, 2.7, 0) * CFrame.Angles(math.rad(-8), 0, 0))
	-- ribs showing through
	for i = -1, 1 do
		part("Rib", Vector3.new(2.3, 0.15, 0.3), CFrame.new(0, 2.6, i * 1.1), skin:Lerp(Color3.new(0, 0, 0), 0.2))
	end
	local head = part("Head", Vector3.new(1.4, 1.3, 1.8), CFrame.new(0, 3.1, -3), skin)
	-- no eyes. only a mouth that splits the head
	part("Mouth", Vector3.new(1.2, 0.35, 0.2), CFrame.new(0, 2.85, -3.95), Color3.fromRGB(30, 6, 8), Enum.Material.SmoothPlastic)
	for i = -2, 2 do
		part("Tooth", Vector3.new(0.12, 0.25, 0.1), CFrame.new(i * 0.22, 2.95, -4.02), Color3.fromRGB(230, 224, 200))
	end
	local legs = {}
	for _, z in ipairs({ -1.6, 1.6 }) do
		for _, x in ipairs({ -1.3, 1.3 }) do
			local leg = part("Leg", Vector3.new(0.35, 3.2, 0.35), CFrame.new(x * 1.2, 1.4, z) * CFrame.Angles(0, 0, x * math.rad(-25)))
			table.insert(legs, { part = leg, base = leg.CFrame, phase = (x > 0 and 0 or math.pi) + (z > 0 and math.pi or 0) })
		end
	end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
	local hum = Instance.new("Humanoid")
	hum.HipHeight = 1.6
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
	m.PrimaryPart = root
	m:SetAttribute("Creature", "Listener")
	m:SetAttribute("Dangerous", true)
	CollectionService:AddTag(m, "Creature")
	return m, hum, root, head
end

---------------------------------------------------------------- movement
local function navigate(goal, repath, arrive)
	local nav = mon.nav
	local pos = mon.hrp.Position
	if (flat(pos) - flat(goal)).Magnitude < (arrive or 3) then
		mon.hum:MoveTo(pos)
		return true
	end
	if not nav.goal or (nav.goal - goal).Magnitude > 5 or os.clock() - nav.t > (repath or 2) then
		nav.goal, nav.t, nav.wps, nav.i = goal, os.clock(), nil, 1
		local ok = pcall(function()
			mon.path:ComputeAsync(pos, goal)
		end)
		if ok and mon and mon.path.Status == Enum.PathStatus.Success then
			nav.wps = mon.path:GetWaypoints()
			nav.i = math.min(2, #nav.wps)
		end
	end
	if not mon then
		return false
	end
	local wps = nav.wps
	if wps and nav.i <= #wps then
		local wp = wps[nav.i]
		if (flat(pos) - flat(wp.Position)).Magnitude < 3 then
			nav.i = nav.i + 1
			wp = wps[nav.i]
		end
		mon.hum:MoveTo(wp and wp.Position or goal)
	else
		mon.hum:MoveTo(goal)
	end
	-- stuck: sidestep
	if os.clock() - nav.check > 1.2 then
		if nav.last and (pos - nav.last).Magnitude < 1 then
			nav.stuck = nav.stuck + 1
			nav.goal = nil
			mon.hum:MoveTo(pos + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8)))
		else
			nav.stuck = 0
		end
		nav.last, nav.check = pos, os.clock()
	end
	return false
end

local function setState(name, data)
	mon.state = name
	mon.data = data or {}
	mon.t0 = os.clock()
	mon.nav.goal = nil
	mon.nav.stuck = 0
	mon.model:SetAttribute("State", name)
end

local function speed(base)
	mon.hum.WalkSpeed = base + (night() - 1) * L.SPEED_PER_NIGHT
end

local function playLoop(on)
	if mon.click then
		if on and not mon.click.IsPlaying then
			mon.click:Play()
		elseif not on and mon.click.IsPlaying then
			mon.click:Stop()
		end
	end
end

---------------------------------------------------------------- hearing
-- The loudest thing it can hear right now (players moving, ongoing sources). Returns pos, player.
local function listen()
	local pos = mon.hrp.Position
	local best, bestScore, who
	for _, p in ipairs(LifeService.AliveList()) do
		if not HideService.IsHidden(p) then
			local hrp = hrpOf(p)
			local v = hrp.AssemblyLinearVelocity
			local moving = Vector3.new(v.X, 0, v.Z).Magnitude > 2
			local r = 0
			if p:GetAttribute("Sprinting") and moving then
				r = N.SPRINT
			elseif moving and not p:GetAttribute("Crouching") then
				r = N.WALK
			end
			-- marked people are easier to find
			r = r * (1 + math.min(p:GetAttribute("Marked") or 0, 3) * 0.15)
			local d = (hrp.Position - pos).Magnitude
			if r > 0 and d < r then
				local score = r - d
				if not bestScore or score > bestScore then
					best, bestScore, who = hrp.Position, score, p
				end
			end
		end
	end
	for _, s in pairs(Noise.Sources()) do
		local d = (s.pos - pos).Magnitude
		if d < s.radius and (not bestScore or s.radius - d > bestScore) then
			best, bestScore, who = s.pos, s.radius - d, nil
		end
	end
	return best, who
end

local function onNoise(pos, radius, tag)
	if not mon or mon.state == "Retreat" then
		return
	end
	if (pos - mon.hrp.Position).Magnitude <= radius then
		mon.heard = { pos = pos, t = os.clock(), tag = tag }
	end
end

---------------------------------------------------------------- states
local function lurkPoint()
	local list = CollectionService:GetTagged("MonsterSpawn")
	if #list == 0 then
		return mon.hrp.Position + Vector3.new(math.random(-40, 40), 0, math.random(-40, 40))
	end
	return list[math.random(1, #list)].Position
end

local function update()
	local s = mon.state
	local d = mon.data
	-- anything audible right now?
	local heardPos, heardWho = listen()
	if heardPos then
		mon.heard = { pos = heardPos, t = os.clock(), who = heardWho }
	end
	local recent = mon.heard and (os.clock() - mon.heard.t) < L.FORGET_TIME

	if s == "Retreat" then
		speed(L.INVESTIGATE_SPEED)
		playLoop(false)
		if navigate(d.goal, 3, 5) or os.clock() - mon.t0 > 25 then
			ListenerService.Despawn()
		end
		return
	end

	if s == "Lurk" then
		speed(L.LURK_SPEED)
		playLoop(false)
		if recent then
			return setState("Hunt", {})
		end
		d.goal = d.goal or lurkPoint()
		if navigate(d.goal, 4, 5) or mon.nav.stuck > 4 then
			d.goal = nil
			-- stop and listen
			mon.hum:MoveTo(mon.hrp.Position)
			setState("Still", { untilT = os.clock() + math.random(3, 7) })
		end
		return
	end

	if s == "Still" then
		mon.hum:MoveTo(mon.hrp.Position)
		if recent then
			return setState("Hunt", {})
		end
		if os.clock() > d.untilT then
			return setState("Lurk", {})
		end
		return
	end

	if s == "Hunt" then
		playLoop(true)
		if not mon.heard then
			return setState("Lurk", {})
		end
		local target = mon.heard.pos
		local close = (flat(target) - flat(mon.hrp.Position)).Magnitude
		speed(close < 50 and L.HUNT_SPEED or L.INVESTIGATE_SPEED)
		-- noise from inside a house: go claw at it
		local house = HouseService.HouseAt(target)
		if house and HouseService.HouseAt(mon.hrp.Position) ~= house then
			return setState("Pound", { house = house, untilT = os.clock() + L.POUND_TIME })
		end
		-- bump into someone = caught (it doesn't need to see you)
		for _, p in ipairs(LifeService.AliveList()) do
			local hrp = hrpOf(p)
			if hrp and not HideService.IsHidden(p) and (hrp.Position - mon.hrp.Position).Magnitude < L.CATCH_RANGE + 1.5 and (p:GetAttribute("House") or "") == (HouseService.HouseAt(mon.hrp.Position) or "") then
				mon.hum:MoveTo(mon.hrp.Position)
				if mon.screech then
					mon.screech:Play()
				end
				LifeService.Catch(p, mon.model)
				return setState("Still", { untilT = os.clock() + 3 })
			end
		end
		if close < 14 and not recent then
			-- reached the spot, heard nothing: freeze and listen
			return setState("Still", { untilT = os.clock() + math.random(2, 4) })
		end
		if not recent and close >= 14 then
			-- it keeps going to the last sound for a while
			if os.clock() - mon.heard.t > L.FORGET_TIME * 2 then
				mon.heard = nil
				return setState("Lurk", {})
			end
		end
		if close < 22 then
			mon.nav.goal = nil
			mon.hum:MoveTo(target)
		else
			navigate(target, 0.6, 2)
		end
		return
	end

	if s == "Pound" then
		playLoop(true)
		speed(L.INVESTIGATE_SPEED)
		local h = HouseService.GetHouse(d.house)
		if not h then
			return setState("Lurk", {})
		end
		d.door = d.door or h.doors[math.random(1, #h.doors)]
		if navigate(d.door.outside.Position, 1, 3) then
			if os.clock() - (d.lastHit or 0) > 1.3 then
				d.lastHit = os.clock()
				HouseService.Rattle(d.door)
				if mon.pound then
					mon.pound:Play()
				end
				remotes.Fx:FireAllClients("pound", d.door.panel.Position, d.house)
			end
		end
		if os.clock() > d.untilT then
			mon.heard = nil
			return setState("Lurk", { goal = lurkPoint() })
		end
		return
	end
end

---------------------------------------------------------------- lifecycle
local function sound(parent, key, looped, vol)
	local id = Config.SOUNDS[key]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped or false
	s.Volume = vol or 0.8
	s.RollOffMaxDistance = 90
	s.Parent = parent
	return s
end

function ListenerService.Spawn()
	if mon then
		ListenerService.Despawn()
	end
	local model, hum, hrp = buildBody()
	local spawns = CollectionService:GetTagged("MonsterSpawn")
	local spot = #spawns > 0 and spawns[math.random(1, #spawns)].Position or Vector3.new(0, 4, 300)
	model:PivotTo(CFrame.new(spot + Vector3.new(0, 3, 0)))
	model.Parent = workspace
	pcall(function()
		hrp:SetNetworkOwner(nil)
	end)
	mon = {
		model = model, hum = hum, hrp = hrp,
		path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 4, AgentCanJump = false, WaypointSpacing = 6 }),
		nav = { t = 0, check = 0, stuck = 0 },
		state = "Lurk", data = {}, t0 = os.clock(),
	}
	mon.click = sound(hrp, "ListenerClick", true, 0.7)
	mon.screech = sound(hrp, "ListenerScreech", false, 1)
	mon.pound = sound(hrp, "Pound", false, 1)
	local rec = mon
	task.spawn(function()
		local tick = 0
		while mon == rec do
			local ok, err = pcall(update)
			if not ok then
				warn("[Stayville] listener error: " .. tostring(err))
				if mon == rec then
					setState("Lurk", {})
				end
			end
			-- skittering legs
			tick = tick + 1
			task.wait(0.1)
		end
	end)
	print("[Stayville] something is listening in the woods")
end

function ListenerService.Retreat()
	if mon and mon.state ~= "Retreat" then
		setState("Retreat", { goal = lurkPoint() })
	end
end

function ListenerService.Despawn()
	if not mon then
		return
	end
	local rec = mon
	mon = nil
	rec.model:Destroy()
end

function ListenerService.Model()
	return mon and mon.model
end

function ListenerService.Hunting()
	return mon ~= nil and (mon.state == "Hunt")
end

function ListenerService.Init(deps)
	HouseService = deps.HouseService
	LifeService = deps.LifeService
	HideService = deps.HideService
	remotes = deps.Remotes
	gameState = deps.GameState
	Noise.Subscribe(onNoise)
end

return ListenerService
