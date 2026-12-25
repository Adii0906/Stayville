"""Runs Main.server.lua end to end against the mock: lobby -> intro -> 5 nights, with every service live."""
import os, sys
from lupa import LuaRuntime
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = LuaRuntime(unpack_returned_tuples=True)
mock = L.execute(open(os.path.join(ROOT, "tools/mock_roblox.lua")).read())
L.globals().MOCK = mock
L.globals().READ = lambda rel: open(os.path.join(ROOT, "src", rel)).read()
L.globals().SEED = int(sys.argv[1]) if len(sys.argv) > 1 else 1
L.globals().IMMORTAL = len(sys.argv) > 2
L.execute(r'''
math.randomseed(SEED)
local cache = {}
local realRequire = require
function require(inst)
  if type(inst) == "table" and inst.__props and inst.__props.__file then
    if cache[inst] == nil then
      local env = setmetatable({ script = inst }, { __index = _G })
      cache[inst] = assert(load(READ(inst.__props.__file), inst.Name, "t", env))()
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
for _, n in ipairs({"Config","IntroPath","Lore"}) do module(shared, n, "shared/" .. n .. ".lua") end
local server = Instance.new("Folder"); server.Name = "Server"; server.Parent = game:GetService("ServerScriptService")
for _, n in ipairs({"Layout","BuildKit","TerrainGen","Flora","Props","HouseKit","Furniture","Houses","Diner","Town","Spots","WorldBuilder","DayNight","HouseService","LifeService","MonsterService","SocialService","Noise","HideService","WatcherService","ListenerService","DirectorService","IntroService","DataService","ShopService","ReviveService","LobbyService","ItemService","EscapeService","NoteService","CreatureKit","NightCreatures","CreatureService","TownLife"}) do
  module(server, n, "server/" .. n .. ".lua")
end
local C = require(shared.Config)
C.DEBUG_FAST = true
MOCK.realDelay = true
local warns = {}
warn = function(...) local s = table.concat({...}, " "); table.insert(warns, s); print("WARN", s) end
local p1 = MOCK.makePlayer("Ann", Vector3.new(0, 3, 40))
local p2 = MOCK.makePlayer("Ben", Vector3.new(5, 3, 40))
if IMMORTAL then
  local LS = require(server.LifeService)
  local real = LS.Catch
  CATCHES = 0
  LS.Catch = function(p, m) CATCHES = CATCHES + 1; return false end
end
local main = Instance.new("Script"); main.Name = "Main"; main.Parent = server
local env = setmetatable({ script = main }, { __index = _G })
assert(load(READ("server/Main.server.lua"), "Main", "t", env))()
for _, p in ipairs({ p1, p2 }) do game:GetService("Players").PlayerAdded:Fire(p) end
local gs = RS.GameState
print("BuildError:", tostring(gs:GetAttribute("BuildError")))
local phases, last = {}, nil
for i = 1, 20000 do
  MOCK.now = MOCK.now + 0.1
  for j = #MOCK.threads, 1, -1 do
    local co = MOCK.threads[j]
    if coroutine.status(co) == "dead" then table.remove(MOCK.threads, j) else
      local ok, err = coroutine.resume(co); if not ok then print("THREAD ERROR", err); table.remove(MOCK.threads, j) end
    end
  end
  local ph = gs:GetAttribute("Phase") .. (gs:GetAttribute("Night") or "")
  if ph ~= last then
    local alive = 0
    for _, p in ipairs({p1, p2}) do if p:GetAttribute("Alive") then alive = alive + 1 end end
    table.insert(phases, ph .. "(" .. alive .. ")"); last = ph
  end
  if #phases > 2 and (ph:find("^Lobby")) then break end
end
print("phases: " .. table.concat(phases, " > "))
print("Ann: level", p1:GetAttribute("Level"), "xp", p1:GetAttribute("XP"), "coins", p1:GetAttribute("Coins"), "bestiary", p1:GetAttribute("Bestiary"))
print("warnings:", #warns, "catch attempts:", tostring(CATCHES))
''')
