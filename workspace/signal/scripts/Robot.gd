extends Node2D

# Operador de la consola: su ánimo sigue la partida, y su antena y su visor toman
# el color que suena. Solo repite lo que ya se ve en los botones.

const Art = preload("res://scripts/RobotArt.gd")

enum Mood { IDLE, WATCH, LISTEN, GOOD, FAIL }

const COLUMNS = 42        # espacio que pide el dibujo, en píxeles gruesos
const ROWS = 42
const MAX_PIXEL = 9
const LIGHT = Color("#8ff0ff")
const CALM = Color("#38bdf8")
const HURT = Color("#ff8fa3")
const POSES = {           # ojos, brazo izquierdo, brazo derecho
	Mood.IDLE: ["open", "arm_down", "arm_down"],
	Mood.WATCH: ["wide", "arm_down", "arm_down"],
	Mood.LISTEN: ["open", "arm_down", "arm_ear"],
	Mood.GOOD: ["happy", "arm_up", "arm_up"],
	Mood.FAIL: ["cross", "arm_down", "arm_down"],
}

var mood = Mood.IDLE
var area = Rect2()  # espacio libre que le toca; sin área no se dibuja
var _clock = 0.0
var _tint = CALM
var _left = 0.0     # segundos que quedan de color
var _look = []      # lo último que se dibujó
var _pixel = 7.0
var _corner = Vector2.ZERO

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST
	Art.warm()

func layout(new_area: Rect2):
	area = new_area
	visible = area.size.x > 0.0
	_pixel = clampf(floorf(min(area.size.x / COLUMNS, area.size.y / ROWS)), 1.0, MAX_PIXEL)
	_corner = (area.get_center() - Vector2(32, 40) * _pixel / 2.0).round()
	queue_redraw()

func show_mood(new_mood: int):
	mood = new_mood
	_clock = 0.0
	_refresh()

# Suena un color: lo muestra mientras dure.
func pulse(color: Color, seconds: float):
	_tint = color
	_left = seconds
	_refresh()  # en el mismo cuadro que el botón

func _process(delta):
	_clock += delta
	_left = max(_left - delta, 0.0)
	_refresh()

# Solo se redibuja si cambió algo que se ve.
func _refresh():
	var blink = mood in [Mood.IDLE, Mood.LISTEN] and fmod(_clock, 2.8) > 2.66
	var bob = 0
	match mood:
		Mood.IDLE, Mood.LISTEN: bob = int(fmod(_clock, 1.6) > 0.9)
		Mood.GOOD: bob = -2 if fmod(_clock, 0.3) < 0.15 else 0
		Mood.FAIL: bob = 1
	var wave = int(_clock * 5.0) % 3 if mood == Mood.WATCH else -1
	var now = [mood, blink, bob, wave, _left > 0.0, _tint]
	if now != _look:
		_look = now
		queue_redraw()

func _draw():
	if _look.is_empty():
		return
	var lit = _look[4]
	var fail = mood == Mood.FAIL
	var pose = POSES[mood]
	var bob = _look[2]
	var hop = min(bob, 0)          # al celebrar salta entero; al respirar solo baja la cabeza
	var ball = _tint if lit else HURT if fail else CALM
	_piece("shadow", Vector2(4, 38))
	_piece("body", Vector2(0, 24 + hop))
	var head = Vector2(0, 6 + bob)
	var bent = "_bent" if fail else ""
	_piece("mast" + bent, head - Vector2(0, 6))
	if lit:
		var glow = Rect2(head + (Vector2(18, -6) if fail else Vector2(13, -7)), Vector2(6, 6))
		_block(glow.grow_individual(1, -1, 1, -1), Color(ball, 0.2))
		_block(glow, Color(ball, 0.2))
	_piece("ball" + bent, head - Vector2(0, 6), ball)
	if _look[3] in [0, 1]:
		_piece("wave_%d" % _look[3], head - Vector2(0, 6), Color(ball, 0.9 - _look[3] * 0.35))
	_piece("head", head)
	if lit:
		_block(Rect2(head + Vector2(8, 6), Vector2(16, 8)), Color(_tint, 0.28))
	var eyes = "blink" if _look[1] else pose[0]
	_piece("eyes_" + eyes, head + Vector2(8, 6), _tint.lightened(0.35) if lit else HURT if fail else LIGHT)
	_piece(pose[1], Vector2(-4, Art.ARMS_TOP + hop))
	_mirrored(pose[2], Vector2(-4, Art.ARMS_TOP + hop))

func _piece(key: String, at: Vector2, tint: Color = Color.WHITE):
	var texture = Art.cache[key]
	draw_texture_rect(texture, Rect2(_corner + at * _pixel, texture.get_size() * _pixel), false, tint)

# Brazo derecho: el izquierdo en espejo dentro de sus 40 columnas.
func _mirrored(key: String, at: Vector2):
	var texture = Art.cache[key]
	var extent = texture.get_size() * _pixel
	var x = _corner.x + (at.x + 40.0) * _pixel - extent.x
	draw_texture_rect(texture, Rect2(x, _corner.y + at.y * _pixel, -extent.x, extent.y), false)

func _block(rect: Rect2, color: Color):
	draw_rect(Rect2(_corner + rect.position * _pixel, rect.size * _pixel), color)
