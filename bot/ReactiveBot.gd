extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _process(delta: float) -> void:
	if humanoid.playback.get_current_node() == "Idle Guard A":
		var humanoids = get_tree().get_nodes_in_group("humanoids")
		for other in humanoids:
			if other != humanoid:
				var thisHumanoid := humanoid as HumanoidType
				var otherHumanoid := other as HumanoidType
				var direction = thisHumanoid.model.global_position - otherHumanoid.model.global_position
				if direction.length() < 2.0:
					humanoid.scheduled_global_direction = direction.normalized()
					humanoid.scheduledAttackAFromRight = true
