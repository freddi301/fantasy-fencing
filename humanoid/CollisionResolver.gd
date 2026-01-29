extends Node

const HumanoidType = preload("res://humanoid/Humanoid.gd")

func _physics_process(delta: float) -> void:
	var updates = []
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	for humanoid in humanoids:
		for other in humanoids:
			if other != humanoid:
				var thisHumanoid := humanoid as HumanoidType
				var otherHumanoid := other as HumanoidType
				var positionDelta : Vector3 = otherHumanoid.model.global_position - thisHumanoid.model.global_position
				if positionDelta.length() < 1.0:
					var adjustMagnitude = 1.0 - positionDelta.length()
					var update = func():
						humanoid.global_position -= positionDelta.normalized() * adjustMagnitude * 0.5
					updates.append(update)
	for update in updates:
		update.call()
