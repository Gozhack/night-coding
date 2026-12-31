extends CharacterBody2D

# Nave: física, combustible y dibujo. No sabe nada del nivel ni del HUD: Main le pasa
# los controles y decide qué significa cada contacto.

const THRUST = 250.0
const LATERAL_SPEED = 150.0
const FUEL_BURN_RATE = 20.0  # unidades por segundo
const HALF_SIZE = Vector2(10, 15)

# El dibujo es más grande que la colisión a propósito: perdona roces.
const Art = preload("res://scripts/ShipArt.gd")
const PIXEL = 2.0     # unidades del mundo por píxel del dibujo
const FEET_Y = 10.0   # base de la colisión: ahí apoyan las patas
const NOZZLE_Y = 6.0
const TILT = 0.14     # solo inclina el dibujo; `rotation` decide si el aterrizaje vale
const CHUNK = 4       # la explosión parte el dibujo en trozos de 4x4

enum Look { FLYING, LANDED, CRASHED }

var body = Art.one(Art.BODY)
var flames = Art.many(Art.FLAMES)
var jets = Art.many(Art.JETS)
var flags = Art.many(Art.FLAGS)

var look = Look.FLYING
var look_time = 0.0  # segundos desde el último cambio de `look`
var tilt = 0.0
var bits = []        # polvo, fuego y pedazos

var gravity = 100.0  # según la dificultad
var max_fuel = 100.0
var fuel = 100.0
var is_thrusting = false

func reset(start: Vector2, fuel_capacity: float) -> void:
	position = start
	velocity = Vector2.ZERO
	max_fuel = fuel_capacity
	fuel = fuel_capacity
	is_thrusting = false
	_set_look(Look.FLYING)

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 2  # las patas y el polvo van sobre la plataforma

# Avanza un paso de física. Devuelve el choque, o null. `velocity` sigue siendo la del
# impacto: move_and_collide no la modifica (move_and_slide sí, y ocultaba los choques).
func step(delta: float, thrust: bool, lateral: float, world_width: float) -> KinematicCollision2D:
	is_thrusting = thrust and fuel > 0.0
	velocity.y += gravity * delta
	if is_thrusting:
		velocity.y -= THRUST * delta
		fuel = max(fuel - FUEL_BURN_RATE * delta, 0.0)
	velocity.x = clamp(lateral, -1.0, 1.0) * LATERAL_SPEED

	var collision = move_and_collide(velocity * delta)

	# Los bordes frenan la nave; dar la vuelta podía meterla dentro de un risco.
	position.x = clamp(position.x, HALF_SIZE.x, world_width - HALF_SIZE.x)
	if position.y < HALF_SIZE.y:
		position.y = HALF_SIZE.y
		velocity.y = max(velocity.y, 0.0)
	return collision

func finish(success: bool) -> void:
	is_thrusting = false
	_set_look(Look.LANDED if success else Look.CRASHED)
	if success:
		_burst_dust()
	else:
		_burst_ship()

# ---------- Efectos ----------

func _set_look(value: int) -> void:
	look = value
	look_time = 0.0
	tilt = 0.0
	bits.clear()
	queue_redraw()

func _process(delta):
	look_time += delta
	if look == Look.FLYING:
		tilt = lerp(tilt, velocity.x / LATERAL_SPEED * TILT, 1.0 - exp(-10.0 * delta))
	elif look == Look.CRASHED and look_time > 0.5 and randf() < delta * 9.0:  # humo que queda
		_bit(Vector2(randf_range(-10, 10), 4), Vector2(randf_range(-6, 6), -26), 1.4, 3, Art.PALETTE["d"])
	for bit in bits:
		bit.life -= delta
		bit.velocity.y += bit.gravity * delta
		bit.velocity *= exp(-bit.drag * delta)
		bit.position += bit.velocity * delta
		bit.angle += bit.spin * delta
		if bit.region.has_area() and bit.position.y > FEET_Y and bit.velocity.y > 0.0:  # los pedazos rebotan
			bit.position.y = FEET_Y
			bit.velocity *= Vector2(0.5, -0.35)
			bit.spin *= 0.4
	bits = bits.filter(func(bit): return bit.life > 0.0)
	queue_redraw()

