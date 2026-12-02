extends Area3D
## Fall death. Kills any body with a HealthComponent child (player or enemy) that enters.


func _on_body_entered(body: Node3D) -> void:
	var health := body.get_node_or_null("HealthComponent") as HealthComponent
	if health:
		health.kill()
