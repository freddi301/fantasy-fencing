extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

@onready var cameraPivot: Node3D = $CameraPivot
@onready var targetCameraPivotGlobalBasis: Basis = humanoid.model.global_basis

@onready var directionIndicator: Node3D = $DirectionIndicator

func _physics_process(delta: float) -> void:
	
	var input_rotate := apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X))
	if input_rotate != 0.0:
		cameraPivot.rotate_y(-input_rotate * delta * 3.0)
		targetCameraPivotGlobalBasis = cameraPivot.global_basis
	else:
		camera_to_nearby_enemies()
		cameraPivot.global_transform.basis = cameraPivot.global_transform.basis.slerp(targetCameraPivotGlobalBasis, 3.0 * delta)
	cameraPivot.global_position = cameraPivot.global_position.lerp(humanoid.model.global_position, 5.0 * delta)
	
	var input_direction := Vector3(
		apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)),
		0,
		apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	)
	var input_magnitude_steps := 4
	var stepped_magnitude := ceilf(input_direction.length() * input_magnitude_steps) / input_magnitude_steps
	var stepped_input_direction := input_direction.normalized() * stepped_magnitude
	if input_direction.length() > 0.0:
		humanoid.scheduled_global_direction = cameraPivot.global_basis * input_direction
		#var closest_humanoid: HumanoidType = humanoid.get_closest_humanoid()
		#if closest_humanoid:
			#var direction := closest_humanoid.model.global_position - humanoid.model.global_position
			#if direction.length() < 3.0:
				#humanoid.scheduled_global_direction = -direction.normalized()
	humanoid.scheduled_global_move = cameraPivot.global_basis * -stepped_input_direction
	
	if Input.is_joy_button_pressed(0, JOY_BUTTON_B):
		humanoid.scheduledParryA = true
		#targetCameraPivotGlobalBasis = Basis.looking_at(humanoid.scheduled_global_direction, Vector3.UP)
	else:
		humanoid.scheduledParryA = false
	
	if Input.is_joy_button_pressed(0, JOY_BUTTON_A):
		humanoid.scheduledAttackA = true
		#targetCameraPivotGlobalBasis = Basis.looking_at(humanoid.scheduled_global_direction, Vector3.UP)
	else:
		humanoid.scheduledAttackA = false
		
	directionIndicator.global_position = humanoid.model.global_position
	#directionIndicator.global_basis = humanoid.model.global_basis
	directionIndicator.global_basis = Basis.looking_at(humanoid.scheduled_global_direction)
	
func apply_deadzone(value: float, lower_deadzone: float = 0.25, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)

func camera_to_nearby_enemies():
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	var weighted_sum = Vector3.ZERO
	var total_weight = 0.0
	for other in humanoids:
		if other != humanoid:
			var otherHumanoid := other as HumanoidType
			var direction = humanoid.model.global_position - otherHumanoid.model.global_position
			var dist = direction.length()
			if dist < 10.0:
				var weight = 1.0 / pow(dist, 2.2)
				weighted_sum += otherHumanoid.model.global_position * weight
				total_weight += weight
	if total_weight > 0.0:
		var weighted_center = weighted_sum / total_weight
		targetCameraPivotGlobalBasis = Basis.looking_at((humanoid.model.global_position - weighted_center).normalized())
