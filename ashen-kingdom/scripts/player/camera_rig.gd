class_name CameraRig
extends Node3D
## Third-person orbit camera. Follows a target; mouse and right stick rotate it.
## Esc frees the mouse, left click captures it again.

@export var target: Node3D
@export var height_offset: float = 1.5
@export var follow_speed: float = 12.0
@export var mouse_sensitivity: float = 0.003
## Radians per second at full stick tilt.
@export var stick_sensitivity: float = 3.0
@export var min_pitch_deg: float = -60.0
@export var max_pitch_deg: float = 30.0
## How fast the camera turns toward a lock-on focus.
@export var focus_turn_speed: float = 8.0
## Extra downward tilt while locked, so the camera looks over the player.
@export var focus_pitch_offset_deg: float = 12.0

@onready var _yaw: Node3D = $Yaw
@onready var _pitch: Node3D = $Yaw/Pitch

## When set (lock-on), the camera tracks this node and ignores look input.
var _focus: Node3D = null


func set_focus(node: Node3D) -> void:
	_focus = node


func clear_focus() -> void:
	_focus = null


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if target:
		global_position = target.global_position + Vector3.UP * height_offset


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _focus == null:
		var motion := event as InputEventMouseMotion
		_rotate_camera(-motion.relative.x * mouse_sensitivity, -motion.relative.y * mouse_sensitivity)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _focus and is_instance_valid(_focus):
		_track_focus(delta)
	else:
		var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
		if stick != Vector2.ZERO:
			_rotate_camera(-stick.x * stick_sensitivity * delta, -stick.y * stick_sensitivity * delta)

	if target:
		# shortcut: follows in _process while the player moves in physics; may jitter on 120Hz+ screens, then enable physics interpolation.
		var goal := target.global_position + Vector3.UP * height_offset
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))


func _track_focus(delta: float) -> void:
	var to := _focus.global_position - global_position
	var flat_distance := Vector2(to.x, to.z).length()
	if flat_distance < 0.5:
		return  # Target is on top of the pivot; yaw would spin wildly.
	var weight := 1.0 - exp(-focus_turn_speed * delta)
	_yaw.rotation.y = lerp_angle(_yaw.rotation.y, atan2(-to.x, -to.z), weight)
	var desired_pitch := atan2(to.y, flat_distance) - deg_to_rad(focus_pitch_offset_deg)
	desired_pitch = clampf(desired_pitch, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	_pitch.rotation.x = lerp_angle(_pitch.rotation.x, desired_pitch, weight)


func _rotate_camera(yaw_delta: float, pitch_delta: float) -> void:
	_yaw.rotate_y(yaw_delta)
	_pitch.rotation.x = clampf(_pitch.rotation.x + pitch_delta, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
