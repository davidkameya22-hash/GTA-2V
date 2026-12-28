extends "res://scripts/vehicles/vehicle.gd"
## Tracked: it can turn on the spot.


func drive(delta: float, throttle: float, steer: float, handbrake: bool) -> void:
	if absf(speed()) < 3.0:
		rotation.y += steer * float(spec["turn"]) * delta
	super.drive(delta, throttle, steer, handbrake)


func apply_damage(impact: float) -> void:
	# Armour: knocks and small arms do very little.
	health = maxf(0.0, health - impact * 0.5)
