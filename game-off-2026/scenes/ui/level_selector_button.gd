class_name LevelSelector
extends Button


@export var level_id: int = 1


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	GameManager.goto_level(level_id)
