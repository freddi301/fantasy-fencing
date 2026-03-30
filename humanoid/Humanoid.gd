extends Node3D

@onready var model: Node3D = $Humanoid/Armature/Skeleton3D
@onready var animationTree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = animationTree["parameters/playback"]

func _ready() -> void:
	add_to_group("humanoids")

func _physics_process(delta: float) -> void:

	playback.travel(scheduled_action)
	
	model.basis = Basis(model.basis.get_rotation_quaternion() * fix_blender_rotation(animationTree.get_root_motion_rotation()))
	model.position += model.basis * fix_blender_position(animationTree.get_root_motion_position())

func fix_blender_rotation(root_motion_rot: Quaternion):
	return Quaternion(root_motion_rot.x, root_motion_rot.z, -root_motion_rot.y, root_motion_rot.w)

func fix_blender_position(root_motion_pos: Vector3):
	return Vector3(root_motion_pos.x, root_motion_pos.z, -root_motion_pos.y)

var scheduled_action: String = "Stance A"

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
