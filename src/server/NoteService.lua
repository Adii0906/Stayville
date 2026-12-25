-- STAYVILLE: twelve notes left by people who were here before. Reading one for the first time
-- gives XP and coins and adds it to your journal. Finding all twelve earns a badge.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lore = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lore"))
local Layout = require(script.Parent:WaitForChild("Layout"))
local TerrainGen = require(script.Parent:WaitForChild("TerrainGen"))

local NoteService = {}

local function place(folder, note, pos, DataService, remotes)
	local paper = Instance.new("Part")
	paper.Name = "Note"
	paper.Anchored = true
	paper.CanCollide = false
	paper.Size = Vector3.new(1.3, 0.06, 1.7)
	paper.Color = Color3.fromRGB(236, 228, 200)
	paper.Material = Enum.Material.SmoothPlastic
	paper.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	paper:SetAttribute("NoteId", note.id)
	paper.Parent = folder
	local glow = Instance.new("PointLight")
	glow.Range = 4
	glow.Brightness = 0.35
	glow.Color = Color3.fromRGB(255, 240, 200)
	glow.Parent = paper
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Read note"
	pp.KeyboardKeyCode = Enum.KeyCode.R
	pp.MaxActivationDistance = 7
	pp.RequiresLineOfSight = false
	pp.Parent = paper
	pp.Triggered:Connect(function(player)
		remotes.Notify:FireClient(player, note.text, "examine")
		DataService.FoundNote(player, note.id)
	end)
	CollectionService:AddTag(paper, "Note")
end

function NoteService.Init(deps)
	local folder = Instance.new("Folder")
	folder.Name = "Notes"
	folder.Parent = workspace:FindFirstChild("World") or workspace
	local spots = {}
	-- inside every building, just past the front door
	for _, rec in ipairs(deps.HouseService.GetDoors()) do
		if rec.name == "Front" then
			table.insert(spots, rec.inside.Position + (rec.inside.Position - rec.outside.Position).Unit * 2.5 - Vector3.new(0, 0.4, 0))
		end
	end
	-- and out in the woods
	for _, name in ipairs({ "Campsite", "Well", "RadioTower", "Graveyard" }) do
		local p = Layout.SPOTS[name]
		local x, z = p.X - 6, p.Z + 5
		table.insert(spots, Vector3.new(x, TerrainGen.height(x, z), z))
	end
	table.insert(spots, Layout.PARK.gazebo + Vector3.new(2, 1.25, 2))
	for i, note in ipairs(Lore.NOTES) do
		local pos = spots[((i - 1) % #spots) + 1]
		if i > #spots then
			pos = pos + Vector3.new(3, 0, 3)
		end
		place(folder, note, pos, deps.DataService, deps.Remotes)
	end
end

return NoteService
