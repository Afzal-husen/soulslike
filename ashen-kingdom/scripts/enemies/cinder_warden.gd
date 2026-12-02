extends CharacterBody3D
## Boss. Dormant until wake(). Up close it mixes slam and sweep; just outside slam range it sweeps.
## Phase 2 below phase2_threshold health: faster attacks (swapped AttackData) and shorter pauses.
## Never flinches. Keep the root unrotated in levels: facing is driven by Visual's yaw.

signal phase_changed(phase: int)

enum State { DORMANT, FIGHT, DEAD }

@export var display_name: String = "Cinder Warden"
@export var move_speed: float = 3.0
## Slow on purpose, so rolling behind the boss works.
@export var turn_speed: float = 4.0
@export var slam_range: float = 3.0
## Keep within the sweep hitbox reach (~3.9 m from the boss center) or swings whiff.
@export var sweep_range: float = 3.6
## Chance to slam (vs sweep) when inside slam_range.
@export var slam_chance: float = 0.5
@export var attack_cooldown: float = 1.2
@export var phase2_cooldown: float = 0.6
## Health ratio that triggers phase 2.
@export var phase2_threshold: float = 0.5
@export var sweep_phase2: AttackData
@export var slam_phase2: AttackData
@export var corpse_time: float = 3.0

@onready var _visual: Node3D = $Visual
@onready var _body_mesh: MeshInstance3D = $Visual/Body
@onready var _sweep: AttackComponent = $SweepAttack
@onready var _slam: AttackComponent = $SlamAttack
@onready var _health: HealthComponent = $HealthComponent

var state: State = State.DORMANT
var phase: int = 1
var _player: Node3D = null
var _cooldown: float = 0.0
var _state_time: float = 0.0


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node3D


## Start the fight (called by BossArena).
func wake() -> void:
	if state == State.DORMANT:
		state = State.FIGHT


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_state_time += delta

	var move := Vector3.ZERO
	var face := Vector3.ZERO
	if state == State.FIGHT and _player and not _player_is_dead():
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		var running := _running_attack()
		# Track only before a swing commits.
		if running == null or running.phase == AttackComponent.Phase.WINDUP:
			face = to_player
		if running == null:
			var distance := to_player.length()
			if _cooldown == 0.0 and distance <= slam_range:
				if randf() < slam_chance:
					_slam.request_attack()
				else:
					_sweep.request_attack()
			elif _cooldown == 0.0 and distance <= sweep_range:
				_sweep.request_attack()
			elif distance > slam_range * 0.8:
				move = to_player.normalized()
	elif state == State.DEAD and _state_time >= corpse_time:
		queue_free()

	velocity.x = move.x * move_speed
	velocity.z = move.z * move_speed
	if face.length_squared() > 0.0001:
		var target_yaw := atan2(-face.x, -face.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
	move_and_slide()


func _running_attack() -> AttackComponent:
	if _sweep.is_attacking():
		return _sweep
	if _slam.is_attacking():
		return _slam
	return null


func _player_is_dead() -> bool:
	return _player.has_method("is_dead") and _player.is_dead()


func _on_attack_finished() -> void:
	_cooldown = phase2_cooldown if phase == 2 else attack_cooldown


func _on_health_changed(current: float, maximum: float) -> void:
	if phase == 1 and current > 0.0 and current / maximum <= phase2_threshold:
		phase = 2
		if sweep_phase2:
			_sweep.attack = sweep_phase2
		if slam_phase2:
			_slam.attack = slam_phase2
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.35, 0.15, 0.08)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.4, 0.1)
		_body_mesh.material_override = glow
		phase_changed.emit(phase)


func _on_died() -> void:
	_sweep.cancel()
	_slam.cancel()
	state = State.DEAD
	_state_time = 0.0
	# shortcut: placeholder death (tip over); replace with a death animation.
	_visual.rotation.x = -PI / 2.0
	$LockOnTarget.queue_free()
