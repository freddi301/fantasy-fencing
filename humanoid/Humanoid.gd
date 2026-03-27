extends Node3D

@onready var model: Node3D = $Humanoid
@onready var animationTree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = animationTree["parameters/playback"]

var move_speed = 1.1

func _ready() -> void:
	add_to_group("humanoids")

func _physics_process(delta: float) -> void:

	if scheduledParryA && can_move():
		playback.travel("Parry A")
		scheduledParryA = false
	elif scheduledAttackA && can_move():
		playback.travel("Attack A")
		scheduledAttackA = false
		
	if can_turn() && !scheduled_global_direction.is_equal_approx(Vector3.ZERO):
		var target_basis = Basis.looking_at(scheduled_global_direction, Vector3.UP)
		#var turn_speed = 5.0  # radians per second
		#model.global_basis = model.global_basis.slerp(target_basis, clamp(turn_speed * delta, 0.0, 1.0))
		model.global_basis = target_basis
		
	#if can_move():
		#model.global_position += scheduled_global_move * move_speed * delta
		
	model.global_position += model.global_basis * animationTree.get_root_motion_position()
	
var scheduled_global_move: Vector3 = Vector3.ZERO
var scheduled_global_direction: Vector3 = Vector3.FORWARD

var scheduledAttackA: bool = false
var scheduledParryA: bool = false

func can_move():
	var action = playback.get_current_node()
	var play_pos = playback.get_current_play_position()
	if action == "Idle Guard A": return true
	#if action == "Attack A" && play_pos > 1.00: return true
	return false
	
func can_turn():
	var action = playback.get_current_node()
	var play_pos = playback.get_current_play_position()
	if action == "Idle Guard A": return true
	return false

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
