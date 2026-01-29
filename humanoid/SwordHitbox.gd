extends Area3D

const HumanoidType = preload("res://humanoid/Humanoid.gd")

@export var humanoid: HumanoidType

func _ready():
	area_entered.connect(on_area_entered)

func on_area_entered(area: Area3D) -> void:
	if area.has_method("getHumanoid"):
		if area.getHumanoid() != humanoid:
			area.getHumanoid().get_parent().queue_free()
