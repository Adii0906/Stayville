-- STAYVILLE: the Watcher. It never chases and never touches you.
-- It stands somewhere you can see it: between distant trees, behind a house, outside the diner
-- glass. Walk toward it, or look straight at it for too long, and it is simply gone.
-- Every time you really see it, you become a little more "Marked". Marked people are the ones
-- the others come for first.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local W = Config.Watcher

local WatcherService = {}

local LifeService, remotes, gameState
local body -- the model
local show -- current sighting
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

---------------------------------------------------------------- the body: a tall, thin silhouette
function WatcherService.BuildBody(parent, cf)
	local asset = ServerStorage:FindFirstChild("Stayville_Knucklehead_Watcher", true)
	local inner = asset and asset:FindFirstChild("Knucklehead-Entity", true)
	if inner and inner:IsA("Model") then
		local m = inner:Clone()
		m.Name = "Watcher"
		local cframe, size = m:GetBoundingBox()
		local targetHeight = 14
		if size.Y > 0 then
			m:ScaleTo(m:GetScale() * (targetHeight / size.Y))
		end
		m:PivotTo(cf)
		local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		if not root then
			root = Instance.new("Part")
			root.Name = "Root"
			root.Size = Vector3.new(1, 1, 1)
			root.Transparency = 1
			root.CFrame = cf
			root.Parent = m
			m.PrimaryPart = root
		end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Humanoid") then
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				d.Health = 1e9
				d.MaxHealth = 1e9
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = true
			end
		end
		m:SetAttribute("Creature", "Watcher")
		m.Parent = parent
		return m
	end
	local m = Instance.new("Model")
	m.Name = "Watcher"
	local black = Color3.fromRGB(10, 10, 12)
	local function p(name, size, offset)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = black
		part.Size = size
		part.CFrame = cf * offset
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = m
		return part
	end
	local root = p("Root", Vector3.new(1, 1, 1), CFrame.new(0, 0.5, 0))
	root.Transparency = 1
	for _, s in ipairs({ -1, 1 }) do
		p("Leg", Vector3.new(0.5, 6.4, 0.5), CFrame.new(s * 0.45, 3.2, 0))
		-- arms far too long, hanging past the knees
		p("Arm", Vector3.new(0.36, 6.2, 0.36), CFrame.new(s * 1.15, 6.2, 0) * CFrame.Angles(0, 0, s * math.rad(4)))
		p("Hand", Vector3.new(0.3, 1.1, 0.5), CFrame.new(s * 1.35, 2.7, 0))
	end
	p("Torso", Vector3.new(1.7, 3.4, 0.8), CFrame.new(0, 8, 0))
	p("Neck", Vector3.new(0.4, 1, 0.4), CFrame.new(0, 10.2, -0.1))
	-- head tilted, slightly too small
	p("Head", Vector3.new(1.1, 1.5, 1.1), CFrame.new(0.15, 11.2, -0.25) * CFrame.Angles(math.rad(-8), 0, math.rad(14)))
	m.PrimaryPart = root
	m:SetAttribute("Creature", "Watcher")
	m.Parent = parent
	return m
end

