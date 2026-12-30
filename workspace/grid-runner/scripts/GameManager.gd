extends Node

# Grid-Runner: dificultad, puntos, racha, vidas y marcas.

const Arcade = preload("res://scripts/Arcade.gd")
const OLD_SAVE = "user://gridrunner_highscore.save"
const MAX_COMBO = 5

# Por dificultad: vidas, drones de más, velocidad de los drones y segundos para seguir la racha.
const TUNING = [
	{"lives": 5, "drones": 0, "speed": 0.85, "combo_time": 3.5},
	{"lives": 3, "drones": 2, "speed": 1.2, "combo_time": 2.5},
	{"lives": 2, "drones": 4, "speed": 1.5, "combo_time": 1.8},
]

var arcade
var score: int = 0
var lives: int = 3
var combo: int = 0
var combo_left: float = 0.0

func _ready():
	var file = FileAccess.open(OLD_SAVE, FileAccess.READ)
	arcade = Arcade.new("grid-runner", [25, 75, 160], Arcade.DEFAULT_PATH, file.get_32() if file else 0)

func tuning() -> Dictionary:
	return TUNING[arcade.difficulty]

func start_game():
	arcade.start_run()
	score = 0
	lives = tuning().lives
	break_combo()

# Cada celda seguida vale más: 1, 2, 3... hasta 5. Devuelve los puntos ganados.
func collect() -> int:
	combo = min(combo + 1, MAX_COMBO)
	combo_left = tuning().combo_time
	score += combo
	return combo

func tick(delta: float):
	if combo > 0:
		combo_left -= delta
		if combo_left <= 0.0:
			break_combo()

func break_combo():
	combo = 0
	combo_left = 0.0

# Quita una vida; devuelve true si era la última.
func lose_life() -> bool:
	lives -= 1
	break_combo()
	if lives > 0:
		return false
	arcade.submit(score)
	return true
