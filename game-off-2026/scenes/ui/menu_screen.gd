class_name MenuScreen
extends CanvasLayer


@export var first_focus_button: Button
@export var level_selection_button: Button


func focus_first_button() -> void:
	first_focus_button.grab_focus()

	if level_selection_button != null:
		level_selection_button.disabled = !GameManager.level_selection_enabled
