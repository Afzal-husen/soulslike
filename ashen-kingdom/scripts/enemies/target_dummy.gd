extends StaticBody3D
## Test dummy: flashes red when damaged, disappears at 0 health.

@export var flash_time: float = 0.1

@onready var _mesh: MeshInstance3D = $MeshInstance3D

var _flash_material: StandardMaterial3D = StandardMaterial3D.new()
var _flash_left: float = 0.0


func _ready() -> void:
	_flash_material.albedo_color = Color(1.0, 0.2, 0.2)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_mesh.material_override = null


func _on_damaged(_amount: float) -> void:
	_mesh.material_override = _flash_material
	_flash_left = flash_time


func _on_died() -> void:
	queue_free()
