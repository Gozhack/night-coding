extends "res://tests/TestCase.gd"

# Prueba el juego real: carga la escena principal y pilota la nave.

const Classifier = preload("res://scripts/LandingClassifier.gd")
const SAVE = "user://test_lander.cfg"
const DT = 1.0 / 60.0

var game

func _initialize() -> void:
	DirAccess.remove_absolute(SAVE)
	game = load("res://scenes/Main.tscn").instantiate()
	check(game.get_script() != null, "Main.tscn carga su script")
	if game.get_script() == null:
		finish()
		return
	game.save_path = SAVE
	root.add_child(game)
	await process_frame
	check(game.state == game.State.START, "abre en la pantalla de inicio")
	check(game.screens.mode == game.screens.Mode.START, "se ve la pantalla de inicio")
	game.set_physics_process(false)  # desde aquí el test lleva el tiempo

	await test_terrain_stays_put()
	await test_free_fall_crashes()
	await test_pad_speed_limit()
	await test_every_level_is_winnable([1, 6, 12])
	await test_portrait()
	await test_touch()
	await test_result_flow()
	DirAccess.remove_absolute(SAVE)
	finish()

func begin(level: int, terrain_seed: int) -> void:
	game.start_game()
	game.level = level
	game.start_level(terrain_seed)
	await physics_frame  # el servidor de física recibe el terreno nuevo
	await physics_frame

func test_terrain_stays_put() -> void:
	await begin(1, 1)
	var before = game.get_node("Terrain").global_position
	var start = game.ship.global_position
	for i in 30:
		game.simulate(DT, false, 1.0)
	check(game.get_node("Terrain").global_position == before, "el terreno no se mueve con la nave")
	check(game.ship.global_position.x > start.x and game.ship.global_position.y > start.y, "la nave cae y se desplaza")

func test_free_fall_crashes() -> void:
	for s in 10:
		await begin(1, s)
		for i in 1200:
			if game.state != game.State.PLAYING:
				break
			game.simulate(DT, false, 0.0)
		check(game.landing_result == Classifier.LandingResult.CRASH, "caer sin frenar es choque (semilla %d)" % s)

func test_pad_speed_limit() -> void:
	for c in [[40.0, Classifier.LandingResult.SUCCESS], [115.0, Classifier.LandingResult.SUCCESS],
			[140.0, Classifier.LandingResult.CRASH], [468.0, Classifier.LandingResult.CRASH]]:
		await begin(1, 3)
		var pad = game.platform_points
		game.ship.position = Vector2((pad[0].x + pad[1].x) / 2.0, pad[0].y - 14.0)
		game.ship.velocity = Vector2(0, c[0])
		for i in 20:
			if game.state != game.State.PLAYING:
				break
			game.simulate(DT, false, 0.0)
		check(game.landing_result == c[1], "impacto a %d px/s en la plataforma" % c[0])
		check(game.landing_speed >= c[0], "la velocidad se mide en el impacto, no después")

# Piloto simple: va a la altura de crucero, se coloca sobre la plataforma y baja frenando.
func test_portrait() -> void:
	var before = root.size
	root.size = Vector2i(390, 844)
	await process_frame
	await begin(1, 1)
	var first_width = game.world_size.x
	var first_gravity = game.ship.gravity
	check(first_width == 640.0, "en vertical el nivel 1 es angosto, dio %d" % first_width)
	await begin(5, 1)
	check(game.world_size.x > first_width and game.ship.gravity > first_gravity, "los niveles crecen y pesan más")
	await begin(30, 1)
	check(game.world_size.x == 960.0, "el ancho tiene tope")
	await test_every_level_is_winnable([1, 8, 12])
	root.size = before
	await process_frame
	await begin(1, 1)
	check(game.world_size.x >= 1152.0, "en horizontal no cambia el ancho")

func test_every_level_is_winnable(levels: Array) -> void:
	for difficulty in 3:
		game.arcade.set_difficulty(difficulty)
		for level in levels:
			var wins = 0
			for s in 12:
				await begin(level, s)
				fly()
				if game.landing_result == Classifier.LandingResult.SUCCESS:
					wins += 1
			var where = "%s nivel %d" % [game.arcade.DIFFICULTIES[difficulty], level]
			print("  %s: el piloto gana %d de 12" % [where, wins])
			check(wins == 12, "%s siempre se puede ganar (%d de 12)" % [where, wins])
	game.arcade.set_difficulty(1)

