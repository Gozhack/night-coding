extends Node2D

# Lander: controla el estado del juego, el nivel y la puntuación.
# El mundo (Terrain, Ship) y el HUD son hermanos: el terreno no se mueve con la nave.

const LandingClassifier = preload("res://scripts/LandingClassifier.gd")
const TerrainGenerator = preload("res://scripts/TerrainGenerator.gd")
const AudioManager = preload("res://scripts/AudioManager.gd")
const Hud = preload("res://scripts/Hud.gd")
const ResultScreen = preload("res://scenes/ResultScreen.tscn")

enum State { START, PLAYING, LANDED, RESULT }

const SPAWN_Y = 70.0
const MIN_WORLD = Vector2(1152, 648)
const MAX_WORLD = Vector2(1600, 800)
const RESULT_DELAY = 0.6  # deja ver el choque o el aterrizaje
const SOFT_LANDING_SPEED = 50.0
const SOFT_LANDING_BONUS = 500

var save_path = "user://lander_best_score"  # los tests usan otro archivo
var state = State.START
var level = 1
var total_score = 0
var high_score = 0
var is_new_best = false
var world_size = MIN_WORLD
var platform_points = PackedVector2Array()
var landing_result = -1
var landing_speed = 0.0
var level_points = 0
var result_timer = 0.0

var audio_manager: Node
var hud: CanvasLayer
var result_screen: CanvasLayer = null

@onready var ship: CharacterBody2D = $Ship
@onready var terrain_collision: CollisionPolygon2D = $Terrain/CollisionPolygon2D
@onready var terrain_polygon: Polygon2D = $Terrain/TerrainPolygon
@onready var platform_line: Line2D = $Terrain/PlatformLine
@onready var camera: Camera2D = $Camera2D

func _ready():
	audio_manager = AudioManager.new()
	add_child(audio_manager)
	hud = Hud.new()
	add_child(hud)
	hud.play_requested.connect(start_game)
	hud.menu_requested.connect(go_to_menu)
	get_viewport().size_changed.connect(_fit_camera)
	load_high_score()
	build_level()
	hud.show_start()

# ---------- Partida y niveles ----------

func start_game():
	level = 1
	total_score = 0
	is_new_best = false
	start_level()

func next_level():
	level += 1
	start_level()

func start_level(terrain_seed: int = -1):
	if result_screen:
		result_screen.queue_free()
		result_screen = null
	build_level(terrain_seed)
	state = State.PLAYING
	hud.show_play()

func build_level(terrain_seed: int = -1):
	if terrain_seed < 0:
		terrain_seed = randi()
	landing_result = -1
	world_size = get_viewport_rect().size.clamp(MIN_WORLD, MAX_WORLD)

	var data = TerrainGenerator.new().generate_terrain(terrain_seed, world_size, level)
	var points: PackedVector2Array = data["terrain_points"]
	platform_points = data["platform_points"]
	platform_line.points = platform_points

	var solid = points.duplicate()
	solid.append(world_size)
	solid.append(Vector2(0, world_size.y))
	terrain_collision.polygon = solid

	# El relleno se prolonga fuera del mundo para que no se vea cortado.
	var fill = points.duplicate()
	fill.append(Vector2(world_size.x + 3000, points[-1].y))
	fill.append(world_size + Vector2(3000, 3000))
	fill.append(Vector2(-3000, world_size.y + 3000))
	fill.append(Vector2(-3000, points[0].y))
	terrain_polygon.polygon = fill

	# ~8% menos combustible por nivel
	ship.reset(Vector2(world_size.x / 2.0, SPAWN_Y), max(20.0, 100.0 * pow(0.92, level - 1)))
	_fit_camera()

func _fit_camera():
	var view = get_viewport_rect().size
	camera.position = world_size / 2.0
	camera.zoom = Vector2.ONE * min(view.x / world_size.x, view.y / world_size.y)
	_fit_result_screen()

# ---------- Bucle ----------

func _physics_process(delta):
	match state:
		State.PLAYING:
			var lateral = 0.0
			if _right_pressed():
				lateral += 1.0
			if _left_pressed():
				lateral -= 1.0
			simulate(delta, _thrust_pressed(), lateral)
		State.LANDED:
			result_timer -= delta
			if result_timer <= 0.0:
				_show_result_screen()

# Un paso de juego con controles explícitos (así los tests pueden pilotar la nave).
func simulate(delta: float, thrust: bool, lateral: float):
	var collision = ship.step(delta, thrust, lateral, world_size.x)
	audio_manager.set_thrust(ship.is_thrusting, 1.0 if ship.is_thrusting else 0.0)
	hud.update_values(ship, level, total_score, high_score)
	if collision:
		_land(collision)

func _land(collision: KinematicCollision2D):
	# Cuenta como plataforma si el contacto es plano y la nave está sobre ella.
	var on_platform = collision.get_normal().y < -0.9 \
		and ship.position.x >= platform_points[0].x \
		and ship.position.x <= platform_points[1].x \
		and abs(collision.get_position().y - platform_points[0].y) < 3.0
	landing_speed = abs(ship.velocity.y)
	landing_result = LandingClassifier.classify_landing(landing_speed, rad_to_deg(ship.rotation), on_platform)

	var success = landing_result == LandingClassifier.LandingResult.SUCCESS
	ship.finish(success)
	audio_manager.set_thrust(false, 0.0)
	if success:
		level_points = int(ship.fuel * 10)
		if landing_speed < SOFT_LANDING_SPEED:
			level_points += SOFT_LANDING_BONUS
		total_score += level_points
		if total_score > high_score:
			high_score = total_score
			is_new_best = true
			save_high_score()
		audio_manager.play_success()
	else:
		audio_manager.play_crash()
	hud.update_values(ship, level, total_score, high_score)
	result_timer = RESULT_DELAY
	state = State.LANDED

func _show_result_screen():
	state = State.RESULT
	result_screen = ResultScreen.instantiate()
	add_child(result_screen)
	if landing_result == LandingClassifier.LandingResult.SUCCESS:
		var bonus = SOFT_LANDING_BONUS if landing_speed < SOFT_LANDING_SPEED else 0
		result_screen.setup_success(level, level_points - bonus, bonus, total_score)
	else:
		result_screen.setup_crash(level, total_score, high_score, is_new_best)
	result_screen.restart_requested.connect(start_game)
	result_screen.menu_requested.connect(go_to_menu)
	result_screen.next_level_requested.connect(next_level)
	_fit_result_screen()

func _fit_result_screen():
	if result_screen and hud:
		result_screen.fit(get_viewport_rect().size, hud.ui_scale())

# ---------- Controles ----------

func _left_pressed() -> bool:
	return Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left") or hud.is_zone_pressed("left")

func _right_pressed() -> bool:
	return Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right") or hud.is_zone_pressed("right")

func _thrust_pressed() -> bool:
	return Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE) \
		or Input.is_action_pressed("ui_up") or hud.is_zone_pressed("thrust")

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if state == State.START:
			start_game()
		elif state == State.RESULT:
			if landing_result == LandingClassifier.LandingResult.SUCCESS:
				next_level()
			else:
				start_game()

# ---------- Menú y récord ----------

func go_to_menu():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '../index.html'")
	else:
		get_tree().quit()

func load_high_score():
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		if file:
			high_score = file.get_32()

func save_high_score():
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_32(high_score)
