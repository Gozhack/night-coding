extends CanvasLayer

# Indicadores y controles táctiles. Se dibuja en coordenadas de pantalla,
# separado del mundo, y se reacomoda cuando cambia el tamaño de la ventana.

const PixelArt = preload("res://scripts/PixelArt.gd")
const HudArt = preload("res://scripts/HudArt.gd")
const FONT = preload("res://fonts/arcade.ttf")

const FRAME = Color("#5b6799")
const TEXT = Color("#e8ecff")
const DIM = Color("#9aa6d6")
const EMPTY = Color("#1c2444")
const BACK = Color(0.02, 0.02, 0.07, 0.7)
const GREEN = Color("#3dff8b")
const YELLOW = Color("#ffe14d")
const RED = Color("#ff3355")
const ACCENTS = {"left": Color("#38bdf8"), "right": Color("#38bdf8"), "thrust": Color("#ff9a3d")}

const DASH = Rect2(16, 12, 264, 104)
const PIXEL = 3           # tamaño de cada píxel de los iconos del tablero
const BUTTON_PIXEL = 4
const BAR_X = 62.0
const SEGMENTS = 14
const SEGMENT = Vector2(8, 18)
const STEP = 10.0         # de un segmento al siguiente
const LIMIT_SEGMENT = 8   # la marca del máximo queda siempre en el mismo sitio

var touches = {}  # índice de dedo -> posición
var zones = {}    # "left" | "right" | "thrust" -> Rect2
var zone_panels = {}
var touch_visible = false

var play_hud: Control
var art = {}
var info = {"fuel": 1.0, "speed": 0.0, "max_speed": 1.0, "level": 1, "score": 0, "best": 0, "ships": 0}

func _ready():
	touch_visible = DisplayServer.is_touchscreen_available()
	_build()
	get_viewport().size_changed.connect(layout)
	layout()

func _build():
	for item in [["fuel", HudArt.FUEL], ["fall", HudArt.FALL], ["ship", HudArt.SHIP], ["left", HudArt.LEFT], ["thrust", HudArt.THRUST]]:
		art[item[0]] = PixelArt.texture(item[1], HudArt.PALETTE)
	play_hud = _full_rect(Control.new())
	play_hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	play_hud.draw.connect(_draw_dashboard)
	add_child(play_hud)

	for key in ACCENTS:
		var panel = Control.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.draw.connect(_draw_button.bind(key))
		play_hud.add_child(panel)
		zone_panels[key] = panel

func layout():
	var size = get_viewport().get_visible_rect().size
	var m = 16.0
	var s = 120.0
	var y = size.y - s - m
	zones = {
		"left": Rect2(m, y, s, s),
		"right": Rect2(m * 2 + s, y, s, s),
		"thrust": Rect2(size.x - s - m, y, s, s),
	}
	for key in zones:
		zone_panels[key].position = zones[key].position
		zone_panels[key].size = zones[key].size
	play_hud.queue_redraw()
	_refresh_zones()

func show_play(visible_now: bool):
	play_hud.visible = visible_now
	clear_touches()

func update_values(ship, level: int, score: int, best: int, ships: int, max_speed: float):
	info = {"fuel": ship.fuel / ship.max_fuel, "speed": ship.velocity.y, "max_speed": max_speed,
		"level": level, "score": score, "best": best, "ships": ships}
	play_hud.queue_redraw()

# ---------- Tablero ----------

func _draw_dashboard():
	_frame(play_hud, DASH, BACK, FRAME)
	_draw_fuel(24.0)
	_draw_speed(54.0)
	for i in info.ships:
		_sprite("ship", Vector2(28 + i * 28, 84))
	_text("NIVEL %d" % info.level, Vector2(148, 84), 24, TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 122)

	# Junto a PAUSA: en el centro taparían la nave al aparecer.
	var center = play_hud.size.x - 126.0 - 112.0
	_text(str(info.score), Vector2(center - 110, 14), 34, YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 220)
	_text("RÉCORD %d" % info.best, Vector2(center - 110, 54), 24, DIM, HORIZONTAL_ALIGNMENT_CENTER, 220)

