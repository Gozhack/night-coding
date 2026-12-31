extends Node2D

# Estación de radio espacial: ventanal, mueble que rodea los cuatro botones, y un panel
# con osciloscopio y antena. Lo fijo se dibuja una vez por layout; `lights` es lo que se mueve.

const Art = preload("res://scripts/ConsoleArt.gd")

const FRAME = 22.0        # grosor del mueble alrededor de los botones
const HUD_BOTTOM = 112.0  # el mueble no sube de aquí
const PANEL_MIN = Vector2(170, 130)
const PANEL_MAX = Vector2(280, 230)  # ancho en horizontal, alto en vertical
const DOT = 4.0           # grano de la onda
const IDLE_FPS = 12.0
const PULSE_FPS = 30.0

const SKY = [Color("#070b1c"), Color("#090e23"), Color("#0b112a"), Color("#0e1532")]
const GROUND = [Color("#1d2c58"), Color("#152145"), Color("#101a38"), Color("#0c142d")]
const STAR = Color("#c4d2ff")
const BEAM = Color("#131a34")
const BEAM_LIGHT = Color("#1f2849")
const INK = Color("#05070f")
const BODY = Color("#2c3760")
const LIGHT = Color("#5b6799")
const SHADE = Color("#1b2342")
const HOLE = Color("#0a0f20")
const SCREEN = Color("#071019")
const SCREEN_GRID = Color("#12203a")
const RESTING = Color("#5b6799")

var view = Vector2(1152, 648)
var board = Rect2()  # lo que ocupan los cuatro botones
var cabinet = Rect2()
var panel = Rect2()
var screen = Rect2()
var speaker = Rect2()
var dish = Vector2.ZERO
var has_dish = false
var lamps: Array[Vector2] = []

var art = Art.textures()
var lights = Node2D.new()
var tone = RESTING
var left = 0.0
var length = 1.0
var clock = 0.0
var _tick = 0.0

func _init():
	texture_filter = TEXTURE_FILTER_NEAREST
	lights.draw.connect(_draw_lights)
	add_child(lights)

func layout(new_view: Vector2, new_board: Rect2):
	view = new_view
	board = Rect2(new_board.position.round(), new_board.size.round())
	var top = clampf(board.position.y - HUD_BOTTOM, 0.0, FRAME)
	var bottom = clampf(view.y - board.end.y - 4.0, 0.0, FRAME)
	cabinet = board.grow_individual(FRAME, top, FRAME, bottom)
	_place_panel()
	_place_lamps()
	queue_redraw()
	lights.queue_redraw()

# Suena un color: ondas, osciloscopio y foquitos lo toman mientras dure.
func pulse(color: Color, seconds: float):
	tone = color
	left = seconds
	length = maxf(seconds, 0.01)
	lights.queue_redraw()

func _process(delta):
	clock += delta
	_tick += delta
	var sounding = left > 0.0
	left = maxf(left - delta, 0.0)
	if _tick >= 1.0 / (PULSE_FPS if sounding else IDLE_FPS) or (sounding and left == 0.0):
		_tick = 0.0
		lights.queue_redraw()

# ---------- Acomodo ----------

