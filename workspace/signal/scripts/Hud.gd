extends CanvasLayer

# Marcador en dos renglones: ronda y récord junto a PAUSA; abajo, los pasos de la
# secuencia (cuántos llevas, nunca cuál sigue) y el mensaje del momento.

const PixelArt = preload("res://scripts/PixelArt.gd")
const Art = preload("res://scripts/HudArt.gd")
const FONT = preload("res://fonts/arcade.ttf")

const BACK = Color(0.02, 0.02, 0.07, 0.7)
const BORDER = Color("#5b6799")
const YELLOW = Color("#ffe14d")
const TEXT = Color("#e8ecff")
const DIM = Color("#9aa6d6")
const EMPTY = Color("#1c2444")

const PAUSE = 142.0       # lo que ocupa el botón PAUSA, con su margen
const WIDE = 900.0        # desde este ancho el mensaje va al centro de la pantalla
const PIP = 17.0          # de un foquito al siguiente
const PIPS_WIDE = 20      # con más pasos se cambia a barra y número
const PIPS_NARROW = 13
const SEGMENTS = 10

var board = Control.new()
var art = {}
var info = {}
var message = ""
var message_color = Color.WHITE

func _ready():
	layer = 10
	for item in [["signal", Art.SIGNAL], ["on", Art.BULB], ["off", Art.BULB_OFF]]:
		art[item[0]] = PixelArt.texture(item[1], Art.PALETTE)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.draw.connect(_draw_board)
	add_child(board)

# info: level, best, step, total (pasos hechos y largo de la secuencia).
func update_values(new_info: Dictionary, text: String, color: Color):
	if info == new_info and message == text and message_color == color:
		return
	info = new_info
	message = text
	message_color = color
	board.queue_redraw()

func _draw_board():
	if info.is_empty():
		return
	var width = board.size.x
	var wide = width >= WIDE
	_frame(Rect2(16, 12, width - 16 - PAUSE, 48))
	_sprite("signal", Vector2(28, 24), 3.0)
	_text("RONDA %d" % info.level, Vector2(62, 17), 34, YELLOW, HORIZONTAL_ALIGNMENT_LEFT, 220)
	_text("RÉCORD %d" % info.best, Vector2(width - PAUSE - 192, 23), 24, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 180)

	_frame(Rect2(16, 64, width - 32, 40))
	var left = _draw_steps(PIPS_WIDE if wide else PIPS_NARROW)
	# En vertical, al centro de lo que dejan los pasos.
	var from = 0.0 if wide else left
	_text(message, Vector2(from, 71), 24, message_color, HORIZONTAL_ALIGNMENT_CENTER, width - from - (0.0 if wide else 20.0))

# Devuelve dónde terminan.
func _draw_steps(limit: int) -> float:
	if info.total <= limit:
		for i in info.total:
			_sprite("on" if i < info.step else "off", Vector2(28 + i * PIP, 77), 2.0)
		return 28.0 + info.total * PIP
	var lit = floori(float(info.step) / info.total * SEGMENTS)
	for i in SEGMENTS:
		board.draw_rect(Rect2(28 + i * 10, 76, 8, 16), TEXT if i < lit else EMPTY)
	_text("%d/%d" % [info.step, info.total], Vector2(134, 71), 24, TEXT, HORIZONTAL_ALIGNMENT_LEFT, 100)
	return 214.0

func _sprite(key: String, at: Vector2, pixel: float):
	board.draw_texture_rect(art[key], Rect2(at, art[key].get_size() * pixel), false)

func _frame(rect: Rect2):
	board.draw_rect(rect, BACK)
	board.draw_rect(rect.grow(-2), BORDER, false, 4.0)

func _text(text: String, at: Vector2, size: int, color: Color, align: int, width: float):
	board.draw_string(FONT, at + Vector2(0, FONT.get_ascent(size)), text, align, width, size, color)
