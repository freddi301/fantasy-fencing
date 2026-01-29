extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

@onready var cameraPivot: Node3D = $CameraPivot
@onready var targetCameraPivotGlobalBasis: Basis = humanoid.model.global_basis

@export var move_speed_meters_per_second := 1.0

func _physics_process(delta: float) -> void:
	var input_direction := Vector3(
		apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)),
		0,
		apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	)
	var input_magnitude_steps := 4
	var stepped_magnitude := ceilf(input_direction.length() * input_magnitude_steps) / input_magnitude_steps
	var stepped_input_direction := input_direction.normalized() * stepped_magnitude
	var move_delta := stepped_input_direction * delta * move_speed_meters_per_second
	if input_direction.length() > 0.0:
		humanoid.scheduled_global_direction = cameraPivot.global_basis * input_direction
	humanoid.scheduled_global_move = cameraPivot.global_basis * -move_delta
	if Input.is_joy_button_pressed(0, JOY_BUTTON_A):
		humanoid.scheduledAttackAFromRight = true
		targetCameraPivotGlobalBasis = Basis.looking_at(humanoid.scheduled_global_direction, Vector3.UP)
	else:
		humanoid.scheduledAttackAFromRight = false
	
func apply_deadzone(value: float, lower_deadzone: float = 0.2, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)

func _process(delta: float) -> void:
	var input_rotate := apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X))
	if input_rotate != 0.0:
		cameraPivot.rotate_y(-input_rotate * delta * 2.0)
		targetCameraPivotGlobalBasis = cameraPivot.global_basis
	else:
		cameraPivot.global_position = cameraPivot.global_position.lerp(humanoid.model.global_position, 5.0 * delta)
		cameraPivot.global_transform.basis = cameraPivot.global_transform.basis.slerp(targetCameraPivotGlobalBasis, 5.0 * delta)
