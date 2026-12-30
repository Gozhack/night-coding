extends "res://tests/TestCase.gd"

const SAVE = "user://test_signal.save"
const OLD = "user://test_signal_old.save"

var game

func _initialize() -> void:
	Engine.time_scale = 10.0
	DirAccess.remove_absolute(SAVE)
	var file = FileAccess.open(OLD, FileAccess.WRITE)
	file.store_32(3)
	file.close()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = SAVE
	game.old_save_path = OLD
	root.add_child(game)
	await process_frame
	check(game.arcade.best[1] == 2, "el récord viejo contaba la ronda fallada: 3 pasa a 2")
	check(game.screens.mode == game.screens.Mode.START, "abre en la pantalla de inicio")

	# Fallar en la primera ronda no es récord
	game.arcade.set_difficulty(0)
	game.start_game()
	await until(game.State.INPUT)
	var right = game.sequence[0]
	touch((right + 1) % 4)
	check(game.state == game.State.REVEAL, "un error muestra la respuesta antes de terminar")
	var shown = false
	for i in 400:
		await process_frame
		shown = shown or game.pads[right].is_lit()
		if game.state == game.State.OVER:
			break
	check(shown, "parpadea el color correcto")
	check(game.NAMES[right] in game.screens.body_label.text, "dice cuál era")
	check(not "NUEVO" in game.screens.body_label.text, "fallar la ronda 1 no es récord")

	# Tres rondas bien y luego un error
	game.start_game()
	for r in 3:
		await until(game.State.INPUT)
		for c in game.sequence.duplicate():
			touch(c)
		check(game.state == game.State.SHOWING, "ronda %d completada" % (r + 1))
	await until(game.State.INPUT)
	touch((game.sequence[0] + 1) % 4)
	await until(game.State.OVER)
	check(game.arcade.best[0] == 3 and FileAccess.file_exists(SAVE), "récord de 3 rondas completadas")

	# Reiniciar a mitad de la muestra no mezcla dos partidas
	game.start_game()
	await process_frame
	game.start_game()
	await until(game.State.INPUT)
	await create_timer(3.0).timeout
	check(game.sequence.size() == 1 and game.state == game.State.INPUT, "reiniciar cancela la partida anterior")

	# La dificultad cambia el largo inicial
	for c in [[0, 1], [1, 2], [2, 4]]:
		game.arcade.set_difficulty(c[0])
		game.start_game()
		check(game.sequence.size() == c[1] and game.completed() == 0, "dificultad %d empieza con %d colores" % c)
	game.arcade.set_difficulty(0)

	# Pausa
	game.start_game()
	game.screens.toggle_pause()
	check(paused, "se puede pausar")
	var names = game.screens.buttons.get_children().map(func(b): return b.text)
	check(names == ["CONTINUAR", "REINICIAR", "SALIR"], "la pausa permite continuar, reiniciar y salir")
	await create_timer(3.0).timeout
	check(game.state == game.State.SHOWING, "la secuencia espera durante la pausa")
	game.screens.show_play()
	await until(game.State.INPUT)
	DirAccess.remove_absolute(SAVE)
	DirAccess.remove_absolute(OLD)
	finish()

# Toque real: pasa por el sistema de entrada y cuenta al bajar el dedo.
func touch(index: int) -> void:
	var e = InputEventScreenTouch.new()
	e.position = game.pads[index].get_global_rect().get_center()
	e.pressed = true
	root.push_input(e, true)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e, true)

func until(state: int) -> void:
	for i in 3000:
		if game.state == state:
			return
		await process_frame
	check(false, "no llegó al estado %d" % state)
