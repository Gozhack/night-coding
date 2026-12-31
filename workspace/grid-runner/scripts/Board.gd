extends Node2D

# Tablero: fondo, piso, borde, casilla de inicio y rieles de los drones.
# Las texturas se crean al inicio y todo se dibuja una sola vez por nivel.

const PixelArt = preload("res://scripts/PixelArt.gd")
const Art = preload("res://scripts/BoardArt.gd")

const CELL = 64.0
const PIXEL = 2.0
const REACH = 4096.0      # el fondo cubre pantallas anchas y teléfonos altos
const SIZES = [Vector2i(15, 7), Vector2i(9, 13)]
const PLAIN = 0.62        # proporción de placas lisas
const DANGER = Color("#ff3355", 0.09)

# Una por nivel, en rueda. Sin rojo, amarillo ni verde: esos colores son del juego.
const PALETTES = [
	{"back": Color("#060a18"), "trace": Color("#16233f"), "floor": Color("#364b78"), "wall": Color("#8aa0d0")},
	{"back": Color("#0b0718"), "trace": Color("#281a45"), "floor": Color("#503f78"), "wall": Color("#a893d4")},
	{"back": Color("#040d14"), "trace": Color("#103040"), "floor": Color("#2c596f"), "wall": Color("#7fb0c8")},
	{"back": Color("#08081c"), "trace": Color("#20204e"), "floor": Color("#404484"), "wall": Color("#9298de")},
	{"back": Color("#090b10"), "trace": Color("#202833"), "floor": Color("#48546a"), "wall": Color("#a3b0c6")},
]

var size = Vector2i(15, 7)
var start_cell = Vector2i.ZERO
var level = 1
var routes: Array = []    # [desde, hasta] de cada dron

var rng = RandomNumberGenerator.new()  # propio: no altera randi()
var tiles = []
var walls = {}
var plates = PackedInt32Array()
var backdrop: Texture2D
var pad: Texture2D
var rail: Texture2D
var stop: Texture2D

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST
	texture_repeat = TEXTURE_REPEAT_ENABLED
	rng.seed = 5
	tiles = Art.floor_tiles()
	backdrop = Art.backdrop(rng)
	pad = Art.pad()
	rail = PixelArt.texture(Art.RAIL, Art.DANGER)
	stop = PixelArt.texture(Art.STOP, Art.DANGER)
	for each in SIZES:
		walls[each] = Art.wall(each)

func build(new_size: Vector2i, start: Vector2i, new_level: int, new_routes: Array):
	size = new_size
	start_cell = start
	level = new_level
	routes = new_routes
	if not walls.has(size):
		walls[size] = Art.wall(size)
	rng.seed = level  # el mismo piso si repites el nivel
	plates.resize(size.x * size.y)
	for i in plates.size():
		plates[i] = 0 if rng.randf() < PLAIN else rng.randi_range(1, tiles.size() - 1)
	queue_redraw()

func _draw():
	var palette = PALETTES[(level - 1) % PALETTES.size()]
	var field = Rect2(-Vector2.ONE * CELL / 2.0, Vector2(size) * CELL)
	var around = Rect2(-Vector2.ONE * REACH, Vector2.ONE * REACH * 2.0)
	draw_rect(around, palette.back)
	# El dibujo se repite a su tamaño natural; la escala lo lleva a 2 unidades por píxel.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PIXEL)
	draw_texture_rect(backdrop, Rect2(around.position / PIXEL, around.size / PIXEL), true, palette.trace)
	draw_set_transform(Vector2.ZERO)

	draw_rect(field.grow(28), Color(0, 0, 0, 0.35))  # sombra del mueble
	for i in plates.size():
		var at = Vector2(i % size.x, i / size.x) * CELL + field.position
		draw_texture_rect(tiles[plates[i]], Rect2(at, Vector2.ONE * CELL), false, palette.floor)
	# Sombra que echa el muro sobre el piso.
	draw_rect(Rect2(field.position, Vector2(field.size.x, 8)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(field.position + Vector2(0, 8), Vector2(6, field.size.y - 8)), Color(0, 0, 0, 0.35))
	draw_texture_rect(walls[size], field.grow(Art.WALL.length() * PIXEL), false, palette.wall)

	_centered(pad, Vector2(start_cell) * CELL)
	for route in routes:
		_draw_route(Vector2(route[0]) * CELL, Vector2(route[1]) * CELL)

func _draw_route(from: Vector2, to: Vector2):
	draw_rect(Rect2(from, to - from).abs().grow(CELL / 2.0 - 2.0), DANGER)  # casillas que barre el dron
	var length = from.distance_to(to)
	var height = rail.get_height() * PIXEL
	draw_set_transform(from, from.angle_to_point(to))
	for i in int(length / CELL):
		draw_texture_rect(rail, Rect2(i * CELL, -height / 2.0, CELL, height), false)
	draw_set_transform(Vector2.ZERO)
	_centered(stop, from)
	_centered(stop, to)

func _centered(texture: Texture2D, at: Vector2):
	var extent = texture.get_size() * PIXEL
	draw_texture_rect(texture, Rect2(at - extent / 2.0, extent), false)
