-- STAYVILLE: progression and menus.
--   top-left  : level, XP bar, coins, revive tokens
--   right     : survivors list (where each friend is: the Mimic can't fake this), truck parts
--   lobby     : countdown, READY button, role picker
--   buttons   : Journal (J), Shop (B), Settings; ghost tools (G signal, revive token)
--   popups    : rewards, level ups, first-time hints
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lore = require(Shared:WaitForChild("Lore"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gameState = ReplicatedStorage:WaitForChild("GameState")
local player = Players.LocalPlayer

local INK = Color3.fromRGB(232, 226, 212)
local DIM = Color3.fromRGB(150, 146, 138)
local PANEL = Color3.fromRGB(16, 15, 14)
local ACCENT = Color3.fromRGB(214, 168, 92)
local GOOD = Color3.fromRGB(120, 200, 130)
local BAD = Color3.fromRGB(220, 90, 80)

local gui = Instance.new("ScreenGui")
gui.Name = "StayvilleMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
	return o
end
local function stroke(o, c, t)
	new("UIStroke", { Color = c or Color3.fromRGB(70, 66, 60), Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end
local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamMedium
	props.TextColor3 = props.TextColor3 or INK
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, parent)
end
local function button(props, parent)
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.fromRGB(42, 39, 36)
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or INK
	props.AutoButtonColor = true
	local b = new("TextButton", props, parent)
	corner(b, 6)
	return b
end
local function isMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local function cinematic()
	local cam = workspace.CurrentCamera
	return cam and cam:GetAttribute("Cinematic")
end
local function phase()
	return gameState:GetAttribute("Phase") or "Lobby"
end
local function inRound()
	local ph = phase()
	return ph == "Day" or ph == "Dusk" or ph == "Night" or ph == "Dawn"
end
local function csvSet(s)
	local t = {}
	for id in string.gmatch(s or "", "[^,]+") do
		t[id] = true
	end
	return t
end

new("UIScale", { Name = "Scale" }, gui)
local function rescale()
	local cam = workspace.CurrentCamera
	if cam then
		gui.Scale.Scale = math.clamp(math.min(cam.ViewportSize.X / 1280, cam.ViewportSize.Y / 720), 0.6, 1.25)
	end
end
rescale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
end

---------------------------------------------------------------- profile bar (top-left)
local bar = corner(new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(250, 58), BackgroundColor3 = PANEL, BackgroundTransparency = 0.25 }, gui), 8)
local lvl = text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(120, 20), TextSize = 16, Font = Enum.Font.GothamBold }, bar)
local coins = text({ Position = UDim2.fromOffset(120, 6), Size = UDim2.fromOffset(120, 20), TextSize = 15, TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Right }, bar)
local xpBack = corner(new("Frame", { Position = UDim2.fromOffset(10, 32), Size = UDim2.fromOffset(230, 8), BackgroundColor3 = Color3.fromRGB(40, 38, 35) }, bar), 4)
local xpFill = corner(new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, xpBack), 4)
local subline = text({ Position = UDim2.fromOffset(10, 41), Size = UDim2.fromOffset(230, 14), TextSize = 11, TextColor3 = DIM }, bar)

local function refreshBar()
	local L = player:GetAttribute("Level") or 1
	local xp, nx = player:GetAttribute("XP") or 0, player:GetAttribute("XPNext") or 150
	lvl.Text = "Level " .. L .. (player:GetAttribute("VIP") and "  VIP" or "")
	coins.Text = (player:GetAttribute("Coins") or 0) .. " coins"
	xpFill.Size = UDim2.fromScale(math.clamp(xp / math.max(nx, 1), 0, 1), 1)
	local tokens = player:GetAttribute("ReviveTokens") or 0
	subline.Text = (player:GetAttribute("Role") or "Mechanic") .. "  |  " .. xp .. "/" .. nx .. " XP" .. (tokens > 0 and ("  |  " .. tokens .. " revive") or "")
