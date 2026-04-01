extends Node3D

@onready var model: Node3D = $Humanoid/Armature/Skeleton3D
@onready var animation_player: AnimationPlayer = $Humanoid/AnimationPlayer
@onready var animationTree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = animationTree["parameters/playback"]

func _ready() -> void:
	add_to_group("humanoids")
	var state_machine: AnimationNodeStateMachine = animationTree.tree_root
	for anim_name in animation_player.get_animation_list():
		if anim_name.begins_with("StepG"):
			if !state_machine.has_node(anim_name):
				var anim_node = AnimationNodeAnimation.new()
				anim_node.animation = anim_name
				state_machine.add_node(anim_name, anim_node)
				var transition_to = AnimationNodeStateMachineTransition.new()
				transition_to.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
				transition_to.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
				state_machine.add_transition("Stance", anim_name, transition_to)
				var transition_back = AnimationNodeStateMachineTransition.new()
				transition_back.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
				transition_back.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
				state_machine.add_transition(anim_name, "Stance", transition_back)

func _physics_process(delta: float) -> void:
	
	model.basis = Basis(model.basis.get_rotation_quaternion() * fix_blender_rotation(animationTree.get_root_motion_rotation()))
	model.position += model.basis * fix_blender_position(animationTree.get_root_motion_position())

func fix_blender_rotation(root_motion_rot: Quaternion):
	return Quaternion(root_motion_rot.x, root_motion_rot.z, -root_motion_rot.y, root_motion_rot.w)

func fix_blender_position(root_motion_pos: Vector3):
	return Vector3(root_motion_pos.x, root_motion_pos.z, -root_motion_pos.y)

func get_closest_humanoid():
	var closest = null
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	for other in humanoids:
		if other != self:
			if !closest:
				closest = other
			elif (other.model.global_position - self.model.global_position).length() < (closest.model.global_position - self.model.global_position).length():
				closest = other
	return closest

func get_move_cardinal_direction(global_input_direction: Vector3):
	var move_diff = global_input_direction
	move_diff = model.global_basis.inverse() * move_diff
	var move_direction = Vector2(move_diff.x,move_diff.z)
	var move_angle = rad_to_deg(move_direction.angle())
	if move_angle < 0: move_angle += 360.0
	var move_cardinal_direction := CardDir8.NONE
	if global_input_direction.length() > 0.1:
		move_cardinal_direction = get_cardinal8_direction(move_direction)
	return move_cardinal_direction
		
func get_enemy_cardinal_direction(lock_on: bool, global_input_direction: Vector3):
	var enemy_target_position = model.global_position - global_input_direction
	var closest_enemy = get_closest_humanoid()
	if lock_on && closest_enemy: enemy_target_position = closest_enemy.model.global_position
	var enemy_diff = model.global_position - enemy_target_position
	enemy_diff = model.global_basis.inverse() * enemy_diff
	var enemy_direction = Vector2(enemy_diff.x,enemy_diff.z)
	var enemy_angle = rad_to_deg(enemy_direction.angle())
	if enemy_angle < 0: enemy_angle += 360.0
	var enemy_cardinal_direction := CardDir8.NONE
	enemy_cardinal_direction = get_cardinal8_direction(Vector2(enemy_diff.x,enemy_diff.z))
	return enemy_cardinal_direction

func do_action_attack(enemy_cardinal_direction: CardDir8):
	var attack_name = "Attack " + CardDir8.keys()[enemy_cardinal_direction]
	if playback.get_current_node() == "Stance" &&  animationTree.tree_root.has_node(attack_name):
		playback.travel(attack_name)

func do_action_step(enemy_cardinal_direction: CardDir8, move_cardinal_direction: CardDir8):
	var step_name = "StepG " + CardDir8.keys()[enemy_cardinal_direction] + " " + CardDir8.keys()[move_cardinal_direction]
	if playback.get_current_node() == "Stance" &&  animationTree.tree_root.has_node(step_name):
		playback.travel(step_name)
	
enum CardDir8 { NONE, N, NE, E, SE, S, SW, W, NW }

func get_cardinal8_direction(input: Vector2) -> CardDir8:
	
	var degrees = rad_to_deg(input.angle())
	if degrees < 0:
		degrees += 360.0
	
	if degrees < 22.5 or degrees >= 337.5:
		return CardDir8.E
	elif degrees < 67.5:
		return CardDir8.SE
	elif degrees < 112.5:
		return CardDir8.S
	elif degrees < 157.5:
		return CardDir8.SW
	elif degrees < 202.5:
		return CardDir8.W
	elif degrees < 247.5:
		return CardDir8.NW
	elif degrees < 292.5:
		return CardDir8.N
	else:
		return CardDir8.NE

func get_cardinal_opposite(dir: CardDir8) -> CardDir8:
	match dir:
		CardDir8.N:  return CardDir8.S
		CardDir8.NE: return CardDir8.SW
		CardDir8.E:  return CardDir8.W
		CardDir8.SE: return CardDir8.NW
		CardDir8.S:  return CardDir8.N
		CardDir8.SW: return CardDir8.NE
		CardDir8.W:  return CardDir8.E
		CardDir8.NW: return CardDir8.SE
		_:           return CardDir8.NONE
