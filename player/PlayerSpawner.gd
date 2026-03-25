extends Node

var player_scene = preload("res://player/Player.tscn")

var player

func _physics_process(delta: float) -> void:
	if !player:
		player = player_scene.instantiate()
		get_tree().current_scene.add_child(player)
