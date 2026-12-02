extends CharacterBody3D
## Basic melee enemy: idle, chase, attack, return home, flinch, dead.
## Finds the player through the "player" group. Walks the navmesh path when the level has one,
## otherwise straight at the target.

enum State { IDLE, CHASE, ATTACK, RETURN, FLINCH, DEAD }

@export var move_speed: float = 3.5
@export var turn_speed: float = 8.0
@export var detect_range: float = 10.0
## Idle husks only notice the player inside this cone.
@export var view_half_angle_deg: float = 60.0
@export var attack_range: float = 1.8
## Seconds between the end of one swing and the next.
@export var attack_cooldown: float = 1.5
@export var give_up_range: float = 20.0
## Seconds without line of sight before going home.
@export var lose_sight_time: float = 5.0
@export var flinch_time: float = 0.4
@export var corpse_time: float = 2.0
## Physics layers that block sight.
@export_flags_3d_physics var sight_mask: int = 1
@export var eye_height: float = 1.5

@onready var _visual: Node3D = $Visual
@onready var _attack: AttackComponent = $AttackComponent
@onready var _health: HealthComponent = $HealthComponent
@onready var _health_bar: Node3D = $HealthBar
@onready var _health_fill: Node3D = $HealthBar/Fill
@onready var _agent: NavigationAgent3D = $NavigationAgent3D

var state: State = State.IDLE
var _player: Node3D = null
var _spawn: Vector3 = Vector3.ZERO
var _cooldown: float = 0.0
var _unseen_time: float = 0.0
var _state_time: float = 0.0


func _ready() -> void:
	_spawn = global_position
	_player = get_tree().get_first_node_in_group("player") as Node3D
	_health_bar.visible = false


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_state_time += delta

	var move := Vector3.ZERO
	var face := Vector3.ZERO
	match state:
		State.IDLE:
			if _can_detect_player():
				_enter(State.CHASE)
		State.CHASE:
			var to_player := _flat_to(_player.global_position)
			face = to_player
			if _player_is_dead() or _should_give_up(delta):
				_enter(State.RETURN)
			elif to_player.length() <= attack_range:
				_enter(State.ATTACK)
			else:
				move = _move_toward(_player.global_position)
		State.ATTACK:
			var to_player := _flat_to(_player.global_position)
			# Track the player only before the swing commits, so rolling past it works.
			if _attack.phase == AttackComponent.Phase.IDLE or _attack.phase == AttackComponent.Phase.WINDUP:
				face = to_player
			if not _attack.is_attacking():
				if _player_is_dead():
					_enter(State.RETURN)
				elif to_player.length() > attack_range * 1.2:
					_enter(State.CHASE)
				elif _cooldown == 0.0:
					_attack.request_attack()
		State.RETURN:
			var to_spawn := _flat_to(_spawn)
			if _can_detect_player():
				_enter(State.CHASE)
			elif to_spawn.length() < 0.3:
				_health.heal_full()
				_health_bar.visible = false
				_enter(State.IDLE)
			else:
				move = _move_toward(_spawn)
				face = move
		State.FLINCH:
			if _state_time >= flinch_time:
				_enter(State.CHASE)
		State.DEAD:
			if _state_time >= corpse_time:
				queue_free()

	velocity.x = move.x * move_speed
	velocity.z = move.z * move_speed
	if face.length_squared() > 0.0001:
		var target_yaw := atan2(-face.x, -face.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
	move_and_slide()


func _process(_delta: float) -> void:
	if not _health_bar.visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		_health_bar.global_basis = camera.global_basis  # Billboard: quads face the camera.


func _enter(next: State) -> void:
	state = next
	_state_time = 0.0
	_unseen_time = 0.0


## Idle/return check: in range, inside the view cone, not behind a wall.
func _can_detect_player() -> bool:
	if _player == null or not is_instance_valid(_player) or _player_is_dead():
		return false
	var to_player := _flat_to(_player.global_position)
	if to_player.length() > detect_range:
		return false
	var forward := -_visual.global_basis.z
	forward.y = 0.0
	if forward.angle_to(to_player) > deg_to_rad(view_half_angle_deg):
		return false
	return _has_line_of_sight()


func _player_is_dead() -> bool:
	return _player.has_method("is_dead") and _player.is_dead()


func _should_give_up(delta: float) -> bool:
	if _flat_to(_spawn).length() > give_up_range or _flat_to(_player.global_position).length() > give_up_range:
		return true
	if _has_line_of_sight():
		_unseen_time = 0.0
	else:
		_unseen_time += delta
	return _unseen_time > lose_sight_time


func _has_line_of_sight() -> bool:
	var eye := global_position + Vector3.UP * eye_height
	var target := _player.global_position + Vector3.UP * eye_height
	var query := PhysicsRayQueryParameters3D.create(eye, target, sight_mask)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Flat unit direction toward the next path corner, or straight at the point without a navmesh.
func _move_toward(point: Vector3) -> Vector3:
	# Iteration 0 = map not synced yet (first frame) or no NavigationRegion3D in this level.
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0:
		_agent.target_position = point
		var to_corner := _flat_to(_agent.get_next_path_position())
		if to_corner.length_squared() > 0.0001:
			return to_corner.normalized()
	return _flat_to(point).normalized()


func _flat_to(point: Vector3) -> Vector3:
	var to := point - global_position
	to.y = 0.0
	return to


func _on_attack_finished() -> void:
	_cooldown = attack_cooldown


func _on_damaged(_amount: float) -> void:
	if state == State.DEAD:
		return
	_health_bar.visible = true
	if _attack.phase == AttackComponent.Phase.WINDUP:
		_attack.cancel()
		_enter(State.FLINCH)
	elif state == State.IDLE or state == State.RETURN:
		_enter(State.CHASE)  # Hit from behind or while walking home: fight back.


func _on_health_changed(current: float, maximum: float) -> void:
	var ratio := current / maximum
	_health_fill.scale.x = maxf(ratio, 0.001)
	_health_fill.position.x = -(1.0 - ratio) * 0.5  # Keep the bar anchored on the left.


func _on_died() -> void:
	_attack.cancel()
	_enter(State.DEAD)
	_health_bar.visible = false
	# shortcut: placeholder death (tip over); replace with a death animation.
	_visual.rotation.x = -PI / 2.0
	$LockOnTarget.queue_free()  # Lock-on releases through tree_exiting.
