extends Node2D

# Jugador: se mueve de casilla en casilla. Deslizar mueve una casilla; mantener el dedo
# (o la tecla) sigue avanzando. Se guarda un giro mientras termina el paso actual.

const Art = preload("res://scripts/PlayerArt.gd")

const CELL = 64.0
const STEP_TIME = 0.125      # segundos por casilla
const HOLD_DELAY = 0.22      # para que un gesto corto mueva solo una casilla
const SWIPE_DISTANCE = 28.0
const FEET = 22.0            # altura de las suelas respecto al centro de la casilla
const REST_DELAY = 0.06      # entre dos pasos seguidos no se detiene la carrera

var board = Vector2i(15, 7)
var cell = Vector2i.ZERO
var from_cell = Vector2i.ZERO
var progress = 1.0           # 1 = quieto en `cell`
var queued = Vector2i.ZERO
var held = Vector2i.ZERO
var held_time = 0.0
var enabled = false
var hit = false

var facing = Vector2i.DOWN    # hacia dónde mira
var _clock = 0.0             # solo para animar
var _rest = 1.0              # segundos quieto
var _finger = -1
var _origin = Vector2.ZERO

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST
	Art.warm()

func place(at: Vector2i):
	cell = at
	from_cell = at
	progress = 1.0
	hit = false
	facing = Vector2i.DOWN
	_rest = 1.0
	release()
	queued = Vector2i.ZERO
	_update_position()

func push(direction: Vector2i):
	queued = direction
	held = direction
	held_time = 0.0

func release():
	held = Vector2i.ZERO
	_finger = -1

# Avanza el movimiento. Devuelve true si acaba de llegar a una casilla.
func tick(delta: float) -> bool:
	held_time += delta
	var arrived = false
	if progress < 1.0:
		progress = min(progress + delta / STEP_TIME, 1.0)
		arrived = progress >= 1.0
	if progress >= 1.0 and not arrived:
		var direction = queued
		if direction == Vector2i.ZERO and held_time >= HOLD_DELAY:
			direction = held
		queued = Vector2i.ZERO
		var next = cell + direction
		if direction != Vector2i.ZERO and Rect2i(Vector2i.ZERO, board).has_point(next):
			from_cell = cell
			cell = next
			facing = direction
			progress = delta / STEP_TIME
			AudioManager.play_move()
	_update_position()
	return arrived

func _update_position():
	position = Vector2(from_cell).lerp(Vector2(cell), progress) * CELL
	queue_redraw()

func _input(event):
	if not enabled:
		return
	if event is InputEventKey:
		if event.echo:
			return
		for action in [["ui_up", KEY_W, Vector2i.UP], ["ui_down", KEY_S, Vector2i.DOWN],
				["ui_left", KEY_A, Vector2i.LEFT], ["ui_right", KEY_D, Vector2i.RIGHT]]:
			if event.is_action(action[0]) or event.keycode == action[1]:
				if event.pressed:
					push(action[2])
				elif held == action[2]:
					held = Vector2i.ZERO
	elif event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_press(0, event.position, event.pressed)
		elif event is InputEventMouseMotion:
			_drag(0, event.position)

func _press(index: int, at: Vector2, pressed: bool):
	if pressed and _finger == -1:
		_finger = index
		_origin = at
	elif not pressed and index == _finger:
		release()

func _drag(index: int, at: Vector2):
	if index != _finger:
		return
	var delta = at - _origin
	if delta.length() < SWIPE_DISTANCE:
		return
	_origin = at  # se puede girar sin levantar el dedo
	var direction: Vector2i
	if abs(delta.x) > abs(delta.y):
		direction = Vector2i.RIGHT if delta.x > 0 else Vector2i.LEFT
	else:
		direction = Vector2i.DOWN if delta.y > 0 else Vector2i.UP
	if direction != held:
		push(direction)

# ---------- Dibujo ----------

func _process(delta):
	_clock += delta
	_rest = 0.0 if progress < 1.0 else _rest + delta
	queue_redraw()

func _draw():
	_piece("shadow", Vector2(0, FEET + 5.0))
	if hit:
		var shake = 2.0 if int(_clock * 24.0) % 2 else -2.0
		_figure("hit", "legs_hit", Vector2(shake, 0), false, false)
		return
	var view = "side" if facing.x != 0 else "up" if facing.y < 0 else "down"
	var side = view == "side"
	if progress >= 1.0 and _rest >= REST_DELAY:
		var blink = view != "up" and fmod(_clock, 2.6) < 0.13
		var breath = Art.PIXEL if fmod(_clock, 1.4) > 0.8 else 0.0
		_figure(view + ("_blink" if blink else ""), "legs_side" if side else "legs", Vector2.ZERO, facing.x < 0, facing.x < 0, breath)
		return

	# Carrera: zancada y cruce en cada casilla; el pie cambia de una casilla a la otra.
	var other_foot = (cell.x + cell.y) % 2 != 0
	var stride = progress < 0.55
	var hop = Vector2.ZERO if stride else Vector2(0, -Art.PIXEL)
	var flip = facing.x < 0 if side else other_foot
	var legs = "legs_side_run" if side else "legs_run"
	if not stride:
		legs = "legs_side_pass" if side else "legs"
	var body = view + ("_run" if stride else "")
	if progress < 1.0:
		_trail(body, legs, hop, flip)
	_figure(body, legs, hop, flip, flip)

# Estela: dos siluetas celestes que se apagan detrás.
func _trail(body: String, legs: String, hop: Vector2, flip: bool):
	var back = -Vector2(facing) * sin(progress * PI)
	for ghost in [[22.0, 0.14], [12.0, 0.26]]:
		_figure(body, legs, (back * ghost[0]).snapped(Vector2.ONE * Art.PIXEL) + hop, flip, flip, 0.0, Color(0.3, 0.75, 1.0, ghost[1]))

func _figure(body: String, legs: String, offset: Vector2, flip_body: bool, flip_legs: bool, breath: float = 0.0, tint: Color = Color.WHITE):
	var tall = Art.cache[legs].get_height() * Art.PIXEL
	_piece(legs, Vector2(0, FEET) + offset, flip_legs, tint)
	_piece(body, Vector2(0, FEET - tall + breath) + offset, flip_body, tint)

# `at` es el centro de la orilla de abajo. Un ancho negativo dibuja en espejo.
func _piece(key: String, at: Vector2, flip: bool = false, tint: Color = Color.WHITE):
	var texture = Art.cache[key]
	var size = texture.get_size() * Art.PIXEL
	var corner = at - Vector2(size.x / 2.0, size.y)
	if flip:
		size.x = -size.x
	draw_texture_rect(texture, Rect2(corner, size), false, tint)
