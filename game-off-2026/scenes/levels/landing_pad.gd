class_name LandingPad
extends Node3D


@onready var landing_field: CSGBox3D = $Field
@onready var landing_track: CSGBox3D = $Lane


func activate() -> void:
	landing_field.material_override.albedo_color = Color.html("0b9300")


func deactivate() -> void:
	landing_field.material_override.albedo_color = Color.html("676767")
