extends Area3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")

@export var humanoid: HumanoidType

func getHumanoid():
	return humanoid
