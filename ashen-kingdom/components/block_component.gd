class_name BlockComponent
extends Node
## Hold block to raise the shield. Front hits cost stamina instead of health.
## If a blocked hit costs more stamina than is left, the rest goes to health and the guard breaks.

signal block_started
signal block_ended
signal blocked(damage: float)
signal guard_broken

@export var stamina: StaminaComponent
## Node whose -Z is "front" (the player's Visual).
@export var facing: Node3D
## Optional placeholder shield, moved by raised_offset while blocking.
@export var shield: Node3D
@export var raised_offset: Vector3 = Vector3(0.3, 0.2, -0.45)
## Hits within this angle of the facing direction are blocked.
@export var block_half_angle_deg: float = 90.0
@export var stamina_per_damage: float = 1.0
## Seconds block is unavailable after a guard break.
@export var guard_break_time: float = 1.0
## Stamina regen speed while blocking (1.0 = normal).
@export var regen_multiplier: float = 0.3

## While true, block is forced down (the owner sets it during rolls and attacks).
var locked: bool = false
var _blocking: bool = false
var _break_left: float = 0.0
var _shield_rest: Vector3 = Vector3.ZERO


func _ready() -> void:
	if shield:
		_shield_rest = shield.position


func set_locked(value: bool) -> void:
	locked = value


func is_blocking() -> bool:
	return _blocking


func _physics_process(delta: float) -> void:
	_break_left = maxf(_break_left - delta, 0.0)
	var want := Input.is_action_pressed("block") and not locked and _break_left == 0.0
	if want != _blocking:
		_set_blocking(want)


## Called by Hurtbox before health. Returns the damage that still goes through.
func absorb(damage: float, source_position: Vector3) -> float:
	if not _blocking or not _is_in_front(source_position):
		return damage
	var cost := damage * stamina_per_damage
	if stamina == null or cost <= stamina.current:
		if stamina:
			stamina.try_consume(cost)
		blocked.emit(damage)
		return 0.0
	# Guard break: stamina pays what it can, health takes the rest.
	var leftover := (cost - stamina.current) / stamina_per_damage
	stamina.try_consume(cost)
	_break_left = guard_break_time
	_set_blocking(false)
	guard_broken.emit()
	return leftover


func _is_in_front(source_position: Vector3) -> bool:
	var to_source := source_position - facing.global_position
	to_source.y = 0.0
	if to_source.length_squared() < 0.0001:
		return false
	var front := -facing.global_basis.z
	front.y = 0.0
	return front.angle_to(to_source) <= deg_to_rad(block_half_angle_deg)


func _set_blocking(value: bool) -> void:
	_blocking = value
	if shield:
		shield.position = _shield_rest + (raised_offset if value else Vector3.ZERO)
	if stamina:
		stamina.regen_multiplier = regen_multiplier if value else 1.0
	if value:
		block_started.emit()
	else:
		block_ended.emit()
