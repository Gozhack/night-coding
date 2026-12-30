extends CanvasLayer

signal restart_requested
signal menu_requested
signal next_level_requested

@onready var title_label = $Control/TitleLabel
@onready var level_label = $Control/LevelLabel
@onready var stats_label = $Control/StatsLabel
@onready var next_level_button = $Control/NextLevelButton
@onready var restart_button = $Control/RestartButton
@onready var menu_button = $Control/MenuButton

func _ready():
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	next_level_button.pressed.connect(_on_next_level_pressed)
	
func setup_success(level: int, fuel_points: int, bonus: int, total_score: int):
	title_label.text = "SUCCESS"
	title_label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
	level_label.text = "Level Reached: %d" % level
	var stats_text = "Fuel Remaining: %d pts\n" % fuel_points
	if bonus > 0:
		stats_text += "Soft Landing Bonus: %d pts\n" % bonus
	stats_label.text = stats_text + "Total Score: %d" % total_score
	next_level_button.show()

func setup_crash(level: int, total_score: int, high_score: int, is_new_best: bool):
	title_label.text = "CRASH"
	title_label.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2))
	level_label.text = "Level Reached: %d" % level
	var best_text = "NEW BEST: %d" if is_new_best else "BEST: %d"
	stats_label.text = "SCORE: %d\n" % total_score + best_text % high_score
	next_level_button.hide()

# Agranda el contenido en vertical, desde el centro de la pantalla.
func fit(view_size: Vector2, ui_scale: float):
	$Control.pivot_offset = view_size / 2.0
	$Control.scale = Vector2.ONE * ui_scale

func _on_restart_pressed():
	restart_requested.emit()

func _on_menu_pressed():
	menu_requested.emit()

func _on_next_level_pressed():
	next_level_requested.emit()
