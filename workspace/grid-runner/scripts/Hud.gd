extends CanvasLayer

# Marcador en dos renglones: puntos, nivel y vidas junto a PAUSA; abajo, las celdas
# que faltan y, en medio, la racha o el mensaje del momento.

const PixelArt = preload("res://scripts/PixelArt.gd")
const Art = preload("res://scripts/HudArt.gd")
const FONT = preload("res://fonts/arcade.ttf")

const BACK = Color(0.02, 0.02, 0.07, 0.7)
const BORDER = Color("#5b6799")
const YELLOW = Color("#ffe14d")
const ORANGE = Color("#ff9a3d")
const TEXT = Color("#e8ecff")
const DIM = Color("#9aa6d6")
const EMPTY = Color("#1c2444")

const PIXEL = 3.0
const PAUSE = 142.0       # lo que ocupa el botón PAUSA, con su margen
const TOP = Rect2(16, 12, 0, 48)
const BOTTOM = Rect2(16, 64, 0, 40)
const WIDE = 900.0        # desde este ancho el récord cabe arriba
const PIP = 21.0          # de una celda a la siguiente
const SEGMENTS = 10       # barra de la racha

var board = Control.new()
var art = {}
var info = {}
var message = ""
var message_color = Color.WHITE

func _ready():
	layer = 10
	for item in [["star", Art.STAR], ["heart", Art.HEART], ["lost", Art.HEART_LOST], ["cell", Art.CELL], ["empty", Art.CELL_EMPTY]]:
		art[item[0]] = PixelArt.texture(item[1], Art.PALETTE)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.draw.connect(_draw_board)
	add_child(board)

# info: level, lives, max_lives, score, best, energy, energy_total, combo, combo_left (0 a 1).
# Llega cada cuadro; solo se redibuja si algo visible cambió.
func update_values(new_info: Dictionary, text: String, color: Color):
	var shown = new_info.duplicate()
	shown.combo_left = ceili(shown.combo_left * SEGMENTS)
	if info == shown and message == text and message_color == color:
		return
	info = shown
	message = text
	message_color = color
	board.queue_redraw()

func _draw_board():
	if info.is_empty():
		return
	var width = board.size.x
	var wide = width >= WIDE
	_frame(Rect2(TOP.position, Vector2(width - 16 - PAUSE, TOP.size.y)))
	_sprite("star", Vector2(28, 24), PIXEL)
	_text(str(info.score), Vector2(60, 17), 34, YELLOW, HORIZONTAL_ALIGNMENT_LEFT, 110)
	_text("NIVEL %d" % info.level, Vector2(172, 23), 24, TEXT, HORIZONTAL_ALIGNMENT_LEFT, 130)
	var hearts = 340.0 if wide else width - PAUSE - 12.0 - info.max_lives * 30.0 + 6.0
	for i in info.max_lives:
		_sprite("heart" if i < info.lives else "lost", Vector2(hearts + i * 30.0, 26), PIXEL)

	_frame(Rect2(BOTTOM.position, Vector2(width - 32, BOTTOM.size.y)))
	for i in info.energy_total:
		_sprite("cell" if i < info.energy else "empty", Vector2(28 + i * PIP, 76), 2.0)
	var record = "RÉCORD %d" % info.best
	if wide:
		_text(record, Vector2(width - PAUSE - 262, 23), 24, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 250)
	elif message == "":  # en vertical el mensaje necesita ese lugar
		_text(record, Vector2(width - 28 - 180, 71), 24, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 180)

	var left = 28.0 + info.energy_total * PIP
	if message != "":
		# Al centro de la pantalla; en vertical, al centro de lo que dejan las celdas.
		var from = 0.0 if wide else left
		_text(message, Vector2(from, 71), 24, message_color, HORIZONTAL_ALIGNMENT_CENTER, width - from - (0.0 if wide else 20.0))
	elif info.combo > 0:
		_draw_combo(width / 2.0 - 112.0 if wide else left + 14.0)

func _draw_combo(x: float):
	var color = ORANGE if info.combo > 1 else DIM
	_text("RACHA ×%d" % info.combo, Vector2(x, 71), 24, color, HORIZONTAL_ALIGNMENT_LEFT, 124)
	for i in SEGMENTS:
		board.draw_rect(Rect2(x + 126 + i * 10, 76, 8, 16), color if i < info.combo_left else EMPTY)

func _sprite(key: String, at: Vector2, pixel: float):
	board.draw_texture_rect(art[key], Rect2(at, art[key].get_size() * pixel), false)

func _frame(rect: Rect2):
	board.draw_rect(rect, BACK)
	board.draw_rect(rect.grow(-2), BORDER, false, 4.0)

func _text(text: String, at: Vector2, size: int, color: Color, align: int, width: float):
	board.draw_string(FONT, at + Vector2(0, FONT.get_ascent(size)), text, align, width, size, color)
