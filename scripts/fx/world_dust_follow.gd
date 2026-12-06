extends Node3D
## Keeps the atmospheric dust volume smoothly centered on the player (X/Z only).

@export var follow_speed: float = 2.0

func _process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("hunter_player") as Node3D
	if p == null:
		return
	var k := clampf(delta * follow_speed, 0.0, 1.0)
	global_position.x = lerpf(global_position.x, p.global_position.x, k)
	global_position.z = lerpf(global_position.z, p.global_position.z, k)
	global_position.y = 0.0
