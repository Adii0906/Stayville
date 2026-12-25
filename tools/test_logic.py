"""Offline logic test: builds the world and runs the door + monster logic against a Roblox mock."""
import os, sys
from lupa import LuaRuntime
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = LuaRuntime(unpack_returned_tuples=True)
mock = L.execute(open(os.path.join(ROOT, "tools/mock_roblox.lua")).read())
L.globals().MOCK = mock
L.globals().READ = lambda rel: open(os.path.join(ROOT, "src", rel)).read()
L.execute(r'''
local cache = {}
local realRequire = require
function require(inst)
  if type(inst) == "table" and inst.__props and inst.__props.__file then
    if cache[inst] == nil then
      local env = setmetatable({ script = inst }, { __index = _G })
      local chunk = assert(load(READ(inst.__props.__file), inst.Name, "t", env))
      cache[inst] = chunk()
    end
    return cache[inst]
  end
  return realRequire(inst)
end
local function module(parent, name, file)
  local m = Instance.new("ModuleScript"); m.Name = name; m.__props.__file = file; m.Parent = parent; return m
end
local RS = game:GetService("ReplicatedStorage")
local shared = Instance.new("Folder"); shared.Name = "Shared"; shared.Parent = RS
module(shared, "Config", "shared/Config.lua")
module(shared, "IntroPath", "shared/IntroPath.lua")
module(shared, "Lore", "shared/Lore.lua")
local server = Instance.new("Folder"); server.Name = "Server"; server.Parent = game:GetService("ServerScriptService")
for _, n in ipairs({"Layout","BuildKit","TerrainGen","Flora","Props","HouseKit","Furniture","Houses","Diner","Town","Spots","WorldBuilder","DayNight","HouseService","LifeService","MonsterService","SocialService","Noise","HideService","WatcherService","ListenerService","DirectorService","IntroService","DataService","ShopService","ReviveService","LobbyService","ItemService","EscapeService","NoteService","CreatureKit","NightCreatures","CreatureService","TownLife"}) do
  module(server, n, "server/" .. n .. ".lua")
end
SERVER = server
''')
L.execute(r'''
math.randomseed(1)
local server = SERVER
local RS = game:GetService("ReplicatedStorage")
local gs = Instance.new("Folder"); gs.Name = "GameState"; gs.Parent = RS
gs:SetAttribute("Phase", "Loading"); gs:SetAttribute("Night", 1)
local remotes = Instance.new("Folder"); remotes.Name = "Remotes"; remotes.Parent = RS
for _, n in ipairs({"Notify","Knock","Caught","Sprint","Banner","Fx","Crouch","LeaveHide","SkipIntro","Reward","Ready","ChooseRole","BuyCosmetic","UseToken","GhostSignal"}) do local r = Instance.new("RemoteEvent"); r.Name = n; r.Parent = remotes end

local WB = require(server.WorldBuilder)
local DN = require(server.DayNight)
local HS = require(server.HouseService)
local LS = require(server.LifeService)
local MS = require(server.MonsterService)
local CS = game:GetService("CollectionService")

local world, buildErrors = WB.Build()
for _, e in ipairs(buildErrors) do print("BUILD ERROR: " .. e) end
local nparts, nmodels = 0, 0
for _, d in ipairs(world:GetDescendants()) do if d:IsA("BasePart") then nparts = nparts + 1 end end
print("parts in world:", nparts, "voxel chunks:", MOCK.voxelWrites, "unions:", MOCK.unions or 0)
local byTop = {}
for _, c in ipairs(world:GetChildren()) do
  local n = 0
  for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then n = n + 1 end end
  table.insert(byTop, c.Name .. "=" .. n)
end
print(table.concat(byTop, "  "))
local SS = require(server.SocialService)
SS.Init(remotes)
DN.Init(gs)
local alice = MOCK.makePlayer("Alice", Vector3.new(0, 3, 0))
HS.Init(remotes)
LS.Init(remotes, gs)
HIDE = require(server.HideService)
WS = require(server.WatcherService)
LIS = require(server.ListenerService)
DIR = require(server.DirectorService)
INTRO = require(server.IntroService)
HIDE.Init(remotes)
LS.SetHideService(HIDE)
DEPS = { HouseService = HS, LifeService = LS, MonsterService = MS, HideService = HIDE, WatcherService = WS, ListenerService = LIS, Remotes = remotes, GameState = gs }
MS.Init(DEPS)
WS.Init(DEPS)
LIS.Init(DEPS)
DIR.Init(DEPS)
INTRO.Init(DEPS)
MOCK.nanCheck = true
print("  watcher after init:", tostring(workspace.Watcher:GetPivot().Position), tostring(workspace.Watcher.PrimaryPart), workspace.Watcher.PrimaryPart and tostring(workspace.Watcher.PrimaryPart.CFrame.Position))
do
  local w = workspace.Watcher
  local orig = w.PivotTo
  rawset(w, "PivotTo", function(self, cf)
    local p = cf.Position
    local bad = p.X ~= p.X
    for _, v in ipairs(cf.r) do if v ~= v then bad = true end end
    if bad then
      local cur = self:GetPivot().Position
      print("NaN PIVOT from", tostring(cur), debug.traceback())
      for _, pl in ipairs(MOCK.players) do print("   player", pl.Name, tostring(pl.Character.HumanoidRootPart.Position)) end
      error("stop")
    end
    return orig(self, cf)
  end)
end
HS.SetCloseBlocker(MS.BlocksDoor)
DN.SetPhase("Dusk", 10, 1)
DN.SetPhase("Night", 10, 1)

local fails = 0
local function check(cond, msg) if not cond then fails = fails + 1; print("FAIL: " .. msg) end end

-- geometry: furniture stays inside its house, door paths are clear, houses clear of roads
local Layout = require(server.Layout)
local function obbContains(cf, size, p, pad)
  local lp = cf:PointToObjectSpace(p)
  return math.abs(lp.X) <= size.X / 2 + pad and math.abs(lp.Y) <= size.Y / 2 + pad and math.abs(lp.Z) <= size.Z / 2 + pad
end
local SKIP = { WallInside = true, Partition = true, DoorwayTrim = true, Interior = true, HidingSpot = true }
for _, H in ipairs(WB.houses) do
  local outside = 0
  for _, part in ipairs(H.furn:GetDescendants()) do
    if part:IsA("BasePart") and not SKIP[part.Name] then
      local inside = false
      for _, b in ipairs(H.blocks) do
        local lp = H.cf:PointToObjectSpace(part.CFrame.Position)
        if math.abs(lp.X - b.x) <= b.w / 2 - 0.3 and math.abs(lp.Z - b.z) <= b.d / 2 - 0.3 then inside = true end
      end
      if not inside then outside = outside + 1; print("  outside walls:", H.name, part.Name, tostring(H.cf:PointToObjectSpace(part.CFrame.Position))) end
    end
  end
  check(outside == 0, H.name .. " furniture inside the walls")
  -- door clearance: nothing solid at the Inside / Outside markers
  for _, door in ipairs(H.model:GetChildren()) do
    if door.Name:match("Door$") and door:FindFirstChild("Inside") then
      for _, mk in ipairs({ door.Inside, door.Outside }) do
        for _, part in ipairs(H.model:GetDescendants()) do
          if part:IsA("BasePart") and part.CanCollide ~= false and (part.Transparency or 0) < 1 and part.Parent ~= door and part.Name ~= "Floor" and part.Name ~= "Foundation" and not part.Name:match("Porch") and part.Name ~= "Step" and part.Name ~= "Rug" and part.Name ~= "Tile" then
            local probe = mk.Position + Vector3.new(0, 2, 0)
            if obbContains(part.CFrame, part.Size, probe, 0.6) then
              print("  blocked door:", H.name, door.Name, mk.Name, "by", part.Name)
              check(false, H.name .. " " .. door.Name .. " path clear")
            end
          end
        end
      end
    end
  end
  -- footprint clear of roads
  for _, b in ipairs(H.blocks) do
    for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
      local p = H:at(b.x + sx * b.w / 2, 0, b.z + sz * b.d / 2).Position
      check(Layout.roadDist(p.X, p.Z) > 2, H.name .. " corner clear of roads")
    end end
  end
end
-- interior doorways: you can walk through them (2.5 studs either side is clear)
for _, H in ipairs(WB.houses) do
  for _, dw in ipairs(H.doorways or {}) do
    for _, off in ipairs({ -1.8, -0.9, 0, 0.9, 1.8 }) do
      local lx, lz = dw.x, dw.z
      if dw.axis == "z" then lz = lz + off else lx = lx + off end
      local p = H:at(lx, dw.fy + 2.5, lz).Position
      for _, part in ipairs(H.furn:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide ~= false and (part.Transparency or 0) < 1 and part.Name ~= "Floor" and part.Name ~= "Rug" and part.Name ~= "DoorwayTrim" and part.Name ~= "WallInside" then
          if obbContains(part.CFrame, part.Size, p, 0.3) then
            print("  doorway blocked:", H.name, dw.x, dw.z, "by", part.Name)
            check(false, H.name .. " doorway clear")
          end
        end
      end
    end
  end
end
-- door swing: the open panel must not pass through furniture
for _, rec in ipairs(HS.GetDoors()) do
  local H
  for _, h in ipairs(WB.houses) do if h.name == rec.house then H = h end end
  local folder = H and H.furn or rec.model.Parent:FindFirstChild("Interior")
  if folder then
    for t = -0.45, 0.45, 0.15 do
      for _, y in ipairs({ -2, 0, 2 }) do
        local p = rec.openCf * Vector3.new(t * 4.7, y, 0)
        for _, part in ipairs(folder:GetDescendants()) do
          if part:IsA("BasePart") and part.CanCollide ~= false and (part.Transparency or 0) < 1 and part.Name ~= "Floor" and part.Name ~= "Rug" and part.Name ~= "Tile" and part.Name ~= "WallInside" then
            if obbContains(part.CFrame, part.Size, p, 0) then
              print("  door swing hits:", rec.house, rec.name, part.Name)
              check(false, rec.house .. " " .. rec.name .. " swings freely")
            end
          end
        end
      end
    end
  end
end
-- OVERLAP_CHECK
local MAJOR = { SofaBase=1, ChairBase=1, TableTop=1, DiningTop=1, BedFrame=1, Nightstand=1, WardrobeBack=1, Dresser=1, Fridge=1, Cabinets=1, Stove=1, Tub=1, ToiletBowl=1, Vanity=1, Washer=1, Desk=1, DeskTop=1, PianoBody=1, ShelfBack=1, TVStand=1, FireplaceSide=1, Hearth=1, ToyChest=1, Counter=1, BackBar=1, BoothBase=1, Jukebox=1, Pinball=1, Grill=1, PrepTable=1, PantryShelf=1, DustSheet=1 }
local function corners(p)
  local out = {}
  local h = p.Size / 2
  for _, sx in ipairs({-0.8,0,0.8}) do for _, sz in ipairs({-0.8,0,0.8}) do
    table.insert(out, p.CFrame * Vector3.new(h.X*sx, 0, h.Z*sz))
  end end
  return out
end
local function inside(p, v)
  local lp = p.CFrame:PointToObjectSpace(v); local h = p.Size/2
  return math.abs(lp.X) < h.X and math.abs(lp.Y) < h.Y + 0.5 and math.abs(lp.Z) < h.Z
end
for _, H in ipairs(WB.houses) do
  local list = {}
  for _, d in ipairs(H.furn:GetDescendants()) do if d:IsA("BasePart") and MAJOR[d.Name] then table.insert(list, d) end end
  for i = 1, #list do for j = i+1, #list do
    local a, b = list[i], list[j]
    if a.Parent ~= b.Parent or true then
      for _, c in ipairs(corners(a)) do
        if inside(b, c) and (a.CFrame.Position - b.CFrame.Position).Magnitude > 0.5 then
          print("  overlap:", H.name, a.Name, b.Name, tostring(H.cf:PointToObjectSpace(a.Position))); break
        end
      end
    end
  end end
end

-- houses don't overlap each other
for i, A in ipairs(WB.houses) do
  for j, B in ipairs(WB.houses) do
    if i < j then
      local a, b = A.cf.Position, B.cf.Position
      check((a - b).Magnitude > 40, A.name .. " vs " .. B.name .. " spacing")
    end
  end
end
-- no tree inside town or on a road
for _, t in ipairs(world.Forest.Trees:GetChildren()) do
  local p = t:GetPivot().Position
  if Layout.inTown(p.X, p.Z, -12) or Layout.roadDist(p.X, p.Z) < 3 then
    check(false, "tree in town/road at " .. tostring(p))
  end
end
-- houses and doors
local houses = HS.GetHouses(); local nh = 0
for name, h in pairs(houses) do
  nh = nh + 1
  check(#h.doors == 2, name .. " has 2 doors")
  check(#h.peeks >= 1, name .. " has peek points")
  check(#h.interior >= 1, name .. " has interior")
  check(HS.HouseAt(h.center) == name, name .. " centre is inside")
  for _, d in ipairs(h.doors) do
    check(HS.HouseAt(d.inside.Position) == name, name .. " " .. d.name .. " inside marker is inside")
    check(HS.HouseAt(d.outside.Position) == nil, name .. " " .. d.name .. " outside marker is outside")
    local closedD = (d.closedCf.Position - d.inside.Position).Magnitude
    local openD = (d.openCf.Position - d.inside.Position).Magnitude
    check(openD < closedD, name .. " " .. d.name .. " swings inward")
    for _, pp in ipairs(h.peeks) do
      check(HS.HouseAt(pp.Position) == nil, name .. " peek point is outside")
    end
  end
end
check(nh == 7, "7 buildings, got " .. nh)
print("buildings", nh, "doors", #HS.GetDoors(), "wander nodes", #CS:GetTagged("WanderNode"), "spawns", #CS:GetTagged("MonsterSpawn"))
-- no AI node inside a house
for _, n in ipairs(CS:GetTagged("WanderNode")) do check(HS.HouseAt(n.Position) == nil, "wander node outside houses") end

-- door interactions
local blue = houses["Blue House"]
local front = blue.doors[1]
local function standAt(p, pos) local hrp = p.Character.HumanoidRootPart; hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)); p:SetAttribute("House", HS.HouseAt(hrp.Position) or "") end
standAt(alice, front.outside.Position)
front.lockPrompt.Triggered:Fire(alice)
check(not front.locked, "can't lock from outside")
standAt(alice, front.inside.Position)
check(alice:GetAttribute("House") == "Blue House", "tracked inside Blue House")
front.lockPrompt.Triggered:Fire(alice)
check(front.locked, "locked from inside")
MOCK.now = MOCK.now + 1
standAt(alice, front.outside.Position)
front.usePrompt.Triggered:Fire(alice)
check(not front.open, "locked door does not open from outside")
MOCK.now = MOCK.now + 1
standAt(alice, front.inside.Position)
front.usePrompt.Triggered:Fire(alice)
check(front.open and not front.locked, "opening from inside unlocks")
check((front.panel.CFrame.Position - front.openCf.Position).Magnitude < 0.01, "panel moved to open")
MOCK.now = MOCK.now + 1
front.usePrompt.Triggered:Fire(alice)
check(not front.open, "closes")

-- run the monster
local function run(seconds, log)
  local last = nil
  for _ = 1, math.floor(seconds * 10) do
    MOCK.now = MOCK.now + 0.1
    for i = #MOCK.threads, 1, -1 do
      local co = MOCK.threads[i]
      if coroutine.status(co) == "dead" then table.remove(MOCK.threads, i) else
        local ok, err = coroutine.resume(co); if not ok then error(err) end
      end
    end
    local m = MS.Model()
    local st = m and m:GetAttribute("State") or "none"
    if st ~= last then table.insert(log, st); last = st end
  end
end

local TG = require(server.TerrainGen)
MOCK.groundY = function(x, z) return math.max(TG.height(x, z), 0) end
MOCK.indoorY = function(p) if HS.HouseAt(p) then return 4.5 end return nil end
-- walls: the mock monster can only enter a house through an open door
MOCK.blockMove = function(pos)
  local h = HS.HouseAt(pos)
  if not h then return false end
  for _, d in ipairs(houses[h].doors) do if d.open then return false end end
  return true
end
-- scenario 1: Alice inside Blue House, both doors locked
for _, d in ipairs(blue.doors) do d.locked = false; HS.SetLocked(d, true) end
standAt(alice, blue.center - Vector3.new(0, 5, 0))
MS.Spawn()
local fo = blue.doors[1].outside.Position
MS.Model():PivotTo(CFrame.new(fo + (fo - blue.center).Unit * 12 + Vector3.new(0, 4, 0)))
local log = {}
run(120, log)
print("locked house: " .. table.concat(log, " > "))
check(alice:GetAttribute("Alive") == true, "survives behind locked doors")

-- scenario 2: doors unlocked
MS.Despawn()
for _, d in ipairs(blue.doors) do HS.SetLocked(d, false) end
MS.Spawn()
MS.Model():PivotTo(CFrame.new(fo + (fo - blue.center).Unit * 12 + Vector3.new(0, 4, 0)))
log = {}
run(120, log)
print("unlocked house: " .. table.concat(log, " > "))
check(alice:GetAttribute("Alive") == false, "caught when the door is unlocked")

-- scenario 3: Bob standing outside in the square
MS.Despawn()
local bob = MOCK.makePlayer("Bob", Vector3.new(30, 3, 60))
bob:SetAttribute("Alive", true); bob:SetAttribute("House", "")
MS.Spawn()
log = {}
run(240, log)
print("outside: " .. table.concat(log, " > "))
check(bob:GetAttribute("Alive") == false, "caught outside")
check(gs:GetAttribute("AliveCount") == 0, "alive count 0")

-- scenario 4: dawn retreat
local carl = MOCK.makePlayer("Carl", Vector3.new(0, 3, -10)); carl:SetAttribute("Alive", true); carl:SetAttribute("House", "")
MS.Despawn(); MS.Spawn(); run(2, {})
MS.Retreat(); log = {}; run(40, log)
print("dawn: " .. table.concat(log, " > "))
check(MS.Model() == nil, "monster gone after retreat")
-- ===================== DROP 2 SCENARIOS =====================
local warns = {}
local realWarn = warn
warn = function(...) table.insert(warns, table.concat({...}, " ")); print("WARN", ...) end
local function step(seconds, watch)
  local log, last = {}, nil
  for _ = 1, math.floor(seconds * 10) do
    MOCK.now = MOCK.now + 0.1
    for i = #MOCK.threads, 1, -1 do
      local co = MOCK.threads[i]
      if coroutine.status(co) == "dead" then table.remove(MOCK.threads, i) else
        local ok, err = coroutine.resume(co); if not ok then error(err) end
      end
    end
    if watch then
      local st = watch()
      if st ~= last then table.insert(log, tostring(st)); last = st end
    end
  end
  return table.concat(log, " > ")
end
local function revive(p, pos)
  p:SetAttribute("Alive", true); p:SetAttribute("Hidden", nil); p:SetAttribute("Sprinting", false); p:SetAttribute("Crouching", false)
  local hrp = p.Character.HumanoidRootPart
  hrp.Anchored = false
  hrp.CFrame = CFrame.new(pos); hrp.AssemblyLinearVelocity = Vector3.new()
  p:SetAttribute("House", HS.HouseAt(pos) or "")
end
local everyone = { alice, bob, carl }
local function onlyAlive(who)
  for _, p in ipairs(everyone) do
    if p ~= who then p:SetAttribute("Alive", false) end
  end
end
MS.Despawn(); LIS.Despawn()

-- A. intro
local IP = require(game:GetService("ReplicatedStorage").Shared.IntroPath)
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local prev = -1
for t = 0, C.INTRO.DRIVE, 0.25 do
  local p = IP.Progress(t)
  check(p >= prev, "intro progress never goes backwards")
  prev = p
end
check(prev < C.INTRO.TREE - 0.02, "car stops before the fallen tree")
local function timeAt(f) for t = 0, C.INTRO.DRIVE, 0.05 do if IP.Progress(t) >= f then return t end end return 99 end
print(("intro timing: miles %.1fs figure %.1fs welcome %.1fs welcome2 %.1fs back %.1fs"):format(timeAt(C.INTRO.SIGN_MILES), timeAt(C.INTRO.FIGURE), timeAt(C.INTRO.WELCOME_1), timeAt(C.INTRO.WELCOME_2), timeAt(C.INTRO.WELCOME_BACK)))
local road = workspace.World:FindFirstChild("IntroRoad")
check(road ~= nil, "intro road built")
check(road and road:FindFirstChild("IntroCar") and road:FindFirstChild("FallingTree") and road:FindFirstChild("IntroFigure"), "intro car, tree and figure exist")
revive(alice, Vector3.new(0, 3, 40)); revive(bob, Vector3.new(10, 3, 40)); revive(carl, Vector3.new(20, 3, 40))
gs:SetAttribute("Phase", "Intro")
INTRO.Begin()
check(alice.Character.HumanoidRootPart.Anchored == true, "frozen during the intro")
local sp = INTRO.ArrivalSpot(1)
check(HS.HouseAt(sp) == nil, "arrival spot is outdoors")
remotes.SkipIntro.OnServerEvent:Fire(alice)
check(alice.Character.HumanoidRootPart.Anchored == true, "cannot skip the first time")
INTRO.Finish()
check(alice.Character.HumanoidRootPart.Anchored == false and alice:GetAttribute("SeenIntro") == true, "intro finished, seen")
INTRO.Begin(); remotes.SkipIntro.OnServerEvent:Fire(alice)
check(alice.Character.HumanoidRootPart.Anchored == false, "can skip the second time")
INTRO.Finish()
gs:SetAttribute("Phase", "Night"); gs:SetAttribute("Night", 2)

print("  watcher before B:", tostring(workspace.Watcher:GetPivot().Position), WS.Showing())
-- B. hiding: the Smiler ignores hidden players unless it saw them climb in
local wardSpot
for _, sp2 in ipairs(game:GetService("CollectionService"):GetTagged("HidingSpot")) do
  if sp2:GetAttribute("House") == "Blue House" and sp2:GetAttribute("Kind") == "Wardrobe" then wardSpot = sp2 end
end
check(wardSpot ~= nil, "Blue House wardrobe spot exists")
revive(alice, wardSpot.Position + Vector3.new(0, 0, -4)); onlyAlive(alice)
for _, d in ipairs(blue.doors) do HS.SetLocked(d, false); HS.SetOpen(d, true, "test") end
wardSpot:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(alice)
check(alice:GetAttribute("Hidden") == "Wardrobe", "alice hides in the wardrobe")
MS.Spawn()
MS.Model():PivotTo(CFrame.new(HS.GetHouse("Blue House").center + Vector3.new(0, -2, 0)))
local log = step(40, function() return MS.Model() and MS.Model():GetAttribute("State") end)
print("hidden, unseen: " .. log)
check(alice:GetAttribute("Alive") == true, "hidden and unseen = safe")
-- now it watches her climb in
remotes.LeaveHide.OnServerEvent:Fire(alice)
check(alice:GetAttribute("Hidden") == nil, "came out of hiding")
local caughtSeen, checks = 0, 0
for trial = 1, 6 do
  revive(alice, wardSpot.Position + Vector3.new(0, 0, -4))
  MS.Despawn(); MS.Spawn()
  local mm = MS.Model()
  mm:PivotTo(CFrame.new(alice.Character.HumanoidRootPart.Position + Vector3.new(8, 0, 0)))
  step(0.3)
  wardSpot:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(alice)
  local l = step(20, function() return MS.Model() and MS.Model():GetAttribute("State") end)
  if l:find("CheckHide") then checks = checks + 1 end
  if alice:GetAttribute("Alive") == false then caughtSeen = caughtSeen + 1 end
  if alice:GetAttribute("Hidden") then remotes.LeaveHide.OnServerEvent:Fire(alice) end
end
print(("seen hiding: it checked %d/6 times, caught %d/6"):format(checks, caughtSeen))
check(checks >= 3, "the Smiler checks a hiding spot it watched you use")
MS.Despawn()

print("  watcher before C:", tostring(workspace.Watcher:GetPivot().Position), WS.Showing())
-- C. the Listener: sprinting gets you caught, crouching keeps you alive
revive(bob, Vector3.new(-40, 3, 60)); onlyAlive(bob)
LIS.Spawn()
LIS.Model():PivotTo(CFrame.new(-40, 4, 110))
bob:SetAttribute("Sprinting", true)
bob.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(20, 0, 0)
local llog = step(30, function() return LIS.Model() and LIS.Model():GetAttribute("State") end)
print("listener vs sprinter: " .. llog)
check(bob:GetAttribute("Alive") == false, "sprinting near the Listener gets you caught")
revive(carl, Vector3.new(-40, 3, 60)); onlyAlive(carl)
carl:SetAttribute("Crouching", true)
carl.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(5, 0, 0)
LIS.Despawn(); LIS.Spawn(); LIS.Model():PivotTo(CFrame.new(-40, 4, 110))
llog = step(30, function() return LIS.Model() and LIS.Model():GetAttribute("State") end)
print("listener vs crouched: " .. llog)
check(carl:GetAttribute("Alive") == true, "crouching = silent = safe")
-- noise from inside a house: it pounds on the walls and leaves
revive(carl, HS.GetHouse("Mint House").center - Vector3.new(0, 4, 0)); onlyAlive(carl)
carl:SetAttribute("Crouching", false); carl:SetAttribute("Sprinting", true)
carl.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(10, 0, 0)
LIS.Despawn(); LIS.Spawn(); LIS.Model():PivotTo(CFrame.new(HS.GetHouse("Mint House").center + Vector3.new(40, -2, 0)))
llog = step(25, function() return LIS.Model() and LIS.Model():GetAttribute("State") end)
print("listener vs noisy house: " .. llog)
check(llog:find("Pound") ~= nil, "it claws at the house")
check(carl:GetAttribute("Alive") == true, "it can't get in")
LIS.Despawn()
carl:SetAttribute("Sprinting", false)

print("  watcher before D:", tostring(workspace.Watcher:GetPivot().Position), WS.Showing())
-- D. the Watcher: appears in view, vanishes when stared at, marks you
revive(carl, Vector3.new(0, 3, 40)); onlyAlive(carl)
carl:SetAttribute("Marked", 0)
gs:SetAttribute("Phase", "Night")
local appeared = false
for yaw = 0, 330, 30 do
  carl.Character.HumanoidRootPart.CFrame = CFrame.new(0, 3, 40) * CFrame.Angles(0, math.rad(yaw), 0)
  if WS.Appear(carl) then appeared = true break end
end
check(appeared, "the Watcher finds a place to stand")
if appeared then
  local wpos = workspace.Watcher:GetPivot().Position
  local h = carl.Character.HumanoidRootPart
  h.CFrame = CFrame.lookAt(h.Position, Vector3.new(wpos.X, h.Position.Y, wpos.Z))
  print("  watcher at", tostring(wpos), "dist", (wpos - h.Position).Magnitude, "threads", #MOCK.threads)
  step(3)
  print("  showing after", WS.Showing(), "marked", carl:GetAttribute("Marked"))
  check(not WS.Showing(), "it vanishes when you stare")
  check((carl:GetAttribute("Marked") or 0) == 1, "staring at it marks you")
end

-- E. the stranger at dusk
revive(alice, HS.GetHouse("Red House").center - Vector3.new(0, 4, 0)); onlyAlive(alice)
local red = HS.GetHouse("Red House")
for _, d in ipairs(red.doors) do HS.SetOpen(d, false, "test"); HS.SetLocked(d, false) end
gs:SetAttribute("Phase", "Dusk")
MS.SpawnDisguised()
check(MS.Disguised(), "spawned disguised")
check(MS.Model():GetAttribute("Dangerous") == false, "not dangerous while disguised")
local frontRed = red.doors[1]
MS.Model():PivotTo(CFrame.new(frontRed.outside.Position + (frontRed.outside.Position - red.center).Unit * 15 + Vector3.new(0, 3, 0)))
local dl = step(45, function() return MS.Model() and MS.Model():GetAttribute("State") end)
print("stranger: " .. dl)
check(alice:GetAttribute("Alive") == true, "the stranger doesn't hurt anyone")
check(not dl:find("TryHandle") and not dl:find("Catch"), "the stranger never forces a door")
-- someone lets it in
MS.Despawn(); MS.SpawnDisguised()
MS.Model():PivotTo(CFrame.new(frontRed.outside.Position + Vector3.new(0, 3, 0)))
HS.SetOpen(frontRed, true, "test")
dl = step(15, function() return MS.Model() and MS.Model():GetAttribute("State") end)
print("let in: " .. dl)
check(dl:find("Guest") ~= nil, "it waits inside as a guest")
gs:SetAttribute("Phase", "Night")
MS.Reveal()
check(not MS.Disguised() and MS.Model():GetAttribute("Dangerous") == true, "revealed at night")
dl = step(20, function() return MS.Model() and MS.Model():GetAttribute("State") end)
print("reveal: " .. dl)
check(alice:GetAttribute("Alive") == false, "the guest takes whoever let it in")
MS.Despawn()

-- F. the fear director runs a whole night without errors
for _, p in ipairs(everyone) do revive(p, Vector3.new(math.random(-60, 60), 3, math.random(0, 100))) end
gs:SetAttribute("Phase", "Night")
DIR.OnPhase("Night")
local nwarn = #warns
step(300)
local derr = 0
for i = nwarn + 1, #warns do if warns[i]:find("director") then derr = derr + 1 end end
check(derr == 0, "director events run without errors")
warn = realWarn

-- G. M3-M5: progression, items, escape, notes and the six new creatures
local TG2 = require(server.TerrainGen)
DEPS.Ground = function(x, z) return math.max(TG2.height(x, z), 0) end
local DS = require(server.DataService); DEPS.DataService = DS
local RV = require(server.ReviveService); DEPS.ReviveService = RV
local escaped = nil
DEPS.OnEscape = function(r) escaped = r end
local okInit = true
for _, pair in ipairs({ {"Data", function() DS.Init(remotes) end}, {"Items", function() require(server.ItemService).Init(DEPS) end},
  {"Escape", function() require(server.EscapeService).Init(DEPS) end}, {"Notes", function() require(server.NoteService).Init(DEPS) end},
  {"Revive", function() RV.Init(DEPS) end}, {"Shop", function() require(server.ShopService).Init(DEPS) end},
  {"Lobby", function() require(server.LobbyService).Init(DEPS) end}, {"Creatures", function() require(server.CreatureService).Init(DEPS) end} }) do
  local ok, err = pcall(pair[2])
  if not ok then okInit = false; print("INIT FAIL " .. pair[1] .. ": " .. tostring(err)) end
end
check(okInit, "all M3-M5 services init")
for _, p in ipairs(everyone) do
  if not DS.Get(p) then pcall(function() game:GetService("Players").PlayerAdded:Fire(p) end) end
end
check(DS.Get(alice) ~= nil, "alice has a profile")
if DS.Get(alice) then
  local lv = alice:GetAttribute("Level")
  DS.Reward(alice, 1000, 500, "test")
  check(alice:GetAttribute("Level") > lv, "XP levels you up")
  check((alice:GetAttribute("Coins") or 0) >= 500, "coins added")
  remotes.ChooseRole.OnServerEvent:Fire(alice, "Medic")
  print("  level", alice:GetAttribute("Level"), "role", alice:GetAttribute("Role"), "coins", alice:GetAttribute("Coins"))
  remotes.BuyCosmetic.OnServerEvent:Fire(alice, "Ember")
  check(alice:GetAttribute("Light") == "Ember", "bought and equipped Ember light")
  DS.Discover(alice, "Mimic")
  check((alice:GetAttribute("Bestiary") or ""):find("Mimic") ~= nil, "bestiary entry saved")
end
local IS = require(server.ItemService)
IS.NewDay(3)
check(#workspace.Items:GetChildren() > 0, "items spawn in the morning")
local ES = require(server.EscapeService)
ES.ResetRound()
check(workspace:FindFirstChild("OldTruck", true) ~= nil, "the old truck exists")
check(#CS:GetTagged("TruckPart") == 4, "4 truck parts placed")
print("  truck parts placed:", #CS:GetTagged("TruckPart"), "notes:", #CS:GetTagged("Note"))
local CRS = require(server.CreatureService)
for night = 1, 5 do
  local plan = CRS.Plan(night, 3)
  print(("  night %d plan (3 players): Smiler + %s"):format(night, table.concat(plan, ", ")))
  check(#plan + 1 >= 2, "at least 2 creatures every night")
end
local NC = require(server.NightCreatures)
gs:SetAttribute("Phase", "Night"); gs:SetAttribute("SpeedMult", 1.2)
local function runCreature(name, ctl, secs, setup, after)
  for _, p in ipairs(everyone) do revive(p, Vector3.new(0, 3, 40)) end
  if setup then setup() end
  local nw = #warns
  local ok, err = pcall(ctl.Spawn)
  check(ok, name .. " spawns: " .. tostring(err))
  if after then after() end
  local slog = step(secs, function()
    local st = {}
    for _, m in ipairs(CS:GetTagged("Creature")) do if m.Parent and m:GetAttribute("Creature") ~= "Smiler" and m:GetAttribute("Creature") ~= "Listener" and m:GetAttribute("Creature") ~= "Watcher" then table.insert(st, tostring(m:GetAttribute("State"))) end end
    return table.concat(st, "/")
  end)
  print("   states: " .. slog:sub(1, 300))
  local errs = 0
  for i = nw + 1, #warns do if warns[i]:find("error") then errs = errs + 1; print("   ", warns[i]) end end
  check(errs == 0, name .. " runs without errors")
  local dead = {}
  for _, p in ipairs(everyone) do if p:GetAttribute("Alive") == false then table.insert(dead, p.Name) end end
  pcall(ctl.Retreat); step(3); pcall(ctl.Despawn)
  print(("  %s: %ds, caught [%s]"):format(name, secs, table.concat(dead, ",")))
  return dead
end
-- Mimic: everyone in Red House with the door open = it gets in
runCreature("Mimic", NC.Mimic, 60, function()
  local red = HS.GetHouse("Red House")
  for _, p in ipairs(everyone) do revive(p, red.center - Vector3.new(0, 4, 0)) end
  for _, d in ipairs(red.doors) do HS.SetLocked(d, false); HS.SetOpen(d, true, "test") end
end)
runCreature("Crawler", NC.Crawler, 40, function()
  local grey = HS.GetHouse("Grey House")
  for _, p in ipairs(everyone) do revive(p, grey.center - Vector3.new(0, 4, 0)) end
end)
runCreature("Lantern Lady", NC.LanternLady, 30, function()
  revive(alice, Vector3.new(0, 3, -48)); revive(bob, Vector3.new(30, 3, -48)); revive(carl, Vector3.new(-30, 3, -48))
end, function()
  local lady = workspace:FindFirstChild("LanternLady")
  lady:PivotTo(CFrame.lookAt(Vector3.new(-20, 3.4, -48), Vector3.new(0, 3.4, -48)))
end)
runCreature("Twins", NC.Twins, 40)
local Lay = require(server.Layout)
local woods
for _, sp3 in ipairs(CS:GetTagged("MonsterSpawn")) do
  local p3 = sp3.Position
  if not Lay.inTown(p3.X, p3.Z, 10) and Lay.creekDist(p3.X, p3.Z) > 15 then woods = p3 break end
end
print("  woods spot:", tostring(woods))
runCreature("Hollow Dogs", NC.HollowDogs, 40, function()
  revive(alice, woods + Vector3.new(0, 2, 0)); revive(bob, woods + Vector3.new(3, 2, 3)); revive(carl, Vector3.new(0, 3, 40))
end, function()
  local a = alice.Character.HumanoidRootPart.Position
  print("   alice", tostring(a), "house", alice:GetAttribute("House"), "inTown", tostring(Lay.inTown(a.X, a.Z, 10)), "creek", Lay.creekDist(a.X, a.Z))
  for _, d in ipairs(workspace:GetChildren()) do if d.Name == "HollowDog" then print("   dog at", tostring(d:GetPivot().Position)) end end
end)
runCreature("Wedding Party", NC.WeddingParty, 60, function()
  revive(alice, Vector3.new(60, 3, -48))
  local mint = HS.GetHouse("Mint House")
  revive(bob, mint.center - Vector3.new(0, 4, 0))
  for _, d in ipairs(mint.doors) do HS.SetLocked(d, true); HS.SetOpen(d, false, "test") end
end)
check(bob:GetAttribute("Alive") == true, "locked inside = safe from the Wedding Party")
-- full night through CreatureService (spawns are delayed in Roblox; here we call them directly)
for _, p in ipairs(everyone) do revive(p, Vector3.new(math.random(-60, 60), 3, math.random(0, 100))) end
local nw = #warns
CRS.StartNight(5)
for _, id in ipairs({ "Mimic", "Crawler", "Twins" }) do end
NC.Mimic.Spawn(); NC.Crawler.Spawn(); NC.LanternLady.Spawn(); NC.Twins.Spawn(); NC.HollowDogs.Spawn(); NC.WeddingParty.Spawn()
step(60)
CRS.EndNight(); step(5); CRS.DespawnAll()
local errs = 0
for i = nw + 1, #warns do if warns[i]:find("error") or warns[i]:find("FAILED") then errs = errs + 1; print("   ", warns[i]) end end
check(errs == 0, "a full night with every creature runs clean")

-- H. this update: car on its wheels, town lights, the road home, chimes, daily events
do
  MOCK.realDelay = true
  local car = workspace:FindFirstChild("IntroCar", true)
  check(car ~= nil, "intro car exists")
  if car then
    local low, outer, body = math.huge, 0, nil
    local rootCf = car.PrimaryPart.CFrame
    for _, p in ipairs(car:GetDescendants()) do
      if p.Name == "Wheel" then
        low = math.min(low, p.Position.Y - p.Size.Y / 2)
        outer = math.max(outer, math.abs(rootCf:PointToObjectSpace(p.Position).X) + p.Size.X / 2)
      elseif p.Name == "Body" then body = p end
    end
    print(("  intro car: lowest tyre point y=%.2f (road top 0.30), tyre outer edge %.2f vs body half-width %.2f"):format(low, outer, body.Size.X / 2))
    check(math.abs(low - 0.3) < 0.05, "tyres sit exactly on the road")
    check(outer > body.Size.X / 2 + 0.2, "tyres stick out past the body")
  end
  local nStreet = #CS:GetTagged("StreetLight")
  print("  street lights:", nStreet, "bulb strings:", #(function() local t = {} for _, d in ipairs(workspace:GetDescendants()) do if d.Name == "BulbString" then table.insert(t, d) end end return t end)())
  check(nStreet > 40, "town has plenty of street lights")
  local TL = require(server.TownLife)
  local okTL, errTL = pcall(TL.Init, DEPS)
  check(okTL, "TownLife init: " .. tostring(errTL))
  local nChimes = 0
  for _, d in ipairs(workspace:GetChildren()) do if d.Name == "WindChime" then nChimes = nChimes + 1 end end
  check(nChimes >= 6, "every house has porch wind chimes (" .. nChimes .. ")")
  gs:SetAttribute("Phase", "Day")
  for _, p in ipairs(everyone) do revive(p, Vector3.new(0, 3, 40)) end
  revive(alice, Vector3.new(0, 3, 420))
  revive(bob, Vector3.new(445, 8, 40))
  step(2)
  local a, b = alice.Character.HumanoidRootPart.Position, bob.Character.HumanoidRootPart.Position
  print(("  road loop: alice now at z=%.0f ; woods loop: bob now at x=%.0f"):format(a.Z, b.X))
  check(a.Z < 260 and a.Z > 200, "walking out on Route 9 brings you back into town")
  check(b.X < -200, "walking off into the woods brings you out the other side")
  local DN = require(server.DayNight)
  local seen = {}
  for day = 1, 9 do
    local t, sub = TL.NewDay(day)
    if t then seen[gs:GetAttribute("Event")] = true; print("   day " .. day .. ": " .. t .. " - " .. sub) end
    if gs:GetAttribute("Blackout") then
      DN.SetLights(true)
      local offStreet, onHouse = 0, 0
      for _, l in ipairs(CS:GetTagged("StreetLight")) do if not l.Enabled then offStreet = offStreet + 1 end end
      for _, l in ipairs(CS:GetTagged("HouseLight")) do if l.Enabled then onHouse = onHouse + 1 end end
      check(offStreet == nStreet and onHouse > 0, "blackout: street lights stay off, house lights still work")
      check(TL.XPMult() == 2, "blackout pays double")
      DN.SetLights(false)
    end
    step(5)
  end
  local n = 0 for _ in pairs(seen) do n = n + 1 end
  check(n >= 3, "daily events vary (" .. n .. " kinds seen)")
  TL.ClearEvent()
  -- a creature near a porch rings the chimes
  gs:SetAttribute("Phase", "Night")
  local fired = 0
  local InstT = getmetatable(remotes.Fx)
  local realFire = rawget(InstT, "FireAllClients")
  rawset(InstT, "FireAllClients", function(self, kind, ...) if kind == "chime" then fired = fired + 1 end end)
  local red = HS.GetHouse("Red House")
  local probe = Instance.new("Model"); probe.Name = "Probe"; probe.Parent = workspace
  local pp = Instance.new("Part"); pp.Parent = probe; probe.PrimaryPart = pp
  pp.CFrame = CFrame.new(red.doors[1].outside.Position + Vector3.new(4, 0, 0))
  probe:SetAttribute("Dangerous", true); CS:AddTag(probe, "Creature")
  step(1.5)
  check(fired > 0, "wind chimes ring when something dangerous is at the door")
  probe:Destroy(); rawset(InstT, "FireAllClients", realFire)
end

print(fails == 0 and "ALL CHECKS PASSED" or ("FAILURES: " .. fails))
''')
