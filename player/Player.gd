extends Node3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")
@onready var humanoid: HumanoidType = $Humanoid

@onready var cameraPivot: Node3D = $CameraPivot
@onready var targetCameraPivotGlobalBasis: Basis = humanoid.model.global_basis

var input_device_id: int = 0

func _process(delta: float) -> void:
	var current_camera: Camera3D;
	if lock_on:
		current_camera = $CameraPivot/Arm/Camera3DNear
	else:
		current_camera = $CameraPivot/Arm/Camera3DFar
	var main_camera: Camera3D = $CameraPivot/Arm/Camera3D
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
		camera_to_nearest_enemy()

	cameraPivot.global_basis = cameraPivot.global_basis.slerp(targetCameraPivotGlobalBasis, 3.0 * delta).orthonormalized()
	cameraPivot.global_position = cameraPivot.global_position.lerp(humanoid.model.global_position, 5.0 * delta)
	
	var global_input_direction := cameraPivot.global_basis * Vector3(
		apply_deadzone(Input.get_joy_axis(input_device_id, JOY_AXIS_LEFT_X)),
		0,
		apply_deadzone(Input.get_joy_axis(input_device_id, JOY_AXIS_LEFT_Y))
	)
	
	var move_diff = global_input_direction
	move_diff = humanoid.model.global_basis.inverse() * move_diff
	var move_direction = Vector2(move_diff.x,move_diff.z)
	var move_angle = rad_to_deg(move_direction.angle())
	if move_angle < 0: move_angle += 360.0
	var move_cardinal_direction := CardDir8.NONE
	if global_input_direction.length() > 0.1:
		move_cardinal_direction = get_cardinal8_direction(move_direction)
	
	var adjusted_global_input_direction = cameraPivot.global_basis * Vector3.FORWARD
	if global_input_direction.length() > 0.1:
		adjusted_global_input_direction = global_input_direction
	var enemy_target_position = humanoid.model.global_position - adjusted_global_input_direction
	var closest_enemy = humanoid.get_closest_humanoid()
	if lock_on && closest_enemy: enemy_target_position = closest_enemy.model.global_position
	var enemy_diff = humanoid.model.global_position - enemy_target_position
	enemy_diff = humanoid.model.global_basis.inverse() * enemy_diff
	var enemy_direction = Vector2(enemy_diff.x,enemy_diff.z)
	var enemy_angle = rad_to_deg(enemy_direction.angle())
	if enemy_angle < 0: enemy_angle += 360.0
	var enemy_cardinal_direction := CardDir8.NONE
	enemy_cardinal_direction = get_cardinal8_direction(Vector2(enemy_diff.x,enemy_diff.z))
	
	var attack_cardinal_direction = move_cardinal_direction
	if move_cardinal_direction == CardDir8.NONE:
		attack_cardinal_direction = enemy_cardinal_direction
	
	#print("enemy " + CardDir8.keys()[enemy_cardinal_direction])
	#print("move " + CardDir8.keys()[move_cardinal_direction])
	#print("enemy angle " + str(enemy_angle))
	#print("move angle " + str(move_angle))
	
	var should_attack = Input.is_joy_button_pressed(input_device_id, JOY_BUTTON_X) && humanoid.playback.get_current_node() == "Stance"
	
	if should_attack && attack_cardinal_direction == CardDir8.N:
		humanoid.playback.travel("Attack N")
	elif should_attack && attack_cardinal_direction == CardDir8.NE:
		humanoid.playback.travel("Attack NE")
	elif should_attack && attack_cardinal_direction == CardDir8.NW:
		humanoid.playback.travel("Attack NW")
	else:
		var step_name = "StepG " + CardDir8.keys()[enemy_cardinal_direction] + " " + CardDir8.keys()[move_cardinal_direction]
		if humanoid.playback.get_current_node() == "Stance" &&  humanoid.animationTree.tree_root.has_node(step_name):
			humanoid.playback.travel(step_name)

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
			var direction = humanoid.model.global_position - otherHumanoid.model.global_position
			var dist = direction.length()
			if dist < 8.0:
				var weight = 1.0 / pow(dist, 2.2)
				weighted_sum += otherHumanoid.model.global_position * weight
				total_weight += weight
	if total_weight > 0.0:
		var weighted_center = weighted_sum / total_weight
		targetCameraPivotGlobalBasis = Basis.looking_at((humanoid.model.global_position - weighted_center).normalized())

func camera_to_nearest_enemy():
	var nearest = humanoid.get_closest_humanoid()
	if nearest:
		targetCameraPivotGlobalBasis = Basis.looking_at((humanoid.model.global_position - nearest.model.global_position).normalized())

enum CardDir8 { NONE, N, NE, E, SE, S, SW, W, NW }

func get_cardinal8_direction(input: Vector2) -> CardDir8:
	
	var degrees = rad_to_deg(input.angle())
	if degrees < 0:
		degrees += 360.0
	
	if degrees < 22.5 or degrees >= 337.5:
		return CardDir8.E
	elif degrees < 67.5:
		return CardDir8.SE
	elif degrees < 112.5:
		return CardDir8.S
	elif degrees < 157.5:
		return CardDir8.SW
	elif degrees < 202.5:
		return CardDir8.W
	elif degrees < 247.5:
		return CardDir8.NW
	elif degrees < 292.5:
		return CardDir8.N
	else:
		return CardDir8.NE

func apply_deadzone(value: float, lower_deadzone: float = 0.25, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)
