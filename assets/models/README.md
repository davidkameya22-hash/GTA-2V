# Adding 3D models

The sedan and the people in `assets/people/` already ship with the game (see `CREDITS.md`).
A `.glb` you add under `characters/` takes priority over the shipped person. Pickup and minibus are still
built in code.

Put a `.glb` file at one of these paths and the game uses it instead of the built-in shape.
No code changes. With no file, the built-in shape is used.

| File | Replaces |
|---|---|
| `vehicles/sedan.glb`, `vehicles/pickup.glb`, `vehicles/minibus.glb` | every car of that body type |
| `characters/kondwani.glb`, `chanda.glb`, `police.glb`, `pedestrian.glb` | that character |
| `characters/mutale.glb`, `temba.glb`, `lubinda.glb` | that crew member |
| `buildings/finance_tower.glb`, `office_*.glb` | already made by `tools/build_buildings.py` |

Limits
- A car model is one piece: its wheels do not turn, its lamps do not light and a respray does not show.
- A character needs animations with `idle` and `walk` in their names (optional: run, jump, dance, talk, wave).
  Without them the built-in body is used.
- Wrong way round or wrong size? Add `"sedan": {"yaw": 0, "scale": 1.1}` to `data/models.json`.
- For phones, aim for under 20,000 triangles and textures of 1024 px.

## Making cars and people for free (Meshy web app, meshy.ai)
Checked December 2026: the free plan gives 100 credits a month and 10 downloads a month of
Meshy 6 Lite models, licensed CC BY 4.0, so the game must credit Meshy. It has no API access.

Prompts to paste into Text to 3D:
- sedan: "realistic used compact sedan, silver metallic paint, four wheels, no badges, no logos, game asset"
- pickup: "realistic white double-cab pickup truck, slightly dusty, no badges, no logos, game asset"
- minibus: "realistic blue and white 14-seat African city minibus, no badges, no logos, game asset"
- kondwani: "realistic fictional Zambian man, late twenties, short hair and beard, dark green jacket,
  dark jeans, white sneakers, full body, A-pose, game character"
- police: "realistic fictional police officer, plain blue uniform and cap, no insignia, full body, A-pose"
- pedestrian: "realistic fictional Zambian woman, chitenge skirt and blouse, full body, A-pose"

## Photo sources
The building textures come from photos in `assets/reference/`. Get the photographer's permission
before publishing the game.
