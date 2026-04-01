extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

func _physics_process(delta: float) -> void:
	var closest_humanoid = humanoid.get_closest_humanoid()
	if closest_humanoid:
		var direction = closest_humanoid.model.global_position - humanoid.model.global_position
		var enemy_cardinal_direction = humanoid.get_enemy_cardinal_direction(true, direction)
		if direction.length() < 2.3:
			# attack
			if (
				enemy_cardinal_direction == humanoid.CardDir8.NW ||
				enemy_cardinal_direction == humanoid.CardDir8.N ||
				enemy_cardinal_direction == humanoid.CardDir8.NE
			):
				humanoid.do_action_attack(enemy_cardinal_direction)
			# flee
			else:
				var move_cardinal_direction = humanoid.get_cardinal_opposite(enemy_cardinal_direction)
				humanoid.do_action_step(enemy_cardinal_direction, move_cardinal_direction)
		# chase
		elif direction.length() < 4.0 && direction.length() > 3.0:
			humanoid.do_action_step(enemy_cardinal_direction, enemy_cardinal_direction)
