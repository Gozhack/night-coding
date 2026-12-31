extends Node2D

# Dron que va y viene por una ruta fija y visible. Su posición depende solo del tiempo.

const Art = preload("res://scripts/DroneArt.gd")
const CELL = 64.0
const BLADE_FPS = 14.0

var from_cell: Vector2i
var to_cell: Vector2i
var cells_per_second = 1.6
var phase = 0.0
var time = 0.0
var hit = false  # el que te atrapó se resalta

var art = Art.textures(false)
var beat = 0.0   # reloj del dibujo: sigue corriendo durante el golpe
var look = []    # lo último que se dibujó

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST

func setup(from: Vector2i, to: Vector2i, speed: float, start_phase: float):
	from_cell = from
	to_cell = to
	cells_per_second = speed
	phase = start_phase
	tick(0.0)

func position_at(t: float) -> Vector2:
	var a = Vector2(from_cell) * CELL
	var b = Vector2(to_cell) * CELL
	var length = a.distance_to(b) / CELL
	return a.lerp(b, pingpong(t * cells_per_second + phase, length) / length)

func tick(delta: float):
	time += delta
	position = position_at(time)

# Hacia dónde avanza ahora mismo.
func heading() -> Vector2:
	var length = Vector2(from_cell).distance_to(Vector2(to_cell))
	var going = fposmod(time * cells_per_second + phase, length * 2.0) < length
	return Vector2((to_cell - from_cell).sign()) * (1 if going else -1)

func _process(delta):
	beat += delta
	# Cuadro de las cuchillas, flotación, mirada y destello; solo se redibuja si algo cambia.
	var now = [int(beat * BLADE_FPS) % Art.FRAMES, roundf(sin(beat * 4.0 + phase)), heading(),
		hit, hit and int(beat * 10.0) % 2 == 0]
	if now != look:
		look = now
		queue_redraw()

func _draw():
	if look.is_empty():
		return
	art = Art.textures(hit)
	if hit:  # se ve al instante cuál te atrapó
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 1.25)
		draw_circle(Vector2.ZERO, 34.0, Color("#ff3355", 0.55) if look[4] else Color("#ffe14d", 0.55))
	else:
		_stamp(art.shadow, Vector2(0, 18))
	var lift = Vector2(0, look[1] * Art.PIXEL)
	_stamp(art.blades[look[0]], lift)
	_stamp(art.body, lift)
	_stamp(art.eye, lift + Vector2(0, -1) + look[2] * Vector2(6, 2))
	_stamp(art.brow, lift + Vector2(0, -8))

# Centrado en `at`.
func _stamp(texture: Texture2D, at: Vector2):
	var area = texture.get_size() * Art.PIXEL
	draw_texture_rect(texture, Rect2(at - area / 2.0, area), false)
