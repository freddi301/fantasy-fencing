extends Node

var player_scene = preload("res://player/Player.tscn")
const PlayerType = preload("res://player/Player.gd")

@onready var viewport_full_container: SubViewportContainer = $SubViewportContainerFull
@onready var viewport_full: SubViewport = $SubViewportContainerFull/SubViewport
@onready var viewport_left_container: SubViewportContainer = $SubViewportContainerLeft
@onready var viewport_left: SubViewport = $SubViewportContainerLeft/SubViewport
@onready var viewport_right_container: SubViewportContainer = $SubViewportContainerRight
@onready var viewport_right: SubViewport = $SubViewportContainerRight/SubViewport

var players: Dictionary[int, PlayerType]

func _process(delta: float) -> void:
	var connected_joypads := Input.get_connected_joypads()
	for input_device_id in connected_joypads:
		if !players.has(input_device_id) || !players[input_device_id]:
			var new_player: PlayerType = player_scene.instantiate()
			new_player.input_device_id = input_device_id
			new_player.translate(Vector3(randf()*0.1,0,0))
			players[input_device_id] = new_player
	for input_device_id in connected_joypads:
		var player = players[input_device_id]
		if connected_joypads.size() == 1:
			easy_reparent(player, viewport_full)
			viewport_full_container.show()
			viewport_left_container.hide()
			viewport_right_container.hide()
		else:
			if input_device_id == 0:
				easy_reparent(player, viewport_left)
			if input_device_id == 1:
				easy_reparent(player, viewport_right)
			viewport_full_container.hide()
			viewport_left_container.show()
			viewport_right_container.show()

func easy_reparent(child, parent):
	if child:
		if !child.get_parent():
			parent.add_child(child)
		elif child.get_parent() != parent:
			child.reparent(parent)