# A la derecha en horizontal, debajo en vertical. Si no cabe, no hay panel.
func _place_panel():
	var tall = view.y > view.x
	var free = Rect2(cabinet.end.x + 18, HUD_BOTTOM, 0, 0)
	free.end = Vector2(view.x - 16, view.y - 8)
	if tall:
		free = Rect2(cabinet.position.x, cabinet.end.y + 18, cabinet.size.x, 0)
		free.end.y = view.y - 16
	panel = Rect2()
	has_dish = false
	if free.size.x < PANEL_MIN.x or free.size.y < PANEL_MIN.y:
		return
	panel = free
	if tall:
		has_dish = free.size.y >= PANEL_MIN.y + 110.0
		panel.size.y = minf(free.size.y - (110.0 if has_dish else 0.0), PANEL_MAX.y)
		# Pegado al mueble; en teléfonos altos queda aire abajo.
		panel.position.y = minf(free.position.y + 130.0, free.end.y - panel.size.y) if has_dish else free.position.y
	else:
		has_dish = true
		panel.size.x = minf(free.size.x, PANEL_MAX.x)
		panel.position.x = free.position.x + (free.size.x - panel.size.x) / 2.0
		panel.position.y = free.position.y + 110.0
		panel.size.y = cabinet.end.y - panel.position.y
	panel = Rect2(panel.position.round(), panel.size.round())
	dish = Vector2(panel.end.x - 148, panel.position.y - Art.DISH_SIZE.y * Art.PIXEL + 2)
	var inner = panel.grow(-16)
	if inner.size.x > inner.size.y:
		screen = Rect2(inner.position, Vector2(snappedf(inner.size.x * 0.58, DOT), inner.size.y))
		speaker = Rect2(screen.end.x + 16, inner.position.y + 52, inner.end.x - screen.end.x - 16, inner.size.y - 52)
	else:
		screen = Rect2(inner.position, Vector2(inner.size.x, snappedf(minf(inner.size.y * 0.48, 190.0), DOT)))
		speaker = Rect2(inner.position.x, screen.end.y + 62, inner.size.x, inner.end.y - screen.end.y - 62)

func _place_lamps():
	lamps.clear()
	for i in 5:
		var y = cabinet.position.y + cabinet.size.y * (i + 1) / 6.0
		lamps.append(Vector2(cabinet.position.x + FRAME / 2.0, y).round())
		lamps.append(Vector2(cabinet.end.x - FRAME / 2.0, y).round())
	if panel.has_area():
		for i in 3:
			lamps.append(_controls() + Vector2(84 + i * 24, 0))

# Renglón de perilla y foquitos, justo encima de la bocina.
func _controls() -> Vector2:
	return speaker.position + Vector2(18, -30)

# ---------- Parte fija ----------

func _draw():
	_draw_space()
	_draw_beams()
	if panel.has_area():
		_draw_cables()
		if has_dish:
			draw_texture_rect(art.dish, Rect2(dish, Vector2(Art.DISH_SIZE) * Art.PIXEL), false)
		_draw_panel()
	_draw_cabinet()

# Cielo en franjas, estrellas y el horizonte de un planeta.
func _draw_space():
	var band = view.y / SKY.size()
	for i in SKY.size():
		draw_rect(Rect2(0, floorf(i * band), view.x, ceilf(band) + 1), SKY[i])
		if i > 0:  # tramado entre franjas
			for x in range(0, int(view.x), 16):
				draw_rect(Rect2(x, floorf(i * band) - 8, 4, 4), SKY[i])
				draw_rect(Rect2(x + 8, floorf(i * band) + 4, 4, 4), SKY[i - 1])
	var rng = RandomNumberGenerator.new()  # propio: no altera randi()
	rng.seed = 7
	for i in int(view.x * view.y / 7000.0):
		var at = Vector2(rng.randf() * view.x, rng.randf() * view.y).snapped(Vector2.ONE * 2)
		var big = rng.randf() < 0.12
		draw_rect(Rect2(at, Vector2.ONE * (4 if big else 2)), Color(STAR, rng.randf_range(0.15, 0.5)))
	var radius = maxf(view.x, view.y) * 1.3
	var center = Vector2(view.x * 0.4, view.y * 0.86 + radius)
	for x in range(0, int(view.x), 8):
		var reach = x + 4 - center.x
		var y = snappedf(center.y - sqrt(radius * radius - reach * reach), 4)
		for i in GROUND.size():
			var from = y + [0, 8, 28, 68][i]
			draw_rect(Rect2(x, from, 8, maxf(view.y - from, 0)), GROUND[i])