end
for _, a in ipairs({ "Level", "XP", "XPNext", "Coins", "VIP", "ReviveTokens", "Role" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshBar)
end
refreshBar()

---------------------------------------------------------------- right side: survivors + truck
local side = corner(new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 150), Size = UDim2.fromOffset(210, 40), BackgroundColor3 = PANEL, BackgroundTransparency = 0.3, AutomaticSize = Enum.AutomaticSize.Y }, gui), 8)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, side)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, side)
local truckLine = text({ Size = UDim2.new(1, 0, 0, 18), TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = ACCENT, LayoutOrder = 0 }, side)
text({ Size = UDim2.new(1, 0, 0, 16), TextSize = 11, TextColor3 = DIM, Text = "SURVIVORS (who is really outside?)", LayoutOrder = 1 }, side)
local rows = {}

local function where(p)
	if p:GetAttribute("Alive") == false then
		return "ghost", DIM
	end
	local h = p:GetAttribute("House")
	if h and h ~= "" then
		return "in " .. h, GOOD
	end
	return "outside", Color3.fromRGB(230, 190, 120)
end

local function refreshSide()
	side.Visible = inRound() and not cinematic()
	local parts, total = gameState:GetAttribute("PartsInstalled") or 0, gameState:GetAttribute("PartsTotal") or 4
	truckLine.Text = parts >= total and "TRUCK READY: hold F at the gas station" or ("Truck parts: " .. parts .. "/" .. total)
	local seen = {}
	for i, p in ipairs(Players:GetPlayers()) do
		seen[p] = true
		local r = rows[p]
		if not r then
			r = text({ Size = UDim2.new(1, 0, 0, 16), TextSize = 13, RichText = true }, side)
			rows[p] = r
		end
		r.LayoutOrder = 10 + i
		local w, c = where(p)
		r.TextColor3 = c
		r.Text = p.DisplayName .. "  <font color=\"#8a867f\">" .. w .. "</font>"
	end
	for p, r in pairs(rows) do
		if not seen[p] then
			r:Destroy()
			rows[p] = nil
		end
	end
end

---------------------------------------------------------------- reward popups
local popups = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(360, 200), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, popups)
local function popup(msg, color, seconds)
	local l = text({ Size = UDim2.fromOffset(360, 26), TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = color or ACCENT, Text = msg, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5 }, popups)
	task.delay(seconds or 3, function()
		TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.7)
		l:Destroy()
	end)
end
remotes.Reward.OnClientEvent:Connect(function(amount, reason, newLevel)
	if amount and amount > 0 then
		popup("+" .. amount .. " XP  " .. (reason or ""), ACCENT)
	elseif reason and reason ~= "" then
		popup(reason, INK)
	end
	if newLevel then
		popup("LEVEL " .. newLevel .. "!", GOOD, 4)
	end
end)

---------------------------------------------------------------- windows
local windows = {}
local function window(name, title)
	local w = corner(new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 430), BackgroundColor3 = PANEL, BackgroundTransparency = 0.05, Visible = false, ZIndex = 50 }, gui), 10)
	stroke(w, ACCENT, 1)
	text({ Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(400, 28), TextSize = 22, Font = Enum.Font.SpecialElite, Text = title, ZIndex = 51 }, w)
	local close = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(32, 28), Text = "X", ZIndex = 51 }, w)
	close.Activated:Connect(function()
		w.Visible = false
	end)
	local body = new("ScrollingFrame", { Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 51 }, w)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	windows[name] = w
	return w, body
end
local function clearBody(body)
	for _, c in ipairs(body:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end
local function toggle(name, fill)
	local w = windows[name]
	local show = not w.Visible
	for _, o in pairs(windows) do
		o.Visible = false
	end
	if show and fill then
		fill()
	end
	w.Visible = show
end

local function card(body, height, order)
	local c = corner(new("Frame", { Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = Color3.fromRGB(28, 26, 24), LayoutOrder = order or 0, ZIndex = 52, AutomaticSize = Enum.AutomaticSize.Y }, body), 6)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, c)
	return c
end
local function para(parent, str, size, color, y, h)
	return text({ Position = UDim2.fromOffset(0, y or 0), Size = UDim2.new(1, 0, 0, h or 18), TextSize = size or 14, TextColor3 = color or INK, Text = str, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 53, AutomaticSize = Enum.AutomaticSize.Y }, parent)
