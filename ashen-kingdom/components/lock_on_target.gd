class_name LockOnTarget
extends Marker3D
## Marks its parent as lockable. Place it where the camera should aim (chest height).
## Freeing or removing this node makes it unlockable.

const GROUP := &"lock_on_targets"


func _ready() -> void:
	add_to_group(GROUP)
