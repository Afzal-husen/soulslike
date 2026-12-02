class_name FlaskComponent
extends Node
## Healing flasks. Press use_item to drink: one charge is spent at once, health goes up when drink_time ends.
## Charges are not saved: they refill on every level load (rest, death, game load).
## A hit during the drink does not cancel it; death does.

signal drink_started
signal drink_finished
signal charges_changed(current: int, maximum: int)

@export var health: HealthComponent
@export var max_charges: int = 5
@export var heal_amount: float = 60.0
@export var drink_time: float = 1.0

var charges: int = 0
## While true, no new drink starts (the owner sets it during rolls and attacks).
var locked: bool = false
## Seconds left in the current drink; negative when not drinking.
var _drink_left: float = -1.0


func _ready() -> void:
	charges = max_charges
	charges_changed.emit(charges, max_charges)


func set_locked(value: bool) -> void:
	locked = value


func is_drinking() -> bool:
	return _drink_left >= 0.0


## Stops a drink with no heal and no drink_finished (used on death).
func cancel() -> void:
	_drink_left = -1.0


func _physics_process(delta: float) -> void:
	if is_drinking():
		_drink_left -= delta
		if _drink_left < 0.0:
			health.heal(heal_amount)
			drink_finished.emit()
		return
	if Input.is_action_just_pressed("use_item") and not locked and charges > 0 and not health.is_dead():
		charges -= 1
		_drink_left = drink_time
		charges_changed.emit(charges, max_charges)
		drink_started.emit()