end

---------------------------------------------------------------- journal
local _, journalBody = window("Journal", "Journal")
local journalTab = "Creatures"
local function fillJournal()
	clearBody(journalBody)
	local tabs = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, LayoutOrder = 0, ZIndex = 52 }, journalBody)
	for i, name in ipairs({ "Creatures", "Notes", "Stats" }) do
		local b = button({ Position = UDim2.fromOffset((i - 1) * 130, 0), Size = UDim2.fromOffset(122, 28), Text = name, TextSize = 14, ZIndex = 53, BackgroundColor3 = journalTab == name and Color3.fromRGB(90, 70, 40) or nil }, tabs)
		b.Activated:Connect(function()
			journalTab = name
			fillJournal()
		end)
	end
	if journalTab == "Creatures" then
		local known = csvSet(player:GetAttribute("Bestiary"))
		for i, c in ipairs(Lore.CREATURES) do
			local cc = card(journalBody, 40, i)
			if known[c.id] then
				para(cc, c.name, 17, ACCENT, 0, 20).Font = Enum.Font.GothamBold
				para(cc, c.text, 13, INK, 24)
				para(cc, "Survive: " .. c.survive, 13, GOOD, 64)
			else
				para(cc, "??? (survive a night with it to learn more)", 15, DIM, 0)
			end
		end
	elseif journalTab == "Notes" then
		local found = csvSet(player:GetAttribute("NotesFound"))
		local n = 0
		for _ in pairs(found) do
			n = n + 1
		end
		para(card(journalBody, 24, 1), n .. " / " .. #Lore.NOTES .. " notes found. They're hidden in houses and the woods (press R to read).", 13, DIM)
		for i, note in ipairs(Lore.NOTES) do
			local cc = card(journalBody, 30, i + 1)
			if found[note.id] then
				para(cc, "\"" .. note.text .. "\"", 14, INK).Font = Enum.Font.SpecialElite
			else
				para(cc, "Note " .. i .. ": not found yet", 14, DIM)
			end
		end
	else
		local cc = card(journalBody, 80, 1)
		para(cc, ("Level %d\nNights survived: %d\nEscapes: %d\nDaily streak: %d days\nRevive tokens: %d"):format(
			player:GetAttribute("Level") or 1, player:GetAttribute("StatNights") or 0, player:GetAttribute("StatEscapes") or 0,
			player:GetAttribute("DailyStreak") or 0, player:GetAttribute("ReviveTokens") or 0), 15, INK, 0, 100)
	end
end

---------------------------------------------------------------- shop
local _, shopBody = window("Shop", "Shop")
local function prompt(kind, id)
	if not id or id == 0 then
		popup("Not set up yet (owner: add the ID in Config.Shop)", BAD, 3)
		return
	end
	if kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, id)
	else
		MarketplaceService:PromptProductPurchase(player, id)
	end
