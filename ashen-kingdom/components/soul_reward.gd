class_name SoulReward
extends Node
## Gives the player souls when the linked HealthComponent dies.

@export var health: HealthComponent
@export var soul_value: int = 50


func _ready() -> void:
	if health:
		health.died.connect(_on_died)


func _on_died() -> void:
	GameState.add_souls(soul_value)
