# Grand Theft Lusaka

An original open-world action game set in a fictionalised Lusaka, built with **Godot 4.8 stable** and GDScript.
Version 0.13.0, a development build. The title is a working title and needs legal clearance before public release.

## Status
**0.13.0 runs in Godot 4.8** and its gameplay test passes. It has not been tested on a phone or on Windows.
It includes explosions, bikes, street vehicles to take, township areas, street jobs and ten story missions.
If loading fails, the next start turns on safe mode and the main menu shows where it stopped.
See [CHANGELOG.md](CHANGELOG.md).

## Get the builds from GitHub
1. Put these files in a GitHub repository on the `main` branch. Keep the hidden `.github` folder.
2. Open the **Actions** tab. *Build Android* and *Build Windows* start on each push, or use **Run workflow**.
3. Open a finished run and download from **Artifacts** (you must be signed in to GitHub):
   - `GrandTheftLusaka-Android-debug` holds `GrandTheftLusaka-debug.apk`
   - `GrandTheftLusaka-Windows-zip` holds `GrandTheftLusaka-Windows.zip`
   - `GrandTheftLusaka-exe` holds the EXE and its PCK (keep them together)

**Android:** unzip the download, open the APK and allow installs from that source. ARM64 devices only.
**Windows:** unzip and run `GrandTheftLusaka.exe`. It is unsigned, so SmartScreen may ask: *More info, Run anyway*.

## Run locally
First run `python3 tools/fetch_city.py` once to download the city models (the GitHub builds do this for you).

Install Godot 4.8 stable (standard build, not .NET), choose **Import**, select `project.godot`, then press F5.

## Controls
| Action | Keyboard | Gamepad |
|---|---|---|
| Move / drive | WASD or arrows | Left stick |
| Camera | Mouse | Right stick |
| Sprint | Shift | L3 |
| Jump / handbrake | Space | A |
| Talk / interact | E | X |
| Enter or exit car | F | Y |
| Horn | H | R3 |
| Dance | G | B |
| Draw or holster gun (Kondwani) | Q | L1 |
| Fire | Left click or Ctrl | Right trigger |
| Map | M | Back |
| Pause | Esc | Start |

Keys can be changed under Settings, Controls. Settings, Art layers switches each visual layer on or off. Phones get an on-screen stick and buttons.
Menus are mouse or touch driven; gamepad menu navigation is not finished.

## Layout
`scenes/` entry scenes, `scripts/` code by system, `data/` characters, vehicles and missions as JSON,
`tests/` headless smoke test, `ci/` build scripts, `docs/` design and build notes.

## Cheats and new controls

Open the cheat pad with **T** (gamepad D-pad down, or the `*` button on a phone). LB and RB are **Q** and **E** on a keyboard.

| Code | Effect |
| --- | --- |
| Up Up Down Down LB RB | All weapons |
| LB LB Up Down | Full health and armour |
| Up Down Left Right LB | Sports sedan |
| Right Right Left Up LB | Tank |
| Up Left Down Right Up | Fighter jet |
| Down Down Left Right RB | Light plane |
| LB RB Up Up Down | Helicopter (hold jump to lift off) |
| Left Right Left Right Up | Wanted level up |
| Down Up Down Up RB | Wanted level cleared |

- **V** changes the camera distance. **Q** cycles weapons. **M** opens the map.
- Aircraft: accelerate along Cairo Road, then hold jump to climb and sprint to descend. Fire with the shoot button in the tank and the jet.

## In the city

- Fists work without a weapon: use the shoot button. Police drop a pistol and a whip.
- Stand by a car in traffic and press the vehicle button to take it.
- Aircraft wait at the airstrip in the north (A on the map).
- The goods train stops at the western halt (R). Rob a wagon on foot.
- Walk into the burger joint (B), night club (N) or store ($) near the east road.
- The yellow taxi near the start offers a side job (interact while seated).
- **R** (FM on a phone) changes the car radio station.