local function setVisible(visible, instant)
	if not body then
		return
	end
	for _, d in ipairs(body:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			if instant then
				d.Transparency = visible and 0 or 1
			else
				TweenService:Create(d, TweenInfo.new(visible and 0.6 or 0.25), { Transparency = visible and 0 or 1 }):Play()
			end
		end
	end
end

local function hrpOf(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function clearLine(from, to, ignore)
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(from, to - from, rayParams)
	return hit == nil
end

---------------------------------------------------------------- choosing where it stands
local function candidates(player)
	local list = {}
	for _, n in ipairs(CollectionService:GetTagged("WanderNode")) do
		table.insert(list, n.Position - Vector3.new(0, 2, 0))
	end
	for _, n in ipairs(CollectionService:GetTagged("MonsterSpawn")) do
		table.insert(list, n.Position - Vector3.new(0, 2, 0))
	end
	-- outside the windows of whatever building the player is in
	local house = player:GetAttribute("House")
	if house and house ~= "" then
		for _, pp in ipairs(CollectionService:GetTagged("PeekPoint")) do
			if pp:GetAttribute("House") == house then
				table.insert(list, pp.Position - Vector3.new(0, 0.5, 0))
			end
		end
	end
	return list
end

-- a spot the player can see (in front of them, not dead centre), at the right distance
local function pickSpot(player, minD, maxD)
	local hrp = hrpOf(player)
	if not hrp then
		return nil
	end
	local look = hrp.CFrame.LookVector
	local eye = hrp.Position + Vector3.new(0, 1.5, 0)
	local inside = (player:GetAttribute("House") or "") ~= ""
	local best, bestScore
	local ignore = { body }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	for _, pos in ipairs(candidates(player)) do
		local off = pos - hrp.Position
		local flat = Vector3.new(off.X, 0, off.Z)
		local d = flat.Magnitude
		local okDist = d >= minD and d <= maxD
		if inside then
			okDist = d >= 6 and d <= 40
		end
		if okDist then
			local angle = math.deg(math.acos(math.clamp(look:Dot(flat.Unit), -1, 1)))
			if angle > 12 and angle < 65 and clearLine(eye, pos + Vector3.new(0, 9, 0), ignore) then
				-- prefer the edge of vision and the far side of the range
				local score = angle + d * 0.2 + math.random() * 20
				if not bestScore or score > bestScore then
					best, bestScore = pos, score
				end
			end
		end
	end
	return best
end

---------------------------------------------------------------- sightings
-- Ask the Watcher to appear for this player. Returns true if it found a place to stand.
function WatcherService.Appear(player)
	if show or not body or not LifeService.IsAlive(player) then
		return false
	end
	local phase = gameState:GetAttribute("Phase")
	local minD = (phase == "Day") and W.DAY_MIN_DIST or W.MIN_DIST
	local spot = pickSpot(player, minD, W.MAX_DIST + (phase == "Day" and 40 or 0))
	if not spot then
		return false
	end
	local hrp = hrpOf(player)
	body:PivotTo(CFrame.lookAt(spot, Vector3.new(hrp.Position.X, spot.Y, hrp.Position.Z)))
	setVisible(true)
	show = { player = player, start = os.clock(), stare = 0, seen = false }
	remotes.Fx:FireClient(player, "watcher", spot)
	return true
end

local function vanish(reason)
	if not show then
		return
	end
	local s = show
	show = nil
	setVisible(false)
	task.delay(0.4, function()
		if body and not show then
			body:PivotTo(CFrame.new(0, -500, 0))
		end
	end)
	if s.seen and s.player.Parent then
		local marked = (s.player:GetAttribute("Marked") or 0) + 1
		s.player:SetAttribute("Marked", marked)
		if marked == 1 or marked == 3 then
			remotes.Fx:FireClient(s.player, "watched", marked)
		end
	end
end

function WatcherService.Showing()
	return show ~= nil
end

function WatcherService.Hide()
	vanish("forced")
end

function WatcherService.Init(deps)
	LifeService = deps.LifeService
	remotes = deps.Remotes
	gameState = deps.GameState
	body = WatcherService.BuildBody(workspace, CFrame.new(0, -500, 0))
	setVisible(false, true)
	CollectionService:AddTag(body, "Creature")

	task.spawn(function()
		while true do
			task.wait(0.2)
			if show then
				local hrp = hrpOf(show.player)
				if not hrp or not LifeService.IsAlive(show.player) then
					vanish("gone")
				else
					local pos = body:GetPivot().Position
					local off = pos + Vector3.new(0, 9, 0) - (hrp.Position + Vector3.new(0, 1.5, 0))
					local flatD = Vector3.new(off.X, 0, off.Z).Magnitude
					local look = hrp.CFrame.LookVector
					local angle = math.deg(math.acos(math.clamp(look:Dot(Vector3.new(off.X, 0, off.Z).Unit), -1, 1)))
					-- it keeps facing you
					body:PivotTo(CFrame.lookAt(pos, Vector3.new(hrp.Position.X, pos.Y, hrp.Position.Z)))
					if angle < 25 then
						show.seen = true
					end
					if angle < 12 then
						show.stare = show.stare + 0.2
					end
					if flatD < W.VANISH_DIST and (show.player:GetAttribute("House") or "") == "" then
						vanish("approached")
					elseif show.stare > W.STARE_LIMIT then
						vanish("stared")
					elseif os.clock() - show.start > W.SHOW_TIME then
						vanish("timeout")
					end
				end
			end
		end
	end)
end

return WatcherService
