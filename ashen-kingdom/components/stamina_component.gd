class_name StaminaComponent
extends Node
## Stamina pool with delayed regeneration.
## Souls rule: an action is allowed while stamina is above 0, even if it costs more than is left.

signal stamina_changed(current: float, maximum: float)
signal stamina_depleted

@export var max_stamina: float = 100.0
## Stamina per second.
@export var regen_rate: float = 45.0
## Seconds after spending before regeneration starts.
@export var regen_delay: float = 0.6

var current: float = 0.0
## Scales regen_rate (BlockComponent lowers it while blocking).
var regen_multiplier: float = 1.0
var _regen_cooldown: float = 0.0


func _ready() -> void:
	current = max_stamina


## One-off cost (roll, attack). Returns false if stamina is empty.
func try_consume(amount: float) -> bool:
	if current <= 0.0:
		return false
	_spend(amount)
	return true


## Continuous cost (sprint). Call every physics frame. Returns false if stamina is empty.
func drain(rate: float, delta: float) -> bool:
	return try_consume(rate * delta)


func _physics_process(delta: float) -> void:
	if _regen_cooldown > 0.0:
		_regen_cooldown -= delta
		return
	if current < max_stamina:
		current = minf(current + regen_rate * regen_multiplier * delta, max_stamina)
		stamina_changed.emit(current, max_stamina)


func _spend(amount: float) -> void:
	current = maxf(current - amount, 0.0)
	_regen_cooldown = regen_delay
	stamina_changed.emit(current, max_stamina)
	if current == 0.0:
		stamina_depleted.emit()
