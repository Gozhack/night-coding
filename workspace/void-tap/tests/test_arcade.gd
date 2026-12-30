extends "res://tests/TestCase.gd"

# Dificultad, marcas y medallas (Arcade.gd es igual en los 4 juegos).

const Arcade = preload("res://scripts/Arcade.gd")
const SAVE = "user://test_arcade.cfg"

func _initialize() -> void:
	DirAccess.remove_absolute(SAVE)
	var a = Arcade.new("x", [10, 20, 30], SAVE, 12)
	check(a.difficulty == 1 and a.high_score() == 12, "el récord viejo pasa a NORMAL")
	check(a.stars(9) == "☆☆☆" and a.stars(10) == "★☆☆" and a.stars(99) == "★★★", "medallas")
	a.start_run()
	a.submit(12)
	check(not a.is_new_best, "empatar no es récord")
	check("RÉCORD 12" in a.summary(12) and not "FALTARON" in a.summary(12), "resumen del empate")
	a.submit(5)
	check(a.last[1] == 5 and a.best[1] == 12, "guarda la última partida sin tocar el récord")
	check("TE FALTARON 7" in a.summary(5) and "BRONCE: FALTAN 5" in a.summary(5), "dice cuánto faltó")
	a.set_difficulty(2)
	check(a.high_score() == 0, "cada dificultad tiene su récord")
	a.submit(31)
	check(a.is_new_best, "récord nuevo")
	a.set_difficulty(9)
	check(a.difficulty == 2, "dificultad dentro de rango")
	var b = Arcade.new("x", [10, 20, 30], SAVE, 999)
	check(b.difficulty == 2 and b.best == [0, 12, 31] and b.last == [-1, 5, 31], "todo se conserva al volver")
	DirAccess.remove_absolute(SAVE)
	finish()
