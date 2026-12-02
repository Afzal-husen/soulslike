class_name AttackComponent
extends Node
## Light attack in three phases: windup, active, recovery.
## The hitbox is on only during the active phase and hits each hurtbox once per swing.

signal attack_started
signal attack_finished
## target is the hurtbox's parent (the thing that was hit).
signal hit(target: Node3D)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

## Damage, stamina cost and timings.
@export var attack: AttackData
@export var stamina: StaminaComponent
@export var hitbox: Area3D
## Optional pivot rotated during the swing (placeholder sword).
@export var swing_pivot: Node3D
## true: the attack_light action triggers swings. false: call request_attack() (enemy AI).
@export var player_input: bool = true
## A press is remembered this long, so pressing during recovery or a roll chains the next swing.
@export var buffer_time: float = 0.3
## Swing arc for the placeholder sword, in degrees each side of center.
@export var swing_arc_deg: float = 80.0

var phase: Phase = Phase.IDLE
## While true, no new attack starts (the owner sets it during a roll).
var locked: bool = false
var _phase_time: float = 0.0
var _buffer_left: float = 0.0
var _hit_this_swing: Array[Hurtbox] = []


func _ready() -> void:
	assert(attack != null, "AttackComponent needs an AttackData resource.")
	if hitbox:
		hitbox.monitoring = false


func set_locked(value: bool) -> void:
	locked = value


func is_attacking() -> bool:
	return phase != Phase.IDLE


## Queue a swing. It starts as soon as the component is idle and not locked.
func request_attack() -> void:
	_buffer_left = buffer_time


## Abort the current swing (flinch, death). Emits attack_finished if a swing was running.
func cancel() -> void:
	_buffer_left = 0.0
	if phase == Phase.IDLE:
		return
	hitbox.monitoring = false
	_set_swing(0.0)
	_enter(Phase.IDLE)
	attack_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if player_input and event.is_action_pressed("attack_light"):
		request_attack()


func _physics_process(delta: float) -> void:
	_buffer_left = maxf(_buffer_left - delta, 0.0)

	if phase == Phase.IDLE:
		if _buffer_left > 0.0 and not locked:
			_start()
		return

	_phase_time += delta
	match phase:
		Phase.WINDUP:
			_set_swing(lerpf(0.0, -swing_arc_deg, _phase_time / attack.windup_time))
			if _phase_time >= attack.windup_time:
				_enter(Phase.ACTIVE)
				_hit_this_swing.clear()
				hitbox.monitoring = true
		Phase.ACTIVE:
			_set_swing(lerpf(-swing_arc_deg, swing_arc_deg, _phase_time / attack.active_time))
			_check_hits()
			if _phase_time >= attack.active_time:
				hitbox.monitoring = false
				_enter(Phase.RECOVERY)
		Phase.RECOVERY:
			_set_swing(lerpf(swing_arc_deg, 0.0, _phase_time / attack.recovery_time))
			if _phase_time >= attack.recovery_time:
				_enter(Phase.IDLE)
				attack_finished.emit()
				if _buffer_left > 0.0 and not locked:
					_start()


func _start() -> void:
	_buffer_left = 0.0
	if stamina and not stamina.try_consume(attack.stamina_cost):
		return
	_enter(Phase.WINDUP)
	attack_started.emit()


func _enter(next: Phase) -> void:
	phase = next
	_phase_time = 0.0


func _check_hits() -> void:
	# Hits come from the attacker's position (scene root), not the hitbox, so front/back blocking is right.
	var source := owner as Node3D
	var source_position := source.global_position if source else hitbox.global_position
	# Overlaps update one physics step after monitoring turns on; active_time spans several steps.
	for area in hitbox.get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null or hurtbox in _hit_this_swing:
			continue
		_hit_this_swing.append(hurtbox)
		hurtbox.take_hit(attack.damage, source_position)
		hit.emit(hurtbox.get_parent())


func _set_swing(angle_deg: float) -> void:
	if swing_pivot:
		swing_pivot.rotation.y = deg_to_rad(angle_deg)
