extends Node

func _physics_process(delta: float) -> void:
	var ring_center = Vector3.ZERO
	var ring_radius = 10.0
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	for humanoid in humanoids:
		var direction: Vector3 = ring_center - humanoid.model.global_position
		if direction.length() > ring_radius:
			humanoid.model.global_position = ring_center + (-direction.normalized() * ring_radius)