end
local function fillShop()
	clearBody(shopBody)
	local S = Config.Shop
	local function robuxRow(order, title, desc, kind, id)
		local cc = card(shopBody, 54, order)
		para(cc, title, 16, ACCENT, 0, 20).Font = Enum.Font.GothamBold
		para(cc, desc, 13, DIM, 22)
		local b = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.fromOffset(110, 30), Text = "Buy", TextSize = 14, ZIndex = 54, BackgroundColor3 = Color3.fromRGB(40, 90, 50) }, cc)
		b.Activated:Connect(function()
			prompt(kind, id)
		end)
	end
	if not player:GetAttribute("VIP") then
		robuxRow(1, "VIP pass", "+25% coins forever, gold flashlight, VIP tag.", "pass", S.GAMEPASS_VIP)
	end
	robuxRow(2, "Revive", "Come back to life while you're a ghost. Kept as a token if you're alive.", "product", S.PRODUCT_REVIVE)
	robuxRow(3, S.COIN_PACKS.small .. " coins", "For flashlight colours.", "product", S.PRODUCT_COINS_SMALL)
	robuxRow(4, S.COIN_PACKS.big .. " coins", "Best value.", "product", S.PRODUCT_COINS_BIG)
	para(card(shopBody, 24, 5), "FLASHLIGHT COLOURS (coins)", 13, DIM)
	local owned = csvSet(player:GetAttribute("Owned"))
	local equipped = player:GetAttribute("Light") or "Warm"
	for i, c in ipairs(S.COSMETICS) do
		local cc = card(shopBody, 40, 10 + i)
		corner(new("Frame", { Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(c.color[1], c.color[2], c.color[3]), ZIndex = 54 }, cc), 12)
		local l = para(cc, c.name, 15, INK, 2)
		l.Position = UDim2.fromOffset(34, 2)
		local label, enabled = "Buy " .. c.price, true
		if equipped == c.id then
			label, enabled = "Equipped", false
		elseif owned[c.id] or c.price == 0 or (c.price < 0 and player:GetAttribute("VIP")) then
			label = "Equip"
		elseif c.price < 0 then
			label, enabled = "VIP only", false
		end
		local b = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(110, 26), Text = label, TextSize = 13, ZIndex = 54 }, cc)
		b.AutoButtonColor = enabled
		if enabled then
			b.Activated:Connect(function()
				remotes.BuyCosmetic:FireServer(c.id)
				task.delay(0.6, function()
					if windows.Shop.Visible then
						fillShop()
					end
				end)
			end)
		end
	end
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function()
	task.delay(1, function()
		if windows.Shop.Visible then
			fillShop()
		end
	end)
end)

---------------------------------------------------------------- settings
local settings = { LowGraphics = false, Shake = true, Hints = true }
local saved = {}
local function applySettings()
	if settings.LowGraphics then
		if saved.shadows == nil then
			saved.shadows = Lighting.GlobalShadows
		end
		Lighting.GlobalShadows = false
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ParticleEmitter") and not d:GetAttribute("KeepLow") then
				d.Enabled = false
				d:SetAttribute("LowOff", true)
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:IsA("PostEffect") and not e:IsA("ColorCorrectionEffect") then
				e.Enabled = false
				e:SetAttribute("LowOff", true)
			end
		end
	else
		if saved.shadows ~= nil then
			Lighting.GlobalShadows = saved.shadows
		end
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:GetAttribute("LowOff") then
				d.Enabled = true
				d:SetAttribute("LowOff", nil)
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:GetAttribute("LowOff") then
				e.Enabled = true
				e:SetAttribute("LowOff", nil)
			end
		end
	end
	player:SetAttribute("NoShake", not settings.Shake)
end
local _, settingsBody = window("Settings", "Settings")
local function fillSettings()
	clearBody(settingsBody)
	local rowsDef = {
		{ "LowGraphics", "Low graphics", "No shadows, fog particles or bloom. Use this on phones and older PCs." },
		{ "Shake", "Camera shake", "Screen shake on scares and knocks." },
		{ "Hints", "Tips", "Short hints while you play." },
	}
	for i, r in ipairs(rowsDef) do
		local cc = card(settingsBody, 50, i)
		para(cc, r[2], 16, INK, 0, 20).Font = Enum.Font.GothamBold
		para(cc, r[3], 12, DIM, 22)
		local b = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.fromOffset(80, 28), Text = settings[r[1]] and "ON" or "OFF", TextSize = 14, ZIndex = 54, BackgroundColor3 = settings[r[1]] and Color3.fromRGB(40, 90, 50) or Color3.fromRGB(70, 40, 40) }, cc)
		b.Activated:Connect(function()
			settings[r[1]] = not settings[r[1]]
			applySettings()
			fillSettings()
		end)
	end
	para(card(settingsBody, 60, 9), "Controls: WASD move, Shift sprint, C crouch, E use / hide, F lock door / install, Q curtains, R read / examine, J journal, B shop, G signal (as a ghost).", 13, DIM)
end
if isMobile() then
	settings.LowGraphics = true
	task.defer(applySettings)
end

---------------------------------------------------------------- menu buttons (bottom-left; big enough to tap)
local dock = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -110), Size = UDim2.fromOffset(330, 44), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, dock)
local function dockButton(label, fn)
	local b = button({ Size = UDim2.fromOffset(100, 42), Text = label, TextSize = 14, BackgroundColor3 = PANEL, BackgroundTransparency = 0.2 }, dock)
	stroke(b)
	b.Activated:Connect(fn)
	return b
