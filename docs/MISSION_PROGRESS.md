# Progress

## Tested
In Godot: **nothing yet.** Checked without the engine: JSON and workflow YAML parse, shell syntax,
`res://` references resolve, and a manual code review.
The smoke test (`tests/smoke_test.gd`) will check loading, walking, the whole intro mission, driving,
handbrake, reverse, failure and retry, rewards, save, load, corrupt-save recovery and pause.
It does not cover looks, touch controls, menus, traffic behaviour or performance. Try those by hand.

## Implemented (awaiting that test)
Milestones 1 to 4 and 6, with placeholder characters for 5. Missions "Homecoming" and "Repossession".

## Known limitations
- Traffic follows fixed loops, ignores signals and can queue or overlap at junctions.
- Pedestrians walk straight loops and may clip props; they dodge cars and cannot be hurt.
- Vehicle ownership, purchase and properties are saved fields with no shop yet.
- No music or voices. Police drive a simple road grid and can get stuck. Officers shoot without cover or aim animation.
- Photo-real or GTA V / San Andreas level art is not achievable with code-built models; it needs licensed or commissioned 3D assets.
- Changing graphics quality applies shadows and crowds at once; draw distance fully on reload.
- Gamepad cannot navigate menus reliably.

## Planned
Missions 02 to 20, side missions, shops and properties, more districts
(Great North Road, Kafue Road, industry, nightlife, fuel, dealership, studio interiors), rigged
character models, audio, endings.
