extends Node3D

@onready var animation_player := $Spadaccino/AnimationPlayer
@onready var model := $Spadaccino
@onready var skeleton: Skeleton3D = $Spadaccino/rig/Skeleton3D
@onready var root_bone_idx := skeleton.find_bone("root")
@onready var last_root_bone_position := get_root_bone_position()

@onready var cameraPivot: Node3D = $CameraPivot
@onready var targetCameraPivotGlobalBasis: Basis = model.global_basis

@export var move_speed_meters_per_second := 1.0

func _ready() -> void:
	animation_player.play("Guard A Right")

func _physics_process(delta: float) -> void:

	if !animation_player.is_playing():
		var input_direction := Vector3(
			apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)),
			0,
			apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		)
		if input_direction.length() > 0.0:
			model.global_basis = Basis.looking_at(cameraPivot.global_basis * input_direction, Vector3.UP)
		if Input.is_joy_button_pressed(0, JOY_BUTTON_A):
			last_root_bone_position = Vector3.ZERO
			animation_player.play("Attack A From Right")
			targetCameraPivotGlobalBasis = model.global_basis
		var input_magnitude_steps := 4
		var stepped_magnitude := ceilf(input_direction.length() * input_magnitude_steps) / input_magnitude_steps
		var stepped_input_direction := input_direction.normalized() * stepped_magnitude
		var move_delta := stepped_input_direction * delta * move_speed_meters_per_second
		model.global_position += cameraPivot.global_basis * -move_delta
		
	
	# root movement extraction must happen after animation start
	# otherwise there is a 1 frame glitch
	var root_bone_position := get_root_bone_position()
	var root_bone_position_delta = root_bone_position - last_root_bone_position
	last_root_bone_position = root_bone_position
	skeleton.position = -root_bone_position;
	model.global_position += model.global_basis * root_bone_position_delta

func apply_deadzone(value: float, lower_deadzone: float = 0.2, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)

func get_root_bone_position() -> Vector3:
	return skeleton.get_bone_global_pose(root_bone_idx).origin

func get_root_bone_global_position() -> Vector3:
	return model.global_position + model.global_basis * skeleton.get_bone_global_pose(root_bone_idx).origin


func _process(delta: float) -> void:
	var input_rotate := apply_deadzone(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X))
	if input_rotate != 0.0:
		cameraPivot.rotate_y(-input_rotate * delta * 2.0)
		targetCameraPivotGlobalBasis = cameraPivot.global_basis
	else:
		cameraPivot.global_position = cameraPivot.global_position.lerp(model.global_position, 5.0 * delta)
		cameraPivot.global_transform.basis = cameraPivot.global_transform.basis.slerp(targetCameraPivotGlobalBasis, 5.0 * delta)

		
