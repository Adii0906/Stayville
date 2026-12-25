-- STAYVILLE: the new night creatures.
--   Mimic        : knocks with a friend's name and voice. Opens nothing, but if you open the door...
--   Crawler      : under the floorboards. Creaks, then comes up. Can't reach you on a bed or table.
--   LanternLady  : walks the streets. Her light holds you in place while she comes closer.
--   Twins        : one giggles in front of you, the other creeps up behind. Look back and it stops.
--   HollowDogs   : a pack in the woods that follows your scent. They won't cross the creek or enter town.
--   WeddingParty : night 5. A procession walks the streets; anyone outside joins the line.
-- Each one: Spawn(), Retreat(), Despawn(), Active()
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local K = require(script.Parent:WaitForChild("CreatureKit"))
local Layout = require(script.Parent:WaitForChild("Layout"))

local NC = {}
local rgb = K.rgb

local function ground(x, z)
	return K.deps.Ground(x, z)
end

local function lookAngle(hrp, pos)
	local off = K.flat(pos - hrp.Position)
	if off.Magnitude < 0.01 then
		return 0
	end
	return math.deg(math.acos(math.clamp(hrp.CFrame.LookVector:Dot(off.Unit), -1, 1)))
end

local function park(model)
	model:PivotTo(CFrame.new(0, -400, 0))
end

