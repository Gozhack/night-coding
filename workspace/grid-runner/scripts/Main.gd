extends Node2D

# Grid-Runner: recoge todas las celdas de energía, se abre la salida y pasas de nivel.
# Los drones patrullan rutas visibles. Un golpe cuesta una vida, no la partida.

const Screens = preload("res://scripts/Screens.gd")
const Player = preload("res://scripts/Player.gd")
const Drone = preload("res://scripts/Drone.gd")
const Board = preload("res://scripts/Board.gd")
const Items = preload("res://scripts/Items.gd")
const Hud = preload("res://scripts/Hud.gd")

enum State { IDLE, PLAYING, HIT, CLEARED, OVER }

const CELL = 64.0
const BOARD_LANDSCAPE = Vector2i(15, 7)
const BOARD_PORTRAIT = Vector2i(9, 13)
const HIT_DISTANCE = 38.0  # un poco menos de lo que se ve, a favor del jugador
const TOP_BAR = 108.0
const HELP = "Junta las celdas AMARILLAS\ny ve a la salida VERDE\nEsquiva los drones ROJOS\nDesliza o usa flechas. Rápido = racha ×5"

var state = State.IDLE
var level = 1
var board = BOARD_LANDSCAPE
var start_cell = Vector2i.ZERO
var exit_cell = Vector2i.ZERO
var energy: Array[Vector2i] = []
var energy_total = 0
var drones: Array = []
var timer = 0.0

var board_view: Node2D
var items: Node2D
var player: Node2D
var hud: CanvasLayer
var screens: CanvasLayer
@onready var camera: Camera2D = $Camera2D

func _ready():
	board_view = Board.new()
	add_child(board_view)
	items = Items.new()
	add_child(items)
	player = Player.new()
	player.z_index = 2
	add_child(player)
	screens = Screens.new()
	screens.setup("GRID RUNNER", Color("#38bdf8"), HELP, start_game, GridGameManager.arcade)
	add_child(screens)
	hud = Hud.new()
	add_child(hud)
	hud.visible = screens.hud_label.visible
	screens.hud_label.visibility_changed.connect(func(): hud.visible = screens.hud_label.visible)
	get_viewport().size_changed.connect(_fit_camera)
	start_cell = _board_for_view() / 2
	build_level()

# ---------- Partida ----------

func start_game():
	GridGameManager.start_game()
	level = 1
	start_cell = _board_for_view() / 2
	build_level()
	_play()

func _next_level():
	level += 1
	start_cell = exit_cell  # sigues desde donde saliste
	build_level()
	_play()

func _play():
	state = State.PLAYING
	player.enabled = true
	screens.show_play()
	_update_hud()

func _board_for_view() -> Vector2i:
	var view = get_viewport_rect().size
	return BOARD_PORTRAIT if view.y > view.x else BOARD_LANDSCAPE

func build_level(forced_board: Vector2i = Vector2i.ZERO):
	var wanted = forced_board if forced_board != Vector2i.ZERO else _board_for_view()
	if wanted != board:
		board = wanted
		start_cell = board / 2
	for drone in drones:
		drone.queue_free()
	drones.clear()
	energy.clear()
	player.board = board
	player.place(start_cell)

	# Rutas: nunca a menos de 2 casillas de donde apareces, y sin compartir casillas.
	var busy = {}
	for i in clampi(level + GridGameManager.tuning().drones, 1, 10):
		_add_drone(busy)

	# Salida lejos y fuera de las rutas; celdas en cualquier lugar libre.
	var free: Array[Vector2i] = []
	for x in board.x:
		for y in board.y:
			var c = Vector2i(x, y)
			if c != start_cell:
				free.append(c)
	free.shuffle()
	var exits = free.filter(func(c): return not busy.has(c))
	exits.sort_custom(func(a, b): return _steps(a, start_cell) > _steps(b, start_cell))
	exit_cell = exits[randi() % max(1, exits.size() / 5)]
	energy_total = min(3 + level, 8)
	for c in free:
		if energy.size() == energy_total:
			break
		if c != exit_cell and energy.all(func(e): return _steps(e, c) >= 2):
			energy.append(c)
	energy_total = energy.size()
	items.build(energy, exit_cell)
	board_view.build(board, start_cell, level, drones.map(func(d): return [d.from_cell, d.to_cell]))
	_fit_camera()

