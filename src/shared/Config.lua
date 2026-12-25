-- STAYVILLE: every tunable number lives here.
local Config = {}

---------------------------------------------------------------- world
-- The map layout lives in ServerScriptService > Server > Layout.
-- Forest density and species are in Flora; terrain shape in TerrainGen.

---------------------------------------------------------------- round flow (seconds)
Config.LOBBY_COUNTDOWN = 45          -- lobby timer; restarts at LOBBY_JOIN_RESET when someone joins
Config.LOBBY_JOIN_RESET = 15
Config.LOBBY_ALL_READY = 5            -- everyone pressed READY: start in this many seconds
Config.DAY = 120
Config.DUSK = 25
Config.NIGHT = 150
Config.DAWN = 15
Config.NIGHTS_TO_SURVIVE = 5
Config.END_SCREEN = 12           -- game over or win screen
Config.DEBUG_FAST = false        -- true = every phase 4x shorter, for quick testing

---------------------------------------------------------------- the opening drive
Config.INTRO = {
	LENGTH = 44,          -- seconds, the whole cinematic
	DRIVE = 38,           -- seconds the car is moving
	ENABLED = true,       -- false = skip straight to Day 1
	-- the road the car drives on (far away from the town, hidden in fog)
	POINTS = {
		{ 4200, -520 }, { 4232, -330 }, { 4188, -130 }, { 4230, 70 }, { 4196, 270 }, { 4212, 470 }, { 4210, 560 },
	},
	-- where along the drive (0..1) things happen
	SIGN_MILES = 0.29,
	FIGURE = 0.45,
	WELCOME_1 = 0.55,
	WRECK = 0.63,
	WELCOME_2 = 0.71,
	WELCOME_BACK = 0.84,
	TREE = 0.975,
	CAPTIONS = {
		{ 3, 6, "GPS: Recalculating..." },
		{ 8.5, 12, "How long have we been on this road?" },
		{ 13, 16.5, "There's nothing on the map out here." },
		{ 17.2, 20, "...did you see that? Someone in the trees." },
		{ 23, 26.5, "RADIO: *static* ...almost home... *static*" },
		{ 27.5, 31, "Wait. We already passed that sign." },
		{ 32.5, 35.5, "Welcome BACK? What does that mean?" },
		{ 36.2, 38, "LOOK OUT!" },
	},
}

---------------------------------------------------------------- players
Config.WALK_SPEED = 16
Config.SPRINT_SPEED = 24
Config.STAMINA_MAX = 100
Config.STAMINA_DRAIN = 22        -- per second while sprinting
Config.STAMINA_REGEN = 14        -- per second while not sprinting
Config.RESPAWN_TIME = 4
Config.CROUCH_SPEED = 7          -- C to crouch: slow, and completely silent

-- how loud you are (studs). The Listener hears anything inside this radius.
Config.NOISE = {
	WALK = 14,
	SPRINT = 62,
	DOOR = 48,        -- opening or slamming a door
	RATTLE = 30,
	BELL = 75,        -- the diner's service bell
	JUKEBOX = 120,    -- music carries a long way at night
}

---------------------------------------------------------------- the monster
Config.Monster = {
	WANDER_SPEED = 8,
	SEARCH_SPEED = 12,
	CHASE_SPEED = 18.5,          -- faster than walking, slower than sprinting
	SPEED_PER_NIGHT = 1,         -- it gets faster every night
	SIGHT_RANGE = 95,
	SIGHT_FOV = 140,             -- degrees in front of it
	HEAR_RANGE = 18,             -- notices you this close even behind it
	SPRINT_HEAR_RANGE = 45,      -- running is loud
	CATCH_RANGE = 4.5,
	LOSE_TIME = 4,               -- seconds without seeing you before it gives up the chase
	SEARCH_TIME = 7,
	KNOCK_MIN = 8,
	KNOCK_MAX = 14,
	KNOCK_INTERVAL = 2.6,
	PEEK_CHANCE = 0.35,          -- after a locked door: press its face to a window
	FAKE_LEAVE_CHANCE = 0.3,     -- after a locked door: walk away, then come back
	BACK_DOOR_CHANCE = 0.45,     -- after a locked door: try the other door
	CATCH_PAUSE = 2.5,
}

