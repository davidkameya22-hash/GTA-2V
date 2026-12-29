# Changelog

## 0.13.0

Runs in Godot 4.8: gameplay test passes (162 checks). Not tested on a phone or Windows PC.

- Gang territory wars in five neighbourhoods; owned turf pays money.
- Pay N Spray: drive in to repair, repaint and lose the police.
- Gun shop selling weapons, armour and ammunition.
- Rainy-season showers, lit windows at night, lower and greener hills.

## 0.12.0

Runs in Godot 4.8: the gameplay test passes (157 checks). Not tested on a phone or on Windows.

- Fix: police now return at once after a wanted level clears.

- Cars, traffic, police vehicles, aircraft and the police helicopter explode when
  their health runs out. Burnt shells stay for a while.
- Animals and club dancers can be killed; story characters and job givers cannot.
- Motorbikes and bicycles with a visible rider; parked vehicles around town to take.
- Matero, Kalingalinga, Chawama, Kabulonga and Chelston; outer roads.
- Jobs: porter, troublemakers, bicycle deliveries.
- Three new missions: Matero Rising, No More Trucks, The Last Receipt.
- Textured road, paving, soil and iron roofing, pitched roofs, kerbs, power lines,
  grass, stronger colour.

## 0.11.1

- Fix for the game closing while loading on phones (not yet confirmed on a device):
  one shared animation set instead of a copy per person, fewer people and cars on
  phones, and loading in steps with a progress screen.
- If a start-up fails, the next one turns on safe mode and shows where it stopped.

## 0.11.0

- Wasted, Busted and Mission Passed screens.
- Auto-aim on armed enemies, with a lock marker.
- Taxi side job: yellow taxi near the start, pay rises with each fare in a row.
- Car radio with three stations synthesised in code (R, or FM on a phone); music in the club.
- Not yet run in the Godot engine.

## 0.10.0

- People die: death fall, blood pool, dropped money. Police drop a pistol and a whip.
- Fists and whip; weapons modelled part by part, with draw, punch and eating animations.
- Take traffic cars, police cars, and aircraft from the airstrip.
- Army trucks, soldiers and tanks from four stars.
- Goods train that can be robbed; burger joint, night club and store you can walk into.
- Animals wander and run from gunfire.
- Story introduction, mission briefings, and two new missions: The Night Train, No Way Out.
- Not yet run in the Godot engine.

## 0.9.0

- Fixed wobbling wheels: the sedan's front wheels were posed turned, and its brake calipers spun.
- Downloads 23 more CC0 models at build time: police car, helicopters, jet, plane, tank, cars, truck, ambulance, bikes, trees, buildings.
- Bigger map with a ring road, suburbs, forest, mountain ring and airstrip.
- New sky with clouds, sun and stars; leaf-card trees; framed windows on buildings.
- Crash dents, flying debris, burning wrecks and layered explosions.
- Flyable helicopter (cheat: LB RB Up Up Down).
- Not yet run in the Godot engine.

## 0.8.0

- Weapons: pistol, SMG, shotgun, rifle and rocket launcher, with tracers, explosions and pickups.
- Shootouts: armour and health bars, police fire on foot and from cars, armed Crownline guards.
- Cheat pad with button codes: weapons, health, sports car, tank, fighter jet, light plane, wanted up and down.
- New HUD, radar, full map and phone controls in a PlayStation 2 era layout, all drawn originally.
- Three missions: Loud and Clear, The Tape, Paper Trail.
- Surface grain on walls and ground, warmer haze.
- Not yet run in the Godot engine.

## 0.7.0 (2026-12-27), unverified
- Way Dee, Dizmo and Jae Cash replaced by three fictional characters, Mutale, Temba and Lubinda; story rewritten.
- Dogs, goats, chickens and a cow.
- The build downloads CC0 models: pickup, police pickup, minibus, bus, more cars, motorbikes, bicycles,
  cyclist, kiosks, benches, wheelbarrows, jacaranda, mango, acacia and palm trees.

## 0.6.0 (2026-12-27), unverified
- Realistic textured people with motion-captured idle, walk, run, talk and wave (Microsoft Rocketbox).
- Detailed sedan with spinning, steering wheels, working lamps and metallic respray; same wheels on the other cars.
- Credits in `CREDITS.md` and the main menu.

## 0.5.0 (2026-12-27), unverified
- Finance tower and three office blocks are GLB models textured from reference photos, with lit windows at night.
- Drop-in slots for car and character GLB models. See `assets/models/README.md`.

## 0.4.0 (2026-12-27), unverified
- Kondwani, a fictional armed lead. Pistol, five wanted stars, police pursuit, officers, arrest, helicopter.
- Mission "Repossession". Lofted metallic car bodies with detailed wheels. Rounder characters.

## 0.3.0 (2026-12-27), unverified
- Lit windows, neon signs, faked wet-street reflections, purple sunset and night.
- Glossy paint, spring suspension, curved traffic turns, pedestrians that steer apart.
- Palms, awnings, rooftop units, police pickups, helicopter, dance crowd, more minibuses.
- HUD closer to the reference videos, speed lines, six switchable art layers.

## 0.2.0 (2026-12-26), unverified
- Characters have knees and elbows: walk and run cycles, lean, jump and landing, idle, talk, wave, three dances.
- Cars lean and pitch, front wheels steer, brake and head lights, tyre smoke; traffic wheels turn.
- Speed-sensitive camera and crash shake; footsteps, skid and city ambience.
- Road wear, hazy skyline, clouds, birds, filmic tone mapping.

## 0.1.0 (2026-12-26), unverified
- Startup screen, main menu, character and outfit choice, settings, key rebinding, pause menu.
- Third-person player and camera; sprint, jump, dance, health and stamina.
- Three drivable vehicles with handbrake, reverse, damage, garage repair and respray.
- One district with traffic, pedestrians, day/night, minimap and full map.
- Mission framework and the prologue mission "Homecoming".
- Local save with checksum, backup recovery and autosave.
- Headless smoke test, Android and Windows GitHub Actions workflows.