---------------------------------------------------------------- THE MIMIC
do
	local M = {}
	local rec
	local LINES = { "It's me, %s! Open up, quick!", "%s here! Something's chasing me, let me in!", "Please, it's %s! I lost the others!", "Open the door, it's %s. Hurry." }

	local function fakeName(forHouse)
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("House") ~= forHouse then
				table.insert(list, p.DisplayName)
			end
		end
		if #list == 0 then
			for _, p in ipairs(Players:GetPlayers()) do
				table.insert(list, p.DisplayName) -- alone? it uses your own name
			end
		end
		return K.pick(list) or "a friend"
	end

	local function build()
		local shirt = rgb(math.random(60, 160), math.random(60, 140), math.random(60, 140))
		local skin = rgb(204, 170, 140)
		local m, hum, hrp = K.body("Mimic", {
			{ "Torso", Vector3.new(2, 2, 1), CFrame.new(0, 0, 0), shirt },
			{ "LeftLeg", Vector3.new(0.95, 2, 1), CFrame.new(-0.5, -2, 0), rgb(50, 54, 70) },
			{ "RightLeg", Vector3.new(0.95, 2, 1), CFrame.new(0.5, -2, 0), rgb(50, 54, 70) },
			{ "LeftArm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0), shirt },
			{ "RightArm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0), shirt },
			{ "Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), skin },
		}, { creature = "Mimic", dangerous = false, humanoid = true, hip = 2, root = Vector3.new(2, 2, 1) })
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 50
		return m, hum, hrp, m:FindFirstChild("Head")
	end

	local function setState(s, data)
		rec.state, rec.data, rec.t0 = s, data or {}, os.clock()
		rec.model:SetAttribute("State", s)
	end

	local function update(dt)
		local HS = K.deps.HouseService
		local s, d = rec.state, rec.data
		rec.hum.WalkSpeed = 11 * K.speedMult()
		-- anyone walking right up to it outside gets grabbed
		for _, p in ipairs(K.targets(function(p, hrp)
			return K.outside(p) and (hrp.Position - rec.hrp.Position).Magnitude < 5
		end)) do
			K.say(rec.label, "Got you.", 2)
			K.catch(rec, p)
		end
		if s == "Pick" then
			local options = {}
			for name, h in pairs(HS.GetHouses()) do
				if #HS.Occupants(name) > 0 and (rec.cool[name] or 0) < os.clock() then
					for _, door in ipairs(h.doors) do
						if not door.panel:GetAttribute("Charmed") then
							table.insert(options, { house = h, door = door })
						end
					end
				end
			end
			local choice = K.pick(options)
			if choice then
				rec.hum.DisplayName = fakeName(choice.house.name)
				return setState("Go", choice)
			end
			d.node = d.node or K.pick(K.townNodes())
			if d.node and K.go(rec, d.node, 3, 4) then
				d.node = nil
			end
			return
		end
		if s == "Go" then
			if K.go(rec, d.door.outside.Position, 2, 2.5) or os.clock() - rec.t0 > 35 then
				if d.door.open and K.flatDist(rec.hrp.Position, d.door.outside.Position) < 6 then
					return setState("Enter", d)
				end
				d.next = 0
				d.untilT = os.clock() + math.random(16, 24)
				return setState("Knock", d)
			end
			return
		end
		if s == "Knock" then
			rec.hum:MoveTo(rec.hrp.Position)
			if d.door.open then
				K.say(rec.label, "Thank you...", 2)
				return setState("Enter", d)
			end
			if os.clock() > d.next then
				d.next = os.clock() + 3
				HS.Knock(d.door)
				K.say(rec.label, (K.pick(LINES)):format(rec.hum.DisplayName), 2.6)
			end
			if os.clock() > d.untilT or #HS.Occupants(d.house.name) == 0 then
				rec.cool[d.house.name] = os.clock() + 45
				return setState("Pick")
			end
			return
		end
		if s == "Enter" then
			rec.model:SetAttribute("Dangerous", true)
			if not d.inside then
				rec.hum:MoveTo(d.door.inside.Position)
				if K.flatDist(rec.hrp.Position, d.door.inside.Position) < 2.5 or os.clock() - rec.t0 > 4 then
					d.inside = true
				end
				if os.clock() - rec.t0 > 6 then
					rec.model:SetAttribute("Dangerous", false)
					return setState("Pick")
				end
				return
			end
			local occ = {}
			for _, p in ipairs(HS.Occupants(d.house.name)) do
				if not K.deps.HideService.IsHidden(p) then
					table.insert(occ, p)
				end
			end
			local target, dist = K.nearest(rec.hrp.Position, occ)
			if target then
				rec.hum:MoveTo(K.hrpOf(target).Position)
				if dist < 4 and K.sameSide(rec.hrp.Position, target) then
					K.say(rec.label, "It was never me.", 2.5)
					K.catch(rec, target)
				end
			end
			if not target or os.clock() - rec.t0 > 25 then
				rec.model:SetAttribute("Dangerous", false)
				rec.cool[d.house.name] = os.clock() + 30
				return setState("Pick")
			end
			return
		end
		if s == "Retreat" then
			rec.hum.WalkSpeed = 14
			if K.go(rec, d.goal, 3, 5) or os.clock() - rec.t0 > 25 then
				M.Despawn()
			end
		end
	end

	function M.Spawn()
		M.Despawn()
		local m, hum, hrp, head = build()
		rec = { model = m, hum = hum, hrp = hrp, label = K.speech(head), cool = {} }
		K.nav(rec)
		local spot = K.pick(K.spawns()) or Vector3.new(0, 4, 250)
		K.place(m, spot + Vector3.new(0, 3, 0))
		setState("Pick")
		K.loop(rec, update)
	end
	function M.Retreat()
		if rec and not rec.dead then
			setState("Retreat", { goal = K.pick(K.spawns()) or rec.hrp.Position })
		end
	end
	function M.Despawn()
		K.remove(rec)
		rec = nil
	end
	function M.Active()
		return rec ~= nil and not rec.dead
	end
	NC.Mimic = M
end

---------------------------------------------------------------- THE CRAWLER
do
	local C = {}
	local rec

	local function build()
		local black = rgb(18, 16, 16)
		local m = K.body("Crawler", {
			{ "Body", Vector3.new(1.6, 1, 5), CFrame.new(0, 0, 0), black },
			{ "Head", Vector3.new(1.3, 1, 1.4), CFrame.new(0, 0.3, -3), rgb(40, 36, 34) },
			{ "Eye", Vector3.new(0.25, 0.25, 0.1), CFrame.new(-0.3, 0.45, -3.72), rgb(255, 255, 255), Enum.Material.Neon },
			{ "Eye", Vector3.new(0.25, 0.25, 0.1), CFrame.new(0.3, 0.45, -3.72), rgb(255, 255, 255), Enum.Material.Neon },
			{ "ArmL", Vector3.new(0.3, 0.3, 4.4), CFrame.new(-1.4, -0.2, -2.6) * CFrame.Angles(0, math.rad(20), 0), black },
			{ "ArmR", Vector3.new(0.3, 0.3, 4.4), CFrame.new(1.4, -0.2, -2.6) * CFrame.Angles(0, math.rad(-20), 0), black },
			{ "LegL", Vector3.new(0.3, 0.3, 3), CFrame.new(-1.1, -0.2, 2.4) * CFrame.Angles(0, math.rad(-25), 0), black },
			{ "LegR", Vector3.new(0.3, 0.3, 3), CFrame.new(1.1, -0.2, 2.4) * CFrame.Angles(0, math.rad(25), 0), black },
		}, { creature = "Crawler", dangerous = true, anchored = true, root = Vector3.new(1.6, 1, 5), rootY = 0 })
		m.Parent = workspace
		park(m)
		return m
	end

	local function reachable(p, floorY)
		local kind = p:GetAttribute("Hidden")
		if kind then
			return kind == "UnderBed"
		end
		local hrp = K.hrpOf(p)
		return hrp and hrp.Position.Y < floorY + 4.6
	end

	local function volumeFor(house, pos)
		local best
		for _, vol in ipairs(house.interior) do
			local lp = vol.CFrame:PointToObjectSpace(pos)
			if math.abs(lp.Y) <= vol.Size.Y / 2 + 1 then
				best = vol
			end
		end
		return best or house.interior[1]
	end

	local function clampInside(vol, pos)
		local lp = vol.CFrame:PointToObjectSpace(pos)
		local h = vol.Size / 2 - Vector3.new(1.5, 0, 1.5)
		lp = Vector3.new(math.clamp(lp.X, -h.X, h.X), lp.Y, math.clamp(lp.Z, -h.Z, h.Z))
		return vol.CFrame * lp
	end

	local function update(dt)
		local HS = K.deps.HouseService
		local d = rec.data
		local s = rec.state
		if s == "Wait" then
			if os.clock() > d.untilT and not rec.retreating then
				local options = {}
				for name, h in pairs(HS.GetHouses()) do
					for _, p in ipairs(HS.Occupants(name)) do
						table.insert(options, { house = h, target = p })
					end
				end
				local c = K.pick(options)
				if c then
					local hrp = K.hrpOf(c.target)
					local vol = volumeFor(c.house, hrp.Position)
					rec.state = "Warn"
					rec.data = { house = c.house, vol = vol, floorY = vol.Position.Y - vol.Size.Y / 2, t = os.clock() }
					rec.model:SetAttribute("State", "Warn")
					for _, p in ipairs(HS.Occupants(c.house.name)) do
						K.deps.Remotes.Fx:FireClient(p, "creak", hrp.Position)
					end
				else
					d.untilT = os.clock() + 5
				end
			end
			return
		end
		if s == "Warn" then
			if os.clock() - d.t > 3.5 then
				-- comes up near (not on) the nearest person
				local occ = HS.Occupants(d.house.name)
				local target = K.nearest(d.vol.Position, occ)
				local base = target and K.hrpOf(target).Position or d.vol.Position
				local ang = math.random() * math.pi * 2
				local spot = clampInside(d.vol, base + Vector3.new(math.cos(ang) * 6, 0, math.sin(ang) * 6))
				rec.model:PivotTo(CFrame.new(spot.X, d.floorY + 0.5, spot.Z))
				rec.state = "Up"
				d.t = os.clock()
				rec.model:SetAttribute("State", "Hunt")
				if rec.snd then
					rec.snd:Play()
				end
			end
			return
		end
		if s == "Up" then
			local occ = {}
			for _, p in ipairs(HS.Occupants(d.house.name)) do
				if reachable(p, d.floorY) then
					table.insert(occ, p)
				end
			end
			local target, dist = K.nearest(rec.model:GetPivot().Position, occ)
			if target then
				local tp = clampInside(d.vol, K.hrpOf(target).Position)
				K.glide(rec.model, tp, 15 * K.speedMult(), dt, d.floorY + 0.6)
				if K.flatDist(rec.model:GetPivot().Position, K.hrpOf(target).Position) < 3.2 then
					K.catch(rec, target)
				end
			end
			if os.clock() - d.t > 7 then
				park(rec.model)
				rec.model:SetAttribute("State", "Wait")
				rec.state = "Wait"
				rec.data = { untilT = os.clock() + math.random(18, 32) / K.speedMult() }
			end
		end
	end

	function C.Spawn()
		C.Despawn()
		local m = build()
		rec = { model = m, state = "Wait", data = { untilT = os.clock() + math.random(10, 20) } }
		rec.snd = K.sound(m.PrimaryPart, "Creak", false, 1)
		K.loop(rec, update)
	end
	function C.Retreat()
		if rec then
			rec.retreating = true
		end
	end
	function C.Despawn()
		K.remove(rec)
		rec = nil
	end
	function C.Active()
		return rec ~= nil and not rec.dead
	end
	NC.Crawler = C
end

---------------------------------------------------------------- THE LANTERN LADY
do
	local L = {}
	local rec
	local frozen = {} -- player -> until
	local cool = {}

	local function build()
		local white = rgb(226, 222, 210)
		local parts = {}
		for i = 0, 4 do
			table.insert(parts, { "Dress", Vector3.new(3.4 - i * 0.5, 1.3, 3.4 - i * 0.5), CFrame.new(0, -2.6 + i * 1.2, 0), white:Lerp(rgb(170, 166, 156), i * 0.05), Enum.Material.Fabric, "ball" })
		end
		table.insert(parts, { "Torso", Vector3.new(1.6, 2.2, 1), CFrame.new(0, 3.4, 0), white, Enum.Material.Fabric })
		table.insert(parts, { "Veil", Vector3.new(1.5, 2.6, 1.5), CFrame.new(0, 5, 0), rgb(240, 238, 230), Enum.Material.Fabric, "ball" })
		table.insert(parts, { "Arm", Vector3.new(0.4, 2.6, 0.4), CFrame.new(1.1, 3.2, -0.6) * CFrame.Angles(math.rad(50), 0, 0), white, Enum.Material.Fabric })
		table.insert(parts, { "Lantern", Vector3.new(0.9, 1.2, 0.9), CFrame.new(1.2, 2.6, -2), rgb(255, 214, 120), Enum.Material.Neon })
		local m = K.body("LanternLady", parts, { creature = "Lantern", dangerous = true, anchored = true, rootY = 3.4 })
		local lantern = m:FindFirstChild("Lantern")
		local glow = Instance.new("PointLight")
		glow.Color = rgb(255, 214, 140)
		glow.Range = 18
		glow.Brightness = 1.6
		glow.Parent = lantern
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Angle = 70
		beam.Range = 30
		beam.Brightness = 2
		beam.Color = rgb(255, 220, 150)
		beam.Parent = lantern
		return m
	end

	local function nearLamp(pos)
		for _, l in ipairs(game:GetService("CollectionService"):GetTagged("NightLight")) do
			if l:IsA("Light") and l.Enabled and l.Parent and l.Parent:IsA("BasePart") and K.flatDist(l.Parent.Position, pos) < 14 then
				return true
			end
		end
		return false
	end

	local function newPath()
		local from = rec.model:GetPivot().Position
		local to = K.pick(K.townNodes()) or from
		rec.wps, rec.i = { { Position = to } }, 1
		local ok = pcall(function()
			rec.path:ComputeAsync(Vector3.new(from.X, ground(from.X, from.Z) + 1, from.Z), to)
		end)
		if ok and rec.path.Status == Enum.PathStatus.Success then
			rec.wps = rec.path:GetWaypoints()
		end
	end

	local function update(dt)
		local me = rec.model:GetPivot()
		local lanternPos = me.Position + Vector3.new(0, 0, 0)
		-- release anyone whose time is up
		for p, untilT in pairs(frozen) do
			if os.clock() > untilT or not p.Parent or p:GetAttribute("Alive") ~= true then
				local hrp = K.hrpOf(p)
				if hrp and not K.deps.HideService.IsHidden(p) then
					hrp.Anchored = false
				end
				frozen[p] = nil
				cool[p] = os.clock() + 6
				if p.Parent then
					K.deps.Remotes.Fx:FireClient(p, "unfrozen")
				end
			end
		end
		-- her light
		for _, p in ipairs(K.targets(function(p, hrp)
			return K.outside(p)
		end)) do
			local hrp = K.hrpOf(p)
			local off = hrp.Position - me.Position
			local range = nearLamp(hrp.Position) and 42 or 24
			local facing = me.LookVector:Dot(K.flat(off).Unit) > 0.35
			if not frozen[p] and (cool[p] or 0) < os.clock() and off.Magnitude < range and facing and K.clear(me.Position + Vector3.new(0, 2, 0), hrp.Position, rec.model) then
				frozen[p] = os.clock() + 3
				hrp.Anchored = true
				K.deps.Remotes.Fx:FireClient(p, "frozen", me.Position)
			end
		end
		-- if someone is held, she walks to them
		local held, heldD = nil, math.huge
		for p in pairs(frozen) do
			local h = K.hrpOf(p)
			local dd = h and K.flatDist(h.Position, me.Position) or math.huge
			if dd < heldD then
				held, heldD = p, dd
			end
		end
		if held and K.hrpOf(held) then
			local hp = K.hrpOf(held).Position
			K.glide(rec.model, hp, 9 * K.speedMult(), dt, ground(me.Position.X, me.Position.Z) + 3.4)
			if K.flatDist(rec.model:GetPivot().Position, hp) < 4 then
				K.hrpOf(held).Anchored = false
				frozen[held] = nil
				K.catch(rec, held)
			end
			return
		end
		if rec.retreatGoal then
			if K.glide(rec.model, rec.retreatGoal, 10, dt) then
				L.Despawn()
			end
			return
		end
		-- slow walk along the streets
		if not rec.wps or rec.i > #rec.wps then
			newPath()
		end
		local wp = rec.wps[rec.i]
		if wp then
			local target = wp.Position
			if K.glide(rec.model, target, 5.5 * K.speedMult(), dt, ground(target.X, target.Z) + 3.4) then
				rec.i = rec.i + 1
			end
		end
	end

	function L.Spawn()
		L.Despawn()
		local m = build()
		rec = { model = m, path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 7, AgentCanJump = false, WaypointSpacing = 5 }) }
		local start = K.pick(K.townNodes()) or Vector3.new(0, 0, -48)
		K.place(m, Vector3.new(start.X, ground(start.X, start.Z) + 3.4, start.Z))
		m:SetAttribute("State", "Walk")
		K.loop(rec, update)
	end
	function L.Retreat()
		if rec and not rec.dead then
			local s = K.pick(K.spawns())
			rec.retreatGoal = s and Vector3.new(s.X, s.Y + 1.4, s.Z) or rec.model:GetPivot().Position
		end
	end
	function L.Despawn()
		for p in pairs(frozen) do
			local hrp = K.hrpOf(p)
			if hrp then
				hrp.Anchored = false
			end
		end
		frozen = {}
		K.remove(rec)
		rec = nil
	end
	function L.Active()
		return rec ~= nil and not rec.dead
	end
	NC.LanternLady = L
end

---------------------------------------------------------------- THE TWINS
do
	local T = {}
	local rec

	local function child(name)
		local pale = rgb(214, 206, 196)
		local dress = rgb(150, 160, 170)
		local m = K.body(name, {
			{ "Body", Vector3.new(1.4, 1.8, 0.8), CFrame.new(0, 0, 0), dress, Enum.Material.Fabric },
			{ "Skirt", Vector3.new(1.9, 1.2, 1.4), CFrame.new(0, -1.2, 0), dress, Enum.Material.Fabric, "ball" },
			{ "LegL", Vector3.new(0.4, 1.4, 0.4), CFrame.new(-0.35, -2, 0), pale },
			{ "LegR", Vector3.new(0.4, 1.4, 0.4), CFrame.new(0.35, -2, 0), pale },
			{ "Head", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 1.5, 0), pale, Enum.Material.SmoothPlastic, "ball" },
			{ "Hair", Vector3.new(1.3, 1.5, 1.2), CFrame.new(0, 1.7, 0.15), rgb(30, 24, 20), Enum.Material.Fabric, "ball" },
			{ "EyeL", Vector3.new(0.22, 0.3, 0.05), CFrame.new(-0.25, 1.55, -0.58), rgb(5, 5, 5) },
			{ "EyeR", Vector3.new(0.22, 0.3, 0.05), CFrame.new(0.25, 1.55, -0.58), rgb(5, 5, 5) },
		}, { creature = "Twins", dangerous = true, anchored = true, root = Vector3.new(1.4, 1.8, 0.8), rootY = 2.7 })
		m.Parent = workspace
		park(m)
		return m
	end

	local function standAt(model, pos, facing)
		local y = ground(pos.X, pos.Z) + 2.7
		model:PivotTo(CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(facing.X, y, facing.Z)))
	end

	local function pickTarget()
		local list = K.targets(function(p)
			return K.outside(p)
		end)
		return K.pick(list)
	end

	local function update(dt)
		if rec.retreating then
			park(rec.lure)
			park(rec.hunter)
			return
		end
		local target = rec.target
		if not target or target:GetAttribute("Alive") ~= true or not K.outside(target) or K.deps.HideService.IsHidden(target) then
			rec.target = pickTarget()
			park(rec.lure)
			park(rec.hunter)
			rec.hunterReady = os.clock() + 3
			return
		end
		local hrp = K.hrpOf(target)
		if not hrp then
			return
		end
		local look = K.flat(hrp.CFrame.LookVector).Unit
		-- the one in front: always somewhere you can see it
		local lp = rec.lure:GetPivot().Position
		if lp.Y < -100 or K.flatDist(lp, hrp.Position) < 10 or lookAngle(hrp, lp) > 70 or os.clock() > (rec.lureMove or 0) then
			local side = CFrame.Angles(0, math.rad(math.random(-25, 25)), 0) * look
			standAt(rec.lure, hrp.Position + side * math.random(24, 34), hrp.Position)
			rec.lureMove = os.clock() + 8
			if os.clock() > (rec.nextGiggle or 0) then
				rec.nextGiggle = os.clock() + 7
				K.deps.Remotes.Fx:FireClient(target, "giggle", rec.lure:GetPivot().Position)
			end
		end
		-- the one behind
		if os.clock() < (rec.hunterReady or 0) then
			return
		end
		local hp = rec.hunter:GetPivot().Position
		if hp.Y < -100 then
			standAt(rec.hunter, hrp.Position - look * 30, hrp.Position)
			rec.model:SetAttribute("State", "Hunt")
			return
		end
		local dist = K.flatDist(hp, hrp.Position)
		if lookAngle(hrp, hp) < 50 and dist < 45 then
			-- you turned around: it stops, and then it isn't there
			rec.seenAt = rec.seenAt or os.clock()
			if os.clock() - rec.seenAt > 0.9 then
				park(rec.hunter)
				rec.seenAt = nil
				rec.hunterReady = os.clock() + 5
			end
			return
		end
		rec.seenAt = nil
		K.glide(rec.hunter, hrp.Position, 11 * K.speedMult(), dt, ground(hp.X, hp.Z) + 2.7)
		if dist < 3 then
			K.catch(rec, target)
			park(rec.hunter)
			park(rec.lure)
			rec.target = nil
		end
	end

	function T.Spawn()
		T.Despawn()
		local lure, hunter = child("TwinA"), child("TwinB")
		rec = { lure = lure, hunter = hunter, models = { lure, hunter }, model = hunter }
		K.loop(rec, update)
	end
	function T.Retreat()
		if rec then
			rec.retreating = true
		end
	end
	function T.Despawn()
		K.remove(rec)
		rec = nil
	end
	function T.Active()
		return rec ~= nil and not rec.dead
	end
	NC.Twins = T
