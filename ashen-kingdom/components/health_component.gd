class_name HealthComponent
extends Node
## Health pool. Ignores damage while invulnerable or already dead.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0

var current: float = 0.0
## Set by the owner (for example during roll i-frames).
var invulnerable: bool = false


func _ready() -> void:
	current = max_health


func take_damage(amount: float) -> void:
	if invulnerable or is_dead() or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	damaged.emit(amount)
	health_changed.emit(current, max_health)
	if current == 0.0:
		died.emit()


## Instant death that ignores invulnerable (falling out of the world).
func kill() -> void:
	if is_dead():
		return
	current = 0.0
	health_changed.emit(current, max_health)
	died.emit()


func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = minf(current + amount, max_health)
	health_changed.emit(current, max_health)


func heal_full() -> void:
	current = max_health
	health_changed.emit(current, max_health)


func is_dead() -> bool:
	return current <= 0.0
