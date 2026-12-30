extends Node2D

# Spawner for Void-Tap: drops obstacles (faster with difficulty) and collectible orbs.

@export var obstacle_scene: PackedScene
@export var orb_scene: PackedScene
@export var base_spawn_rate: float = 1.0

var spawn_timer: Timer
var orb_timer: Timer

const WALL_GAPS = [250.0, 205.0, 165.0]  # hueco del muro por dificultad (la nave mide 50)
const MIN_INTERVAL = [0.4, 0.28, 0.22]
const CALM = 1.0            # respiro antes de cada patrón
const PATTERN_EVERY = 9.0
var pattern_timer: Timer
var gap = Vector2.ZERO      # hueco del muro en pantalla (desde, hasta); lo demás no lo tapa
var _wall: Node = null

func _ready():
	spawn_timer = Timer.new()
	add_child(spawn_timer)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)

	orb_timer = Timer.new()
	add_child(orb_timer)
	orb_timer.timeout.connect(_on_orb_timer_timeout)

	pattern_timer = Timer.new()
	pattern_timer.one_shot = true
	add_child(pattern_timer)
	pattern_timer.timeout.connect(_on_pattern)

	if VoidGameManager:
		VoidGameManager.level_up.connect(_on_level_up)

func _on_level_up(level):
	# Faster spawning as the level rises (Level 1: 1.0s, Level 5: ~0.66s).
	# En pantallas angostas caen menos por segundo: hay menos espacio para esquivar.
	var width = get_viewport().get_visible_rect().size.x
	var narrow = clamp(1152.0 / width, 1.0, 1.4)
	spawn_timer.wait_time = max(MIN_INTERVAL[VoidGameManager.arcade.difficulty], base_spawn_rate * VoidGameManager.tuning().interval * pow(0.9, level - 1)) * narrow
	if not spawn_timer.is_stopped():  # detenido = hay un patrón en curso
		spawn_timer.start()

func start_spawning():
	_on_level_up(VoidGameManager.difficulty_level)
	spawn_timer.start()
	orb_timer.wait_time = randf_range(2.2, 3.4)
	orb_timer.start()
	_wall = null
	pattern_timer.start(VoidGameManager.tuning().patterns)

func stop_spawning():
	spawn_timer.stop()
	orb_timer.stop()
	pattern_timer.stop()

func _on_spawn_timer_timeout():
	if not obstacle_scene or (VoidGameManager and not VoidGameManager.is_playing):
		return
	var obstacle = obstacle_scene.instantiate()
	var vw = get_viewport().get_visible_rect().size.x
	var x = randf_range(30.0, vw - 30.0)
	# 1 de cada 4 cae sobre el jugador: quedarse en una esquina ya no es un refugio.
	var player = get_tree().get_first_node_in_group("player")
	if player and randf() < 0.25:
		x = player.position.x
	if is_instance_valid(_wall):  # hay un muro bajando: no tapar su hueco
		while x > gap.x - 45.0 and x < gap.y + 45.0:
			x = randf_range(30.0, vw - 30.0)
	obstacle.position = Vector2(x, -50.0)
	get_parent().add_child(obstacle)

func _on_orb_timer_timeout():
	if not orb_scene or (VoidGameManager and not VoidGameManager.is_playing):
		return
	var orb = orb_scene.instantiate()
	orb.is_shield = randf() < VoidGameManager.tuning().shield
	var vw = get_viewport().get_visible_rect().size.x
	orb.position = Vector2(randf_range(60.0, vw - 60.0), -40.0)
	get_parent().add_child(orb)
	orb_timer.wait_time = randf_range(2.2, 3.6)

# Respiro, patrón, respiro: el ritmo se aprende y el hueco siempre está al alcance.
func _on_pattern():
	if not VoidGameManager.is_playing:
		return
	spawn_timer.stop()
	pattern_timer.start(PATTERN_EVERY)
	await get_tree().create_timer(CALM, false).timeout
	if not VoidGameManager.is_playing or not spawn_timer.is_stopped():
		return
	if randf() < 0.65:
		spawn_wall()
	else:
		spawn_stairs()
	await get_tree().create_timer(CALM, false).timeout
	if VoidGameManager.is_playing and spawn_timer.is_stopped():
		spawn_timer.start()

func spawn_wall():
	var vw = get_viewport().get_visible_rect().size.x
	var width = WALL_GAPS[VoidGameManager.arcade.difficulty]
	var player = get_tree().get_first_node_in_group("player")
	var center = player.position.x + randf_range(-320.0, 320.0)
	center = clamp(center, width / 2.0 + 20.0, vw - width / 2.0 - 20.0)
	gap = Vector2(center - width / 2.0, center + width / 2.0)
	_wall = _piece(gap.x / 2.0, gap.x, -40.0)
	_piece((gap.y + vw) / 2.0, vw - gap.y, -40.0)

func spawn_stairs():
	var vw = get_viewport().get_visible_rect().size.x
	var steps = 5
	var leftward = randf() < 0.5
	for i in steps:
		var x = vw * (i + 0.5) / steps
		_piece(vw - x if leftward else x, vw / steps * 0.75, -40.0 - i * 95.0)

func _piece(x: float, width: float, y: float) -> Node:
	var piece = obstacle_scene.instantiate()
	piece.fixed_width = width
	piece.position = Vector2(x, y)
	get_parent().add_child(piece)
	return piece
