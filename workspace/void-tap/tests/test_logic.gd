extends "res://tests/TestCase.gd"

const Arcade = preload("res://scripts/Arcade.gd")
const SAVE = "user://test_voidtap.cfg"

var game
var manager
var player

func _initialize() -> void:
	DirAccess.remove_absolute(SAVE)
	await process_frame
	manager = root.get_node("VoidGameManager")
	manager.arcade = Arcade.new("void-tap", [30, 75, 150], SAVE)
	game = load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	await process_frame
	check(game.screens.mode == game.screens.Mode.START, "abre en la pantalla de inicio")

	test_drag()
	test_mouse()
	test_shield()
	test_spawner()
	test_patterns()
	test_art_ready()
	await test_hitboxes()
	await test_near_miss()
	await test_death()
	test_pause()
	DirAccess.remove_absolute(SAVE)
	finish()

func begin() -> void:
	game.start_game()
	game.spawner.stop_spawning()
	manager.survival_time = 0.0

func finger(event: InputEvent, at: Vector2) -> void:
	event.position = at
	root.push_input(event, true)

func test_drag() -> void:
	begin()
	var start = player.target_position
	var down = InputEventScreenTouch.new()
	down.pressed = true
	finger(down, Vector2(50, 50))
	check(player.target_position == start, "tocar lejos no hace saltar la nave")
	var move = InputEventScreenDrag.new()
	move.relative = Vector2(100, -50)
	finger(move, Vector2(150, 0))
	check(player.target_position.is_equal_approx(start + Vector2(120, -60)), "la nave copia el arrastre del dedo")
	var before = player.position
	player.drag(Vector2(-5000, -5000))
	player._physics_process(1.0 / 60.0)
	check(player.position.distance_to(before) <= 40.1, "no salta más de 40 px por cuadro")
	for i in 200:
		player._physics_process(1.0 / 60.0)
	check(player.position.distance_to(Vector2(25, 25)) < 1.0, "no sale de la pantalla")

func test_mouse() -> void:
	begin()
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	finger(click, Vector2(300, 200))
	check(player.target_position == Vector2(300, 200), "un clic lleva la nave a ese punto")
	var move = InputEventMouseMotion.new()
	finger(move, Vector2(500, 300))
	check(player.target_position == Vector2(300, 200), "sin botón, el cursor no la mueve")
	move = InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	finger(move, Vector2(500, 300))
	check(player.target_position == Vector2(500, 300), "con el botón presionado sigue al cursor")
	click = click.duplicate()
	click.pressed = false
	finger(click, Vector2(500, 300))
	click = click.duplicate()
	click.pressed = true
	finger(click, game.screens.pause_button.get_global_rect().get_center())
	check(player.target_position == Vector2(500, 300), "un clic en PAUSA no mueve la nave")
	click = click.duplicate()
	click.pressed = false
	finger(click, Vector2(500, 300))
	game.screens.show_play()

func test_shield() -> void:
	begin()
	check(not player.hit(), "sin escudo, el golpe mata")
	player.give_shield()
	check(player.hit(), "el escudo absorbe un golpe")
	check(not player.hit(), "el escudo solo sirve una vez")
	player.give_shield()
	begin()
	check(not player.has_shield, "una partida nueva empieza sin escudo")

func test_spawner() -> void:
	var spawner = game.spawner
	spawner._on_level_up(1)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 0.9), "nivel 1: ritmo inicial")
	spawner._on_level_up(5)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 0.9 * 0.6561), "nivel 5: más rápido")
	spawner._on_level_up(50)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 0.28), "hay un límite de cantidad")
	manager.difficulty_level = 50
	for i in 30:
		var o = spawner.obstacle_scene.instantiate()
		game.add_child(o)
		check(o.speed <= 1100.1, "hay un límite de velocidad")
		o.free()
	spawner.stop_spawning()

func test_patterns() -> void:
	for difficulty in 3:
		manager.arcade.set_difficulty(difficulty)
		begin()
		for i in 40:
			player.position.x = randf_range(25.0, 1127.0)
			var before = game.get_child_count()
			game.spawner.spawn_wall()
			var gap = game.spawner.gap
			check(gap.y - gap.x >= 160.0 and gap.x >= 0.0 and gap.y <= 1152.0, "el hueco del muro cabe y se ve")
			check(gap.x - player.position.x < 330.0 and player.position.x - gap.y < 330.0, "el hueco está al alcance")
			game.spawner._on_spawn_timer_timeout()
			var extra = game.get_child(game.get_child_count() - 1)
			check(extra.position.x <= gap.x - 45.0 or extra.position.x >= gap.y + 45.0, "nada nuevo tapa el hueco")
			for child in game.get_children().slice(before):
				child.free()
	manager.arcade.set_difficulty(1)

# Con las texturas preparadas en el menú, jugar no crea ninguna.
func test_art_ready() -> void:
	var art = game.ObjectArt
	while art.warm():
		pass
	var ready = art.cache.size()
	for i in 200:
		var o = game.spawner.obstacle_scene.instantiate()
		game.add_child(o)
		for frame in 2:
			art.obstacle(o._kind, o.size, frame)
		o.free()
	check(ready >= 120 and art.cache.size() == ready, "todos los obstáculos tienen su textura lista (%d)" % ready)

# Obstáculo quieto con un hueco visible exacto a la derecha de la nave.
func obstacle(gap: float) -> Node:
	var o = game.spawner.obstacle_scene.instantiate()
	o.position = Vector2(-500, -500)
	game.add_child(o)
	o.speed = 0.0
	o.position = player.position + Vector2(player.radius + o.size.x / 2.0 + gap, 0)
	return o

func test_hitboxes() -> void:
	for c in [[2.0, true], [20.0, true], [-12.0, false]]:
		begin()
		await physics_frame
		var o = obstacle(c[0])
		for i in 5:
			await physics_frame
		check(manager.is_playing == c[1], "hueco visible de %d px: %s" % [c[0], "sigues vivo" if c[1] else "choque"])
		check(o.killer != c[1], "se resalta el obstáculo que te golpeó")

func test_near_miss() -> void:
	for c in [[15.0, 2], [80.0, 0]]:
		begin()
		await physics_frame
		var o = obstacle(c[0])
		o.position.y -= 100.0
		o.speed = 600.0
		for i in 25:
			await physics_frame
		check(manager.bonus_points == c[1], "pasar a %d px da %d puntos, dio %d" % [c[0], c[1], manager.bonus_points])
		check(is_instance_valid(o) and o.position.y < root.get_visible_rect().size.y, "el roce se premia con el obstáculo aún en pantalla")

func test_death() -> void:
	begin()
	manager.game_over()
	check(not paused, "al morir no se pausa: el sonido y el temblor ocurren en el momento")
	check(game.screens.mode == game.screens.Mode.PLAY, "primero se ve el golpe")
	await create_timer(1.2).timeout
	check(game.screens.mode == game.screens.Mode.OVER, "luego sale la pantalla final")
	check(not "NUEVO" in game.screens.body_label.text, "0 puntos no es récord")
	begin()
	manager.add_points(5, Vector2.ZERO)
	manager.game_over()
	check(manager.arcade.is_new_best and manager.arcade.high_score() == 5, "guarda el récord")

func test_pause() -> void:
	begin()
	game.screens.toggle_pause()
	check(paused, "se puede pausar")
	var names = game.screens.buttons.get_children().map(func(b): return b.text)
	check(names == ["CONTINUAR", "REINICIAR", "SALIR"], "la pausa permite continuar, reiniciar y salir")
	game.screens.show_play()
	check(not paused, "continuar reanuda")
