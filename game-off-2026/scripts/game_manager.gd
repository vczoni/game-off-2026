# Autoload "GameManager"
extends Node


# game states

enum GameState {
	SPLASH,
	TITLE_SCREEN,
	PLAYING,
	PAUSED,
	CONTROLS,
	CRASHED,
	LEVEL_COMPLETE,
	LEVEL_SELECTION,
	GAME_OVER,
	CREDITS,
}

var state: GameState
var last_state: GameState
var level_selection_enabled: bool = true
var main: Node


# Level paths

class LevelPathInfo:
	var level_name: String
	var level_path: String

	func _init(name: String, path: String) -> void:
		level_name = name
		level_path = path


var level_paths: Array = [
	LevelPathInfo.new("LEVEL 1", "res://scenes/levels/level_01.tscn"),
	LevelPathInfo.new("LEVEL 2", "res://scenes/levels/level_02.tscn"),
	LevelPathInfo.new("LEVEL 3", "res://scenes/levels/level_03.tscn"),
	LevelPathInfo.new("LEVEL 4", "res://scenes/levels/level_04.tscn"),
	LevelPathInfo.new("LEVEL 5", "res://scenes/levels/level_05.tscn"),
	LevelPathInfo.new("LEVEL 6", "res://scenes/levels/level_06.tscn"),
	LevelPathInfo.new("LEVEL 7", "res://scenes/levels/level_07.tscn"),
]


# functions

func change_to_main() -> void:
	get_tree().change_scene_to_file("res://scenes/levels/main.tscn")


func init_main() -> void:
	main = get_tree().current_scene


func start_game() -> void:
	main.start_game()
	enter_state(GameState.PLAYING)


func restart_soft() -> void:
	main.change_level(1)
	enter_state(GameState.TITLE_SCREEN)


func game_over() -> void:
	enter_state(GameState.GAME_OVER)


func enter_state(new_state: GameState) -> void:
	if new_state == GameState.TITLE_SCREEN:
		get_tree().paused = true
		main.set_title_screen()
	if new_state == GameState.PLAYING:
		get_tree().paused = false
		main.unpause_game()
		if state == GameState.TITLE_SCREEN:
			main.present_level_label()
	elif new_state == GameState.PAUSED:
		get_tree().paused = true
		main.pause_game()
	elif new_state == GameState.CONTROLS:
		main.show_control()
	elif new_state == GameState.CREDITS:
		if state == GameState.GAME_OVER:
			main.change_level(1)
			state = GameState.TITLE_SCREEN
			get_tree().paused = true
		main.show_credits()
	elif new_state == GameState.GAME_OVER:
		level_selection_enabled = true
		main.show_game_over()
	elif new_state == GameState.LEVEL_SELECTION:
		main.show_level_selection()
	elif new_state == GameState.CRASHED:
		get_tree().paused = false
		main.crash_routine()
	elif new_state == GameState.LEVEL_COMPLETE:
		get_tree().paused = false
		main.level_complete_routine()

	last_state = state
	state = new_state


func pause_routine() -> void:
	if state == GameState.PLAYING:
		enter_state(GameState.PAUSED)
	elif state == GameState.PAUSED:
		enter_state(GameState.PLAYING)


func controls_screen_routine() -> void:
	enter_state(GameState.CONTROLS)


func credits_screen_routine() -> void:
	enter_state(GameState.CREDITS)


func level_selection_routine() -> void:
	enter_state(GameState.LEVEL_SELECTION)


func land_routine() -> void:
	await get_tree().create_timer(1.25).timeout
	enter_state(GameState.LEVEL_COMPLETE)


func crash_routine() -> void:
	enter_state(GameState.CRASHED)


func reset_routine() -> void:
	GameInputs.request_reset()
	enter_state(GameState.PLAYING)


func go_back() -> void:
	enter_state(last_state)


# flags

func is_on_titlescreen() -> bool:
	return state == GameState.TITLE_SCREEN

func is_playing() -> bool:
	return state == GameState.PLAYING

func is_paused() -> bool:
	return state == GameState.PAUSED

func is_crashed() -> bool:
	return state == GameState.CRASHED

func is_landed() -> bool:
	return state == GameState.LEVEL_COMPLETE

func is_on_ui() -> bool:
	return state in [GameState.CONTROLS, GameState.CREDITS, GameState.LEVEL_SELECTION]


# level handling

func next_level() -> void:
	main.next_level()

func goto_level(level_id) -> void:
	main.change_level(level_id)
