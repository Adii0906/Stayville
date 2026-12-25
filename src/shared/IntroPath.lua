-- STAYVILLE: the intro road as a smooth curve, shared by the server (builds the road) and the
-- clients (drive the car along it). Both get exactly the same curve from Config.INTRO.POINTS.
local Config = require(script.Parent:WaitForChild("Config"))

local IntroPath = {}

local samples, lengths, total

local function build()
	local raw = {}
	for _, p in ipairs(Config.INTRO.POINTS) do
		table.insert(raw, Vector3.new(p[1], 0, p[2]))
	end
	samples = {}
	local n = #raw
	for i = 1, n - 1 do
		local p0 = raw[math.max(1, i - 1)]
		local p1 = raw[i]
		local p2 = raw[i + 1]
		local p3 = raw[math.min(n, i + 2)]
		for s = 0, 23 do
			local t = s / 24
			local t2, t3 = t * t, t * t * t
			local v = (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
			table.insert(samples, v)
		end
	end
	table.insert(samples, raw[n])
	lengths = { 0 }
	total = 0
	for i = 2, #samples do
		total = total + (samples[i] - samples[i - 1]).Magnitude
		lengths[i] = total
	end
end

function IntroPath.Length()
	if not samples then
		build()
	end
	return total
end

-- position and forward direction at fraction f (0..1) of the road
function IntroPath.At(f)
	if not samples then
		build()
	end
	local d = math.clamp(f, 0, 1) * total
	local lo, hi = 1, #samples
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if lengths[mid] < d then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = samples[lo], samples[hi]
	local seg = lengths[hi] - lengths[lo]
	local t = seg > 0 and (d - lengths[lo]) / seg or 0
	local pos = a + (b - a) * t
	local dir = (b - a)
	if dir.Magnitude < 1e-4 then
		dir = Vector3.new(0, 0, 1)
	end
	return pos, dir.Unit
end

-- CFrame on the road at f, facing the direction of travel
function IntroPath.CFrameAt(f, sideOffset, y)
	local pos, dir = IntroPath.At(f)
	local cf = CFrame.lookAt(pos, pos + dir)
	return cf * CFrame.new(sideOffset or 0, y or 0, 0)
end

-- how far along the road the car is at time t (constant speed, then braking)
function IntroPath.Progress(t)
	local drive = Config.INTRO.DRIVE
	local stopAt = Config.INTRO.TREE - 0.035
	local brakeStart = drive - 3
	if t <= brakeStart then
		return (t / brakeStart) * (stopAt - 0.03)
	end
	local u = math.clamp((t - brakeStart) / 3, 0, 1)
	return (stopAt - 0.03) + 0.03 * (1 - (1 - u) * (1 - u))
end

return IntroPath