func _draw_fuel(y: float):
	var color = GREEN if info.fuel > 0.5 else YELLOW if info.fuel > 0.2 else RED
	var bright = info.fuel > 0.2 or Time.get_ticks_msec() % 400 < 200  # poco combustible: parpadea
	_sprite("fuel", Vector2(28, y), Color.WHITE if bright else Color(1, 1, 1, 0.35))
	_segments(y, ceil(info.fuel * SEGMENTS), color if bright else color.darkened(0.6))
	_text(str(ceil(info.fuel * 100.0)), Vector2(214, y - 4), 24, color, HORIZONTAL_ALIGNMENT_RIGHT, 56)

func _draw_speed(y: float):
	var speed = abs(info.speed)  # el mismo criterio con que se juzga el aterrizaje
	var color = GREEN if speed <= info.max_speed else RED
	var lit = ceil(speed / info.max_speed * LIMIT_SEGMENT)
	_sprite("fall", Vector2(28, y), color, info.speed < 0.0)
	_segments(y, lit, color)
	# Marca del máximo: si la barra la pasa, chocas.
	play_hud.draw_rect(Rect2(BAR_X + LIMIT_SEGMENT * STEP - 3, y - 2, 4, SEGMENT.y + 10), TEXT)
	_text("%.0f" % speed, Vector2(214, y - 4), 24, color, HORIZONTAL_ALIGNMENT_RIGHT, 56)

func _segments(y: float, lit: float, color: Color):
	for i in SEGMENTS:
		play_hud.draw_rect(Rect2(Vector2(BAR_X + i * STEP, y + 3), SEGMENT), color if i < lit else EMPTY)

func _sprite(key: String, at: Vector2, tint: Color = Color.WHITE, flip: bool = false):
	var size = art[key].get_size() * PIXEL
	if flip:
		play_hud.draw_set_transform(Vector2(0, at.y * 2 + size.y), 0.0, Vector2(1, -1))
	play_hud.draw_texture_rect(art[key], Rect2(at, size), false, tint)
	play_hud.draw_set_transform(Vector2.ZERO)

func _text(text: String, at: Vector2, size: int, color: Color, align: int, width: float):
	play_hud.draw_string(FONT, at + Vector2(0, FONT.get_ascent(size)), text, align, width, size, color)

func _frame(canvas: Control, rect: Rect2, back: Color, border: Color):
	canvas.draw_rect(rect, back)
	canvas.draw_rect(rect.grow(-2), border, false, 4.0)

func _draw_button(key: String):
	var panel = zone_panels[key]
	var pressed = is_zone_pressed(key)
	var accent = ACCENTS[key]
	_frame(panel, Rect2(Vector2.ZERO, panel.size), Color(accent, 0.8) if pressed else Color(BACK, 0.45), accent)
	var texture = art["thrust" if key == "thrust" else "left"]
	var size = texture.get_size() * BUTTON_PIXEL
	var tint = Color("#0b1026") if pressed else Color.WHITE if key == "thrust" else accent
	if key == "right":
		panel.draw_set_transform(Vector2(panel.size.x, 0), 0.0, Vector2(-1, 1))
	# Presionado: se hunde un píxel.
	var at = ((panel.size - size) / 2.0).floor() + Vector2(0, BUTTON_PIXEL if pressed else 0)
	panel.draw_texture_rect(texture, Rect2(at, size), false, tint)

# ---------- Táctil ----------

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touches[event.index] = event.position
			touch_visible = true
		else:
			touches.erase(event.index)
		_refresh_zones()
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		_refresh_zones()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_touches()

func clear_touches():
	touches.clear()
	_refresh_zones()

func is_zone_pressed(key: String) -> bool:
	for pos in touches.values():
		if zones.has(key) and zones[key].has_point(pos):
			return true
	return false

func _refresh_zones():
	for key in zone_panels:
		zone_panels[key].visible = touch_visible
		zone_panels[key].modulate.a = 1.0 if is_zone_pressed(key) else 0.75
		zone_panels[key].queue_redraw()

# ---------- Utilidades ----------

func _full_rect(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control
