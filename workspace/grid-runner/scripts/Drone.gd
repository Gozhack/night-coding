extends Node2D

# Dron que va y viene por una ruta fija y visible. Su posición depende solo del tiempo.

const CELL = 64.0

var from_cell: Vector2i
var to_cell: Vector2i
var cells_per_second = 1.6
var phase = 0.0
var time = 0.0
var hit = false  # el que te atrapó se resalta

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
	queue_redraw()

func _draw():
	# Rombo con púas: se distingue por la forma, no solo por el color.
	var points = PackedVector2Array()
	for i in 16:
		var radius = 26.0 if i % 2 == 0 else 17.0
		points.append(Vector2.from_angle(TAU * i / 16.0 + time * 2.0) * radius)
	draw_colored_polygon(points, Color.WHITE if hit else Color("#ef4444"))
	draw_circle(Vector2.ZERO, 8.0, Color("#450a0a"))
