extends Node3D


@export var game_state: GameManager.GameState
@export var initial_level_id: int = 1


@onready var player: Player = $Player
@onready var camera_follow: CameraFollow = $CameraFollow

# UI
@onready var game_hud: GameHUD = $UI/HUD
@onready var game_levelhud: CanvasLayer = $UI/LevelHUD
@onready var title_screen: MenuScreen = $UI/TitleScreen
@onready var pause_screen: MenuScreen = $UI/PauseScreen
@onready var control_screen: MenuScreen = $UI/Controls
@onready var level_selection_screen: MenuScreen = $UI/LevelSelection
@onready var crashed_screen: MenuScreen = $UI/CrashedScreen
@onready var landed_screen: MenuScreen = $UI/LandedScreen
@onready var credits_screen: MenuScreen = $UI/Credits
@onready var game_over_screen: MenuScreen = $UI/GameOver
@onready var fade_to_black: ColorRect = $UI/FadeToBlack


var current_level_id: int
var current_level: Node3D
var n_levels: int

var _initial_player_position: Vector3
var _last_player_position: Vector3
var v_player: float
var v_max: float
var distance: float

var altitude: float:
	get:
		return player.global_position.y

var score: int:
	get:
		return int(distance * v_max * player.landing_sensors.landing_bonus)


# functions

func _ready() -> void:
	n_levels = len(GameManager.level_paths)
	main_level_setup()
	GameManager.init_main()
	GameManager.enter_state(game_state)
	player.landing_sensors.player_landed.connect(GameManager.land_routine)
	player.landing_sensors.player_crashed.connect(GameManager.crash_routine)


func _process(_delta: float) -> void:
	if GameInputs.reset_requested:
		reset_player()
		return

	v_player = player.linear_velocity.length()
	process_distance()
	update_score()
	update_hud()


func main_level_setup() -> void:
	hide_ui()
	set_current_level(initial_level_id)
	reset_level()
	update_hud_best_values()
	camera_follow.set_to_orbit()


func reset_level() -> void:
	_initial_player_position = player.global_position
	GameScores.reset_best_scores(n_levels)
	reset_score_aux_vars()
	update_hud_best_values()
	update_landing_pads()


func hide_ui() -> void:
	game_hud.hide()
	game_levelhud.hide()
	pause_screen.hide()
	control_screen.hide()
	title_screen.hide()
	crashed_screen.hide()
	level_selection_screen.hide()
	landed_screen.hide()
	credits_screen.hide()
	game_over_screen.hide()


func reset_player() -> void:
	player.reset_body()
	camera_follow.reset_position()
	camera_follow.set_to_follow()
	reset_score_aux_vars()


func reset_score_aux_vars() -> void:
	_last_player_position = _initial_player_position
	v_max = 0
	v_player = 0
	distance = 0


func process_distance() -> void:
	var d: float = (player.global_position - _last_player_position).length()
	if d >= 1.0:
		distance += d
		_last_player_position = player.global_position


func update_score() -> void:
	if v_max < v_player:
		v_max = v_player


func update_hud() -> void:
	game_hud.update_altitude(int(altitude))
	game_hud.update_distance(int(distance))
	game_hud.update_speed(v_player)
	game_hud.update_max_speed(v_max)
	game_hud.update_score(score)
	game_hud.toggle_stall(player.aero.stall)


func update_hud_best_values() -> void:
	game_hud.update_best_max_speed(current_level_id)
	game_hud.update_best_distance(current_level_id)
	game_hud.update_best_landing_bonus(current_level_id)
	game_hud.update_best_score(current_level_id)


func set_title_screen() -> void:
	hide_ui()
	title_screen.show()
	title_screen.focus_first_button()


func start_game() -> void:
	hide_ui()
	game_hud.show()
	game_levelhud.show()
	camera_follow.set_to_follow()


func pause_game() -> void:
	hide_ui()
	game_hud.show()
	game_levelhud.show()
	pause_screen.show()
	pause_screen.focus_first_button()
	camera_follow.set_to_orbit()


func unpause_game() -> void:
	hide_ui()
	game_hud.show()
	game_levelhud.show()
	camera_follow.set_to_follow()


func show_control() -> void:
	hide_ui()
	control_screen.show()
	control_screen.focus_first_button()


func show_credits() -> void:
	hide_ui()
	credits_screen.show()
	credits_screen.focus_first_button()


func show_game_over() -> void:
	hide_ui()
	game_over_screen.show()
	game_over_screen.focus_first_button()


func show_level_selection() -> void:
	hide_ui()
	level_selection_screen.show()
	level_selection_screen.focus_first_button()


func crash_routine() -> void:
	hide_ui()
	crashed_screen.show()
	crashed_screen.focus_first_button()
	camera_follow.set_to_crashed()


func level_complete_routine() -> void:
	hide_ui()
	landed_screen.show()
	landed_screen.focus_first_button()
	camera_follow.set_to_orbit()
	register_best_scores()
	landed_screen.write_scores(score, GameScores.get_best_score(current_level_id))


func register_best_scores() -> void:
	GameScores.check_and_set_best_distance(current_level_id, distance)
	GameScores.check_and_set_best_topspeed(current_level_id, v_max)
	GameScores.check_and_set_best_landing_bonus(current_level_id, player.landing_sensors.landing_bonus)
	GameScores.check_and_set_best_score(current_level_id, score)
	update_hud_best_values()


# landing pad hinting

func update_landing_pads() -> void:
	var landing_pads_node = $LandingPads
	for landing_pad: LandingPad in landing_pads_node.get_children():
		if current_level_id in landing_pad.active_on_levels:
			landing_pad.activate()
		else:
			landing_pad.deactivate()
		


# level managemnent

func get_level_path(level_id: int) -> String:
	return GameManager.level_paths[level_id-1].level_path


func set_current_level(level_id: int) -> void:
	# set level
	current_level_id = level_id
	var level_scene := load(get_level_path(level_id)) as PackedScene
	current_level = level_scene.instantiate()
	add_child(current_level)

	# reposition player
	var spawn := current_level.get_node("PlayerPlaceholder") as PlayerPlaceholder
	player.global_transform = spawn.global_transform
	player.initial_speed = spawn.player_initial_speed
	player.init_player()
	#spawn.hide()
	spawn.queue_free()
	camera_follow.start()


func change_level(level_id: int) -> void:
	GameManager.reset_routine()
	current_level.queue_free()
	set_current_level(level_id)
	reset_level()
	present_level_label()


func next_level() -> void:
	if current_level_id < n_levels:
		change_level(current_level_id+1)
		camera_follow.set_to_follow()
	else:
		GameManager.game_over()


# patch

func present_level_label() -> void:
	var level_name: String = GameManager.level_paths[current_level_id - 1].level_name
	game_levelhud.present_faded_title(level_name, 3.0)
