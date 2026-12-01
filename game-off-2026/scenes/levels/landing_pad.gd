class_name LandingPad
extends Node3D


@export var active_on_levels: Array[int]

@onready var landing_field: CSGBox3D = $Field
@onready var landing_track: CSGBox3D = $Lane


func activate() -> void:
	landing_field.material_override.albedo_color = Color.html("0b9300")
	landing_track.set_collision_layer_value(1, true)
	landing_track.set_collision_layer_value(4, false)


func deactivate() -> void:
	landing_field.material_override.albedo_color = Color.html("676767")
	landing_track.set_collision_layer_value(1, false)
	landing_track.set_collision_layer_value(4, true)
