-- STAYVILLE: hiding. Wardrobes, closets, under beds, in the bathtub behind the curtain, the
-- diner's pantry and restroom stall. Press E at a hiding spot to get in; E or Space to get out.
-- Hidden players are invisible and silent to the creatures... unless the Smiler watched you
-- climb in. Then it comes and checks.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local HideService = {}

local remotes
local occupant = {} -- spot -> player
local spotOf = {}   -- player -> spot
local saved = {}    -- player -> { [part] = transparency }

local KIND_TEXT = {
	Wardrobe = "Hide in the wardrobe",
	UnderBed = "Hide under the bed",
	Tub = "Hide in the tub",
	Closet = "Hide in the closet",
	Pantry = "Hide in the pantry",
	Stall = "Hide in the stall",
}

local function setInvisible(player, on)
	local char = player.Character
	if not char then
		return
	end
	if on then
		saved[player] = {}
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then
				saved[player][d] = d.Transparency
				d.Transparency = 1
			end
		end
	else
		for part, t in pairs(saved[player] or {}) do
			if part.Parent then
				part.Transparency = t
			end
		end
		saved[player] = nil
	end
end

function HideService.SpotOf(player)
	return spotOf[player]
end

function HideService.IsHidden(player)
	return spotOf[player] ~= nil
end

-- where you climb out (in front of the furniture)
local function exitCFrame(spot)
	local front = spot.CFrame * CFrame.new(0, 0, -(spot.Size.Z / 2 + 2.4))
	return CFrame.new(front.Position.X, spot.Position.Y - spot.Size.Y / 2 + 3, front.Position.Z)
end
HideService.ExitCFrame = exitCFrame

function HideService.Leave(player)
	local spot = spotOf[player]
	if not spot then
		return
	end
	spotOf[player] = nil
	occupant[spot] = nil
	player:SetAttribute("Hidden", nil)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	setInvisible(player, false)
	if hrp then
		hrp.CFrame = exitCFrame(spot)
		hrp.Anchored = false
	end
	if hum then
		hum.WalkSpeed = 16
	end
	local pp = spot:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Enabled = true
	end
end

local function enter(player, spot)
	if occupant[spot] or spotOf[player] then
		return
	end
	if player:GetAttribute("Alive") ~= true then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 or hum.SeatPart then
		return
	end
	occupant[spot] = player
	spotOf[player] = spot
	player:SetAttribute("Hidden", spot:GetAttribute("Kind") or "Hiding")
	player:SetAttribute("Sprinting", false)
	hrp.Anchored = true
	hrp.CFrame = spot.CFrame
	hum.WalkSpeed = 0
	setInvisible(player, true)
	local pp = spot:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Enabled = false
	end
	remotes.Fx:FireClient(player, "hidden", spot)
end

function HideService.Init(remoteFolder)
	remotes = remoteFolder
	local n = 0
	for _, spot in ipairs(CollectionService:GetTagged("HidingSpot")) do
		n = n + 1
		local pp = Instance.new("ProximityPrompt")
		pp.KeyboardKeyCode = Enum.KeyCode.E
		pp.ActionText = KIND_TEXT[spot:GetAttribute("Kind") or ""] or "Hide"
		pp.ObjectText = ""
		pp.HoldDuration = 0.35
		pp.MaxActivationDistance = 7
		pp.RequiresLineOfSight = false
		pp.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		pp.Parent = spot
		pp.Triggered:Connect(function(player)
			enter(player, spot)
		end)
	end
	remotes.LeaveHide.OnServerEvent:Connect(function(player)
		HideService.Leave(player)
	end)
	local function cleanup(player)
		local spot = spotOf[player]
		if spot then
			occupant[spot] = nil
			local pp = spot:FindFirstChildOfClass("ProximityPrompt")
			if pp then
				pp.Enabled = true
			end
		end
		spotOf[player] = nil
		saved[player] = nil
	end
	Players.PlayerRemoving:Connect(cleanup)
	Players.PlayerAdded:Connect(function(p)
		p.CharacterRemoving:Connect(function()
			cleanup(p)
			p:SetAttribute("Hidden", nil)
		end)
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		p.CharacterRemoving:Connect(function()
			cleanup(p)
			p:SetAttribute("Hidden", nil)
		end)
	end
	print(("[Stayville] %d hiding spots"):format(n))
end

return HideService
