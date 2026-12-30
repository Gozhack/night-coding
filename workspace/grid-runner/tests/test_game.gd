extends "res://tests/TestCase.gd"

const DT = 1.0 / 60.0
const Arcade = preload("res://scripts/Arcade.gd")
const SAVE = "user://test_grid.cfg"
const LANDSCAPE = Vector2i(15, 7)
const PORTRAIT = Vector2i(9, 13)

var game
var manager

func _initialize() -> void:
	DirAccess.remove_absolute(SAVE)
	await process_frame
	manager = root.get_node("GridGameManager")
	manager.arcade = Arcade.new("grid-runner", [25, 75, 160], SAVE)
	game = load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	check(game.screens.mode == game.screens.Mode.START, "abre en la pantalla de inicio")
	test_layout()
	test_controls()
	test_combo()
	test_lives()
	test_pause()
	test_solvable()
	DirAccess.remove_absolute(SAVE)
	finish()

func test_layout() -> void:
	for board in [LANDSCAPE, PORTRAIT]:
		for level in [1, 4, 12]:
			for i in 40:
				game.level = level
				game.build_level(board)
				var tracks = {}
				for d in game.drones:
					var step = (d.to_cell - d.from_cell).sign()
					var c = d.from_cell
					while true:
						tracks[c] = true
						if c == d.to_cell:
							break
						c += step
				var where = " (nivel %d, %s)" % [level, board]
				check(not tracks.has(game.start_cell), "ninguna ruta pasa por donde apareces" + where)
				check(not tracks.has(game.exit_cell), "ninguna ruta pasa por la salida" + where)
				check(game.exit_cell != game.start_cell and not game.exit_cell in game.energy, "salida separada" + where)
				check(game.energy.size() == min(3 + level, 8), "número de celdas" + where)
				check(game.drones.size() >= min(2 + level, 6), "hay drones (%d)" % game.drones.size() + where)

func calm() -> void:  # nivel sin drones
	game.start_game()
	for d in game.drones:
		d.free()
	game.drones.clear()

func ticks(n: int) -> void:
	for i in n:
		game.tick(DT)

func key(code: int, pressed: bool) -> void:
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	root.push_input(e, true)

func finger(at: Vector2, pressed: bool) -> void:
	var e = InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	root.push_input(e, true)

func drag(at: Vector2) -> void:
	var e = InputEventScreenDrag.new()
	e.position = at
	root.push_input(e, true)

func test_controls() -> void:
	calm()
	var start = game.player.cell
	key(KEY_D, true)
	key(KEY_D, false)
	ticks(40)
	check(game.player.cell == start + Vector2i.RIGHT, "una pulsación mueve una casilla")

	calm()
	finger(Vector2(300, 400), true)
	drag(Vector2(340, 400))
	ticks(3)
	check(game.player.cell == start + Vector2i.RIGHT, "el gesto cuenta sin levantar el dedo")
	drag(Vector2(340, 360))
	finger(Vector2(340, 360), false)
	ticks(40)
	check(game.player.cell == start + Vector2i(1, -1), "un segundo gesto rápido no se pierde")

	calm()
	finger(Vector2(300, 400), true)
	drag(Vector2(340, 400))
	ticks(60)
	check(game.player.cell.x >= start.x + 4, "mantener el dedo sigue avanzando")
	finger(Vector2(340, 400), false)
	ticks(200)
	check(game.player.cell.x < game.board.x, "no sale del tablero")

func test_combo() -> void:
	manager.start_game()
	check([manager.collect(), manager.collect(), manager.collect()] == [1, 2, 3], "la racha sube los puntos")
	for i in 4:
		manager.collect()
	check(manager.collect() == 5, "la racha llega a 5")
	manager.tick(10.0)
	check(manager.collect() == 1, "si tardas, la racha termina")

func hit() -> void:
	game.drones[0].time = 0.0
	game.drones[0].tick(0.0)
	game.player.position = game.drones[0].position
	check(game._check_hit(), "tocar un dron es un golpe")
	check(game.drones[0].hit, "se resalta el dron que te atrapó")
	ticks(60)

