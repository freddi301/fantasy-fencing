extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _process(delta: float) -> void:
	var direction := Vector3(
		randf() -0.5,
		0.0,
		randf() -0.5,
	).normalized()
	var cardinal_direction = humanoid.get_relative_cardinal_direction(direction)
	if (
		cardinal_direction == humanoid.CardDir8.NW ||
		cardinal_direction == humanoid.CardDir8.N ||
		cardinal_direction == humanoid.CardDir8.NE
	):
		humanoid.do_action_attack(cardinal_direction)
	else:
		humanoid.do_action_step(cardinal_direction, cardinal_direction)
