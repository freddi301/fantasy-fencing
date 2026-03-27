extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _process(delta: float) -> void:
	humanoid.scheduled_global_direction = Vector3(
		randf() -0.5,
		0,
		randf() -0.5,
	).normalized()
	humanoid.scheduledAttackA = true
