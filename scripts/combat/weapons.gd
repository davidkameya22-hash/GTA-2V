extends RefCounted
## Weapon table. "pellets" rays per shot, "spread" in radians of jitter.

const ORDER = ["whip", "pistol", "smg", "shotgun", "rifle", "rocket"]
const DATA = {
	"whip": {"name": "WHIP", "mag": 1, "wait": 0.55, "reload": 0.0, "damage": 2, "pellets": 1, "spread": 0.0, "melee": true},
	"pistol": {"name": "PISTOL", "mag": 12, "wait": 0.22, "reload": 1.4, "damage": 1, "pellets": 1, "spread": 0.0},
	"smg": {"name": "SMG", "mag": 30, "wait": 0.08, "reload": 1.5, "damage": 1, "pellets": 1, "spread": 0.025},
	"shotgun": {"name": "SHOTGUN", "mag": 6, "wait": 0.8, "reload": 1.9, "damage": 1, "pellets": 6, "spread": 0.06},
	"rifle": {"name": "RIFLE", "mag": 30, "wait": 0.12, "reload": 1.7, "damage": 2, "pellets": 1, "spread": 0.01},
	"rocket": {"name": "ROCKET", "mag": 1, "wait": 1.0, "reload": 1.6, "damage": 9, "pellets": 1, "spread": 0.0},
}
