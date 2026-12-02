class_name RespawnManager
extends Node
## Checkpoint flow for one level:
## - places the player at the saved bonfire when the level loads,
## - handles resting at bonfires (light, set respawn, reload),
## - reloads the level after the player dies,
## - drops carried souls on death and spawns the bloodstain on load.
## Place it ABOVE the Player in the scene tree, so the player is moved before the camera snaps to it.

## Text for the HUD prompt; empty string hides it.
signal prompt_changed(text: String)
## One-off big message, e.g. "BONFIRE LIT".
signal announced(text: String)
## Ask the HUD to fade the screen to black.
signal fade_out_requested(duration: float)

@export var player: Node3D
@export var player_health: HealthComponent
@export var bloodstain_scene: PackedScene
@export var respawn_delay: float = 4.0
@export var lit_message_time: float = 1.5
@export var fade_time: float = 0.5

var _nearby: Bonfire = null
var _busy: bool = false


func _ready() -> void:
	if player_health:
		player_health.died.connect(_on_player_died)
	for node in get_tree().get_nodes_in_group(Bonfire.GROUP):
		var bonfire := node as Bonfire
		bonfire.player_entered.connect(_on_bonfire_entered)
		bonfire.player_exited.connect(_on_bonfire_exited)
		if bonfire.bonfire_id == GameState.respawn_bonfire_id and player:
			player.global_position = bonfire.spawn_position()
	if GameState.has_bloodstain and bloodstain_scene:
		var stain := bloodstain_scene.instantiate() as Node3D
		# shortcut: assumes the level root sits at the world origin; use global_position after add if not.
		stain.position = GameState.bloodstain_position
		get_parent().add_child.call_deferred(stain)  # Parent is still setting up its children.


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearby and not _busy and not player_health.is_dead():
		_rest(_nearby)


func _rest(bonfire: Bonfire) -> void:
	_busy = true
	prompt_changed.emit("")
	# Freeze the player (and remove it from physics) so nothing interrupts the rest.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if not bonfire.is_lit():
		bonfire.light()
		announced.emit("BONFIRE LIT")
		await get_tree().create_timer(lit_message_time).timeout
	GameState.respawn_bonfire_id = bonfire.bonfire_id
	GameState.save_game()
	fade_out_requested.emit(fade_time)
	await get_tree().create_timer(fade_time).timeout
	get_tree().reload_current_scene()


func _on_bonfire_entered(bonfire: Bonfire) -> void:
	_nearby = bonfire
	if not _busy:
		prompt_changed.emit("Rest  [E]" if bonfire.is_lit() else "Light bonfire  [E]")


func _on_bonfire_exited(bonfire: Bonfire) -> void:
	if _nearby == bonfire:
		_nearby = null
		prompt_changed.emit("")


func _on_player_died() -> void:
	# Last solid ground, so a fall death leaves a reachable bloodstain.
	var player_body := player as Player
	GameState.drop_souls_at(player_body.last_floor_position if player_body else player.global_position)
	_busy = true
	prompt_changed.emit("")
	await get_tree().create_timer(respawn_delay).timeout
	get_tree().reload_current_scene()