func fly() -> void:
	var ship = game.ship
	var pad = game.platform_points
	var brake = ship.THRUST - ship.gravity - 20.0
	for i in 3600:
		if game.state != game.State.PLAYING:
			return
		var dx = (pad[0].x + pad[1].x) / 2.0 - ship.position.x
		var height = pad[0].y - ship.position.y - 10.0
		var limit = sqrt(2.0 * brake * max(height, 0.0)) * 0.9 + 25.0
		if abs(dx) > 6.0:
			var cruise = game.world_size.y * 0.35 - 40.0 - ship.position.y
			limit = min(limit, sqrt(2.0 * brake * max(cruise, 0.0)))
		game.simulate(DT, ship.velocity.y > limit, clamp(dx / 5.0, -1.0, 1.0))

func touch(index: int, position: Vector2, pressed: bool) -> void:
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)

func test_touch() -> void:
	await begin(1, 1)
	var zones = game.hud.zones
	touch(0, zones["left"].get_center(), true)
	touch(1, zones["thrust"].get_center(), true)
	check(game._left_pressed() and game._thrust_pressed(), "dos dedos: izquierda y empuje a la vez")
	check(not game._right_pressed(), "derecha no está pulsada")
	touch(0, zones["left"].get_center(), false)
	check(not game._left_pressed() and game._thrust_pressed(), "soltar un dedo no suelta el otro")
	await begin(1, 1)
	check(not game._thrust_pressed(), "un nivel nuevo empieza sin toques pendientes")

func test_result_flow() -> void:
	await begin(1, 3)
	game.arcade.best = [0, 0, 0]
	var pad = game.platform_points
	game.ship.position = Vector2((pad[0].x + pad[1].x) / 2.0, pad[0].y - 12.0)
	for i in 60:
		if game.state != game.State.PLAYING:
			break
		game.simulate(DT, false, 0.0)
	check(game.total_score == 1500, "combustible lleno y bonus suman 1500, dio %d" % game.total_score)
	check(game.arcade.high_score() == 1500 and FileAccess.file_exists(SAVE), "guarda el récord")
	game._show_result_screen()
	check(game.screens.buttons.get_child(0).text == "SIGUIENTE NIVEL", "al ganar se ofrece el siguiente nivel")
	game.screens.buttons.get_child(0).pressed.emit()
	check(game.level == 2 and game.state == game.State.PLAYING, "pasa al nivel 2")
	check(game.total_score == 1500, "conserva la puntuación")

	# Un choque cuesta una nave y repite el mismo terreno
	var terrain = game.current_seed
	game.landing_result = Classifier.LandingResult.CRASH
	game.ships = 2
	game._show_result_screen()
	check(game.screens.buttons.get_child(0).text == "OTRO INTENTO", "con naves, otro intento")
	check(not game.screens.selector.visible, "a media partida no se cambia la dificultad")
	game.screens.buttons.get_child(0).pressed.emit()
	check(game.level == 2 and game.current_seed == terrain and game.total_score == 1500, "mismo nivel, terreno y puntos")

	game.landing_result = Classifier.LandingResult.CRASH
	game.ships = 0
	game._show_result_screen()
	check(game.screens.selector.visible, "al terminar se puede cambiar la dificultad")
	check(game.screens.buttons.get_child(0).text == "REINTENTAR", "al chocar no hay siguiente nivel")
	check("NUEVO RÉCORD" in game.screens.body_label.text, "anuncia el récord nuevo")
	game.screens.buttons.get_child(0).pressed.emit()
	check(game.level == 1 and game.total_score == 0, "reiniciar vuelve al nivel 1 con 0 puntos")
	game.ships = 0
	game.landing_result = Classifier.LandingResult.CRASH
	game._show_result_screen()
	check(not "NUEVO RÉCORD" in game.screens.body_label.text, "sin récord nuevo no lo anuncia")

	game.start_game()
	game.screens.toggle_pause()
	check(paused, "se puede pausar")
	var names = game.screens.buttons.get_children().map(func(b): return b.text)
	check(names == ["CONTINUAR", "REINICIAR", "SALIR"], "la pausa permite continuar, reiniciar y salir")
	game.screens.show_play()
	check(not paused, "continuar reanuda")
