extends Area3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")

@export var humanoid: HumanoidType

func _ready():
	area_entered.connect(on_area_entered)

func on_area_entered(area: Area3D) -> void:
	if area.has_method("getHumanoid"):
		if area.getHumanoid() != humanoid && is_damaging_phase():
			area.getHumanoid().get_parent().queue_free()
	if area.has_method("is_defending_phase"):
		if area.is_defending_phase():
			humanoid.get_parent().queue_free()

func is_damaging_phase():
	var action = humanoid.playback.get_current_node()
	var play_pos = humanoid.playback.get_current_play_position()
	if action == "Attack A" && play_pos >= 0.7 && play_pos <= 0.96: return true
	return false

func is_defending_phase():
	var action = humanoid.playback.get_current_node()
	var play_pos = humanoid.playback.get_current_play_position()
	if action == "Parry A" && play_pos >= 0.4 && play_pos <= 1.1: return true
	return false
