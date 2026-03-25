extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _physics_process(delta: float) -> void:
	humanoid.scheduled_global_move = Vector3.ZERO
	var otherHumanoid = get_closest_humanoid()
	if otherHumanoid:
		var thisHumanoid := humanoid as HumanoidType
		var direction = thisHumanoid.model.global_position - otherHumanoid.model.global_position
		# attack
		if (
			direction.length() < 2.2 &&
			otherHumanoid.playback.get_current_node() == "Attack A" &&
			otherHumanoid.playback.get_current_play_position() > 0.8 &&
			otherHumanoid.playback.get_current_play_position() < 1.0
		):
			humanoid.scheduled_global_direction = direction.normalized()
			humanoid.scheduledAttackA = true
		# flee
		elif direction.length() < 2.3:
			humanoid.scheduled_global_direction = direction.normalized()
			humanoid.scheduled_global_move = direction.normalized()
		# chase
		elif direction.length() < 5.0:
			humanoid.scheduled_global_direction = direction.normalized()
			humanoid.scheduled_global_move = -direction.normalized()

func get_closest_humanoid() -> HumanoidType:
	var closest
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	for other in humanoids:
		if other != humanoid:
			if !closest:
				closest = other
			elif (other.model.global_position - humanoid.model.global_position).length() < (closest.model.global_position - humanoid.model.global_position).length():
				closest = other
	return closest
