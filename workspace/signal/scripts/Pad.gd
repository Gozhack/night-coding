extends Control

# Botón de color. Responde al tocar (no al soltar) y se distingue también por su símbolo.

signal tapped

var color = Color.WHITE
var shape = 0  # 0 círculo, 1 triángulo, 2 cuadrado, 3 rombo
var _lit = 0.0
var _box = StyleBoxFlat.new()

func _ready():
	_box.set_corner_radius_all(22)

func flash(seconds: float):
	_lit = seconds
	queue_redraw()

func is_lit() -> bool:
	return _lit > 0.0

func _process(delta):
	if _lit > 0.0:
		_lit -= delta
		queue_redraw()

func _gui_input(event):
	# El toque llega como ScreenTouch y también como ratón emulado: se cuenta una vez.
	if event is InputEventScreenTouch and event.pressed:
		tapped.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tapped.emit()

func _draw():
	var lit = is_lit()
	_box.bg_color = color.lightened(0.6) if lit else color.darkened(0.45)
	_box.border_color = Color.WHITE if lit else color
	_box.set_border_width_all(8 if lit else 4)
	var grow = size.x * 0.03 if lit else 0.0
	draw_style_box(_box, Rect2(Vector2.ZERO, size).grow(grow))
	var c = size / 2.0
	var r = size.x * 0.17
	var ink = color.darkened(0.6) if lit else Color(1, 1, 1, 0.75)
	match shape:
		0: draw_circle(c, r, ink)
		1: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), ink)
		2: draw_rect(Rect2(c - Vector2.ONE * r * 0.9, Vector2.ONE * r * 1.8), ink)
		3: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.2), c + Vector2(r * 1.2, 0), c + Vector2(0, r * 1.2), c + Vector2(-r * 1.2, 0)]), ink)
