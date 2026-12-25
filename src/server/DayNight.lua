-- STAYVILLE: server side of the day/night cycle.
-- The server owns the phase (attributes on ReplicatedStorage.GameState). Every client animates
-- the sky, fog and colour itself from those attributes, so it is smooth and costs the server nothing.
-- The server only switches the real lights (street lamps, house lamps) so everyone sees the same thing.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayNight = {}

local state -- GameState folder

local function ensure(className, name, parent)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Parent = parent
	end
	return obj
end

function DayNight.Init(gameState)
	state = gameState
	-- base lighting; the client takes over the moving values every frame
	Lighting.ClockTime = 9
	Lighting.GeographicLatitude = 38
	Lighting.Brightness = 2
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.Ambient = Color3.fromRGB(70, 72, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 112, 108)
	pcall(function()
		Lighting.Technology = Enum.Technology.Future  -- also set in the place file; this is a fallback
	end)

	local atmo = ensure("Atmosphere", "Atmosphere", Lighting)
	atmo.Density = 0.36
	atmo.Offset = 0.12
	atmo.Color = Color3.fromRGB(199, 201, 192)
	atmo.Decay = Color3.fromRGB(106, 112, 104)
	atmo.Glare = 0
	atmo.Haze = 1.6

	local cc = ensure("ColorCorrectionEffect", "Grade", Lighting)
	cc.Saturation = -0.15
	cc.Contrast = 0.08
	cc.TintColor = Color3.fromRGB(235, 240, 230)

	local bloom = ensure("BloomEffect", "Bloom", Lighting)
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4

	local rays = ensure("SunRaysEffect", "SunRays", Lighting)
	rays.Intensity = 0.04
	rays.Spread = 0.6

	local dof = ensure("DepthOfFieldEffect", "Depth", Lighting)
	dof.FarIntensity = 0.12
	dof.FocusDistance = 60
	dof.InFocusRadius = 70
	dof.NearIntensity = 0

	local sky = ensure("Sky", "Sky", Lighting)
	sky.StarCount = 1200
	sky.MoonAngularSize = 14
	sky.SunAngularSize = 11

	DayNight.SetLights(false)
end

-- Turn every night light on or off. Lamp heads with the Glow attribute become neon while lit.
local function blackedOut(light)
	return state and state:GetAttribute("Blackout") == true and CollectionService:HasTag(light, "StreetLight")
end
DayNight.BlackedOut = blackedOut

function DayNight.SetLights(on)
	for _, tag in ipairs({ "NightLight", "HouseLight" }) do
		for _, light in ipairs(CollectionService:GetTagged(tag)) do
			if light:IsA("Light") then
				local lit = on and not blackedOut(light)
				light.Enabled = lit
				local part = light.Parent
				if part and part:IsA("BasePart") and part:GetAttribute("Glow") then
					part.Material = lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
				end
			end
		end
	end
end

-- Lights come on one by one across a few seconds; it looks deliberate and eerie.
function DayNight.LightsOnStaggered(duration)
	local all = {}
	for _, tag in ipairs({ "NightLight", "HouseLight" }) do
		for _, light in ipairs(CollectionService:GetTagged(tag)) do
			table.insert(all, light)
		end
	end
	for i = #all, 2, -1 do
		local j = math.random(1, i)
		all[i], all[j] = all[j], all[i]
	end
	task.spawn(function()
		for _, light in ipairs(all) do
			if state:GetAttribute("Phase") ~= "Dusk" and state:GetAttribute("Phase") ~= "Night" then
				return
			end
			if light.Parent and not blackedOut(light) then
				light.Enabled = true
				local part = light.Parent
				if part:IsA("BasePart") and part:GetAttribute("Glow") then
					part.Material = Enum.Material.Neon
				end
			end
			task.wait(duration / math.max(#all, 1))
		end
	end)
end

-- Set the phase. All timing on the clients is read from these attributes.
function DayNight.SetPhase(phase, duration, night)
	local now = workspace:GetServerTimeNow()
	-- timing first, then the phase name, so clients reacting to "Phase" read the new times
	state:SetAttribute("PhaseStart", now)
	state:SetAttribute("PhaseEnd", now + (duration or 0))
	if night then
		state:SetAttribute("Night", night)
	end
	state:SetAttribute("Phase", phase)
	if phase == "Dusk" then
		DayNight.LightsOnStaggered(8)
	elseif phase == "Day" or phase == "Lobby" then
		DayNight.SetLights(false)
	elseif phase == "Night" then
		DayNight.SetLights(true)
	end
end

return DayNight
