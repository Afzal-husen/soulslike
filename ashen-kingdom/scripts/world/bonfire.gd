class_name Bonfire
extends Node3D
## Checkpoint. Reports the player entering/leaving its range; RespawnManager handles resting.

signal player_entered(bonfire: Bonfire)
signal player_exited(bonfire: Bonfire)

## Scene group, set in bonfire.tscn so it exists before any _ready runs.
const GROUP := &"bonfires"

## Must be unique per level.
@export var bonfire_id: StringName = &"bonfire"

@onready var _flame: Node3D = $Flame
@onready var _light: OmniLight3D = $Flame/OmniLight3D

var _flicker_time: float = 0.0


func _ready() -> void:
	_flame.visible = is_lit()


func _process(delta: float) -> void:
	if not _flame.visible:
		return
	_flicker_time += delta
	_light.light_energy = 2.0 + sin(_flicker_time * 13.0) * 0.3 + sin(_flicker_time * 7.3) * 0.2


func is_lit() -> bool:
	return GameState.is_lit(bonfire_id)


func light() -> void:
	GameState.light(bonfire_id)
	_flame.visible = true


## Where the player appears after resting here or dying.
## Looks the node up directly: RespawnManager calls this before this bonfire's _ready has run.
func spawn_position() -> Vector3:
	return ($SpawnPoint as Marker3D).global_position


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_exited.emit(self)
