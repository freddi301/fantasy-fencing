extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _process(delta: float) -> void:
	if !humanoid.animation_player.is_playing():
		humanoid.scheduled_global_direction = Vector3(
			randf() -0.5,
			0,
			randf() -0.5,
		).normalized()
		humanoid.scheduledAttackAFromRight = true