end

---------------------------------------------------------------- THE HOLLOW DOGS
do
	local D = {}
	local pack = {}
	local state = { target = nil, nextHowl = 0, home = nil }

	local function dog()
		local fur = rgb(34, 32, 32)
		local m, hum, hrp = K.body("HollowDog", {
			{ "Body", Vector3.new(1.6, 1.5, 3.6), CFrame.new(0, 0, 0), fur, Enum.Material.Fabric },
			{ "Head", Vector3.new(1.2, 1.1, 1.6), CFrame.new(0, 0.6, -2.3), fur, Enum.Material.Fabric },
			{ "EyeL", Vector3.new(0.2, 0.2, 0.1), CFrame.new(-0.3, 0.8, -3.1), rgb(240, 240, 255), Enum.Material.Neon },
			{ "EyeR", Vector3.new(0.2, 0.2, 0.1), CFrame.new(0.3, 0.8, -3.1), rgb(240, 240, 255), Enum.Material.Neon },
			{ "Leg", Vector3.new(0.35, 1.6, 0.35), CFrame.new(-0.6, -1.4, -1.2), fur },
			{ "Leg", Vector3.new(0.35, 1.6, 0.35), CFrame.new(0.6, -1.4, -1.2), fur },
			{ "Leg", Vector3.new(0.35, 1.6, 0.35), CFrame.new(-0.6, -1.4, 1.2), fur },
			{ "Leg", Vector3.new(0.35, 1.6, 0.35), CFrame.new(0.6, -1.4, 1.2), fur },
			{ "Tail", Vector3.new(0.3, 0.3, 1.4), CFrame.new(0, 0.3, 2.4) * CFrame.Angles(math.rad(-20), 0, 0), fur },
		}, { creature = "Dogs", dangerous = true, humanoid = true, hip = 1.4, root = Vector3.new(1.6, 1.5, 3.6), rootY = 2.2 })
		local rec = { model = m, hum = hum, hrp = hrp }
		K.nav(rec, { AgentRadius = 1.5, AgentHeight = 3, AgentCanJump = false, WaypointSpacing = 6 })
		return rec
	end

	local function inForest(pos)
		return not K.inTown(pos, 10) and Layout.creekDist(pos.X, pos.Z) > 9
	end

	local function update(dt)
		if #pack == 0 then
			return
		end
		local lead = pack[1]
		-- who smells like prey? living people in the woods
		local t = state.target
		if t and (t:GetAttribute("Alive") ~= true or K.deps.HideService.IsHidden(t) or not K.hrpOf(t) or not inForest(K.hrpOf(t).Position)) then
			if t and K.hrpOf(t) then
				K.fxAll("howl", lead.hrp.Position)
			end
			state.target = nil
			t = nil
		end
		if not t and not state.retreating then
			local cands = K.targets(function(p, hrp)
				return inForest(hrp.Position) and (hrp.Position - lead.hrp.Position).Magnitude < 300
			end)
			state.target = K.nearest(lead.hrp.Position, cands)
			t = state.target
			if t then
				K.deps.Remotes.Fx:FireClient(t, "howl", lead.hrp.Position)
			end
		end
		for i, d in ipairs(pack) do
			d.model:SetAttribute("State", t and "Hunt" or "Roam")
			if t then
				d.hum.WalkSpeed = math.min(21 * K.speedMult(), 23.5)
				local tp = K.hrpOf(t).Position
				local offset = Vector3.new(math.cos(i * 2.1) * 3, 0, math.sin(i * 2.1) * 3)
				if (tp - d.hrp.Position).Magnitude < 25 then
					d.hum:MoveTo(tp + offset * 0.3)
				else
					K.go(d, tp + offset, 0.8, 2)
				end
				if K.flatDist(d.hrp.Position, tp) < 3.5 and math.abs(d.hrp.Position.Y - tp.Y) < 6 then
					K.catch(d, t)
				end
			else
				d.hum.WalkSpeed = state.retreating and 16 or 9
				state.home = state.home or K.pick(K.spawns())
				if state.home and K.go(d, state.home + Vector3.new(i * 3, 0, 0), 3, 6) and i == 1 then
					if state.retreating then
						D.Despawn()
						return
					end
					state.home = K.pick(K.spawns())
				end
			end
		end
		if os.clock() > state.nextHowl then
			state.nextHowl = os.clock() + math.random(30, 55)
			K.fxAll("howl", lead.hrp.Position)
		end
	end

	function D.Spawn()
		D.Despawn()
		state = { target = nil, nextHowl = os.clock() + 8, home = nil }
		-- they come out of the woods nearest to whoever is out there
		local spot = K.pick(K.spawns()) or Vector3.new(300, 4, 0)
		local woodsPeople = K.targets(function(p, hrp)
			return inForest(hrp.Position)
		end)
		local prey = K.pick(woodsPeople)
		if prey then
			local best, bd = nil, math.huge
			for _, sp in ipairs(K.spawns()) do
				local dd = (sp - K.hrpOf(prey).Position).Magnitude
				if dd > 70 and dd < bd then
					best, bd = sp, dd
				end
			end
			spot = best or spot
		end
		for i = 1, 3 do
			local d = dog()
			K.place(d.model, spot + Vector3.new(i * 3, 3, 0))
			table.insert(pack, d)
		end
		local holder = { dead = false }
		state.holder = holder
		K.loop(holder, update)
	end
	function D.Retreat()
		state.retreating = true
		state.target = nil
	end
	function D.Despawn()
		if state.holder then
			state.holder.dead = true
		end
		for _, d in ipairs(pack) do
			K.remove(d)
		end
		pack = {}
	end
	function D.Active()
		return #pack > 0
	end
	NC.HollowDogs = D