# Travesaños del ventanal.
func _draw_beams():
	var step = 300.0
	var x = fposmod(view.x / 2.0, step) - step / 2.0
	while x < view.x + step:
		draw_rect(Rect2(roundf(x) - 8, 0, 16, view.y), BEAM)
		draw_rect(Rect2(roundf(x) - 8, 0, 2, view.y), BEAM_LIGHT)
		x += step
	for y in [104.0, view.y - 10.0]:
		draw_rect(Rect2(0, y, view.x, 10), BEAM)
		draw_rect(Rect2(0, y, view.x, 2), BEAM_LIGHT)

func _draw_cabinet():
	_plate(cabinet)
	draw_rect(board.grow(4), INK)
	draw_rect(board.grow(2), HOLE)
	# Canales entre botones con una línea de luz fría.
	var middle = board.get_center().round()
	draw_rect(Rect2(middle.x - 6, board.position.y, 12, board.size.y), SHADE)
	draw_rect(Rect2(board.position.x, middle.y - 6, board.size.x, 12), SHADE)
	_stamp(art.screw, middle)
	for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at = cabinet.position + cabinet.size * corner
		at += (Vector2.ONE - corner * 2.0) * FRAME / 2.0
		if corner.y == 0.0 and cabinet.position.y > board.position.y - FRAME:
			at.y = cabinet.position.y + 13
		_stamp(art.screw, at)
	# Ranuras de ventilación abajo.
	if cabinet.end.y - board.end.y >= 14.0:
		var y = roundf((board.end.y + cabinet.end.y) / 2.0)
		for side in [-1, 1]:
			for i in 9:
				var x = middle.x + side * (board.size.x / 4.0) + (i - 4) * 12
				draw_rect(Rect2(roundf(x) - 3, y - 4, 6, 8), INK)
				draw_rect(Rect2(roundf(x) - 3, y + 4, 6, 2), LIGHT)
	for lamp in lamps:
		if cabinet.has_point(lamp):
			_stamp(art.lamp, lamp)

func _draw_panel():
	_plate(panel)
	for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		_stamp(art.screw, panel.position + panel.size * corner + (Vector2.ONE - corner * 2.0) * 9.0)
	draw_rect(screen.grow(6), INK)
	draw_rect(screen.grow(4), LIGHT)
	draw_rect(screen.grow(2), INK)
	draw_rect(screen, SCREEN)
	for x in range(20, int(screen.size.x), 24):
		draw_rect(Rect2(screen.position + Vector2(x, 0), Vector2(2, screen.size.y)), SCREEN_GRID)
	for y in range(20, int(screen.size.y), 24):
		draw_rect(Rect2(screen.position + Vector2(0, y), Vector2(screen.size.x, 2)), SCREEN_GRID)
	_stamp(art.knob, _controls())
	_stamp(art.knob, _controls() + Vector2(36, 0))
	for lamp in lamps:
		if panel.has_point(lamp):
			_stamp(art.lamp, lamp)
	for slot in _slots():
		draw_rect(slot.grow(2), SHADE)
		draw_rect(slot, INK)
		draw_rect(Rect2(slot.position + Vector2(0, slot.size.y), Vector2(slot.size.x, 2)), LIGHT)

func _slots() -> Array:
	var list = []
	for i in int(speaker.size.y / 16.0):
		list.append(Rect2(speaker.position + Vector2(6, 4 + i * 16), Vector2(speaker.size.x - 12, 6)))
	return list

