-- STAYVILLE: things you find in town each morning.
--   Flashlight : click to toggle. The battery runs down. Its colour is your cosmetic.
--   Battery    : refills your flashlight.
--   Charm      : click near a door: the knockers pass that door by tonight.
--   Boards     : click near a window: boarded up, nothing can see in.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local I = Config.Items

local ItemService = {}
local DataService, HouseService, remotes
local folder

local ICON = { Flashlight = "F", Battery = "B", Charm = "C", Boards = "W" }
local COLOR = {
	Flashlight = Color3.fromRGB(240, 220, 140),
	Battery = Color3.fromRGB(120, 220, 120),
	Charm = Color3.fromRGB(200, 150, 255),
	Boards = Color3.fromRGB(190, 150, 100),
}

local function lightColor(player)
	local id = player:GetAttribute("Light") or "Warm"
	for _, c in ipairs(Config.Shop.COSMETICS) do
		if c.id == id then
			return Color3.fromRGB(c.color[1], c.color[2], c.color[3])
		end
	end
	return Color3.fromRGB(255, 230, 190)
end

local function carried(player)
	local n = 0
	for _, holder in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then
					n = n + 1
				end
			end
		end
	end
	return n
end

local function findTool(player, name)
	for _, holder in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		if holder then
			local t = holder:FindFirstChild(name)
			if t and t:IsA("Tool") then
				return t
			end
		end
	end
	return nil
end

local function handle(tool, size, color, mat)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = size
	h.Color = color
	h.Material = mat or Enum.Material.SmoothPlastic
	h.CanCollide = false
	h.Massless = true
	h.Parent = tool
	return h
end

