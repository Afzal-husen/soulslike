class_name Player
extends CharacterBody3D
## Player movement: walk, sprint and dodge roll. Combat goes in separate components.

signal roll_started
signal roll_ended

@export var stamina: StaminaComponent
## Optional. The player keeps its invulnerable flag in sync with roll i-frames.
@export var health: HealthComponent

@export_group("Walk")
@export var walk_speed: float = 5.0
@export var acceleration: float = 30.0
@export var deceleration: float = 40.0
## Higher = faster turn toward the move direction.
@export var turn_speed: float = 12.0

## Walk speed multiplier while blocking.
@export var block_speed_multiplier: float = 0.5
## Walk speed multiplier while drinking a flask.
@export var drink_speed_multiplier: float = 0.4

@export_group("Sprint")
## Hold dodge to sprint.
@export var sprint_speed: float = 7.5
## Stamina per second while sprinting.
@export var sprint_cost: float = 15.0

@export_group("Roll")
## Release dodge within this many seconds to roll instead of sprint.
@export var tap_time: float = 0.3
@export var roll_speed: float = 8.0
@export var roll_duration: float = 0.6
@export var roll_cost: float = 20.0
## Invulnerable from iframe_start to iframe_end seconds into the roll.
@export var iframe_start: float = 0.1
@export var iframe_end: float = 0.4

@onready var _visual: Node3D = $Visual
@onready var _body_mesh: MeshInstance3D = $Visual/Body

## When set (lock-on), the player faces this node instead of the move direction.
var _focus: Node3D = null
## True after stamina runs out mid-sprint; cleared when the button is released.
var _sprint_locked: bool = false
## Seconds the dodge button has been held.
var _dodge_held: float = 0.0
## Seconds into the current roll; negative when not rolling.
var _roll_time: float = -1.0
var _roll_direction: Vector3 = Vector3.FORWARD
## Set by AttackComponent signals; the player stands still while true.
var _attacking: bool = false
## Set by BlockComponent signals; slow walk, no sprint while true.
var _blocking: bool = false
## Set by FlaskComponent signals; slow walk, no sprint, no roll while true.
var _drinking: bool = false
## Last position on solid ground. Souls drop here after a fall death.
var last_floor_position: Vector3 = Vector3.ZERO

# shortcut: placeholder roll feedback (squash + blue tint); replace when roll animation exists.
var _iframe_material: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	_iframe_material.albedo_color = Color(0.3, 0.5, 1.0)
	last_floor_position = global_position
	if health:
		health.died.connect(_on_died)


func is_dead() -> bool:
	return health != null and health.is_dead()


func set_focus(node: Node3D) -> void:
	_focus = node


func clear_focus() -> void:
	_focus = null


func set_attacking(value: bool) -> void:
	_attacking = value


func set_blocking(value: bool) -> void:
	_blocking = value


func set_drinking(value: bool) -> void:
	_drinking = value


func is_rolling() -> bool:
	return _roll_time >= 0.0


func is_invulnerable() -> bool:
	return is_rolling() and _roll_time >= iframe_start and _roll_time < iframe_end


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if is_dead():
		var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, deceleration * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z
		move_and_slide()
		return

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := _camera_relative(input)

	# Own edge detection (held > 0 and now up) so a release counts exactly once.
	var dodge_pressed := Input.is_action_pressed("dodge")
	if not dodge_pressed and _dodge_held > 0.0 and _dodge_held < tap_time and not is_rolling() and not _attacking and not _drinking:
		_start_roll(direction)
	_dodge_held = _dodge_held + delta if dodge_pressed else 0.0

	var face: Vector3
	if is_rolling():
		_update_roll(delta)
		face = _roll_direction
	elif _attacking:
		face = _update_attack(delta)
	else:
		face = _update_walk(direction, delta)
	_turn_toward(face, delta)
	if health:
		health.invulnerable = is_invulnerable()

	move_and_slide()
	if is_on_floor():
		last_floor_position = global_position


## Walk or sprint. Returns the direction the player should face.
func _update_walk(direction: Vector3, delta: float) -> Vector3:
	var sprinting := false
	if not Input.is_action_pressed("dodge"):
		_sprint_locked = false
	elif direction != Vector3.ZERO and not _sprint_locked and not _blocking and not _drinking:
		if stamina == null or stamina.drain(sprint_cost, delta):
			sprinting = true
		else:
			_sprint_locked = true

	var speed := sprint_speed if sprinting else walk_speed
	if _blocking:
		speed *= block_speed_multiplier
	if _drinking:
		speed *= drink_speed_multiplier
	var rate := acceleration if direction != Vector3.ZERO else deceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * speed, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# Sprinting breaks lock-on facing, as in Souls games.
	if _focus and is_instance_valid(_focus) and not sprinting:
		var to_focus := _focus.global_position - global_position
		to_focus.y = 0.0
		return to_focus
	return direction


## Stand still during a swing. Returns the direction to face (the lock-on target, if any).
func _update_attack(delta: float) -> Vector3:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, deceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if _focus and is_instance_valid(_focus):
		var to_focus := _focus.global_position - global_position
		to_focus.y = 0.0
		return to_focus
	return Vector3.ZERO


func _start_roll(direction: Vector3) -> void:
	if stamina and not stamina.try_consume(roll_cost):
		return
	if direction != Vector3.ZERO:
		_roll_direction = direction.normalized()
	else:
		var forward := -_visual.global_basis.z
		forward.y = 0.0
		_roll_direction = forward.normalized()
	_roll_time = 0.0
	_visual.scale = Vector3(1.0, 0.6, 1.0)
	roll_started.emit()


func _update_roll(delta: float) -> void:
	_roll_time += delta
	velocity.x = _roll_direction.x * roll_speed
	velocity.z = _roll_direction.z * roll_speed
	_body_mesh.material_override = _iframe_material if is_invulnerable() else null
	if _roll_time >= roll_duration:
		_roll_time = -1.0
		_visual.scale = Vector3.ONE
		_body_mesh.material_override = null
		roll_ended.emit()


func _turn_toward(face: Vector3, delta: float) -> void:
	if face.length_squared() < 0.0001:
		return
	# Visual faces -Z; yaw it so -Z points along the face direction.
	var target_yaw := atan2(-face.x, -face.z)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))


func _on_died() -> void:
	# shortcut: placeholder death (tip over backward); replace with a death animation.
	_visual.scale = Vector3.ONE
	_body_mesh.material_override = null
	_visual.rotation.x = PI / 2.0


## Converts stick/WASD input into a world direction relative to the active camera.
func _camera_relative(input: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3(input.x, 0.0, input.y)
	var forward := -camera.global_basis.z
	forward.y = 0.0
	var right := camera.global_basis.x
	right.y = 0.0
	return right.normalized() * input.x + forward.normalized() * -input.y
