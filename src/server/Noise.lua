-- STAYVILLE: a tiny noise bus. Anything loud calls Noise.Emit; the Listener (and anything else
-- that hunts by sound) subscribes. Continuous sources (a playing jukebox) register with Noise.Source.
local Noise = {}

local listeners = {}
local sources = {} -- id -> { pos = Vector3, radius = number, tag = string }

function Noise.Emit(pos, radius, tag, player)
	for _, fn in ipairs(listeners) do
		task.spawn(fn, pos, radius, tag, player)
	end
end

function Noise.Subscribe(fn)
	table.insert(listeners, fn)
end

function Noise.Source(id, pos, radius, tag)
	if pos then
		sources[id] = { pos = pos, radius = radius, tag = tag }
	else
		sources[id] = nil
	end
end

function Noise.Sources()
	return sources
end

return Noise
