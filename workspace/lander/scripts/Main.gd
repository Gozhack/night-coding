extends Node2D

# Lander: controla el estado del juego, el nivel y la puntuación.
# El mundo (Terrain, Ship) y el HUD son hermanos: el terreno no se mueve con la nave.

const LandingClassifier = preload("res://scripts/LandingClassifier.gd")
const TerrainGenerator = preload("res://scripts/TerrainGenerator.gd")
const AudioManager = preload("res://scripts/AudioManager.gd")
const Hud = preload("res://scripts/Hud.gd")
const Arcade = preload("res://scripts/Arcade.gd")
const Screens = preload("res://scripts/Screens.gd")
const HELP = "Baja despacio en la plataforma VERDE\nFrena con W o espacio, muévete con A y D\nEn teléfono usa los botones"

# Por dificultad: naves, gravedad, combustible, ancho de plataforma y velocidad máxima.
const TUNING = [
	{"ships": 4, "gravity": 80.0, "fuel": 1.25, "pad": 1.2, "max_speed": 150.0},
	{"ships": 3, "gravity": 110.0, "fuel": 1.0, "pad": 0.85, "max_speed": 125.0},
	{"ships": 2, "gravity": 135.0, "fuel": 1.0, "pad": 0.6, "max_speed": 95.0},
]

enum State { START, PLAYING, LANDED, RESULT }

const SPAWN_Y = 70.0
const MIN_WORLD = Vector2(1152, 648)
const MAX_WORLD = Vector2(1600, 800)
# En vertical el mundo es angosto para que la nave se vea grande, y crece con el nivel.
const TALL_WIDTH = 640.0
const TALL_WIDTH_STEP = 45.0
const TALL_WIDTH_MAX = 960.0
# La gravedad de la dificultad se multiplica por esto: suave al principio, plena después.
const GRAVITY_START = 0.8
const GRAVITY_STEP = 0.04
const GRAVITY_MAX = 1.0
const MIN_FUEL = 60.0  # con menos, los niveles altos no siempre se podían ganar
const RESULT_DELAY = 0.6  # deja ver el choque o el aterrizaje
const SOFT_LANDING_SPEED = 50.0
const SOFT_LANDING_BONUS = 500

var save_path = Arcade.DEFAULT_PATH  # los tests usan otro archivo
var arcade
var ships = 3
var current_seed = 0
var state = State.START
var level = 1
var total_score = 0
var world_size = MIN_WORLD
var platform_points = PackedVector2Array()
var landing_result = -1
var landing_speed = 0.0
var level_points = 0
var landed_on_platform = false
var result_timer = 0.0

var audio_manager: Node
var hud: CanvasLayer
var screens: CanvasLayer

@onready var ship: CharacterBody2D = $Ship
@onready var terrain_collision: CollisionPolygon2D = $Terrain/CollisionPolygon2D
@onready var scenery: Node2D = $Scenery
@onready var camera: Camera2D = $Camera2D

func _ready():
	arcade = Arcade.new("lander", [4000, 10000, 20000], save_path, _legacy_best())
	audio_manager = AudioManager.new()
	add_child(audio_manager)
	hud = Hud.new()
	add_child(hud)
	hud.show_play(false)
	screens = Screens.new()
	screens.setup("LANDER", Color("#38bdf8"), HELP, start_game, arcade)
	add_child(screens)
	get_viewport().size_changed.connect(_fit_camera)
	build_level()

# ---------- Partida y niveles ----------

func start_game():
	level = 1
	total_score = 0
	arcade.start_run()
	ships = tuning().ships
	start_level()

func tuning() -> Dictionary:
	return TUNING[arcade.difficulty]

# Mismo terreno: lo que aprendiste del choque te sirve.
func retry_level():
	start_level(current_seed)

func next_level():
	level += 1
	start_level()

func start_level(terrain_seed: int = -1):
	build_level(terrain_seed)
	state = State.PLAYING
	screens.show_play()
	hud.show_play(true)

