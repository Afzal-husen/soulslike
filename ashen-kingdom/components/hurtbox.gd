class_name Hurtbox
extends Area3D
## Hittable region. Hitboxes find it by overlap and call take_hit().
## Put it on the owner's layer (player or enemy) with monitorable on.

@export var health: HealthComponent
## Optional. Gets the first say on each hit and returns the damage that goes through.
@export var block: BlockComponent


## source_position: where the hit comes from (the attacker), used for front/back checks.
func take_hit(damage: float, source_position: Vector3) -> void:
	if health and health.invulnerable:
		return  # I-frames: no damage and no block stamina cost.
	if block:
		damage = block.absorb(damage, source_position)
	if health and damage > 0.0:
		health.take_damage(damage)
