extends CanvasLayer


@onready var top_title: Label = $MarginContainer/TopTitle
@onready var faded_title: Label = $MarginContainer/FadedTitle


func present_faded_title(level_id: int, title_duration: float = 2.0) -> void:
	top_title.text = "LEVEL %d" % level_id
	faded_title.text = "LEVEL %d" % level_id

	faded_title.show()
	top_title.hide()

	await get_tree().create_timer(title_duration).timeout

	faded_title.hide()
	top_title.show()
	top_title.modulate.a = 0
	var tween: Tween = create_tween()
	tween.tween_property(top_title, "modulate:a", 1.0, 0.6)