func _bit(at: Vector2, speed: Vector2, life: float, size: int, tint: Color) -> Dictionary:
	var bit = {"position": at, "velocity": speed, "life": life, "total": life, "size": size, "tint": tint,
		"gravity": 0.0, "drag": 0.0, "angle": 0.0, "spin": 0.0, "region": Rect2()}
	bits.append(bit)
	return bit

func _burst_dust() -> void:
	for i in 22:
		var side = 1.0 if i % 2 else -1.0
		var bit = _bit(Vector2(side * randf_range(4, 16), FEET_Y - 2), Vector2(side * randf_range(30, 130), randf_range(-34, -4)),
			randf_range(0.5, 1.1), randi_range(1, 3), Art.PALETTE["w" if i % 3 == 0 else "a"])
		bit.drag = 3.0

func _burst_ship() -> void:
	for i in 34:
		var bit = _bit(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(20, 190), randf_range(0.35, 0.9),
			randi_range(2, 5), Art.PALETTE[["r", "o", "y", "w"][i % 4]])
		bit.drag = 3.5
	var size = Vector2i(body.get_size())
	for y in range(0, size.y, CHUNK):
		for x in range(0, size.x, CHUNK):
			var region = Rect2(x, y, CHUNK, CHUNK)
			var at = _body_origin() + region.get_center() * PIXEL
			var push = (at - Vector2(0, FEET_Y + 6)).normalized() * randf_range(70, 170)
			var bit = _bit(at, push, randf_range(1.2, 2.0), CHUNK, Color.WHITE)
			bit.region = region
			bit.gravity = 170.0
			bit.spin = randf_range(-7, 7)

# ---------- Dibujo ----------

func _body_origin() -> Vector2:
	return Vector2(-body.get_width() * PIXEL / 2.0, FEET_Y - body.get_height() * PIXEL)

func _stamp(texture: Texture2D, at: Vector2, mirror: bool = false) -> void:
	var size = texture.get_size() * PIXEL
	draw_texture_rect(texture, Rect2(at, Vector2(-size.x if mirror else size.x, size.y)), false)

func _draw():
	if look != Look.CRASHED:
		_draw_ship()
	elif look_time < 0.12:
		draw_circle(Vector2.ZERO, 30.0, Color.WHITE)
	for bit in bits:
		var tint = bit.tint
		tint.a = min(1.0, bit.life / bit.total * 2.0)
		if bit.region.has_area():
			draw_set_transform(bit.position, bit.angle)
			draw_texture_rect_region(body, Rect2(-Vector2.ONE * CHUNK, Vector2.ONE * CHUNK * PIXEL), bit.region, tint)
			draw_set_transform(Vector2.ZERO)
		else:
			var side = bit.size * PIXEL
			draw_rect(Rect2((bit.position / PIXEL).round() * PIXEL - Vector2.ONE * side / 2.0, Vector2(side, side)), tint)

func _draw_ship():
	draw_set_transform(Vector2.ZERO, tilt)
	var frame = int(look_time * 16.0)
	if is_thrusting:
		_stamp(flames[frame % flames.size()], Vector2(-5, NOZZLE_Y))
	if look == Look.FLYING and abs(velocity.x) > 1.0:
		var right = velocity.x > 0.0  # el chorro sale del lado contrario
		_stamp(jets[frame % jets.size()], Vector2(-21 if right else 13, -6), right)
	_stamp(body, _body_origin())
	var tip = Vector2(-1, _body_origin().y)
	if look == Look.LANDED:
		var rise = min(1.0, look_time / 0.25)
		_stamp(flags[int(look_time * 5.0) % flags.size()], tip - Vector2(0, 12.0 * rise))
		for x in [-5, -1, 3]:
			draw_rect(Rect2(x, -6, PIXEL, PIXEL), Art.PALETTE["g"])
	elif fmod(look_time, 0.8) < 0.4:
		draw_rect(Rect2(tip - Vector2(1, 1), Vector2(4, 4)), Art.PALETTE["r"])
	draw_set_transform(Vector2.ZERO)
