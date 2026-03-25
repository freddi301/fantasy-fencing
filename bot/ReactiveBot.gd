extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _process(delta: float) -> void:
	var closest_humanoid = humanoid.get_closest_humanoid()
	if closest_humanoid:
		var direction = closest_humanoid.model.global_position - humanoid.model.global_position
		humanoid.scheduled_global_direction = -direction.normalized()
		if direction.length() < 2.5:
			humanoid.scheduled_global_direction = -direction.normalized()
			humanoid.scheduledAttackA = true
