extends CanvasLayer

# Marcador de la partida: puntos grandes, nivel y récord en un marco de neón.

const PixelArt = preload("res://scripts/PixelArt.gd")
const FONT = preload("res://fonts/arcade.ttf")

const FRAME = Rect2(16, 12, 300, 84)
const BACK = Color(0.02, 0.02, 0.07, 0.6)
const BORDER = Color("#5b6799")
const YELLOW = Color("#ffe14d")
const TEXT = Color("#e8ecff")
const DIM = Color("#9aa6d6")
const STAR = [
	"...yy...",
	"...yy...",
	"yyyyyyyy",
	".ywwyyy.",
	"..wyyo..",
	".yyyyyo.",
	".yyooyo.",
	"yo....oy",
]

var board = Control.new()
var icon = PixelArt.texture(STAR, {"y": YELLOW, "w": Color("#fff6c2"), "o": Color("#ff9a3d")})
var score = 0
var best = 0
var level = 1

func _ready():
	layer = 10
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE  # los clics son de la nave
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.draw.connect(_draw_board)
	add_child(board)

func update_values(new_score: int, new_best: int, new_level: int):
	if score == new_score and best == new_best and level == new_level:
		return  # llega cada cuadro; solo se redibuja si cambió
	score = new_score
	best = new_best
	level = new_level
	board.queue_redraw()

func _draw_board():
	board.draw_rect(FRAME, BACK)
	board.draw_rect(FRAME.grow(-2), BORDER, false, 4.0)
	board.draw_texture_rect(icon, Rect2(30, 23, 24, 24), false)
	_text(str(score), Vector2(64, 16), 34, YELLOW, HORIZONTAL_ALIGNMENT_LEFT, 120)
	_text("NIVEL %d" % level, Vector2(180, 24), 24, TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 122)
	_text("RÉCORD %d" % best, Vector2(30, 58), 24, DIM, HORIZONTAL_ALIGNMENT_LEFT, 270)

func _text(text: String, at: Vector2, size: int, color: Color, align: int, width: float):
	board.draw_string(FONT, at + Vector2(0, FONT.get_ascent(size)), text, align, width, size, color)
