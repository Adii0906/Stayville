-- STAYVILLE: the diner. The town's living room. Booths and stools you can sit in, a counter
-- with a coffee pot that pours real (well, virtual) coffee, a jukebox, a pie case, restrooms,
-- a working kitchen behind the pass-through, and big windows onto Main Street.
-- By day it's warm and bright. At night the lights buzz, and the windows are very big.
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent:WaitForChild("BuildKit"))
local HK = require(script.Parent:WaitForChild("HouseKit"))
local F = require(script.Parent:WaitForChild("Furniture"))
local Layout = require(script.Parent:WaitForChild("Layout"))

local Diner = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local RED = rgb(176, 40, 44)
local CREAM = rgb(238, 230, 212)
local CHROME = rgb(205, 208, 212)
local MINT = rgb(150, 206, 190)
local LAMP = rgb(255, 214, 160)
local BLACK = rgb(28, 28, 30)

local function interact(part, action, prompt, extra)
	part:SetAttribute("Action", action)
	part:SetAttribute("Prompt", prompt)
	if extra then
		for k, v in pairs(extra) do
			part:SetAttribute(k, v)
		end
	end
	CollectionService:AddTag(part, "Interact")
	return part
end

local function examine(part, text)
	part:SetAttribute("ExamineText", text)
	CollectionService:AddTag(part, "Examine")
	return part
end

-- a warm light that is on day and night (it flickers after dark)
local function dinerLight(part, range, brightness, color)
	local l = Kit.light(part, color or LAMP, range, brightness, { "DinerLight", "NightFlicker" })
	l.Enabled = true
	part:SetAttribute("Glow", true)
	part.Material = Enum.Material.Neon
	return l
end

