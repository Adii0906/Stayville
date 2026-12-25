# STAYVILLE: launch build (M1 to M5 in one place file)

A horror survival game for 1 to 6 players. A car drives into a town that won't let anyone leave. Survive 5 nights, or fix the old truck and drive out.

## How a round goes

1. **Lobby.** 45 second countdown. Anyone joining pushes it back to at least 15 s. If everyone presses READY, it drops to 5 s. Solo works. Pick a role on the lobby panel.
2. **Intro.** The car drive into town (skippable after the first time).
3. **Day.** Find glowing pickups (flashlight, battery, charm, boards), notes and the 4 truck parts. Days get shorter every night.
4. **Dusk.** The bell rings. Get inside, lock both doors (F), close the curtains (Q). A stranger walks into town.
5. **Night.** The creatures come out. More of them every night, and faster.
6. **Dawn.** Rewards, the journal fills in, and it starts again.

**Win** by surviving 5 nights, or by installing all 4 truck parts at the gas station and holding F on the ignition (very loud: everything hears it). Everyone within 45 studs escapes. **Lose** when everyone is taken. Caught players become ghosts who can still help.

## What makes each round different

- **The road home.** Walk out along Route 9, or deep into the woods, and you end up walking back into town. There is no way out except the truck.
- **Wind chimes.** Every porch has chimes. When something is close to that house, they ring. Listen for them.
- **Daily events** (from day 2, one per day, never the same twice in a row):
  - *Supply crate*: a crate with 4 items lands somewhere, marked by a red flare.
  - *The radio*: the diner radio gives a hint where a truck part is.
  - *Blackout*: no streetlights tonight, but surviving pays double XP and coins.
  - *The fog*: a thick fog all day and night.
- **Town at night.** Brighter street lamps with a glow you can see through the fog, and strings of warm bulbs across Main Street and around the gazebo (they all go dark in a blackout).

## Difficulty

| Night | Creatures (1 player) | Speed | Day length |
|---|---|---|---|
| 1 | 2 | 1.0x | 100% |
| 2 | 3 | 1.1x | 90% |
| 3 | 3 | 1.2x | 80% |
| 4 | 4 | 1.3x | 70% |
| 5 | 4 + Wedding Party | 1.4x | 60% |

Plus 1 creature per 2 extra players (max 5). It also adapts: nobody hurt last night means +1 tonight; half the group lost means -1. The Smiler is always one of them, and the game prefers creatures you didn't see last night. All numbers live in `Config.Difficulty`.

## The creatures

| Creature | What it does | How to survive |
|---|---|---|
| The Smiler | Lost traveller at dusk, monster at night. Knocks, tries handles, peeks | Lock both doors, curtains shut, never let a stranger in |
| The Watcher | Stands at the edge of sight. Never attacks | Don't stare. Being seen "marks" you, and the others hunt marked players first |
| The Listener | Blind, very fast, hunts by sound in the woods (night 2+) | Crouch or stand still |
| The Mimic | Knocks using a real friend's name | Check the survivors list on the right. Your friend is somewhere else |
| The Crawler | Under the floor. The boards creak 3.5 s before it comes up | Get on a bed, table or upstairs. Under the bed is the worst spot |
| The Lantern Lady | Walks the streets; her light freezes you for 3 s | Stay out of her light and away from streetlamps |
| The Twins | One giggles in front of you, the other sneaks up behind | Turn around. Looking at it stops it |
| The Hollow Dogs | Pack of 3 in the woods, tracks you | Cross the creek or reach town |
| The Wedding Party | Night 5 boss. A procession with bells walks every street | Be inside with the doors shut |

## Roles and progression

- **Mechanic** (level 1): installs truck parts in 1.5 s instead of 4 s.
- **Scout** (level 3): stamina lasts 50% longer.
- **Medic** (level 5): revives a ghost once per night (hold E on them for 4 s).

XP, level, coins, bestiary, notes, owned colours and stats save to a DataStore. Daily reward streak of 7 days. Players get XP for surviving nights, escaping, truck parts, notes, new bestiary entries and revives.

## Controls

| Key | Action |
|---|---|
| E | Doors, sit, hide, pick up, revive (Medic) |
| F (hold) | Lock or unlock a door from inside; install truck part; start truck |
| Q | Curtains |
| R | Read a note, look at something |
| C | Crouch (silent) |
| Shift | Sprint (loud) |
| Click | Use the held item (flashlight on/off, hang a charm on a door, board a window) |
| J | Journal (bestiary, notes, stats) |
| B | Shop |
| G | As a ghost: flicker the lights near you to warn friends |