func build_level(terrain_seed: int = -1):
	if terrain_seed < 0:
		terrain_seed = randi()
	current_seed = terrain_seed
	landing_result = -1
	world_size = _level_size()

	var data = TerrainGenerator.new().generate_terrain(terrain_seed, world_size, level, tuning().pad)
	var points: PackedVector2Array = data["terrain_points"]
	platform_points = data["platform_points"]

	var solid = points.duplicate()
	solid.append(world_size)
	solid.append(Vector2(0, world_size.y))
	terrain_collision.polygon = solid

	scenery.build(points, platform_points, world_size, terrain_seed, level)

	# ~8% menos combustible por nivel
	ship.gravity = tuning().gravity * min(GRAVITY_MAX, GRAVITY_START + GRAVITY_STEP * (level - 1))
	ship.reset(Vector2(world_size.x / 2.0, SPAWN_Y), max(MIN_FUEL, 100.0 * pow(0.92, level - 1)) * tuning().fuel)
	_fit_camera()

func _level_size() -> Vector2:
	var view = get_viewport_rect().size
	var size = view.clamp(MIN_WORLD, MAX_WORLD)
	if view.y > view.x:
		size.x = min(TALL_WIDTH_MAX, TALL_WIDTH + TALL_WIDTH_STEP * (level - 1))
	return size

func _fit_camera():
	var view = get_viewport_rect().size
	camera.position = world_size / 2.0
	camera.zoom = Vector2.ONE * min(view.x / world_size.x, view.y / world_size.y)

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
	hud.update_values(ship, level, total_score, arcade.high_score(), ships, tuning().max_speed)
	if collision:
		_land(collision)

func _land(collision: KinematicCollision2D):
	# Cuenta como plataforma si el contacto es plano y la nave está sobre ella.
	var on_platform = collision.get_normal().y < -0.9 \
		and ship.position.x >= platform_points[0].x \
		and ship.position.x <= platform_points[1].x \
		and abs(collision.get_position().y - platform_points[0].y) < 3.0
	landed_on_platform = on_platform
	landing_speed = abs(ship.velocity.y)
	landing_result = LandingClassifier.classify_landing(landing_speed, rad_to_deg(ship.rotation), on_platform, tuning().max_speed)

	var success = landing_result == LandingClassifier.LandingResult.SUCCESS
	ship.finish(success)
	audio_manager.set_thrust(false, 0.0)
	if success:
		level_points = int(ship.fuel * 10)
		if landing_speed < SOFT_LANDING_SPEED:
			level_points += SOFT_LANDING_BONUS
		total_score += level_points
		arcade.submit(total_score)  # cada aterrizaje cuenta aunque salgas
		audio_manager.play_success()
	else:
		ships -= 1
		if ships == 0:
			arcade.submit(total_score)
		audio_manager.play_crash()
	hud.update_values(ship, level, total_score, arcade.high_score(), ships, tuning().max_speed)
	result_timer = RESULT_DELAY
	state = State.LANDED

func _show_result_screen():
	state = State.RESULT
	hud.show_play(false)
	if landing_result == LandingClassifier.LandingResult.SUCCESS:
		var body = "Combustible: %d puntos\n" % (int(ship.fuel * 10))
		if landing_speed < SOFT_LANDING_SPEED:
			body += "Aterrizaje suave: +%d\n" % SOFT_LANDING_BONUS
		body += "Total: %d" % total_score
		screens.show_over("¡ATERRIZASTE!", Color("#22ff88"), body, "SIGUIENTE NIVEL", next_level)
	elif ships > 0:
		screens.show_over("CHOQUE", Color("#ff3355"), "%s\n%s" % [
			_crash_reason(), "TE QUEDA 1 NAVE" if ships == 1 else "TE QUEDAN %d NAVES" % ships], "OTRO INTENTO", retry_level)
	else:
		screens.show_over("SIN NAVES", Color("#ff3355"), "%s\nLLEGASTE AL NIVEL %d\n%s" % [
			_crash_reason(), level, arcade.summary(total_score)])

func _crash_reason() -> String:
	if not landed_on_platform:
		return "Tocaste fuera de la plataforma"
	return "Ibas a %d px/s; el máximo es %d" % [int(landing_speed), int(tuning().max_speed)]

# ---------- Controles ----------

func _left_pressed() -> bool:
	return Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left") or hud.is_zone_pressed("left")

func _right_pressed() -> bool:
	return Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right") or hud.is_zone_pressed("right")

func _thrust_pressed() -> bool:
	return Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE) \
		or Input.is_action_pressed("ui_up") or hud.is_zone_pressed("thrust")

func _legacy_best() -> int:
	var file = FileAccess.open("user://lander_best_score", FileAccess.READ)
	return file.get_32() if file else 0
