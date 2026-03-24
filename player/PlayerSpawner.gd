extends Node

var player_scene = preload("res://player/Player.tscn")

var player

func _physics_process(delta: float) -> void:
	if Input.is_joy_button_pressed(0, JOY_BUTTON_A) && !player:
		player = player_scene.instantiate()
		get_tree().current_scene.add_child(player)
