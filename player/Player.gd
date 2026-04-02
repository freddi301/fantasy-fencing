extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

@onready var cameraPivot: Node3D = $CameraPivot
@onready var targetCameraPivotGlobalBasis: Basis = humanoid.model.global_basis

var input_device_id: int = 0

func _process(delta: float) -> void:
	var current_camera: Camera3D;
	if lock_on:
		current_camera = $CameraPivot/Camera3DNear
	else:
		current_camera = $CameraPivot/Camera3DFar
	var main_camera: Camera3D = $CameraPivot/Camera3D
	main_camera.global_position = main_camera.global_position.lerp(current_camera.global_position, delta * 5.0)
	main_camera.global_basis = main_camera.global_basis.slerp(current_camera.global_basis, delta * 5.0)
	main_camera.fov = lerp(main_camera.fov, current_camera.fov, delta * 5.0)
		

func _physics_process(delta: float) -> void:
	
	var input_rotate := apply_deadzone(Input.get_joy_axis(input_device_id, JOY_AXIS_RIGHT_X))
	if input_rotate != 0.0:
		cameraPivot.rotate_y(-input_rotate * delta * 3.0)
		targetCameraPivotGlobalBasis = cameraPivot.global_basis
	elif lock_on:
		camera_to_nearby_enemies()
		#camera_to_nearest_enemy()

	cameraPivot.global_basis = cameraPivot.global_basis.slerp(targetCameraPivotGlobalBasis, 3.0 * delta).orthonormalized()
	cameraPivot.global_position = cameraPivot.global_position.lerp(humanoid.model.global_position, 5.0 * delta)
	
	var global_input_direction := cameraPivot.global_basis * Vector3(
		apply_deadzone(Input.get_joy_axis(input_device_id, JOY_AXIS_LEFT_X)),
		0,
		apply_deadzone(Input.get_joy_axis(input_device_id, JOY_AXIS_LEFT_Y))
	)
	if global_input_direction.length() < 0.3:
		global_input_direction = Vector3.ZERO
	#print("global_input_direction" + str(global_input_direction))
	
	#print(humanoid.model.global_basis * Vector3.FORWARD)
	
	var move_cardinal_direction = humanoid.get_relative_cardinal_direction(global_input_direction)
	#print("move " + humanoid.CardDir8.keys()[move_cardinal_direction])
		
	var target_direction = cameraPivot.global_basis * Vector3.FORWARD
	var closest_enemy = humanoid.get_closest_humanoid()
	if lock_on && closest_enemy:
		target_direction = closest_enemy.model.global_position - humanoid.model.global_position
	var enemy_cardinal_direction = humanoid.get_relative_cardinal_direction(target_direction)
	#print("enemy " + humanoid.CardDir8.keys()[enemy_cardinal_direction])

	var attack_cardinal_direction = move_cardinal_direction
	if attack_cardinal_direction == humanoid.CardDir8.NONE:
		attack_cardinal_direction = enemy_cardinal_direction
	
	if Input.is_joy_button_pressed(input_device_id, JOY_BUTTON_RIGHT_SHOULDER):
		humanoid.do_action_attack(attack_cardinal_direction)
	else:
		humanoid.do_action_step(enemy_cardinal_direction, move_cardinal_direction)

var lock_on = false

func _input(event: InputEvent) -> void:
	if event.device == input_device_id:
		if event is InputEventJoypadButton:
			if event.button_index == JOY_BUTTON_RIGHT_STICK and event.pressed:
				lock_on = !lock_on

func camera_to_nearby_enemies():
	var humanoids = get_tree().get_nodes_in_group("humanoids")
	var weighted_sum = Vector3.ZERO
	var total_weight = 0.0
	for other in humanoids:
		if other != humanoid:
			var otherHumanoid := other as HumanoidType
			var direction = otherHumanoid.model.global_position - humanoid.model.global_position
			var dist = direction.length()
			if dist < 5.0:
				var weight = 1.0 / pow(dist, 2.2)
				weighted_sum += otherHumanoid.model.global_position * weight
				total_weight += weight
	if total_weight > 0.0:
		var weighted_center = weighted_sum / total_weight
		targetCameraPivotGlobalBasis = Basis.looking_at((weighted_center - humanoid.model.global_position).normalized())

func camera_to_nearest_enemy():
	var nearest = humanoid.get_closest_humanoid()
	if nearest:
		targetCameraPivotGlobalBasis = Basis.looking_at((nearest.model.global_position - humanoid.model.global_position).normalized())

func apply_deadzone(value: float, lower_deadzone: float = 0.25, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)
