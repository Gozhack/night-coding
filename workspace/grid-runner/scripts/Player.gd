extends Node2D

# Jugador: se mueve de casilla en casilla. Deslizar mueve una casilla; mantener el dedo
# (o la tecla) sigue avanzando. Se guarda un giro mientras termina el paso actual.

const CELL = 64.0
const STEP_TIME = 0.125      # segundos por casilla
const HOLD_DELAY = 0.22      # para que un gesto corto mueva solo una casilla
const SWIPE_DISTANCE = 28.0

var board = Vector2i(15, 7)
var cell = Vector2i.ZERO
var from_cell = Vector2i.ZERO
var progress = 1.0           # 1 = quieto en `cell`
var queued = Vector2i.ZERO
var held = Vector2i.ZERO
var held_time = 0.0
var enabled = false
var hit = false

var _finger = -1
var _origin = Vector2.ZERO

func place(at: Vector2i):
	cell = at
	from_cell = at
	progress = 1.0
	hit = false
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

func _draw():
	var color = Color("#ef4444") if hit else Color("#38bdf8")
	draw_circle(Vector2.ZERO, 23.0, color)
	draw_circle(Vector2(-8, -5), 5.0, Color.WHITE)
	draw_circle(Vector2(8, -5), 5.0, Color.WHITE)
	draw_circle(Vector2(-8, -5), 2.2, Color("#0f172a"))
	draw_circle(Vector2(8, -5), 2.2, Color("#0f172a"))
