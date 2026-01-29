extends Node3D

@onready var model := $Humanoid
@onready var animation_player := $Humanoid/AnimationPlayer
@onready var skeleton: Skeleton3D = $Humanoid/rig/Skeleton3D
@onready var root_bone_idx := skeleton.find_bone("root")
@onready var last_root_bone_position := get_root_bone_position()

var move_speed = 1.1

func _ready() -> void:
	add_to_group("humanoids")
	animation_player.play("Guard A Right")
	
func _physics_process(delta: float) -> void:
	
	if !animation_player.is_playing():
		if !scheduled_global_direction.is_equal_approx(Vector3.ZERO):
			model.global_basis = Basis.looking_at(scheduled_global_direction, Vector3.UP)
		if scheduledAttackAFromRight:
			last_root_bone_position = Vector3.ZERO
			animation_player.play("Attack A From Right")
			scheduledAttackAFromRight = false
		model.global_position += scheduled_global_move * move_speed
	
	# root movement extraction must happen after animation start
	# otherwise there is a 1 frame glitch
	var root_bone_position := get_root_bone_position()
	var root_bone_position_delta = root_bone_position - last_root_bone_position
	last_root_bone_position = root_bone_position
	skeleton.position = -root_bone_position;
	model.global_position += model.global_basis * root_bone_position_delta

func get_root_bone_position() -> Vector3:
	return skeleton.get_bone_global_pose(root_bone_idx).origin
		
var scheduled_global_move: Vector3 = Vector3.ZERO
var scheduled_global_direction: Vector3 = Vector3.ZERO

var scheduledAttackAFromRight: bool = false
