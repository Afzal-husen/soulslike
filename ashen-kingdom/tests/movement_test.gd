extends Node3D
## Test level helpers. Prints combat events to the Output panel.


func _on_attack_hit(target: Node3D) -> void:
	print("Hit: ", target.name)


func _on_player_died() -> void:
	print("Player died")
