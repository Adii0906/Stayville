-- STAYVILLE: who is alive, what happens when the monster catches you, and ghosts.
-- Player attributes: Alive (bool), House (string, set by HouseService), Sprinting (bool, from client)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local LifeService = {}

local remotes, state
local onAllDead = {}
local onCatch = {}
local hideService

local function setCount()
	local alive, total = 0, 0
	for _, p in ipairs(Players:GetPlayers()) do
		total = total + 1
		if p:GetAttribute("Alive") then
			alive = alive + 1
		end
	end
	state:SetAttribute("AliveCount", alive)
	state:SetAttribute("PlayerCount", total)
	return alive, total
end
LifeService.Count = setCount

local function styleCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	local alive = player:GetAttribute("Alive")
	hum.WalkSpeed = alive and Config.WALK_SPEED or 20
	if not alive then
		task.wait(1) -- let accessories finish loading
		-- ghost: see-through, no name, can't be targeted, can't use doors
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				d.Transparency = math.max(d.Transparency, 0.72)
				d.CastShadow = false
				d.Material = Enum.Material.ForceField
				d.Color = Color3.fromRGB(170, 200, 255)
			elseif d:IsA("Decal") then
				d.Transparency = 0.8
			end
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local ghostAsset = ServerStorage:FindFirstChild("Stayville_Ghost", true)
		local ghostInner = ghostAsset and ghostAsset:FindFirstChild("Ghostaa", true)
		if hrp and ghostInner and ghostInner:IsA("Model") and not char:FindFirstChild("StayvilleGhostModel") then
			local ghost = ghostInner:Clone()
			ghost.Name = "StayvilleGhostModel"
			ghost:ScaleTo(ghost:GetScale() * 0.45)
			ghost.Parent = char
			local _, size = ghost:GetBoundingBox()
			local groundOffset = CFrame.new(0, -size.Y * 0.42, 0)
			ghost:PivotTo(hrp.CFrame * groundOffset)
			for _, d in ipairs(ghost:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = false
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.Transparency = math.max(d.Transparency, 0.45)
					d.Material = Enum.Material.ForceField
					d.Color = Color3.fromRGB(170, 210, 255)
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = hrp
					weld.Part1 = d
					weld.Parent = d
				elseif d:IsA("Decal") then
					d.Transparency = 0.55
				end
			end
		end
		char:SetAttribute("Ghost", true)
	end
end

function LifeService.IsAlive(player)
	return player and player:GetAttribute("Alive") == true
end

function LifeService.AliveList()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Alive") and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(list, p)
			end
		end
	end
	return list
end

-- Called by the monster. Returns true if the catch happened.
function LifeService.SetHideService(hs)
	hideService = hs
end

function LifeService.OnCatch(fn)
	table.insert(onCatch, fn)
end

function LifeService.Catch(player, monsterModel)
	if not LifeService.IsAlive(player) then
		return false
	end
	if hideService and hideService.IsHidden(player) then
		hideService.Leave(player)
	end
	for _, fn in ipairs(onCatch) do
		task.spawn(fn, player, monsterModel)
	end
	player:SetAttribute("Alive", false)
	player:SetAttribute("Sprinting", false)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
	end
	remotes.Caught:FireAllClients(player, monsterModel)
	local alive = setCount()
	task.delay(2.4, function()
		if hum and hum.Parent then
			hum.Health = 0
		end
	end)
	if alive == 0 then
		for _, fn in ipairs(onAllDead) do
			task.spawn(fn)
		end
	end
	return true
end

function LifeService.OnAllDead(fn)
	table.insert(onAllDead, fn)
end

-- New round: everyone alive and back in the square
function LifeService.ReviveAll()
	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("Alive", true)
		p:SetAttribute("Marked", 0)
		p:SetAttribute("Sprinting", false)
		task.spawn(function()
			p:LoadCharacter()
		end)
	end
	setCount()
end

function LifeService.Init(remoteFolder, gameState)
	remotes = remoteFolder
	state = gameState
	Players.RespawnTime = Config.RESPAWN_TIME

	local function onPlayer(player)
		-- late joiners play if it's still daytime, otherwise they watch until the next round
		local phase = state:GetAttribute("Phase")
		local canPlay = phase == "Lobby" or phase == "Intro" or phase == "Day" or phase == "Loading" or phase == nil
		player:SetAttribute("Alive", canPlay)
		player:SetAttribute("House", "")
		player:SetAttribute("Sprinting", false)
		player.CharacterAdded:Connect(function(char)
			styleCharacter(player, char)
		end)
		if player.Character then
			styleCharacter(player, player.Character)
		end
		setCount()
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			local alive, total = setCount()
			local phase = state:GetAttribute("Phase")
			if total > 0 and alive == 0 and (phase == "Day" or phase == "Dusk" or phase == "Night" or phase == "Dawn") then
				for _, fn in ipairs(onAllDead) do
					task.spawn(fn)
				end
			end
		end)
	end)

	remotes.Sprint.OnServerEvent:Connect(function(player, on)
		player:SetAttribute("Sprinting", on == true and LifeService.IsAlive(player))
	end)
	remotes.Crouch.OnServerEvent:Connect(function(player, on)
		player:SetAttribute("Crouching", on == true)
	end)
end

return LifeService