func _add_drone(busy: Dictionary):
	for attempt in 60:
		var from = Vector2i(randi() % board.x, randi() % board.y)
		var direction = Vector2i.RIGHT if randf() < 0.5 else Vector2i.DOWN
		var length = randi_range(3, 5)
		var to = from + direction * length
		if not Rect2i(Vector2i.ZERO, board).has_point(to):
			continue
		var path = []
		for i in length + 1:
			path.append(from + direction * i)
		if path.any(func(c): return busy.has(c) or _steps(c, start_cell) < 3):
			continue
		for c in path:
			busy[c] = true
		var drone = Drone.new()
		drone.z_index = 1
		add_child(drone)
		drone.setup(from, to, min(1.6 + level * 0.12, 2.8) * GridGameManager.tuning().speed, randf() * length * 2.0)
		drones.append(drone)
		return

func _steps(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

# ---------- Bucle ----------

func _physics_process(delta):
	tick(delta)

func tick(delta: float):
	match state:
		State.PLAYING:
			GridGameManager.tick(delta)
			_update_hud()
			var arrived = player.tick(delta)
			for drone in drones:
				drone.tick(delta)
			if _check_hit():
				return
			if arrived:
				_arrive()
		State.HIT:
			timer -= delta
			if timer <= 0.0:
				_after_hit()
		State.CLEARED:
			timer -= delta
			if timer <= 0.0:
				_next_level()

func _check_hit() -> bool:
	for drone in drones:
		var gap = (drone.position - player.position).abs()
		if gap.x < HIT_DISTANCE and gap.y < HIT_DISTANCE:
			drone.hit = true
			drone.queue_redraw()
			player.hit = true
			player.enabled = false
			player.queue_redraw()
			_burst(player.position, Color("#ff3355"), 30)
			AudioManager.play_death()
			state = State.HIT
			timer = 0.8
			return true
	return false

func _after_hit():
	if GridGameManager.lose_life():
		state = State.OVER
		screens.show_over("SIN VIDAS", Color("#ff3355"), "LLEGASTE AL NIVEL %d\n%s" % [
			level, GridGameManager.arcade.summary(GridGameManager.score)])
		return
	for drone in drones:
		drone.hit = false
	player.place(start_cell)  # las celdas recogidas no se pierden
	_play()

func _arrive():
	if player.cell in energy:
		energy.erase(player.cell)
		_popup("+%d" % GridGameManager.collect(), player.position)
		_burst(player.position, Color("#ffe14d"), 16)
		if energy.is_empty():
			AudioManager.play_open()
		else:
			AudioManager.play_goal()
		_update_hud()
	if energy.is_empty() and player.cell == exit_cell:
		state = State.CLEARED
		timer = 0.7
		player.enabled = false
		AudioManager.play_level()
		_burst(player.position, Color("#3dff8b"), 36)
		_update_hud()

func _update_hud():
	var manager = GridGameManager
	var text = ""  # sin mensaje, el marcador muestra las celdas y la racha
	var color = Color("#ffe14d")
	if state == State.CLEARED:
		text = "¡NIVEL %d SUPERADO!" % level
		color = Color("#3dff8b")
	elif energy.is_empty():
		text = "¡SALIDA ABIERTA!"
		color = Color("#3dff8b")
	elif level == 1 and manager.combo < 2:
		text = "RECOGE LAS CELDAS AMARILLAS"
	hud.update_values({
		"level": level, "lives": manager.lives, "max_lives": manager.tuning().lives,
		"score": manager.score, "best": manager.arcade.high_score(),
		"energy": energy_total - energy.size(), "energy_total": energy_total,
		"combo": manager.combo, "combo_left": manager.combo_left / manager.tuning().combo_time,
	}, text, color)

# ---------- Dibujo ----------

func _fit_camera():
	var view = get_viewport_rect().size
	var area = Vector2(board) * CELL + Vector2(24, 24)
	var zoom = min((view.x - 24.0) / area.x, (view.y - TOP_BAR - 16.0) / area.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = Vector2(board - Vector2i.ONE) * CELL / 2.0 - Vector2(0, (TOP_BAR - 16.0) / 2.0 / zoom)

func _burst(pos: Vector2, color: Color, amount: int):
	var p = CPUParticles2D.new()
	p.position = pos
	p.z_index = 3
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 200.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = color
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true

func _popup(text: String, pos: Vector2):
	var label = Label.new()
	label.text = text
	label.add_theme_font_override("font", Screens.FONT)
	label.add_theme_font_size_override("font_size", 30)
	label.modulate = Color("#ffe14d")
	label.z_index = 4
	label.position = pos + Vector2(-18, -50)
	add_child(label)
	var tween = create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 0.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)
