extends "res://tests/TestCase.gd"

# Prueba el código real del juego, no copias de sus fórmulas.

func _initialize() -> void:
	await process_frame  # los autoloads ya están en el árbol
	var player = load("res://scenes/Player.tscn").instantiate()
	root.add_child(player)
	var view = player.get_viewport_rect().size
	player.lerp_weight = 1.0
	player.target_position = Vector2(5000, -500)
	player._physics_process(0.016)
	check(player.global_position.is_equal_approx(Vector2(view.x - player.radius, player.radius)), "el jugador no sale de la pantalla")

	check(not player.hit(), "sin escudo, el golpe mata")
	player.give_shield()
	check(player.hit(), "el escudo absorbe un golpe")
	check(not player.hit(), "el escudo solo sirve una vez")

	var spawner = load("res://scripts/Spawner.gd").new()
	root.add_child(spawner)
	spawner._on_level_up(1)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 1.0), "nivel 1: un obstáculo por segundo")
	spawner._on_level_up(5)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 0.6561), "nivel 5: más rápido")
	spawner._on_level_up(50)
	check(is_equal_approx(spawner.spawn_timer.wait_time, 0.2), "hay un límite de velocidad")
	finish()
