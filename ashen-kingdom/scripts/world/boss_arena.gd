class_name BossArena
extends Node3D
## Boss fight flow: fog gate prompt, entering the fog, waking the boss, victory.
## The fog gate is always solid; entering moves the player through it, so the arena is sealed.
## A defeated boss (GameState) stays gone after reloads, and so does its fog gate.

signal prompt_changed(text: String)
signal announced(text: String)
signal fight_started(boss_name: String, boss_health: HealthComponent)
signal fight_won

## Must be unique per boss.
@export var boss_id: StringName = &"boss"
## The boss node; must have wake() and display_name.
@export var boss: Node3D
@export var boss_health: HealthComponent
@export var fog_gate: Node3D
## Where the player appears after walking through the fog.
@export var inside_point: Marker3D

var _player: Node3D = null
var _player_at_gate: bool = false
var _fighting: bool = false


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if GameState.is_boss_defeated(boss_id):
		boss.queue_free()
		fog_gate.queue_free()
		return
	boss_health.died.connect(_on_boss_died)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or not _player_at_gate or _fighting:
		return
	if _player.has_method("is_dead") and _player.is_dead():
		return
	_enter_fog()


func _enter_fog() -> void:
	_fighting = true
	_player_at_gate = false
	prompt_changed.emit("")
	_player.global_position = inside_point.global_position
	boss.wake()
	fight_started.emit(boss.display_name, boss_health)


func _on_boss_died() -> void:
	GameState.defeat_boss(boss_id)
	announced.emit("FOE VANQUISHED")
	fight_won.emit()
	fog_gate.queue_free()


func _on_gate_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _fighting and is_instance_valid(fog_gate):
		_player_at_gate = true
		prompt_changed.emit("Enter fog  [E]")


func _on_gate_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and _player_at_gate:
		_player_at_gate = false
		prompt_changed.emit("")
