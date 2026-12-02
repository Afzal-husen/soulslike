extends Area3D
## Test-only hazard. Hits each hurtbox on entry, then once per interval while it stays inside.
## A hit swallowed by i-frames still starts the interval, so a timed roll passes through clean.

@export var damage: float = 10.0
@export var interval: float = 1.0

## Hurtbox -> seconds until its next hit.
var _cooldowns: Dictionary = {}


func _physics_process(delta: float) -> void:
	var inside := get_overlapping_areas()
	for hurtbox in _cooldowns.keys():
		if hurtbox not in inside:
			_cooldowns.erase(hurtbox)
	for area in inside:
		var hurtbox := area as Hurtbox
		if hurtbox == null:
			continue
		var cooldown: float = _cooldowns.get(hurtbox, 0.0) - delta
		if cooldown <= 0.0:
			hurtbox.take_hit(damage, global_position)
			cooldown = interval
		_cooldowns[hurtbox] = cooldown
