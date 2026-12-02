class_name LockOnComponent
extends Node
## Picks, holds and releases a lock-on target. Other nodes react through signals.

signal target_locked(target: LockOnTarget)
signal target_released

## The body that locks on (the player). Distance and line of sight use its position.
@export var body: Node3D
## Top-level marker shown on the current target.
@export var indicator: Node3D
@export var max_distance: float = 15.0
## A target must be within this angle of the camera's view direction to be picked.
@export var max_angle_deg: float = 60.0
## Physics layers that block line of sight.
@export_flags_3d_physics var sight_mask: int = 1
## Seconds the target may stay hidden before the lock releases.
@export var lose_sight_time: float = 1.0
@export var eye_height: float = 1.5

var target: LockOnTarget = null
var _unseen_time: float = 0.0


func _ready() -> void:
	if indicator:
		indicator.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("lock_on"):
		return
	if target:
		release()
	else:
		_try_lock()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	# 20% slack so the lock does not flicker at the edge of max_distance.
	if _eye().distance_to(target.global_position) > max_distance * 1.2:
		release()
		return
	if _has_line_of_sight(target):
		_unseen_time = 0.0
	else:
		_unseen_time += delta
		if _unseen_time > lose_sight_time:
			release()


func _process(_delta: float) -> void:
	if indicator and target and is_instance_valid(target):
		indicator.global_position = target.global_position


func release() -> void:
	# A freed target compares equal to null, so removal is caught by tree_exiting, not by polling.
	if is_instance_valid(target) and target.tree_exiting.is_connected(release):
		target.tree_exiting.disconnect(release)
	target = null
	if indicator:
		indicator.visible = false
	target_released.emit()


func _try_lock() -> void:
	var camera := body.get_viewport().get_camera_3d()
	if camera == null:
		return
	var view_dir := -camera.global_basis.z
	var best: LockOnTarget = null
	var best_angle := deg_to_rad(max_angle_deg)

	for node in get_tree().get_nodes_in_group(LockOnTarget.GROUP):
		var candidate := node as LockOnTarget
		if candidate == null:
			continue
		if _eye().distance_to(candidate.global_position) > max_distance:
			continue
		var angle := view_dir.angle_to(candidate.global_position - camera.global_position)
		if angle < best_angle and _has_line_of_sight(candidate):
			best = candidate
			best_angle = angle

	if best == null:
		return
	target = best
	target.tree_exiting.connect(release)
	_unseen_time = 0.0
	if indicator:
		indicator.visible = true
		indicator.global_position = target.global_position
	target_locked.emit(target)


func _has_line_of_sight(candidate: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_eye(), candidate.global_position, sight_mask)
	return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _eye() -> Vector3:
	return body.global_position + Vector3.UP * eye_height