On phones and tablets the journal, shop, settings, ready and ghost tools are tap buttons, items are used by tapping, and low graphics turns on automatically.

## Open and test

1. Double-click `Stayville.rbxlx` to open it in Roblox Studio and press **Play**.
2. Test multiplayer: **Test** tab, then **Clients and Servers**, 2 or 3 players.
3. Quick tests: set `DEBUG_FAST = true` in `ReplicatedStorage > Shared > Config` (phases 4x shorter). **Set it back to false before publishing.**
4. **Game Settings > Security > Enable Studio Access to API Services** must be ON, or saving won't work in Studio.

## Launch checklist

1. **Publish**: File > Publish to Roblox. Name it, pick the Horror genre.
2. **Max players**: Creator Dashboard > your game > Places > Stayville > Configure > Server Fill: max players **6**.
3. **API services**: Game Settings > Security: Enable Studio Access to API Services ON.
4. **Monetization** (create.roblox.com > your game > Monetization), then paste each ID into `Config.Shop`:
   - Game Pass **VIP** (suggested 299 Robux) to `GAMEPASS_VIP`
   - Developer Product **Revive** (35 Robux) to `PRODUCT_REVIVE`
   - Developer Product **500 coins** (49 Robux) to `PRODUCT_COINS_SMALL`
   - Developer Product **2500 coins** (199 Robux) to `PRODUCT_COINS_BIG`
   - Any ID left as 0 just shows "not set up yet" in the shop.
5. **Badges** (Associated Items > Badges; check the current badge fee there): First Night, Escaped, All Five Nights, Let a Stranger In, Full Bestiary, All Notes, Medic. Paste IDs into `Config.Badges`.
6. **Sounds**: paste free Creator Store sound IDs into `Config.SOUNDS` (every slot has a search hint). Most important: `Wind`, `Knock`, `Caught`, `Bell`, `NightAmbience`, `Chime`, `Creak`, `Giggle`, `Howl`, `WeddingBells`. Without sounds, a caption appears instead.
7. **Maturity questionnaire**: Creator Dashboard > Audience > Maturity & Compliance. Answer honestly (scary themes, no blood or gore). Expect a Mild or Moderate rating.
8. **Icon and thumbnails**: one 512x512 icon, at least 3 screenshots (the diner at dusk, the Lantern Lady on Main St, the truck).
9. Set `DEBUG_FAST = false`, publish again, then make the game **Public**.

## Store description (paste this)

> You took a wrong turn. The road brought you to Stayville, and now every road brings you back.
>
> Survive 5 nights with up to 6 friends. Lock the doors. Close the curtains. Don't open the door, no matter whose voice it is.
>
> 9 creatures, each with its own rules. Learn them, write them in your journal, or join the line.
>
> Fix the old truck and drive out... if you can stand how loud the engine is.
>
> Roles: Mechanic, Scout, Medic. Level up, unlock roles and flashlight colours. Daily rewards.

## Files

```
shared/  Config (every number), IntroPath, Lore (bestiary + 12 notes)
first/   Loading (ReplicatedFirst loading screen)
server/
  World: Layout, BuildKit, TerrainGen, Flora, Props, HouseKit, Furniture, Houses, Diner, Town, Spots, WorldBuilder
  Round: Main (the loop), DayNight, LobbyService, IntroService, DirectorService (pacing)
  Players: HouseService (doors, curtains), LifeService (caught, ghosts), HideService, ReviveService, Noise
  Creatures: MonsterService (Smiler), WatcherService, ListenerService, NightCreatures (Mimic, Crawler,
             Lantern Lady, Twins, Hollow Dogs, Wedding Party), CreatureKit (shared helpers), CreatureService (planning)
  Game: ItemService, EscapeService (truck), NoteService, SocialService (diner, seats)
  Money: DataService (saves, XP, coins, badges, daily), ShopService (VIP, products)
client/  Atmosphere, HUD, Intro, Fx (scare effects), Menu (level bar, lobby, journal, shop, settings, ghost tools)
tools/   build_place.py, mock_roblox.lua, test_logic.py, test_main.py (offline tests)
```

## If something breaks

Open **View > Output**, press Play, and copy the red lines (or a screenshot) to me. Every step prints a line starting with `[Stayville]`. A creature error never crashes the round; it prints `[Stayville] <name> error: ...` and keeps going.