-- the Watcher: never chases. It stands where you can see it, and vanishes if you look too long
Config.Watcher = {
	MIN_DIST = 45,
	MAX_DIST = 110,
	DAY_MIN_DIST = 95,     -- by day it only shows itself far away, at the edge of the fog
	VANISH_DIST = 28,      -- walk toward it and it's gone
	STARE_LIMIT = 1.4,     -- seconds you can look straight at it
	SHOW_TIME = 12,        -- max seconds per sighting
}

-- the Listener: blind, fast, lives in the woods. Hunts by sound. Can't open doors.
Config.Listener = {
	FROM_NIGHT = 2,        -- first night it comes out
	LURK_SPEED = 9,
	INVESTIGATE_SPEED = 20,
	HUNT_SPEED = 27,       -- faster than sprinting: you can't outrun it, you have to go quiet
	SPEED_PER_NIGHT = 1,
	CATCH_RANGE = 3.5,
	FORGET_TIME = 4,       -- seconds of silence before it gives up on a sound
	POUND_TIME = 7,        -- how long it claws at a house before leaving
}

-- the fear director: pacing between scares
Config.Director = {
	DAY_EVENT_MIN = 70,
	DAY_EVENT_MAX = 130,
	NIGHT_EVENT_MIN = 18,
	NIGHT_EVENT_MAX = 40,
	RELIEF_AFTER_CHASE = 25, -- quiet time after a chase or a catch
	STINGER_COOLDOWN = 90,   -- at most one music sting this often
}

Config.DISGUISE_LINES = {
	"Excuse me... have you seen my car?",
	"I'm not from around here either.",
	"Which house is yours?",
	"It's getting dark. You should get inside.",
	"Do you mind if I stay with you tonight?",
	"I love what you've done with the place.",
}

Config.KNOCK_LINES = {
	"Hello? It's so cold out here...",
	"Can I come in? Just for a minute.",
	"I heard you inside. Open the door.",
	"Please. I'm lost. Please let me in.",
	"You don't have to be scared of me.",
	"Why won't you open the door?",
	"It's okay. Everyone opens the door eventually.",
	"I can wait. I'm very patient.",
}
Config.WANDER_LINES = {
	"Lovely evening for a walk...",
	"Is anybody out here?",
	"Come out, come out...",
	"I can hear your heart.",
}
Config.CHASE_LINES = {
	"There you are!",
	"Don't run. I just want to talk.",
	"Wait for me!",
}

---------------------------------------------------------------- sounds
-- Paste free sound IDs from the Creator Store, like "rbxassetid://1234567". Empty = silent.
Config.SOUNDS = {
	Knock = "",          -- search: "door knock"
	DoorOpen = "",       -- search: "door creak open"
	DoorClose = "",      -- search: "door close"
	Lock = "",           -- search: "lock click"
	Rattle = "",         -- search: "door handle rattle"
	Bell = "",           -- search: "church bell" (rings at dusk)
	NightSting = "",     -- search: "horror sting"
	Caught = "",         -- search: "jumpscare"
	Heartbeat = "",      -- search: "heartbeat loop"
	DayAmbience = "",    -- search: "birds ambience"
	NightAmbience = "",  -- search: "night crickets ambience"
	Footstep = "",       -- search: "footstep grass"
	ServiceBell = "",    -- search: "service bell ding"
	Jukebox = "",        -- search: "1950s diner music" (the jukebox plays this)
	DinerMusic = "",     -- search: "soft diner ambience" (quiet background inside the diner)
	ForestAmbience = "", -- search: "forest night ambience"
	Engine = "",         -- search: "car engine interior loop" (intro)
	IntroMusic = "",     -- search: "eerie ambient drone" (intro)
	RadioStatic = "",    -- search: "radio static" (intro)
	TreeFall = "",       -- search: "tree falling crash" (intro)
	Brakes = "",         -- search: "car brakes screech" (intro)
	WatcherHum = "",     -- search: "low drone hum"
	ListenerClick = "",  -- search: "creature clicking"
	ListenerScreech = "",-- search: "creature screech"
	Pound = "",          -- search: "wall banging"
	Whisper = "",        -- search: "whisper"
	ForestCall = "",     -- search: "distant scream forest"
	TruckStart = "",     -- search: "old truck engine start"
	Pickup = "",         -- search: "item pickup"
	Creak = "",          -- search: "floorboard creak" (the Crawler)
	Giggle = "",         -- search: "child giggle" (the Twins)
	Howl = "",           -- search: "distant howl" (the dogs)
	WeddingBells = "",   -- search: "church bells eerie" (night 5)
	Freeze = "",         -- search: "ghostly whoosh" (the Lantern Lady)
	Wind = "",           -- search: "wind howling loop" (dusk and night)
	Chime = "",          -- search: "wind chimes" (porch chimes ring when something is close)
	Radio = "",          -- search: "old radio voice static" (the diner radio)
}