end

---------------------------------------------------------------- THE WEDDING PARTY (boss)
do
	local W = {}
	local rec
	local ROUTE = {
		Vector3.new(-120, 0, -48), Vector3.new(120, 0, -48), Vector3.new(120, 0, 130),
		Vector3.new(0, 0, 130), Vector3.new(-120, 0, 130), Vector3.new(-120, 0, 20), Vector3.new(0, 0, 32), Vector3.new(0, 0, 230),
	}
	local SPACING = 5

	local function figure(i)
		local bride = i == 1
		local cloth = (i % 2 == 0) and rgb(30, 30, 34) or rgb(232, 228, 216)
		if bride then
			cloth = rgb(245, 242, 234)
		end
		local parts = {
			{ "Robe", Vector3.new(2.6, 4.4, 2.2), CFrame.new(0, -1, 0), cloth, Enum.Material.Fabric, "ball" },
			{ "Torso", Vector3.new(1.6, 2, 1), CFrame.new(0, 1.6, 0), cloth, Enum.Material.Fabric },
			{ "Head", Vector3.new(1.1, 1.3, 1.1), CFrame.new(0, 3.2, 0), rgb(210, 204, 196), Enum.Material.SmoothPlastic, "ball" },
			{ "Veil", Vector3.new(1.4, 2.4, 1.4), CFrame.new(0, 3, 0.1), rgb(250, 250, 248), Enum.Material.Fabric, "ball" },
		}
		if bride then
			table.insert(parts, { "Train", Vector3.new(2.2, 0.3, 6), CFrame.new(0, -3.1, 3.4), rgb(245, 242, 234), Enum.Material.Fabric })
		end
		local m = K.body("WeddingGuest", parts, { creature = "Wedding", dangerous = true, anchored = true, rootY = 3.4 })
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.Name == "Veil" then
				p.Transparency = 0.35
			end
		end
		m.Parent = workspace
		return m
	end

	local lengths
	local function along(s)
		if not lengths then
			lengths = { 0 }
			for i = 2, #ROUTE do
				lengths[i] = lengths[i - 1] + (ROUTE[i] - ROUTE[i - 1]).Magnitude
			end
		end
		s = math.clamp(s, 0, lengths[#lengths])
		for i = 2, #ROUTE do
			if s <= lengths[i] then
				local a, b = ROUTE[i - 1], ROUTE[i]
				local t = (s - lengths[i - 1]) / (lengths[i] - lengths[i - 1])
				return a + (b - a) * t, (b - a).Unit
			end
		end
		return ROUTE[#ROUTE], (ROUTE[#ROUTE] - ROUTE[#ROUTE - 1]).Unit
	end

	local function update(dt)
		rec.s = rec.s + 6.5 * dt
		local HS = K.deps.HouseService
		for i, m in ipairs(rec.models) do
			local pos, dir = along(rec.s - (i - 1) * SPACING)
			local sway = math.sin(os.clock() * 1.5 + i) * 0.3
			local y = ground(pos.X, pos.Z) + 3.4
			m:PivotTo(CFrame.lookAt(Vector3.new(pos.X + sway, y, pos.Z), Vector3.new(pos.X + dir.X, y, pos.Z + dir.Z)))
		end
		if os.clock() > rec.nextBell then
			rec.nextBell = os.clock() + 8
			K.fxAll("bells", rec.models[1]:GetPivot().Position)
		end
		-- anyone outside who can see them, or be seen, joins the line
		for _, p in ipairs(K.targets(function(p)
			return K.outside(p)
		end)) do
			local hrp = K.hrpOf(p)
			for _, m in ipairs(rec.models) do
				local mp = m:GetPivot().Position
				if (mp - hrp.Position).Magnitude < 28 and K.clear(mp + Vector3.new(0, 3, 0), hrp.Position, m) then
					K.catch({ model = m }, p)
					break
				end
			end
		end
		-- an open door near the procession is an invitation
		local lead = rec.models[1]:GetPivot().Position
		for name, h in pairs(HS.GetHouses()) do
			for _, door in ipairs(h.doors) do
				if door.open and (door.panel.Position - lead).Magnitude < 20 and os.clock() > (rec.doorCool[name] or 0) then
					rec.doorCool[name] = os.clock() + 1.5
					for _, p in ipairs(HS.Occupants(name)) do
						if not K.deps.HideService.IsHidden(p) then
							K.catch({ model = rec.models[1] }, p)
							break
						end
					end
				end
			end
		end
		if rec.s - (#rec.models) * SPACING > lengths[#lengths] then
			W.Despawn()
		end
	end

	function W.Spawn()
		W.Despawn()
		rec = { models = {}, s = 0, nextBell = 0, doorCool = {} }
		for i = 1, 8 do
			table.insert(rec.models, figure(i))
		end
		rec.model = rec.models[1]
		along(0)
		K.fxAll("weddingStart")
		K.loop(rec, update)
	end
	function W.Retreat()
		W.Despawn()
	end
	function W.Despawn()
		K.remove(rec)
		rec = nil
	end
	function W.Active()
		return rec ~= nil and not rec.dead
	end
	NC.WeddingParty = W
end

return NC
