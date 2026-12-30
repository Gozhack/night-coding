extends Node

# Grid-Runner: puntuación (celdas recogidas), vidas y récord.

const START_LIVES = 3

var save_path = "user://gridrunner_highscore.save"  # los tests usan otro archivo
var score: int = 0
var lives: int = START_LIVES
var high_score: int = 0
var is_new_best: bool = false

func _ready():
	load_high_score()

func start_game():
	score = 0
	lives = START_LIVES
	is_new_best = false

func collect():
	score += 1

# Quita una vida; devuelve true si era la última.
func lose_life() -> bool:
	lives -= 1
	if lives > 0:
		return false
	if score > high_score:
		high_score = score
		is_new_best = true
		save_high_score()
	return true

func save_high_score():
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_32(high_score)

func load_high_score():
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		if file:
			high_score = file.get_32()
