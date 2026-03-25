extends Area3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")

@export var humanoid: HumanoidType

var body_part = "weapon"

func _ready():
	area_entered.connect(on_area_entered)

func on_area_entered(area: Area3D) -> void:
	print(area.body_part)
	if area.humanoid != humanoid && area.body_part == "torso" && is_damaging_phase():
		area.humanoid.get_parent().queue_free()
	if area.body_part == "weapon":
		if area.is_defending_phase():
			humanoid.get_parent().queue_free()

func is_damaging_phase():
	var action = humanoid.playback.get_current_node()
	var play_pos = humanoid.playback.get_current_play_position()
	if action == "Attack A" && play_pos >= 0.40 && play_pos <= 0.65: return true
	return false

func is_defending_phase():
	var action = humanoid.playback.get_current_node()
	var play_pos = humanoid.playback.get_current_play_position()
	if action == "Parry A" && play_pos >= 0.40 && play_pos <= 1.00: return true
	return false