local function textBoard(parent, name, size, cf, bg, lines, color, font)
	local board = Kit.box(parent, name, size, cf, bg, Enum.Material.SmoothPlastic, { CanCollide = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.4
	gui.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = gui
	for i, line in ipairs(lines) do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -20, 0, i == 1 and 46 or 30)
		t.Font = font or Enum.Font.SpecialElite
		t.TextScaled = true
		t.Text = line
		t.TextColor3 = color
		t.Parent = gui
	end
	return board
end

function Diner.Build(parent)
	local spec
	for _, s in ipairs(Layout.SHOPS) do
		if s.id == "Diner" then
			spec = s
		end
	end
	local cf = Layout.shopCFrame(spec)
	local H = HK.House(parent, "Diner", cf, {
		siding = CREAM, sidingMat = Enum.Material.SmoothPlastic, roofColor = rgb(80, 76, 74),
		interior = rgb(236, 226, 206), trim = CHROME, curtain = RED, floorColor = rgb(236, 236, 232), ceiling = rgb(240, 236, 228),
	})
	local m = H.model
	local p = H.furn
	local W, D, WH = 60, 32, 13
	local big = { y0 = 2.6, y1 = 10.6, w = 8, noCurtain = true }
	local function win(at)
		return { t = "win", at = at, w = big.w, y0 = big.y0, y1 = big.y1, noCurtain = true }
	end
	H:block({
		x = 0, z = 0, w = W, d = D, h = WH,
		front = { { t = "door", name = "Front", at = 0, color = RED }, win(-22), win(-13), win(13), win(22), { t = "win", at = -6.5, w = 4, y0 = 2.6, y1 = 10.6, noCurtain = true }, { t = "win", at = 6.5, w = 4, y0 = 2.6, y1 = 10.6, noCurtain = true } },
		back = { { t = "door", name = "Back", at = 20, hinge = 1, color = rgb(120, 120, 124) } },
		left = { { t = "win", at = -8, w = 6, y0 = 3.4, y1 = 9, noCurtain = true }, { t = "win", at = 9, w = 2, y0 = 7, y1 = 9, noCurtain = true } },
		right = { { t = "win", at = -8, w = 6, y0 = 3.4, y1 = 9, noCurtain = true } },
		roof = { kind = "flat" },
	})

	---------------------------------------------------------------- exterior
	local front = -D / 2
	-- red band and chrome stripe all the way round
	for _, s in ipairs({ { 0, front - 0.45, W + 1, 0.3 }, { 0, D / 2 + 0.45, W + 1, 0.3 } }) do
		Kit.box(m, "RedBand", Vector3.new(s[3], 1.6, s[4]), H:at(s[1], WH + 0.2, s[2]), RED, Enum.Material.SmoothPlastic, { CanCollide = false })
		Kit.box(m, "Chrome", Vector3.new(s[3], 0.3, s[4] + 0.1), H:at(s[1], 2.2, s[2]), CHROME, Enum.Material.Metal, { CanCollide = false })
	end
	-- striped awnings over the big windows
	for _, x in ipairs({ -22, -13, 13, 22 }) do
		for i = 0, 4 do
			Kit.box(m, "Awning", Vector3.new(1.8, 0.2, 3.4), H:at(x - 3.6 + i * 1.8, 12.4, front - 1.6) * CFrame.Angles(math.rad(22), 0, 0), (i % 2 == 0) and RED or rgb(240, 236, 228), Enum.Material.Fabric, { CanCollide = false })
		end
	end
	-- rooftop sign
	local board = Kit.box(m, "SignBoard", Vector3.new(30, 6, 0.8), H:at(0, WH + 6.6, front + 3), rgb(36, 34, 38), Enum.Material.Metal)
	Kit.sign(board, "STAYVILLE DINER", rgb(255, 92, 88), Enum.Font.Bangers)
	local tube = Kit.box(m, "SignNeon", Vector3.new(30.4, 0.35, 0.35), H:at(0, WH + 9.8, front + 3), rgb(255, 70, 70), Enum.Material.Neon, { CanCollide = false })
	local nl = Kit.light(tube, rgb(255, 80, 80), 40, 1.6, { "NightLight", "Flicker" })
	nl.Enabled = false
	Kit.box(m, "SignNeon", Vector3.new(30.4, 0.35, 0.35), H:at(0, WH + 3.4, front + 3), MINT, Enum.Material.Neon, { CanCollide = false })
	for _, s in ipairs({ -12, 12 }) do
		Kit.box(m, "SignPost", Vector3.new(0.6, 4, 0.6), H:at(s, WH + 2.6, front + 3), CHROME, Enum.Material.Metal)
	end
	-- OPEN sign hanging in the window by the door
	local open = Kit.box(m, "OpenSign", Vector3.new(3.4, 1.5, 0.2), H:at(6.5, 7.8, front + 1.2), rgb(20, 20, 22), Enum.Material.SmoothPlastic, { CanCollide = false })
	Kit.sign(open, "OPEN", rgb(120, 255, 170), Enum.Font.Bangers)
	CollectionService:AddTag(open, "OpenSign")
	-- bench and newspaper box outside
	Kit.box(m, "OutsideBench", Vector3.new(6, 0.5, 1.8), H:at(-17.5, 1.8, front - 3), RED, Enum.Material.SmoothPlastic)
	Kit.box(m, "NewsBox", Vector3.new(1.8, 3.6, 1.6), H:at(4.5, 1.8, front - 2.6), rgb(40, 90, 150), Enum.Material.Metal)
	examine(Kit.box(m, "NewsWindow", Vector3.new(1.4, 1.2, 0.1), H:at(4.5, 2.6, front - 3.42), rgb(230, 226, 210), Enum.Material.SmoothPlastic, { CanCollide = false }),
		"STAYVILLE GAZETTE. The headline: 'NEW FAMILY ARRIVES'. The date is today.")

	---------------------------------------------------------------- floor: black and white tiles in the dining room
	local tile = 4
	for ix = 0, 14 do
		for iz = 0, 4 do
			if (ix + iz) % 2 == 0 then
				local x = -W / 2 + 0.8 + tile / 2 + ix * tile
				local z = front + 0.8 + tile / 2 + iz * tile
				if x < W / 2 - 0.8 then
					Kit.box(p, "Tile", Vector3.new(tile, 0.06, tile), H:at(x, 1.03, z), BLACK, Enum.Material.Marble, { CanCollide = false })
				end
			end
		end
	end

	---------------------------------------------------------------- walls: kitchen and restrooms
	local fy = 1
	local inner = rgb(236, 226, 206)
	-- kitchen wall at z = 6 with a serving hatch, a kitchen doorway and the restroom doorways
	Kit.wall(p, "KitchenWall", W - 1.6, WH, 0.5, H:at(0, fy, 6), MINT, Enum.Material.SmoothPlastic, {
		{ x = -24.5, w = 4.4, y0 = 0, y1 = 8.2 }, { x = -15.5, w = 4.4, y0 = 0, y1 = 8.2 },
		{ x = -1, w = 11, y0 = 4.6, y1 = 8.2 }, { x = 20, w = 4.4, y0 = 0, y1 = 8.2 },
	})
	Kit.wall(p, "Partition", 9.2, WH, 0.5, H:at(-20, fy, 10.6, 90), inner, Enum.Material.SmoothPlastic, {})
	Kit.wall(p, "Partition", 9.2, WH, 0.5, H:at(-11, fy, 10.6, 90), MINT, Enum.Material.SmoothPlastic, {})
	-- restroom signs
	for _, s in ipairs({ { -24.5, "MEN" }, { -15.5, "WOMEN" } }) do
		local sg = Kit.box(p, "RestroomSign", Vector3.new(2.6, 0.8, 0.1), H:at(s[1], 9.2, 5.7), CREAM, Enum.Material.SmoothPlastic, { CanCollide = false })
		Kit.sign(sg, s[2], BLACK, Enum.Font.SpecialElite)
	end
	-- neon stripe along the dining room walls
	Kit.box(p, "NeonStripe", Vector3.new(W - 2, 0.2, 0.2), H:at(0, 10.6, 5.6), RED, Enum.Material.Neon, { CanCollide = false })
	for _, s in ipairs({ -1, 1 }) do
		Kit.box(p, "NeonStripe", Vector3.new(0.2, 0.2, 20), H:at(s * (W / 2 - 1), 10.6, -5), RED, Enum.Material.Neon, { CanCollide = false })
	end

	---------------------------------------------------------------- the counter
	local cz = 2.2
	Kit.box(p, "Counter", Vector3.new(24, 3.4, 2.6), H:at(-2, fy + 1.7, cz), RED, Enum.Material.SmoothPlastic)
	Kit.box(p, "CounterChrome", Vector3.new(24.2, 0.3, 2.7), H:at(-2, fy + 0.4, cz), CHROME, Enum.Material.Metal)
	Kit.box(p, "CounterTop", Vector3.new(24.6, 0.3, 3.2), H:at(-2, fy + 3.55, cz - 0.2), rgb(240, 240, 236), Enum.Material.Marble)
	for i = 0, 7 do
		local x = -12.5 + i * 3.1
		Kit.cylinder(p, "StoolPole", 2.2, 0.45, H:at(x, fy + 1.1, cz - 2.8), CHROME, Enum.Material.Metal)
		Kit.cylinder(p, "StoolCushion", 0.6, 2.2, H:at(x, fy + 2.45, cz - 2.8), RED, Enum.Material.Fabric)
		local s = F.seat(p, Vector3.new(1.6, 0.2, 1.6), H:at(x, fy + 2.7, cz - 2.8, 180), RED, Enum.Material.Fabric)
		s.Transparency = 1
		-- a cup and saucer at every other place
		if i % 2 == 0 then
			Kit.box(p, "Saucer", Vector3.new(1, 0.08, 1), H:at(x, fy + 3.74, cz - 0.9), rgb(250, 250, 246), Enum.Material.SmoothPlastic, { CanCollide = false })
			Kit.cylinder(p, "Cup", 0.6, 0.6, H:at(x, fy + 4.08, cz - 0.9), rgb(250, 250, 246), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
	-- on the counter
	local register = Kit.box(p, "Register", Vector3.new(1.8, 1.4, 1.6), H:at(8.4, fy + 4.4, cz), rgb(60, 60, 64), Enum.Material.Metal, { CanCollide = false })
	examine(register, "The drawer is full of coins. They're all from the same year.")
	local pie = Kit.box(p, "PieCase", Vector3.new(3.4, 2, 2), H:at(-9, fy + 4.7, cz), rgb(200, 220, 230), Enum.Material.Glass, { Transparency = 0.45, CanCollide = false })
	for i = -1, 1, 2 do
		Kit.cylinder(p, "Pie", 0.5, 1.3, H:at(-9 + i * 0.8, fy + 4.2, cz), rgb(210, 150, 80), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	interact(pie, "Give", "Take a slice", { Item = "Pie", Message = "Cherry. Still warm. Nobody baked it." })
	local bell = Kit.box(p, "CounterBell", Vector3.new(0.7, 0.4, 0.7), H:at(4, fy + 3.9, cz - 0.8), rgb(220, 190, 90), Enum.Material.Metal, { CanCollide = false })
	interact(bell, "Bell", "Ring for service")
	local napkins = Kit.box(p, "Napkins", Vector3.new(0.9, 0.8, 0.5), H:at(-4, fy + 4.1, cz - 0.6), CHROME, Enum.Material.Metal, { CanCollide = false })
	examine(napkins, "Someone wrote on a napkin and left it: DON'T LET THEM IN AFTER DARK.")
	-- back bar against the kitchen wall: coffee station, milkshake mixer
	Kit.box(p, "BackBar", Vector3.new(24, 3.3, 1.8), H:at(-2, fy + 1.65, 4.6), rgb(210, 200, 184), Enum.Material.Wood)
	Kit.box(p, "BackBarTop", Vector3.new(24.2, 0.25, 2), H:at(-2, fy + 3.4, 4.6), rgb(70, 70, 72), Enum.Material.Granite)
	local machine = Kit.box(p, "CoffeeMachine", Vector3.new(2.6, 2.6, 1.6), H:at(-12, fy + 4.8, 4.8), rgb(60, 62, 66), Enum.Material.Metal)
	local pot = Kit.cylinder(p, "CoffeePot", 1.3, 1, H:at(-12, fy + 4.15, 4), rgb(60, 40, 30), Enum.Material.Glass, { CanCollide = false })
	interact(pot, "Give", "Pour coffee", { Item = "Coffee", Message = "The coffee is hot. It always is." })
	Kit.box(p, "Mixer", Vector3.new(1, 2.2, 1), H:at(-6, fy + 4.6, 4.8), rgb(120, 200, 180), Enum.Material.SmoothPlastic, { CanCollide = false })
	Kit.box(p, "CakeStand", Vector3.new(1.6, 1.6, 1.6), H:at(2, fy + 4.3, 4.8), rgb(230, 220, 210), Enum.Material.Glass, { Transparency = 0.4, CanCollide = false })

	-- menu board above the serving hatch
	examine(textBoard(p, "MenuBoard", Vector3.new(16, 4.2, 0.2), H:at(-1, fy + 10.5, 5.65, 0), rgb(24, 26, 24), {
		"TODAY'S MENU", "COFFEE ........ 99c", "CHERRY PIE ..... 99c", "MEATLOAF ........ 99c", "PANCAKES ........ 99c",
	}, rgb(240, 236, 220), Enum.Font.SpecialElite), "Everything is 99 cents. The prices have not changed in a very long time.")
	-- clock and photos on the walls
	local clock = F.clock(p, H:at(14, fy + 9, 5.65))
	examine(clock, "The clock runs backwards for a second when you're not looking straight at it.")
	for i, x in ipairs({ -28.9, -28.9, 28.9 }) do
		local z = ({ -3, 3, 3 })[i]
		local yaw = x < 0 and -90 or 90
		local pic = F.picture(p, H:at(x, fy + 7.5, z, yaw), 2.4, 3, ({ rgb(120, 140, 160), rgb(160, 130, 100), rgb(110, 120, 100) })[i])
		if i == 1 then
			examine(pic, "Polaroids of smiling people outside the diner. A few of them are smiling far too wide.")
		end
	end

	---------------------------------------------------------------- booths along the windows
	for _, x0 in ipairs({ -22, -13, 13, 22 }) do
		local tz = front + 0.8 + 2.7
		Kit.box(p, "BoothTable", Vector3.new(3.2, 0.3, 5), H:at(x0, fy + 2.9, tz), rgb(240, 240, 236), Enum.Material.Marble)
		Kit.box(p, "TableEdge", Vector3.new(3.3, 0.2, 5.1), H:at(x0, fy + 2.7, tz), CHROME, Enum.Material.Metal)
		Kit.cylinder(p, "TablePost", 2.6, 0.5, H:at(x0, fy + 1.4, tz), CHROME, Enum.Material.Metal)
		for _, s in ipairs({ -1, 1 }) do
			local bx = x0 + s * 3
			Kit.box(p, "BoothBase", Vector3.new(1.9, 1.5, 5), H:at(bx, fy + 0.75, tz), RED:Lerp(BLACK, 0.2), Enum.Material.SmoothPlastic)
			local seat = F.seat(p, Vector3.new(1.9, 0.6, 5), H:at(bx, fy + 1.8, tz) * CFrame.Angles(0, math.rad(s > 0 and 90 or -90), 0), RED, Enum.Material.Fabric)
			seat.Size = Vector3.new(5, 0.6, 1.9)
			Kit.box(p, "BoothBack", Vector3.new(0.8, 3.6, 5), H:at(x0 + s * 4.3, fy + 3, tz), RED, Enum.Material.Fabric)
			Kit.box(p, "BoothPiping", Vector3.new(0.9, 0.2, 5.1), H:at(x0 + s * 4.3, fy + 4.85, tz), CHROME, Enum.Material.Metal, { CanCollide = false })
		end
		-- the little things on every table
		Kit.box(p, "Ketchup", Vector3.new(0.35, 0.9, 0.35), H:at(x0 - 0.5, fy + 3.5, tz - 2), rgb(190, 30, 30), Enum.Material.SmoothPlastic, { CanCollide = false })
		Kit.box(p, "Mustard", Vector3.new(0.35, 0.9, 0.35), H:at(x0, fy + 3.5, tz - 2), rgb(230, 200, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
		Kit.box(p, "SugarJar", Vector3.new(0.45, 0.7, 0.45), H:at(x0 + 0.5, fy + 3.4, tz - 2), rgb(220, 230, 235), Enum.Material.Glass, { CanCollide = false, Transparency = 0.3 })
		examine(Kit.box(p, "Menu", Vector3.new(1.2, 0.06, 1.8), H:at(x0 - 0.6, fy + 3.08, tz + 0.6) * CFrame.Angles(0, 0.3, 0), RED, Enum.Material.SmoothPlastic, { CanCollide = false }),
			"A laminated menu. On the back, in pen: 'day 41'.")
		for i = -1, 1, 2 do
			Kit.box(p, "Plate", Vector3.new(1.3, 0.08, 1.3), H:at(x0 + i * 0.8, fy + 3.1, tz + 1.2), rgb(250, 250, 246), Enum.Material.SmoothPlastic, { CanCollide = false })
			Kit.cylinder(p, "Mug", 0.7, 0.6, H:at(x0 + i * 0.9, fy + 3.4, tz - 0.6), rgb(250, 250, 246), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
		-- pendant lamp over each booth
		local shade = Kit.box(p, "Pendant", Vector3.new(1.4, 0.9, 1.4), H:at(x0, fy + 9, tz), LAMP, Enum.Material.Neon, { CanCollide = false })
		Kit.box(p, "PendantCord", Vector3.new(0.1, 3.5, 0.1), H:at(x0, fy + 11.2, tz), BLACK, nil, { CanCollide = false })
		dinerLight(shade, 16, 1.2)
	end

	---------------------------------------------------------------- tables in the middle
	for _, x in ipairs({ -20, 21 }) do
		F.diningSet(p, H:at(x, fy, -4.5), 4, rgb(240, 240, 236))
		local shade = Kit.box(p, "Pendant", Vector3.new(1.6, 1, 1.6), H:at(x, fy + 9.5, -4.5), LAMP, Enum.Material.Neon, { CanCollide = false })
		dinerLight(shade, 18, 1.2)
	end
	-- over the counter
	for _, x in ipairs({ -10, -2, 6 }) do
		local shade = Kit.box(p, "Pendant", Vector3.new(1.6, 1, 1.6), H:at(x, fy + 9.8, cz - 1), LAMP, Enum.Material.Neon, { CanCollide = false })
		dinerLight(shade, 16, 1.1)
	end
	-- ceiling fans
	for _, x in ipairs({ -10, 10 }) do
		Kit.box(p, "FanRod", Vector3.new(0.2, 1.4, 0.2), H:at(x, fy + WH - 0.7, -8), BLACK, nil, { CanCollide = false })
		local hub = Kit.cylinder(p, "FanHub", 0.5, 1, H:at(x, fy + WH - 1.5, -8), BLACK, Enum.Material.Metal, { CanCollide = false })
		hub:SetAttribute("SpinSpeed", 2.2)
		CollectionService:AddTag(hub, "Spin")
		for i = 0, 3 do
			local blade = Kit.box(p, "FanBlade", Vector3.new(4.2, 0.1, 0.9), hub.CFrame * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(2.4, 0, 0), rgb(120, 90, 60), Enum.Material.Wood, { CanCollide = false, Anchored = false, Massless = true })
			local w = Instance.new("WeldConstraint")
			w.Part0 = hub
			w.Part1 = blade
			w.Parent = blade
		end
	end

	---------------------------------------------------------------- jukebox, pinball, light switch
	local juke = Kit.box(p, "Jukebox", Vector3.new(3.2, 5.6, 2.2), H:at(W / 2 - 2.2, fy + 2.8, 2, 90), rgb(160, 90, 40), Enum.Material.Wood)
	Kit.box(p, "JukeboxGlow", Vector3.new(2.6, 2, 0.2), juke.CFrame * CFrame.new(0, 1, -1.1), rgb(255, 170, 90), Enum.Material.Neon, { CanCollide = false })
	Kit.box(p, "JukeboxArch", Vector3.new(3, 0.5, 0.3), juke.CFrame * CFrame.new(0, 2.6, -1.05), rgb(120, 220, 255), Enum.Material.Neon, { CanCollide = false })
	local jl = Kit.light(juke, rgb(255, 160, 220), 14, 1.2, { "DinerLight" })
	jl.Enabled = true
	interact(juke, "Jukebox", "Play music")

	local pin = Kit.box(p, "Pinball", Vector3.new(2.4, 3.2, 4.6), H:at(-W / 2 + 2, fy + 1.6, 1, -90), rgb(40, 60, 140), Enum.Material.SmoothPlastic)
	Kit.box(p, "Backglass", Vector3.new(2.4, 3, 0.4), pin.CFrame * CFrame.new(0, 3, 2.1), rgb(220, 70, 120), Enum.Material.Neon, { CanCollide = false })
	examine(pin, "HIGH SCORE: 000000. The initials are blank. Every slot.")

	local switch = Kit.box(p, "LightSwitch", Vector3.new(0.6, 0.9, 0.2), H:at(-3.2, fy + 5, front + 0.95), rgb(240, 236, 226), Enum.Material.SmoothPlastic, { CanCollide = false })
	interact(switch, "Lights", "Lights")

	-- plants by the door
	F.plant(p, H:at(-4.5, fy, front + 2), true)
	F.plant(p, H:at(4.5, fy, front + 2), true)
	-- a coat rack with a coat nobody came back for
	F.coatRack(p, H:at(-27.5, fy, -12.5))

	---------------------------------------------------------------- restrooms
	for _, x in ipairs({ -24.5, -15.5 }) do
		F.toilet(p, H:at(x, fy, 14.3))
		F.vanity(p, H:at(x + (x < -20 and -2.5 or 2.5), fy, 9.5, x < -20 and -90 or 90))
		local light = Kit.box(p, "RestroomLight", Vector3.new(1.4, 0.3, 1.4), H:at(x, fy + WH - 0.4, 10.5), LAMP, Enum.Material.Neon, { CanCollide = false })
		local l = Kit.light(light, rgb(230, 240, 255), 12, 1, { "DinerLight", "NightFlicker" })
		l.Enabled = true
	end
	H:hide(H:at(-15.5, fy + 3, 14), "Stall", Vector3.new(4, 5, 2))

	---------------------------------------------------------------- kitchen
	local kx = 9
	F.kitchen(p, H:at(kx - 4, fy, 14.05), 14, -4, 2, { cab = rgb(180, 182, 186), top = rgb(170, 172, 176) })
	Kit.box(p, "Grill", Vector3.new(5, 3.4, 2.6), H:at(kx + 6.5, fy + 1.7, 14), rgb(70, 70, 74), Enum.Material.Metal)
	Kit.box(p, "GrillTop", Vector3.new(4.6, 0.2, 2.2), H:at(kx + 6.5, fy + 3.5, 14), BLACK, Enum.Material.Metal)
	Kit.box(p, "Hood", Vector3.new(6, 2, 3), H:at(kx + 6.5, fy + 9.5, 13.5), rgb(170, 172, 176), Enum.Material.Metal)
	Kit.box(p, "PrepTable", Vector3.new(8, 0.3, 3), H:at(kx - 6, fy + 3.2, 9.4), rgb(180, 182, 186), Enum.Material.Metal)
	for _, x in ipairs({ -3.7, 3.7 }) do
		Kit.box(p, "PrepLeg", Vector3.new(0.3, 3, 0.3), H:at(kx - 6 + x, fy + 1.5, 9.4), rgb(160, 160, 166), Enum.Material.Metal)
	end
	local ticket = Kit.box(p, "TicketRail", Vector3.new(10, 0.2, 0.3), H:at(-1, fy + 8.5, 6.5), CHROME, Enum.Material.Metal, { CanCollide = false })
	for i = -2, 2 do
		Kit.box(p, "Ticket", Vector3.new(1, 1.4, 0.05), H:at(-1 + i * 1.8, fy + 7.7, 6.6), rgb(250, 248, 236), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	examine(ticket, "Order tickets. Every one says the same table number. The diner doesn't have a table 13.")
	F.fridge(p, H:at(27, fy, 8.2, 90), rgb(200, 202, 206))
	local walkin = Kit.box(p, "PantryShelf", Vector3.new(1.4, 7, 6), H:at(-10, fy + 3.5, 11, 0), rgb(150, 150, 156), Enum.Material.Metal)
	for i = 0, 2 do
		Kit.box(p, "Cans", Vector3.new(1.2, 1, 5.6), H:at(-9.8, fy + 1.4 + i * 2.2, 11), ({ rgb(180, 60, 50), rgb(200, 170, 60), rgb(70, 120, 80) })[i + 1], Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	local kl = Kit.box(p, "KitchenLight", Vector3.new(6, 0.3, 1), H:at(kx, fy + WH - 0.4, 10.5), rgb(230, 240, 255), Enum.Material.Neon, { CanCollide = false })
	local kL = Kit.light(kl, rgb(230, 240, 255), 22, 1.4, { "DinerLight", "NightFlicker" })
	kL.Enabled = true
	H:hide(H:at(-8, fy + 3, 13.5), "Pantry", Vector3.new(3, 5, 3))

	m:SetAttribute("LightsOn", true)
	CollectionService:AddTag(m, "DinerModel")
	return H
end

return Diner