func test_lives() -> void:
	game.start_game()
	game.energy.pop_back()
	manager.collect()
	var left = game.energy.size()
	hit()
	check(manager.lives == 2 and game.state == game.State.PLAYING, "un golpe cuesta una vida, no la partida")
	check(game.energy.size() == left and game.player.cell == game.start_cell, "vuelves al inicio con tus celdas")
	hit()
	hit()
	check(game.state == game.State.OVER and game.screens.mode == game.screens.Mode.OVER, "sin vidas, termina")
	check(manager.arcade.is_new_best and manager.arcade.high_score() == 1, "guarda el récord")
	game.start_game()
	for i in 3:
		hit()
	check(not manager.arcade.is_new_best, "terminar con 0 no es récord")

func test_pause() -> void:
	game.start_game()
	key(KEY_ESCAPE, true)
	check(paused and game.screens.mode == game.screens.Mode.PAUSED, "Esc pausa")
	var names = game.screens.buttons.get_children().map(func(b): return b.text)
	check(names == ["CONTINUAR", "REINICIAR", "SALIR"], "la pausa permite continuar, reiniciar y salir")
	game.screens.buttons.get_child(0).pressed.emit()
	check(not paused and game.screens.mode == game.screens.Mode.PLAY, "continuar reanuda")

# Un buscador de rutas juega niveles completos sin que lo toquen: siempre hay una salida justa.
func test_solvable() -> void:
	for board in [LANDSCAPE, PORTRAIT]:
		for run in [[0, 5], [1, 1], [1, 5], [1, 10], [2, 1], [2, 10]]:
			manager.arcade.set_difficulty(run[0])
			var level = run[1]
			var wins = 0
			for i in 6:
				game.start_game()
				game.level = level
				game.build_level(board)
				game._play()
				if play_through():
					wins += 1
			print("  %s nivel %d %s: %d de 6 sin un golpe" % [Arcade.DIFFICULTIES[run[0]], level, board, wins])
			check(wins == 6, "%s nivel %d %s siempre tiene solución (%d de 6)" % [Arcade.DIFFICULTIES[run[0]], level, board, wins])

func play_through() -> bool:
	for goal in 12:
		if game.state == game.State.CLEARED:
			return true
		var targets = game.energy.duplicate() if not game.energy.is_empty() else [game.exit_cell]
		var path = search(targets)
		if path.is_empty():
			return false
		for direction in path:
			if direction != Vector2i.ZERO:
				game.player.queued = direction
			ticks(9)  # 8 de paso y 1 de llegada
			if game.state == game.State.HIT:
				return false
	return game.state == game.State.CLEARED

func safe(from: Vector2i, to: Vector2i, t0: float) -> bool:
	for k in range(1, 10):
		var at = Vector2(from).lerp(Vector2(to), min(k / 7.5, 1.0)) * 64.0
		for d in game.drones:
			var gap = (d.position_at(t0 + k * DT) - at).abs()
			if gap.x < 42.0 and gap.y < 42.0:
				return false
	return true

# Llegar no basta: también hay que poder seguir vivo después.
func can_leave(cell: Vector2i, t0: float, steps: int) -> bool:
	if steps == 0:
		return true
	for direction in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var to = cell + direction
		if Rect2i(Vector2i.ZERO, game.board).has_point(to) and safe(cell, to, t0) and can_leave(to, t0 + 9 * DT, steps - 1):
			return true
	return false

func search(targets: Array) -> Array:
	var start = game.player.cell
	var layer = {start: []}
	var now = game.drones[0].time
	for step in 120:
		var next = {}
		for cell in layer:
			for direction in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.ZERO]:
				var to = cell + direction
				if next.has(to) or not Rect2i(Vector2i.ZERO, game.board).has_point(to):
					continue
				if not safe(cell, to, now + step * 9 * DT):
					continue
				next[to] = layer[cell] + [direction]
				if to in targets and can_leave(to, now + (step + 1) * 9 * DT, 6):
					return next[to]
		layer = next
	return []