end
dockButton("Journal (J)", function()
	toggle("Journal", fillJournal)
end)
dockButton("Shop (B)", function()
	toggle("Shop", fillShop)
end)
dockButton("Settings", function()
	toggle("Settings", fillSettings)
end)

---------------------------------------------------------------- lobby panel
local lobby = corner(new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(560, 200), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, Visible = false }, gui), 10)
stroke(lobby, ACCENT)
local lobbyTitle = text({ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(360, 24), TextSize = 20, Font = Enum.Font.SpecialElite }, lobby)
local lobbySub = text({ Position = UDim2.fromOffset(16, 36), Size = UDim2.fromOffset(360, 18), TextSize = 13, TextColor3 = DIM }, lobby)
local readyBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(150, 44), TextSize = 18 }, lobby)
readyBtn.Activated:Connect(function()
	remotes.Ready:FireServer(not player:GetAttribute("Ready"))
end)
local roleCards = {}
for i, r in ipairs(Config.Roles) do
	local c = button({ Position = UDim2.fromOffset(16 + (i - 1) * 178, 70), Size = UDim2.fromOffset(170, 116), Text = "", BackgroundColor3 = Color3.fromRGB(30, 28, 26) }, lobby)
	local name = text({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 20), TextSize = 16, Font = Enum.Font.GothamBold, Text = r.id }, c)
	local perk = text({ Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, 60), TextSize = 12, TextColor3 = DIM, Text = r.perk, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, c)
	local lock = text({ Position = UDim2.fromOffset(10, 92), Size = UDim2.new(1, -20, 0, 16), TextSize = 12, TextColor3 = BAD }, c)
	c.Activated:Connect(function()
		remotes.ChooseRole:FireServer(r.id)
	end)
	roleCards[i] = { button = c, name = name, perk = perk, lock = lock, role = r }
end
local function refreshLobby()
	local show = phase() == "Lobby" and not cinematic()
	lobby.Visible = show
	if not show then
		return
	end
	local left = math.max(0, math.ceil((gameState:GetAttribute("PhaseEnd") or 0) - workspace:GetServerTimeNow()))
	local count = #Players:GetPlayers()
	lobbyTitle.Text = "Leaving for Stayville in " .. left .. "s"
	lobbySub.Text = (gameState:GetAttribute("ReadyCount") or 0) .. "/" .. count .. " ready  |  " .. (count == 1 and "solo: it'll be quieter. Not easier." or (count .. " players: more of them will come"))
	local ready = player:GetAttribute("Ready")
	readyBtn.Text = ready and "READY" or "Press READY"
	readyBtn.BackgroundColor3 = ready and Color3.fromRGB(40, 110, 60) or Color3.fromRGB(110, 70, 30)
	local L = player:GetAttribute("Level") or 1
	local mine = player:GetAttribute("Role") or "Mechanic"
	for _, rc in ipairs(roleCards) do
		local locked = L < rc.role.level
		rc.lock.Text = locked and ("Unlocks at level " .. rc.role.level) or (mine == rc.role.id and "SELECTED" or "Click to pick")
		rc.lock.TextColor3 = locked and BAD or (mine == rc.role.id and GOOD or DIM)
		rc.button.BackgroundColor3 = mine == rc.role.id and Color3.fromRGB(60, 50, 30) or Color3.fromRGB(30, 28, 26)
	end
end

---------------------------------------------------------------- ghost tools
local ghost = corner(new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Size = UDim2.fromOffset(420, 54), BackgroundColor3 = PANEL, BackgroundTransparency = 0.25, Visible = false }, gui), 8)
local signalBtn = button({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(196, 38), Text = "Signal friends (G)", TextSize = 14 }, ghost)
local reviveBtn = button({ Position = UDim2.fromOffset(214, 8), Size = UDim2.fromOffset(196, 38), TextSize = 14, BackgroundColor3 = Color3.fromRGB(40, 90, 50) }, ghost)
local lastSignal = 0
local function signal()
	if player:GetAttribute("Alive") == false and inRound() and os.clock() - lastSignal > 15 then
		lastSignal = os.clock()
		remotes.GhostSignal:FireServer()
		popup("You reach out from the other side...", Color3.fromRGB(150, 200, 255), 2.5)
	end
