extends Control

# Botón de color. Responde al tocar (no al soltar) y se distingue también por su símbolo.

signal tapped

const Art = preload("res://scripts/PadArt.gd")
const FADE = 0.06  # menos que la pausa más corta entre dos destellos (0.09)

var color = Color.WHITE
var shape = 0  # 0 círculo, 1 triángulo, 2 cuadrado, 3 rombo
var _lit = 0.0
var _fade = 0.0  # solo dibujo: el brillo que queda al apagarse
var _art = {}

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	resized.connect(_load_art)
	_load_art()

# Al empezar y al cambiar el tamaño de la ventana, nunca a media secuencia.
func _load_art():
	if size.x >= 1.0:
		_art = Art.textures(shape, color, size.x)
	queue_redraw()

func flash(seconds: float):
	_lit = seconds
	_fade = 0.0
	queue_redraw()

func is_lit() -> bool:
	return _lit > 0.0

func _process(delta):
	if _lit > 0.0:
		_lit -= delta
		if _lit <= 0.0:
			_fade = FADE
			queue_redraw()
	elif _fade > 0.0:
		_fade -= delta
		queue_redraw()

func _gui_input(event):
	# El toque llega como ScreenTouch y también como ratón emulado: se cuenta una vez.
	if event is InputEventScreenTouch and event.pressed:
		tapped.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tapped.emit()

func _draw():
	if _art.is_empty():
		return
	if not is_lit():
		_stamp(_art.off, 1.0)
	if is_lit() or _fade > 0.0:
		_stamp(_art.on, 1.0 if is_lit() else _fade / FADE)

func _stamp(texture: Texture2D, alpha: float):
	var area = texture.get_size() * Art.pixel(size.x)
	draw_texture_rect(texture, Rect2(((size - area) / 2.0).round(), area), false, Color(1, 1, 1, alpha))