# Del mueble al panel, escondidos detrás de ambos.
func _draw_cables():
	var tall = view.y > view.x
	# La caída depende del hueco: si es corto, el cable va casi recto.
	var gap = panel.position.y - cabinet.end.y if tall else panel.position.x - cabinet.end.x
	for i in 2:
		var from = Vector2(cabinet.end.x, panel.position.y + 60 + i * 26)
		var to = Vector2(panel.position.x, from.y + minf(gap * 0.5, 60.0))
		if tall:
			from = Vector2(cabinet.position.x + 60 + i * 30, cabinet.end.y)
			to = Vector2(from.x + minf(gap * 0.4, 40.0), panel.position.y)
		var count = int(from.distance_to(to) / 3.0) + 1
		for pass_index in 2:
			for n in count + 1:
				var t = float(n) / count
				var at = from.lerp(to, t)
				var bend = smoothstep(0.0, 1.0, t)
				if tall:
					at.x = lerpf(from.x, to.x, bend)
				else:
					at.y = lerpf(from.y, to.y, bend) + sin(t * PI) * minf(gap * 0.12, 14.0)
				at = at.snapped(Vector2.ONE * 2)
				if pass_index == 0:
					draw_rect(Rect2(at - Vector2.ONE * 5, Vector2.ONE * 10), INK)
				else:
					draw_rect(Rect2(at - Vector2.ONE * 3, Vector2.ONE * 6), [LIGHT, Color("#3b4675")][i])

# Placa metálica con relieve.
func _plate(rect: Rect2):
	draw_rect(rect.grow(2), INK)
	draw_rect(rect, BODY)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), Art.PALETTE.h)
	draw_rect(Rect2(rect.position, Vector2(2, rect.size.y)), LIGHT)
	draw_rect(Rect2(rect.position.x, rect.end.y - 4, rect.size.x, 4), SHADE)
	draw_rect(Rect2(rect.end.x - 2, rect.position.y, 2, rect.size.y), SHADE)

func _stamp(texture: Texture2D, at: Vector2, canvas: Node2D = self, tint: Color = Color.WHITE):
	var area = texture.get_size() * Art.PIXEL
	canvas.draw_texture_rect(texture, Rect2((at - area / 2.0).round(), area), false, tint)

# ---------- Parte viva ----------

func _draw_lights():
	var sounding = left > 0.0
	# En reposo solo parpadea un foquito gris a la vez.
	for i in lamps.size():
		if sounding:
			_stamp(art.light, lamps[i], lights, Color(tone, 0.85))
		elif i == int(clock * 1.5) % lamps.size():
			_stamp(art.light, lamps[i], lights, Color(RESTING, 0.7))
	if not panel.has_area():
		return
	_draw_wave(sounding)
	if sounding:
		for slot in _slots():
			lights.draw_rect(slot, Color(tone, 0.22))
		if has_dish:
			_draw_rings()

# Cada color tiene su propia onda: más ciclos cuanto más agudo.
func _draw_wave(sounding: bool):
	var middle = screen.get_center().y
	var cycles = 2.0 + tone.h * 5.0 if sounding else 1.0
	var height = screen.size.y * 0.34 if sounding else 4.0
	var color = tone if sounding else RESTING
	var before = middle
	for i in int(screen.size.x / DOT):
		var t = i * DOT / screen.size.x
		var fade = sin(t * PI)
		var y = middle + sin(t * TAU * cycles - clock * (14.0 if sounding else 2.0)) * height * fade
		y = snappedf(y - screen.position.y, DOT) + screen.position.y
		if i == 0:
			before = y
		var top = minf(before, y)
		lights.draw_rect(Rect2(screen.position.x + i * DOT, top, DOT, maxf(absf(before - y), DOT)), color)
		before = y

# Ondas que salen del receptor de la antena.
func _draw_rings():
	var from = dish + Art.DISH_FOCUS * Art.PIXEL
	var progress = 1.0 - left / length
	for i in 3:
		var radius = 16.0 + i * 12.0
		if progress * 4.0 < i:
			continue
		for n in 9:
			var angle = -PI / 4.0 + (n - 4) * 0.17
			var at = (from + Vector2.from_angle(angle) * radius).snapped(Vector2.ONE * 2)
			lights.draw_rect(Rect2(at - Vector2.ONE * 2, Vector2.ONE * 4), Color(tone, 0.9 - i * 0.25))
