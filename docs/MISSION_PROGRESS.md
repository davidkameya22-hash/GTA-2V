# Progress

## Tested
In Godot: **nothing yet.** Checked without the engine: JSON and workflow YAML parse, shell syntax,
`res://` references resolve, and a manual code review.
The smoke test (`tests/smoke_test.gd`) will check loading, walking, the whole intro mission, driving,
handbrake, reverse, failure and retry, rewards, save, load, corrupt-save recovery and pause.
It does not cover looks, touch controls, menus, traffic behaviour or performance. Try those by hand.

## Implemented (awaiting that test)
The current development project includes the original story missions, a larger fictionalised Lusaka road grid, named districts, mixed city traffic, parked vehicle theft, a commuter motorbike, destructible traffic/parked vehicles, police response, animals and three side hustles. The new side jobs are:
- **Market Hustle:** carry heavy crates and mealie-meal sacks between the depot and market stalls.
- **Keep the Pitch Safe:** confront a fictional extortion crew and report back to Coach Bwalya.
- **Northmead Night Run:** take the marked delivery minibus and deliver sound equipment to Club Zambezi.

These additions have source-level smoke-test coverage. The current test also checks the Kalingalinga mission location, motorbike access, parked-vehicle destruction and the extended road network, but these checks are not yet confirmed by a Godot 4.8 run in this environment.

## Known limitations
- Traffic follows fixed routes, ignores signals and may queue or overlap at junctions; signal phases and pathfinding are future work.
- Pedestrians use lightweight loop routes and can clip props; their death/flee states are gameplay abstractions rather than full pedestrian simulation.
- Vehicle ownership, purchase and properties are saved fields, but a full dealership/property economy is not complete.
- Story voices, radio presenters, broad mission branching, and multiple endings still need production. Police use simple pursuit logic and may get stuck; officers do not yet use full cover tactics.
- Current visuals combine stylised procedural geometry with downloaded CC0 models. They are not equivalent to the authored art, animation, lighting, sound or QA scope of GTA: San Andreas. Reaching that quality requires substantial bespoke/licensed 3D assets, animation, audio and iterative playtesting.
- Android performance still needs measurement on representative devices; graphics presets are heuristics, not a benchmark guarantee.
- Gamepad menu navigation is incomplete.

## Planned
More main-story missions and character arcs, fuel and vehicle economy, dealerships and properties, more Great North Road/Kafue Road and industrial/nightlife interiors, traffic rules, pedestrian schedules, voice performances, cutscenes, endings, full accessibility and input testing, optimisation profiling and device QA.
