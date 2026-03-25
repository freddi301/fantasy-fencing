extends Node3D

@onready var model: Node3D = $Humanoid
@onready var animationTree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = animationTree["parameters/playback"]
@onready var skeleton: Skeleton3D = $Humanoid/rig/Skeleton3D
@onready var root_bone_idx := skeleton.find_bone("root")

var move_speed = 1.1

func _ready() -> void:
	add_to_group("humanoids")
	playback.travel("Idle Guard A")

var skip_pos_update = false

func _physics_process(delta: float) -> void:

	if scheduledParryA && can_move():
		playback.travel("Parry A")
		scheduledParryA = false
	elif scheduledAttackA && can_move():
		playback.travel("Attack A")
		scheduledAttackA = false
		
	if can_turn() && !scheduled_global_direction.is_equal_approx(Vector3.ZERO):
		var target_basis = Basis.looking_at(scheduled_global_direction, Vector3.UP)
		var turn_speed = 5.0  # radians per second
		model.global_basis = model.global_basis.slerp(target_basis, clamp(turn_speed * delta, 0.0, 1.0))
			
	if can_move():
		model.global_position += scheduled_global_move * move_speed * delta
	
	var last_anim_state = playback.get_current_node()
	var last_root_bone_position = skeleton.get_bone_global_pose(root_bone_idx).origin
	
	animationTree.advance(delta)
	
	var cur_anim_state = playback.get_current_node()
	var cur_root_bone_position = skeleton.get_bone_global_pose(root_bone_idx).origin
	
	skeleton.position = -cur_root_bone_position
	if !skip_pos_update:
		var root_bone_position_delta = cur_root_bone_position - last_root_bone_position
		model.global_position += model.global_basis * root_bone_position_delta
	else:
		skip_pos_update = false
	
	# for some reason when entering new anim state, last position of previous state is set
	# doing the check here so to skip next update without too much code
	# do not move up
	if cur_anim_state != last_anim_state:
		skip_pos_update = true
	
var scheduled_global_move: Vector3 = Vector3.ZERO
var scheduled_global_direction: Vector3 = Vector3.FORWARD

var scheduledAttackA: bool = false
var scheduledParryA: bool = false

func can_move():
	var action = playback.get_current_node()
	var play_pos = playback.get_current_play_position()
	if action == "Idle Guard A": return true
	if action == "Attack A" && play_pos > 1.3: return true
	return false
	
func can_turn():
	return can_move()

func get_closest_humanoid():
	var closest
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	for other in humanoids:
		if other != self:
			if !closest:
				closest = other
			elif (other.model.global_position - self.model.global_position).length() < (closest.model.global_position - self.model.global_position).length():
				closest = other
	return closest
