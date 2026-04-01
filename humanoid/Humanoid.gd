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
	
	model.global_basis = Basis(model.global_basis.get_rotation_quaternion() * fix_blender_rotation(animationTree.get_root_motion_rotation()))
	model.global_position += model.global_basis * fix_blender_position(animationTree.get_root_motion_position())

func fix_blender_position(root_motion_pos: Vector3) -> Vector3:
	return Vector3(-root_motion_pos.x, root_motion_pos.z, root_motion_pos.y)

func fix_blender_rotation(root_motion_rot: Quaternion) -> Quaternion:
	return Quaternion(-root_motion_rot.x, root_motion_rot.z, root_motion_rot.y, root_motion_rot.w)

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

func get_relative_cardinal_direction(global_direction: Vector3):
	var relative_diff = model.global_basis.inverse() * global_direction
	var relative_direction = Vector2(relative_diff.x, relative_diff.z)
	var relative_cardinal_direction := CardDir8.NONE
	if global_direction.length() > 0.0:
		relative_cardinal_direction = get_cardinal_direction(relative_direction)
	return relative_cardinal_direction

func do_action_attack(enemy_cardinal_direction: CardDir8):
	var attack_name = "Attack " + CardDir8.keys()[enemy_cardinal_direction]
	if playback.get_current_node() == "Stance" &&  animationTree.tree_root.has_node(attack_name):
		playback.travel(attack_name)

func do_action_step(enemy_cardinal_direction: CardDir8, move_cardinal_direction: CardDir8):
	var step_name = "StepG " + CardDir8.keys()[enemy_cardinal_direction] + " " + CardDir8.keys()[move_cardinal_direction]
	if playback.get_current_node() == "Stance" &&  animationTree.tree_root.has_node(step_name):
		playback.travel(step_name)
	
enum CardDir8 { NONE, N, NE, E, SE, S, SW, W, NW }

func get_cardinal_direction(input: Vector2) -> CardDir8:
	if input == Vector2.ZERO: return CardDir8.NONE
	var angle := rad_to_deg(input.angle())
	if angle < 0: angle += 360.0
	var sector := int((angle + 22.5) / 45.0) % 8
	match sector:
		0: return CardDir8.E
		1: return CardDir8.SE
		2: return CardDir8.S
		3: return CardDir8.SW
		4: return CardDir8.W
		5: return CardDir8.NW
		6: return CardDir8.N
		7: return CardDir8.NE
	return CardDir8.NONE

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
