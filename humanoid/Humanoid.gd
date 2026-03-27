extends Node3D

@onready var model: Node3D = $Humanoid
@onready var animationTree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = animationTree["parameters/playback"]

var move_speed = 1.1

var DEBUG_MOVE = false
var DEBUG_TURN = false
var DEBUG_TURN_INSTANT = true

func _ready() -> void:
	add_to_group("humanoids")

func _physics_process(delta: float) -> void:

	if scheduledParryA:
		playback.travel("Parry A")
		scheduledParryA = false
	elif scheduledAttackA:
		playback.travel("Attack A")
		scheduledAttackA = false
	elif scheduledTurnALeft && scheduledTurnAForward:
		playback.travel("Turn A Left Half")
		scheduledTurnAForward = false
		scheduledTurnALeft = false
	elif scheduledTurnARight && scheduledTurnAForward:
		playback.travel("Turn A Right Half")
		scheduledTurnAForward = false
		scheduledTurnARight = false
	elif scheduledTurnALeft:
		playback.travel("Turn A Left")
		scheduledTurnALeft = false
	elif scheduledTurnARight:
		playback.travel("Turn A Right")
		scheduledTurnARight = false
	elif scheduledStepAForward && scheduledStepALeft:
		playback.travel("Step A Forward Left")
		scheduledStepAForward = false
		scheduledStepALeft = false
	elif scheduledStepABackward && scheduledStepARight:
		playback.travel("Step A Backward Right")
		scheduledStepABackward = false
		scheduledStepARight = false
	elif scheduledStepAForward:
		playback.travel("Step A Forward")
		scheduledStepAForward = false
	elif scheduledStepABackward:
		playback.travel("Step A Backward")
		scheduledStepABackward = false
	elif scheduledStepALeft:
		playback.travel("Step A Left")
		scheduledStepALeft = false
	elif scheduledStepARight:
		playback.travel("Step A Right")
		scheduledStepARight = false
		
	if DEBUG_TURN && !scheduled_global_direction.is_equal_approx(Vector3.ZERO):
		var target_basis = Basis.looking_at(scheduled_global_direction)
		if DEBUG_TURN_INSTANT:
			model.global_basis = target_basis
		else:
			var turn_speed = 5.0  # radians per second
			model.global_basis = model.global_basis.slerp(target_basis, clamp(turn_speed * delta, 0.0, 1.0))
		
	if DEBUG_MOVE:
		model.global_position += scheduled_global_move * move_speed * delta
		
	var root_motion_rot = animationTree.get_root_motion_rotation()
	var root_motion_pos = animationTree.get_root_motion_position()
	model.global_basis *= Basis(fix_root_motion_rotation(root_motion_rot))
	model.global_basis = model.global_basis.orthonormalized()  # prevent drift
	model.global_position += model.global_basis * root_motion_pos
	
var scheduled_global_move: Vector3 = Vector3.ZERO
var scheduled_global_direction: Vector3 = Vector3.FORWARD

var scheduledAttackA: bool = false
var scheduledParryA: bool = false
var scheduledStepAForward: bool = false
var scheduledStepABackward: bool = false
var scheduledStepALeft: bool = false
var scheduledStepARight: bool = false
var scheduledTurnALeft: bool = false
var scheduledTurnARight: bool = false
var scheduledTurnAForward: bool = true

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

func fix_root_motion_rotation(q: Quaternion) -> Quaternion:
	# Remap Blender Z-up rotation to Godot Y-up
	# Blender (x, y, z, w) → Godot (-x, z, y, w)
	return Quaternion(-q.x, q.z, q.y, q.w).normalized()
