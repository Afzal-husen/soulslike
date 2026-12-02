extends StaticBody3D
## Test-only attacker. Requests a swing every `interval` seconds, forever.

@export var interval: float = 2.0

@onready var _attack: AttackComponent = $AttackComponent

var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = interval
		_attack.request_attack()
