extends CharacterBody2D

# Nave de Void-Tap: arrastre relativo (el dedo nunca la tapa), movimiento suave, bordes,
# un escudo que absorbe un golpe, y su dibujo en pixel art con estela y explosión.

const DRAG_GAIN = 1.2      # la nave avanza un poco más que el dedo
const KEY_SPEED = 620.0
const MAX_SPEED = 2400.0   # sin tope, un salto podía atravesar obstáculos
const FOLLOW = 18.0

const Art = preload("res://scripts/PlayerArt.gd")
const PIXEL = 2.0          # unidades por píxel del dibujo
const NOZZLE_Y = 23.0
const BANK_SPEED = 130.0   # desde aquí se inclina
const TRAIL_EVERY = 0.03
const CHUNK = 5            # la explosión parte el dibujo en trozos de 5x5

var enabled: bool = false
var _finger: int = -1

var target_position: Vector2
var screen_size: Vector2
var radius: float = 25.0
var has_shield: bool = false

var motion = Vector2.ZERO  # velocidad real, para la llama y el alabeo
var dead = false
var bits = []              # estela, destellos y pedazos, en coordenadas del mundo
var _time = 0.0
var _trail_wait = 0.0

var body = Art.one(Art.BODY)
var bank_left = Art.banked(false)
var bank_right = Art.banked(true)
var flames = Art.FLAMES.map(Art.one)
var shields = Art.shield()

func _ready():
	screen_size = get_viewport_rect().size
	target_position = position
	add_to_group("player")
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 1
	VoidGameManager.player_died.connect(_explode)
	if has_node("ColorRect"):
		get_node("ColorRect").visible = false

func give_shield():
	has_shield = true

# Returns true if a shield absorbed the hit (player survives), false otherwise.
func hit() -> bool:
	if has_shield:
		has_shield = false
		_break_shield()
		return true
	return false

func reset():
	screen_size = get_viewport_rect().size
	position = Vector2(screen_size.x / 2.0, screen_size.y * 0.8)
	target_position = position
	has_shield = false
	motion = Vector2.ZERO
	dead = false
	bits.clear()
	enabled = true
	_finger = -1

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			drag(event.relative)

# Ratón: la nave va a donde haces clic y sigue al cursor mientras lo mantienes.
# Es "unhandled" para que un clic en PAUSA no mueva la nave.
func _unhandled_input(event):
	if not enabled or not event is InputEventMouse or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var clicked = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var held = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if clicked or held:
		target_position = _inside(event.position)

func drag(relative: Vector2):
	if enabled:
		target_position = _inside(target_position + relative * DRAG_GAIN)

func _inside(at: Vector2) -> Vector2:
	var margin = Vector2(radius, radius)
	return at.clamp(margin, screen_size - margin)

func _keys() -> Vector2:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	direction.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	return direction.limit_length(1.0)

func _physics_process(delta):
	if not enabled:
		return
	screen_size = get_viewport_rect().size
	target_position = _inside(target_position + _keys() * KEY_SPEED * delta)
	var before = position
	var step = (target_position - position) * (1.0 - exp(-FOLLOW * delta))
	position = _inside(position + step.limit_length(MAX_SPEED * delta))
	motion = motion.lerp((position - before) / delta, 0.35)

# ---------- Efectos ----------

func _process(delta):
	_time += delta
	_trail_wait = max(_trail_wait - delta, -0.2)  # tras un tirón no suelta de más
	if not enabled:
		motion = Vector2.ZERO
	while enabled and _trail_wait <= 0.0:
		_trail_wait += TRAIL_EVERY
		var fast = clamp(motion.length() / 600.0, 0.0, 1.0)
		# Los retrasos se reparten hacia atrás, para que la estela no salga a saltos.
		var late = -_trail_wait + TRAIL_EVERY
		var bit = _bit(position + Vector2(randf_range(-7, 7), NOZZLE_Y + 8) + (Vector2(0, 150) - motion) * late, Vector2(0, 150),
			0.3 + 0.3 * fast, 2 + int(fast * 2.5), Art.PALETTE["g" if randf() < 0.6 else "v"])
		bit.tint.a = 0.45 + 0.3 * fast
	for bit in bits:
		bit.life -= delta
		bit.velocity *= exp(-bit.drag * delta)
		bit.position += bit.velocity * delta
		bit.angle += bit.spin * delta
	bits = bits.filter(func(bit): return bit.life > 0.0)
	queue_redraw()

func _bit(at: Vector2, speed: Vector2, life: float, size: int, tint: Color) -> Dictionary:
	var bit = {"position": at, "velocity": speed, "life": life, "total": life, "size": size, "tint": tint,
		"drag": 0.0, "angle": 0.0, "spin": 0.0, "region": Rect2()}
	bits.append(bit)
	return bit

func _break_shield():
	for i in 28:
		var way = Vector2.from_angle(TAU * i / 28.0)
		var bit = _bit(position + way * 34.0, way * randf_range(90, 260), randf_range(0.3, 0.6),
			randi_range(2, 4), Art.PALETTE["l" if i % 3 == 0 else "s"])
		bit.drag = 3.0

func _explode():
	dead = true
	for i in 26:
		var bit = _bit(position, Vector2.from_angle(randf() * TAU) * randf_range(40, 330), randf_range(0.25, 0.6),
			randi_range(2, 5), Art.PALETTE[["g", "w", "v"][i % 3]])
		bit.drag = 4.0
	var size = Vector2i(body.get_size())
	for y in range(0, size.y, CHUNK):
		for x in range(0, size.x, CHUNK):
			var region = Rect2(x, y, CHUNK, min(CHUNK, size.y - y))
			var at = (region.get_center() - body.get_size() / 2.0) * PIXEL
			var bit = _bit(position + at, at.normalized() * randf_range(70, 210), randf_range(0.8, 1.3), CHUNK, Color.WHITE)
			bit.region = region
			bit.drag = 1.5
			bit.spin = randf_range(-8, 8)

# ---------- Dibujo ----------

func _draw():
	for bit in bits:
		var tint = bit.tint
		tint.a *= min(1.0, bit.life / bit.total * 2.0)
		var at = bit.position - position
		if bit.region.has_area():
			var size = bit.region.size * PIXEL
			draw_set_transform(at, bit.angle)
			draw_texture_rect_region(body, Rect2(-size / 2.0, size), bit.region, tint)
			draw_set_transform(Vector2.ZERO)
		else:
			var side = bit.size * PIXEL
			draw_rect(Rect2((at / PIXEL).round() * PIXEL - Vector2.ONE * side / 2.0, Vector2(side, side)), tint)
	if dead:
		return
	var frame = int(_time * 14.0) % 3 + (3 if motion.y < -80.0 else 0)
	_stamp(flames[frame], NOZZLE_Y)
	var texture = body
	if abs(motion.x) > BANK_SPEED:
		texture = bank_right if motion.x > 0.0 else bank_left
	_stamp(texture, -body.get_height() * PIXEL / 2.0)
	if has_shield:
		_stamp(shields[int(_time * 10.0) % shields.size()], -Art.SHIELD_SIZE * PIXEL / 2.0)

# Centrado en x, con el borde superior en `top`.
func _stamp(texture: Texture2D, top: float):
	var size = texture.get_size() * PIXEL
	draw_texture_rect(texture, Rect2(Vector2(-size.x / 2.0, top), size), false)