---------------------------------------------------------------- difficulty: every round is hard
-- creatures per night = BASE[night] + one more for every 2 extra players (capped), +/- adaptive
Config.Difficulty = {
	BASE = { 2, 3, 3, 4, 4 },          -- creatures active on nights 1..5 (the Smiler always counts as one)
	PER_EXTRA_PLAYERS = 2,             -- +1 creature per this many players above 1
	MAX = 5,
	SPEED = { 1.0, 1.1, 1.2, 1.3, 1.4 },
	DAY_SCALE = { 1.0, 0.9, 0.8, 0.7, 0.6 }, -- days get shorter
	ADAPT = true,                      -- easy night (nobody hurt) => +1 next night; brutal night => -1
	BOSS_NIGHT = 5,
}

---------------------------------------------------------------- escape: fix the old truck
Config.Escape = {
	PARTS = { "Car Battery", "Fuel Can", "Fuse Box", "Spark Plugs" },
	INSTALL_TIME = 4,                  -- seconds (Mechanic: 1.5)
	START_TIME = 6,                    -- holding the ignition (very loud)
	RADIUS = 45,                       -- players this close to the truck escape with it
}

---------------------------------------------------------------- items you find in town
Config.Items = {
	PER_DAY = 10,                      -- pickups that appear each morning
	MAX_CARRY = 4,
	FLASHLIGHT_BATTERY = 150,          -- seconds of light
	WEIGHTS = { Flashlight = 3, Battery = 3, Charm = 2, Boards = 2 },
}

---------------------------------------------------------------- roles
Config.Roles = {
	{ id = "Mechanic", level = 1, perk = "Installs truck parts 2x faster." },
	{ id = "Scout", level = 3, perk = "50% more stamina. Hears creatures from further away." },
	{ id = "Medic", level = 5, perk = "Can revive a fallen friend once per night (hold E on their ghost)." },
}

---------------------------------------------------------------- progression and rewards
Config.Economy = {
	XP_NIGHT = 60, COINS_NIGHT = 25,
	XP_ESCAPE = 400, COINS_ESCAPE = 150,
	XP_SURVIVE_ALL = 250, COINS_SURVIVE_ALL = 100,
	XP_PART = 40, COINS_PART = 15,
	XP_NOTE = 25, COINS_NOTE = 10,
	XP_BESTIARY = 30,
	XP_REVIVE = 50,
	DAILY = { 30, 40, 50, 60, 80, 100, 200 }, -- coins for streak day 1..7
	VIP_BONUS = 0.25,
}
function Config.XPForLevel(level)
	return 150 + (level - 1) * 120
end

---------------------------------------------------------------- the shop
-- Create these on create.roblox.com (your game > Monetization) and paste the IDs. 0 = not set up yet.
Config.Shop = {
	GAMEPASS_VIP = 0,          -- e.g. 299 Robux: +25% coins, gold light, VIP tag
	PRODUCT_REVIVE = 0,        -- e.g. 35 Robux: come back to life (while you are a ghost)
	PRODUCT_COINS_SMALL = 0,   -- e.g. 49 Robux: 500 coins
	PRODUCT_COINS_BIG = 0,     -- e.g. 199 Robux: 2500 coins
	COIN_PACKS = { small = 500, big = 2500 },
	COSMETICS = {
		{ id = "Warm", name = "Warm light", price = 0, color = { 255, 230, 190 } },
		{ id = "Ember", name = "Ember red", price = 150, color = { 255, 110, 80 } },
		{ id = "Moon", name = "Moon blue", price = 250, color = { 150, 190, 255 } },
		{ id = "Swamp", name = "Swamp green", price = 350, color = { 150, 255, 150 } },
		{ id = "Hex", name = "Hex purple", price = 600, color = { 200, 130, 255 } },
		{ id = "Gold", name = "VIP gold", price = -1, color = { 255, 210, 90 } }, -- VIP only
	},
}

-- Badges: create on create.roblox.com (your game > Associated items > Badges). 0 = off.
Config.Badges = {
	FirstNight = 0, Escaped = 0, AllFive = 0, LetStrangerIn = 0, Bestiary = 0, AllNotes = 0, Medic = 0,
}

Config.SOUNDS_EXTRA = true

return Config
