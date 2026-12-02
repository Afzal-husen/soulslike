extends Area3D
## Souls dropped at the last death. Touch it to get them back.


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameState.recover_bloodstain()
		queue_free()
