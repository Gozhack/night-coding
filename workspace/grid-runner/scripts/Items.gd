extends Node2D

# Celdas de energía y salida.

const Art = preload("res://scripts/ItemArt.gd")
const CELL = 64.0
const FPS = 10.0
const OPENING = 0.35  # segundos que tardan las hojas en abrirse
const GREEN = Color("#3dff8b")

var energy: Array[Vector2i] = []  # la misma lista de Main: se vacía al recogerlas
var exit_cell = Vector2i.ZERO
var art = Art.textures()
var clock = 0.0
var opened = 0.0      # segundos desde que se abrió
var _frame = -1

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST

func build(new_energy: Array[Vector2i], new_exit: Vector2i):
	energy = new_energy
	exit_cell = new_exit
	opened = 0.0
	queue_redraw()

func is_open() -> bool:
	return energy.is_empty()

func _process(delta):
	clock += delta
	if is_open():
		opened += delta
		queue_redraw()  # el pulso va suave
	elif int(clock * FPS) != _frame:
		_frame = int(clock * FPS)
		queue_redraw()

func _draw():
	_draw_exit(Vector2(exit_cell) * CELL)
	for e in energy:
		var at = Vector2(e) * CELL
		var step = _frame + e.x * 3 + e.y * 5  # no brillan todas a la vez
		_stamp(art.glow, at)
		var shine = min(posmod(step, Art.CELL_FRAMES * 2), Art.CELL_FRAMES - 1)
		_stamp(art.cell[shine], at + Vector2(0, roundf(sin(step * 0.4)) * Art.PIXEL))

func _draw_exit(at: Vector2):
	if not is_open():
		_doors(at, 1.0)
		_stamp(art.frame, at)
		_stamp(art.lock, at)
		return
	# Dos ondas que salen de la compuerta: se ven desde el otro lado del tablero.
	for i in 2:
		var wave = fposmod(opened * 0.9 + i * 0.5, 1.0)
		var half = snappedf(30.0 + wave * 34.0, Art.PIXEL)
		draw_rect(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), Color(GREEN, 0.75 * (1.0 - wave)), false, 4.0)
	draw_rect(Rect2(at - Vector2.ONE * 38, Vector2.ONE * 76), Color(GREEN, 0.18 + 0.12 * sin(opened * 6.0)))
	_stamp(art.portal[int(opened * 8.0) % Art.PORTAL_FRAMES], at)
	_doors(at, 1.0 - opened / OPENING)
	_stamp(art.frame_open, at)

# closed: 1 = cerradas, 0 = metidas en el marco.
func _doors(at: Vector2, closed: float):
	var shown = roundf(10.0 * closed)
	if shown <= 0.0:
		return
	var region = Rect2(10.0 - shown, 0, shown, 20)
	var size = Vector2(shown, 20) * Art.PIXEL
	draw_texture_rect_region(art.door, Rect2(at - Vector2(20, 20), size), region)
	draw_set_transform(at, 0.0, Vector2(-1, 1))
	draw_texture_rect_region(art.door, Rect2(Vector2(-20, -20), size), region)
	draw_set_transform(Vector2.ZERO)

func _stamp(texture: Texture2D, at: Vector2):
	var area = texture.get_size() * Art.PIXEL
	draw_texture_rect(texture, Rect2(at - area / 2.0, area), false)
