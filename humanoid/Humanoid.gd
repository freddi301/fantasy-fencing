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
