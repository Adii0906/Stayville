-- STAYVILLE: small helpers every builder uses.
local CollectionService = game:GetService("CollectionService")

local Kit = {}

-- Make an anchored part. props can include Tags = {...} and Attrs = {...}.
function Kit.part(props)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		if k ~= "Parent" and k ~= "Tags" and k ~= "Attrs" and k ~= "ClassName" then
			p[k] = v
		end
	end
	if props.Tags then
		for _, tag in ipairs(props.Tags) do
			CollectionService:AddTag(p, tag)
		end
	end
	if props.Attrs then
		for k, v in pairs(props.Attrs) do
			p:SetAttribute(k, v)
		end
	end
	p.Parent = props.Parent
	return p
end

-- Box at a CFrame
function Kit.box(parent, name, size, cf, color, material, extra)
	local props = { Parent = parent, Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return Kit.part(props)
end

-- Vertical cylinder (height along Y)
function Kit.cylinder(parent, name, height, diameter, cf, color, material, extra)
	local props = {
		Parent = parent, Name = name, Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = cf * CFrame.Angles(0, 0, math.rad(90)),
		Color = color, Material = material or Enum.Material.SmoothPlastic,
	}
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return Kit.part(props)
end

function Kit.ball(parent, name, diameter, pos, color, material, extra)
	local props = {
		Parent = parent, Name = name, Shape = Enum.PartType.Ball,
		Size = Vector3.new(diameter, diameter, diameter), CFrame = CFrame.new(pos),
		Color = color, Material = material or Enum.Material.SmoothPlastic,
	}
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return Kit.part(props)
end

function Kit.folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Kit.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Kit.light(parentPart, color, range, brightness, tags)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = true
	l.Parent = parentPart
	if tags then
		for _, tag in ipairs(tags) do
			CollectionService:AddTag(l, tag)
		end
	end
	return l
end

-- Text sign on a part's front face
function Kit.sign(part, text, textColor, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 1
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = font or Enum.Font.Fondamento
	label.TextColor3 = textColor
	label.Parent = gui
	return label
end

-- A wall along local X with rectangular openings.
-- openings: { {x = centre along wall, w = width, y0 = bottom, y1 = top}, ... } in wall-local units
-- Returns the list of created parts. cf = wall centre at floor level (wall rises from y = 0 to height).
function Kit.wall(parent, name, length, height, thickness, cf, color, material, openings)
	local parts = {}
	openings = openings or {}
	table.sort(openings, function(a, b)
		return a.x < b.x
	end)
	local function seg(x0, x1, y0, y1)
		if x1 - x0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		local cx = (x0 + x1) / 2
		local cy = (y0 + y1) / 2
		local p = Kit.box(parent, name, Vector3.new(x1 - x0, y1 - y0, thickness), cf * CFrame.new(cx, cy, 0), color, material)
		table.insert(parts, p)
	end
	local half = length / 2
	local cursor = -half
	for _, o in ipairs(openings) do
		local ox0, ox1 = o.x - o.w / 2, o.x + o.w / 2
		seg(cursor, ox0, 0, height)        -- solid column before the opening
		seg(ox0, ox1, 0, o.y0)             -- below the opening
		seg(ox0, ox1, o.y1, height)        -- above the opening
		cursor = ox1
	end
	seg(cursor, half, 0, height)
	return parts
end

-- Find the ground height at (x, z) by raycasting down onto terrain and parts in `include`
function Kit.groundY(x, z, include)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include or { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return hit and hit.Position.Y or 0
end

return Kit
