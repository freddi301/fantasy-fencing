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
	elif lock_on:
		# camera_to_nearby_enemies()
		camera_to_nearest_enemy()
	else:
		targetCameraPivotGlobalBasis = humanoid.model.global_basis
	cameraPivot.global_basis = cameraPivot.global_basis.slerp(targetCameraPivotGlobalBasis, 3.0 * delta)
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
		
	humanoid.scheduled_global_move = cameraPivot.global_basis * -stepped_input_direction
	
	var move_direction := get_relative_cardinal8_direction(
		Vector2(
			(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)),
			(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		),
		humanoid.model.global_basis,
		cameraPivot.global_basis
	)
	
	if Input.is_joy_button_pressed(0, JOY_BUTTON_Y):
		humanoid.scheduled_action = "Parry A"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_X):
		humanoid.scheduled_action = "Attack A"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.W:
		humanoid.scheduled_action = "Turn A Left"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.E:
		humanoid.scheduled_action = "Turn A Right"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.NW:
		humanoid.scheduled_action = "Turn A Left Half"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.NE:
		humanoid.scheduled_action = "Turn A Right Half"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.SW:
		humanoid.scheduled_action = "Turn A Left"
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_B) && move_direction == CardDir8.SE:
		humanoid.scheduled_action = "Turn A Right"
	elif move_direction == CardDir8.N:
		humanoid.scheduled_action = "Step A Forward"
	elif move_direction == CardDir8.S:
		humanoid.scheduled_action = "Step A Backward"
	elif move_direction == CardDir8.E:
		humanoid.scheduled_action = "Step A Right"
	elif move_direction == CardDir8.W:
		humanoid.scheduled_action = "Step A Left"
	elif move_direction == CardDir8.NE:
		humanoid.scheduled_action = "Step A Right"
	elif move_direction == CardDir8.NW:
		humanoid.scheduled_action = "Step A Forward Left"
	elif move_direction == CardDir8.SE:
		humanoid.scheduled_action = "Step A Backward Right"
	elif move_direction == CardDir8.SW:
		humanoid.scheduled_action = "Step A Left"
	else:
		humanoid.scheduled_action = "Stance A"
		
	directionIndicator.global_position = humanoid.model.global_position
	if input_direction.length() > 0.0:
		directionIndicator.global_basis = Basis.looking_at(humanoid.scheduled_global_direction)
	else:
		directionIndicator.global_basis = humanoid.model.global_basis
	
func apply_deadzone(value: float, lower_deadzone: float = 0.25, upper_deadzone: float = 0.9) -> float:
	var abs_value := absf(value)
	if abs_value < lower_deadzone: return 0.0
	if abs_value > upper_deadzone: return sign(value) * 1.0
	var scaled := (abs_value - lower_deadzone) / (upper_deadzone - lower_deadzone)
	return scaled * sign(value)

var lock_on = false

func _input(event: InputEvent) -> void:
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

func get_relative_direction(stick: Vector2, character_basis: Basis, camera_basis: Basis):
	
	# Build a world-space movement vector from stick, oriented to camera
	var cam_forward = -camera_basis.z  # -Z is forward in Godot
	var cam_right = camera_basis.x
	
	# Flatten to horizontal plane
	cam_forward.y = 0.0
	cam_right.y = 0.0
	cam_forward = cam_forward.normalized()
	cam_right = cam_right.normalized()
	
	var world_move = (cam_right * stick.x) + (cam_forward * -stick.y)  # stick Y is inverted
	
	# Project onto character's forward/right axes
	var char_forward = -character_basis.z
	var char_right = character_basis.x
	char_forward.y = 0.0
	char_right.y = 0.0
	char_forward = char_forward.normalized()
	char_right = char_right.normalized()
	
	var forward_dot = world_move.dot(char_forward)
	var right_dot = world_move.dot(char_right)
	
	return Vector2(right_dot, -forward_dot)

func get_relative_cardinal8_direction(input: Vector2, character_basis: Basis, camera_basis: Basis) -> CardDir8:
	if input.length() < 0.5:
		return CardDir8.NONE
	return get_cardinal8_direction(get_relative_direction(input, character_basis, camera_basis))