---------------------------------------------------------------- the tools
local function makeFlashlight(player)
	local tool = Instance.new("Tool")
	tool.Name = "Flashlight"
	tool.ToolTip = "Click to switch on/off"
	tool.CanBeDropped = false
	tool:SetAttribute("Battery", I.FLASHLIGHT_BATTERY)
	local h = handle(tool, Vector3.new(0.45, 0.45, 1.6), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
	local lens = Instance.new("SpotLight")
	lens.Face = Enum.NormalId.Front
	lens.Angle = 50
	lens.Range = 48
	lens.Brightness = 3
	lens.Shadows = true
	lens.Color = lightColor(player)
	lens.Enabled = false
	lens.Parent = h
	tool.Activated:Connect(function()
		if tool:GetAttribute("Battery") <= 0 then
			remotes.Notify:FireClient(player, "The battery is dead.", "warn")
			return
		end
		lens.Enabled = not lens.Enabled
	end)
	tool.Unequipped:Connect(function()
		lens.Enabled = false
	end)
	return tool
end

local function makeCharm()
	local tool = Instance.new("Tool")
	tool.Name = "Charm"
	tool.ToolTip = "Click near a closed door to protect it tonight"
	tool.CanBeDropped = false
	handle(tool, Vector3.new(0.8, 1, 0.2), Color3.fromRGB(180, 140, 220), Enum.Material.Wood)
	tool.Activated:Connect(function()
		local player = Players:GetPlayerFromCharacter(tool.Parent)
		local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return
		end
		local best, bestD
		for _, rec in ipairs(HouseService.GetDoors()) do
			local d = (rec.panel.Position - hrp.Position).Magnitude
			if d < 9 and (not bestD or d < bestD) then
				best, bestD = rec, d
			end
		end
		if not best then
			remotes.Notify:FireClient(player, "Stand next to a door.", "info")
			return
		end
		best.panel:SetAttribute("Charmed", true)
		local mark = Instance.new("Part")
		mark.Name = "CharmMark"
		mark.Anchored = true
		mark.CanCollide = false
		mark.CanQuery = false
		mark.Size = Vector3.new(0.8, 1, 0.1)
		mark.Color = Color3.fromRGB(180, 140, 220)
		mark.Material = Enum.Material.Neon
		mark.CFrame = best.closedCf * CFrame.new(0, 2.6, -0.3)
		mark.Parent = folder
		CollectionService:AddTag(mark, "CharmMark")
		tool:Destroy()
		remotes.Notify:FireClient(player, "The charm hangs on the " .. best.name:lower() .. " door. It won't last past dawn.", "good")
	end)
	return tool
end

local function makeBoards()
	local tool = Instance.new("Tool")
	tool.Name = "Boards"
	tool.ToolTip = "Click near a window to board it up"
	tool.CanBeDropped = false
	handle(tool, Vector3.new(0.4, 0.3, 3), Color3.fromRGB(140, 110, 80), Enum.Material.WoodPlanks)
	tool.Activated:Connect(function()
		local player = Players:GetPlayerFromCharacter(tool.Parent)
		local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return
		end
		local best, bestD
		for _, g in ipairs(CollectionService:GetTagged("WindowGlass")) do
			if not g:GetAttribute("Boarded") then
				local d = (g.Position - hrp.Position).Magnitude
				if d < 8 and (not bestD or d < bestD) then
					best, bestD = g, d
				end
			end
		end
		if not best then
			remotes.Notify:FireClient(player, "Stand next to a window.", "info")
			return
		end
		best:SetAttribute("Boarded", true)
		local side = (hrp.Position - best.Position):Dot(best.CFrame.LookVector) > 0 and -1 or 1
		for i, ang in ipairs({ 9, -7, 4 }) do
			local b = Instance.new("Part")
			b.Name = "Board"
			b.Anchored = true
			b.Size = Vector3.new(best.Size.X + 1.2, 0.8, 0.25)
			b.Color = Color3.fromRGB(130, 100, 72)
			b.Material = Enum.Material.WoodPlanks
			b.CFrame = best.CFrame * CFrame.new(0, -best.Size.Y / 2 + i * best.Size.Y / 4, side * 0.3) * CFrame.Angles(0, 0, math.rad(ang))
			b.Parent = folder
			CollectionService:AddTag(b, "PlacedBoard")
		end
		tool:Destroy()
		remotes.Notify:FireClient(player, "Window boarded up.", "good")
	end)
	return tool
end

local function makeBattery()
	local tool = Instance.new("Tool")
	tool.Name = "Battery"
	tool.ToolTip = "Click to put it in your flashlight"
	tool.CanBeDropped = false
	handle(tool, Vector3.new(0.4, 0.8, 0.4), Color3.fromRGB(120, 200, 120), Enum.Material.Metal)
	tool.Activated:Connect(function()
		local player = Players:GetPlayerFromCharacter(tool.Parent)
		local light = player and findTool(player, "Flashlight")
		if not light then
			remotes.Notify:FireClient(player, "You need a flashlight.", "info")
			return
		end
		light:SetAttribute("Battery", I.FLASHLIGHT_BATTERY)
		tool:Destroy()
		remotes.Notify:FireClient(player, "Flashlight recharged.", "good")
	end)
	return tool
end

local MAKERS = { Flashlight = makeFlashlight, Charm = makeCharm, Boards = makeBoards, Battery = makeBattery }

function ItemService.Give(player, item)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end
	if item == "Battery" then
		local light = findTool(player, "Flashlight")
		if light then
			light:SetAttribute("Battery", I.FLASHLIGHT_BATTERY)
			remotes.Notify:FireClient(player, "Flashlight recharged.", "good")
			return true
		end
	end
	if carried(player) >= I.MAX_CARRY then
		remotes.Notify:FireClient(player, "Your hands are full (" .. I.MAX_CARRY .. " items).", "warn")
		return false
	end
	local maker = MAKERS[item]
	if not maker then
		return false
	end
	maker(player).Parent = backpack
	return true
end

---------------------------------------------------------------- pickups around town
local function spots()
	local list = {}
	for _, rec in ipairs(HouseService.GetDoors()) do
		table.insert(list, rec.inside.Position + Vector3.new(0, 0.6, 0))
	end
	for _, n in ipairs(CollectionService:GetTagged("WanderNode")) do
		table.insert(list, n.Position - Vector3.new(0, 1, 0))
	end
	return list
end

local function spawnPickup(item, pos)
	local p = Instance.new("Part")
	p.Name = "Pickup_" .. item
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(1.2, 1.2, 1.2)
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = COLOR[item]
	p.CFrame = CFrame.new(pos + Vector3.new(math.random(-20, 20) / 10, 0.4, math.random(-20, 20) / 10))
	p:SetAttribute("Item", item)
	p.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = COLOR[item]
	light.Range = 6
	light.Brightness = 0.6
	light.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(34, 34)
	bb.StudsOffset = Vector3.new(0, 1.6, 0)
	bb.MaxDistance = 45
	bb.AlwaysOnTop = true
	bb.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 0.3
	t.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
	t.Text = ICON[item]
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = COLOR[item]
	t.Parent = bb
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Pick up " .. item
	pp.ObjectText = ""
	pp.MaxActivationDistance = 7
	pp.RequiresLineOfSight = false
	pp.Parent = p
	pp.Triggered:Connect(function(player)
		if player:GetAttribute("Alive") ~= true or not p.Parent then
			return
		end
		if ItemService.Give(player, item) then
			p:Destroy()
			remotes.Fx:FireClient(player, "pickup")
		end
	end)
	CollectionService:AddTag(p, "Pickup")
	return p
end

ItemService.SpawnPickup = function(item, pos)
	return spawnPickup(item, pos)
end

local function weighted()
	local bag = {}
	for item, w in pairs(I.WEIGHTS) do
		for _ = 1, w do
			table.insert(bag, item)
		end
	end
	return bag[math.random(1, #bag)]
end

-- a fresh batch every morning (old ones fade away)
function ItemService.NewDay(playerCount)
	for _, p in ipairs(CollectionService:GetTagged("Pickup")) do
		if p.Parent == folder then
			p:Destroy()
		end
	end
	local list = spots()
	local n = I.PER_DAY + math.max(0, (playerCount or 1) - 1) * 2
	for _ = 1, math.min(n, #list) do
		local i = math.random(1, #list)
		spawnPickup(weighted(), list[i])
		table.remove(list, i)
	end
end

function ItemService.ClearCharms()
	for _, rec in ipairs(HouseService.GetDoors()) do
		rec.panel:SetAttribute("Charmed", nil)
	end
	for _, m in ipairs(CollectionService:GetTagged("CharmMark")) do
		m:Destroy()
	end
end

function ItemService.ResetRound()
	ItemService.ClearCharms()
	for _, b in ipairs(CollectionService:GetTagged("PlacedBoard")) do
		b:Destroy()
	end
	for _, g in ipairs(CollectionService:GetTagged("WindowGlass")) do
		g:SetAttribute("Boarded", nil)
	end
	for _, p in ipairs(CollectionService:GetTagged("Pickup")) do
		p:Destroy()
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		for _, holder in ipairs({ pl:FindFirstChildOfClass("Backpack"), pl.Character }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and MAKERS[t.Name] then
						t:Destroy()
					end
				end
			end
		end
	end
end

function ItemService.Init(deps)
	DataService = deps.DataService
	HouseService = deps.HouseService
	remotes = deps.Remotes
	folder = Instance.new("Folder")
	folder.Name = "Items"
	folder.Parent = workspace
	-- flashlight batteries drain while switched on
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in ipairs(Players:GetPlayers()) do
				local light = pl.Character and pl.Character:FindFirstChild("Flashlight")
				if light then
					local lens = light:FindFirstChild("Handle") and light.Handle:FindFirstChildOfClass("SpotLight")
					if lens and lens.Enabled then
						local b = (light:GetAttribute("Battery") or 0) - 1
						light:SetAttribute("Battery", math.max(0, b))
						if b <= 0 then
							lens.Enabled = false
							remotes.Notify:FireClient(pl, "Your flashlight dies.", "warn")
						elseif b < 15 and math.random() < 0.3 then
							lens.Enabled = false
							task.delay(0.15, function()
								if lens.Parent and (light:GetAttribute("Battery") or 0) > 0 then
									lens.Enabled = true
								end
							end)
						end
					end
				end
			end
		end
	end)
end

return ItemService
