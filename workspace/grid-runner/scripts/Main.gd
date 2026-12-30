extends Node2D

# Grid-Runner: recoge todas las celdas de energía, se abre la salida y pasas de nivel.
# Los drones patrullan rutas visibles. Un golpe cuesta una vida, no la partida.

const Screens = preload("res://scripts/Screens.gd")
const Player = preload("res://scripts/Player.gd")
const Drone = preload("res://scripts/Drone.gd")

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
var clock = 0.0

var player: Node2D
var screens: CanvasLayer
@onready var camera: Camera2D = $Camera2D

func _ready():
	player = Player.new()
	player.z_index = 2
	add_child(player)
	screens = Screens.new()
	screens.setup("GRID RUNNER", Color("#38bdf8"), HELP, start_game, GridGameManager.arcade)
	add_child(screens)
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
	_fit_camera()
	queue_redraw()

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
	clock += delta
	queue_redraw()
	match state:
		State.PLAYING:
			GridGameManager.tick(delta)
			_update_message()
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
			_burst(player.position, Color("#ef4444"), 30)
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
		_burst(player.position, Color("#facc15"), 16)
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
		_burst(player.position, Color("#22ff88"), 36)
		screens.message_label.text = "¡NIVEL %d SUPERADO!" % level
		screens.message_label.modulate = Color("#22ff88")

func _update_hud():
	screens.hud_label.text = "NIVEL %d  %s  PUNTOS %d" % [
		level, "♥".repeat(GridGameManager.lives), GridGameManager.score]
	_update_message()

func _update_message():
	if energy.is_empty():
		screens.message_label.text = "¡Salida abierta! Ve al cuadro VERDE"
		screens.message_label.modulate = Color("#22ff88")
	else:
		screens.message_label.text = "CELDAS %d/%d" % [energy_total - energy.size(), energy_total]
		if GridGameManager.combo > 1:
			var bar = "=".repeat(ceili(6.0 * GridGameManager.combo_left / GridGameManager.tuning().combo_time))
			screens.message_label.text += "   RACHA ×%d %s" % [GridGameManager.combo, bar]
		elif level == 1:
			screens.message_label.text = "RECOGE LAS CELDAS AMARILLAS"
		screens.message_label.modulate = Color("#facc15")

# ---------- Dibujo ----------

func _fit_camera():
	var view = get_viewport_rect().size
	var area = Vector2(board) * CELL + Vector2(24, 24)
	var zoom = min((view.x - 24.0) / area.x, (view.y - TOP_BAR - 16.0) / area.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = Vector2(board - Vector2i.ONE) * CELL / 2.0 - Vector2(0, (TOP_BAR - 16.0) / 2.0 / zoom)

func _cell_rect(c: Vector2i, size: float) -> Rect2:
	return Rect2(Vector2(c) * CELL - Vector2.ONE * size / 2.0, Vector2.ONE * size)

func _draw():
	var field = Rect2(-Vector2.ONE * CELL / 2.0, Vector2(board) * CELL)
	draw_rect(field, Color("#0f172a"))
	for x in range(1, board.x):
		var px = field.position.x + x * CELL
		draw_line(Vector2(px, field.position.y), Vector2(px, field.end.y), Color("#26334a"), 1.5)
	for y in range(1, board.y):
		var py = field.position.y + y * CELL
		draw_line(Vector2(field.position.x, py), Vector2(field.end.x, py), Color("#26334a"), 1.5)
	draw_rect(field.grow(4), Color("#64748b"), false, 8.0)

	draw_rect(_cell_rect(start_cell, 56), Color("#38bdf8", 0.15))
	for drone in drones:
		draw_line(Vector2(drone.from_cell) * CELL, Vector2(drone.to_cell) * CELL, Color("#ef4444", 0.35), 6.0)
		draw_circle(Vector2(drone.from_cell) * CELL, 7.0, Color("#ef4444", 0.5))
		draw_circle(Vector2(drone.to_cell) * CELL, 7.0, Color("#ef4444", 0.5))

	var open = energy.is_empty()
	if open:
		draw_rect(_cell_rect(exit_cell, 54 + sin(clock * 6.0) * 5.0), Color("#22ff88"))
		draw_rect(_cell_rect(exit_cell, 30), Color("#064e3b"))
	else:
		draw_rect(_cell_rect(exit_cell, 52), Color("#22ff88", 0.4), false, 4.0)
		var c = Vector2(exit_cell) * CELL  # cerrada: tachada
		draw_line(c - Vector2(16, 16), c + Vector2(16, 16), Color("#22ff88", 0.4), 4.0)
		draw_line(c - Vector2(16, -16), c + Vector2(16, -16), Color("#22ff88", 0.4), 4.0)

	for e in energy:
		var c = Vector2(e) * CELL
		var r = 15.0 + sin(clock * 5.0) * 2.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), Color("#facc15"))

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
	label.modulate = Color("#facc15")
	label.z_index = 4
	label.position = pos + Vector2(-18, -50)
	add_child(label)
	var tween = create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 0.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)