end
signalBtn.Activated:Connect(signal)
reviveBtn.Activated:Connect(function()
	if (player:GetAttribute("ReviveTokens") or 0) > 0 then
		remotes.UseToken:FireServer()
	else
		prompt("product", Config.Shop.PRODUCT_REVIVE)
	end
end)
local function refreshGhost()
	local show = player:GetAttribute("Alive") == false and inRound() and not cinematic()
	ghost.Visible = show
	if show then
		local cd = math.max(0, math.ceil(15 - (os.clock() - lastSignal)))
		signalBtn.Text = cd > 0 and ("Signal (" .. cd .. "s)") or "Signal friends (G)"
		local tokens = player:GetAttribute("ReviveTokens") or 0
		reviveBtn.Text = tokens > 0 and ("Revive now (" .. tokens .. ")") or "Buy a revive"
	end
end

---------------------------------------------------------------- hints for new players
local hintLabel = text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 78), Size = UDim2.fromOffset(640, 24), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(255, 236, 190), TextStrokeTransparency = 0.4, TextTransparency = 1 }, gui)
local shownHints = {}
local function hint(key, msg)
	if not settings.Hints or shownHints[key] or (player:GetAttribute("Level") or 1) > 3 then
		return
	end
	shownHints[key] = true
	hintLabel.Text = msg
	TweenService:Create(hintLabel, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
	task.delay(7, function()
		if hintLabel.Text == msg then
			TweenService:Create(hintLabel, TweenInfo.new(1), { TextTransparency = 1 }):Play()
		end
	end)
end
local HINTS = {
	Lobby = "Press READY when you're set. Pick a role below. More roles unlock as you level up.",
	Day = "Glowing items are pickups (E). Find truck parts and bring them to the old truck at the gas station.",
	Dusk = "The bell means get inside. F locks a door, Q closes curtains. Check the BACK door too.",
	Night = "If someone knocks, check the survivors list first. If your friend is safe inside, that isn't your friend.",
	Dawn = "You made it. Open the Journal (J) to see what was out there.",
}
local function onPhase()
	local ph = phase()
	if HINTS[ph] then
		task.delay(ph == "Day" and 4 or 1, function()
			hint(ph, HINTS[ph])
		end)
	end
	if ph ~= "Lobby" then
		windows.Journal.Visible = windows.Journal.Visible and inRound()
	end
end
gameState:GetAttributeChangedSignal("Phase"):Connect(onPhase)
onPhase()
player:GetAttributeChangedSignal("Alive"):Connect(function()
	if player:GetAttribute("Alive") == false and inRound() then
		hint("ghost", "You're a ghost. Press G to make the lights flicker near you and warn your friends.")
	end
end)

---------------------------------------------------------------- keys (ContextActionService also gives touch buttons where it makes sense)
ContextActionService:BindAction("StayvilleJournal", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggle("Journal", fillJournal)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.J, Enum.KeyCode.ButtonSelect)
ContextActionService:BindAction("StayvilleShop", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggle("Shop", fillShop)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.B)
ContextActionService:BindAction("StayvilleSignal", function(_, state)
	if state == Enum.UserInputState.Begin then
		signal()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.G, Enum.KeyCode.ButtonY)

---------------------------------------------------------------- role perks on prompts
game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt)
	local fast = prompt:GetAttribute("MechanicHold")
	if fast then
		if prompt:GetAttribute("BaseHold") == nil then
			prompt:SetAttribute("BaseHold", prompt.HoldDuration)
		end
		prompt.HoldDuration = player:GetAttribute("Role") == "Mechanic" and fast or prompt:GetAttribute("BaseHold")
	end
end)

---------------------------------------------------------------- refresh loop
task.spawn(function()
	while true do
		local cin = cinematic()
		bar.Visible = not cin
		dock.Visible = not cin
		pcall(refreshLobby)
		pcall(refreshSide)
		pcall(refreshGhost)
		task.wait(0.25)
	end
end)
