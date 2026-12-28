# Architecture
- Autoloads: `Settings` (config, input), `GameState` (progress), `SaveManager`, `Sfx` (synthesised audio).
- `scripts/main/game.gd` composes the district, sky, player, vehicles, AI, missions and UI.
- The world is generated in code. Each block is its own node; boxes are batched into MultiMeshes.
- Missions are JSON in `data/missions/`. Step types: `talk`, `collect`, `enter_vehicle`, `drive_to`.
  Fields: `requires`, `reward`, `next`, `checkpoint`, `bonus_seconds`, `bonus_money`.
  To add one, write the file and list it in `mission_manager.gd` `FILES`.
- Vehicles and traffic are arcade physics, not wheel simulation.
- Save: `user://save.json` (versioned, SHA-256) plus `.bak`. Settings: `user://settings.cfg`.
- Graphics presets change shadows, render scale, MSAA, draw distance and crowd density.

Not yet done: district streaming, LOD meshes, occlusion culling, object pooling.
