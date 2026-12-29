# Stayville

Stayville is a multiplayer Roblox horror-survival game for 1–6 players.

Survive five nights in a town with no exits. Find supplies and truck parts, protect each house, and learn how to survive nine different creatures. Repair the truck at the gas station or survive all five nights to escape.

## Play

1. Build the place file:

   ```powershell
   python tools/build_place.py
   ```

2. Open `Stayville.rbxlx` in Roblox Studio.
3. Enable **Game Settings → Security → Enable Studio Access to API Services** to use DataStores.
4. Press **Play**, or use **Test → Clients and Servers** to test multiplayer.

For a faster offline round test:

```powershell
python -m pip install lupa
python tools/test_logic.py
python tools/test_main.py
```

## Controls

| Key | Action |
| --- | --- |
| E | Use doors, seats, hiding spots, items, and revive |
| F | Lock doors, install truck parts, or start the truck |
| Q | Open or close curtains |
| R | Read notes or inspect objects |
| C | Crouch |
| Shift | Sprint |
| Left click | Use the held item |
| J | Open the journal |
| B | Open the shop |
| G | Ghost: flicker nearby lights |

Mobile players can use the on-screen buttons and item controls.

## Game rules

- A lobby timer starts each round. Ready players can shorten it.
- Find items during the day and prepare before dusk.
- Creatures become more numerous and more dangerous over five nights.
- Players who are caught return as ghosts and can still help teammates.
- Everyone near the truck when it starts can escape.

XP, coins, levels, notes, badges, cosmetics, and daily rewards are saved with Roblox DataStores.

## Development

Main source files are in `src/`:

```text
src/shared/   Configuration, intro paths, and lore
src/server/   World building, round logic, AI, and player services
src/client/   HUD, menus, atmosphere, intro, and effects
src/first/    Loading screen
tools/        Place builder and offline tests
```

Test and source configuration are in [src/shared/Config.lua](src/shared/Config.lua). Set `DEBUG_FAST = false` before publishing.

## Publishing

1. Set `DEBUG_FAST = false` in `src/shared/Config.lua`.
2. Build `Stayville.rbxlx`.
3. Open it in Roblox Studio and publish it to Roblox.
4. Set the maximum player count to 6.
5. Enable Studio Access to API Services.
6. Add shop product IDs and badge IDs in `src/shared/Config.lua`.
7. Add optional sound IDs in `Config.SOUNDS`.

Read Studio **View → Output** for errors. Round scripts print messages beginning with `[Stayville]`.
