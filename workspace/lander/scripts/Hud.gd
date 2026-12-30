extends CanvasLayer

# Indicadores y controles táctiles. Se dibuja en coordenadas de pantalla,
# separado del mundo, y se reacomoda cuando cambia el tamaño de la ventana.

const FONT = preload("res://fonts/arcade.ttf")

var touches = {}  # índice de dedo -> posición
var zones = {}    # "left" | "right" | "thrust" -> Rect2
var zone_panels = {}
var touch_visible = false

var play_hud: Control
var fuel_back: ColorRect
var fuel_fill: ColorRect
var fuel_label: Label
var speed_label: Label
var level_label: Label
var score_label: Label

func _ready():
	touch_visible = DisplayServer.is_touchscreen_available()
	_build()
	get_viewport().size_changed.connect(layout)
	layout()

func _build():
	play_hud = _full_rect(Control.new())
	add_child(play_hud)
	fuel_back = ColorRect.new()
	fuel_back.color = Color(0.3, 0.3, 0.3)
	fuel_fill = ColorRect.new()
	for rect in [fuel_back, fuel_fill]:
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		play_hud.add_child(rect)
	fuel_label = _label(play_hud)
	speed_label = _label(play_hud)
	level_label = _label(play_hud)
	score_label = _label(play_hud)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for key in ["left", "right", "thrust"]:
		var panel = Panel.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		play_hud.add_child(panel)
		var arrow = Polygon2D.new()
		arrow.name = "Arrow"
		arrow.color = Color.WHITE
		panel.add_child(arrow)
		zone_panels[key] = panel

func layout():
	var size = get_viewport().get_visible_rect().size
	var m = 16.0

	fuel_back.position = Vector2(m, m)
	fuel_back.size = Vector2(160, 18)
	fuel_fill.position = fuel_back.position
	fuel_fill.size.y = fuel_back.size.y
	for item in [[fuel_label, 40], [speed_label, 70], [level_label, 100]]:
		_font(item[0], 24)
		item[0].position = Vector2(m, item[1])
	_font(score_label, 24)
	score_label.size = Vector2(300, 60)
	score_label.position = Vector2((size.x - 300) / 2.0 + (30.0 if size.y > size.x else 0.0), m)

	var s = 120.0
	var y = size.y - s - m
	zones = {
		"left": Rect2(m, y, s, s),
		"right": Rect2(m * 2 + s, y, s, s),
		"thrust": Rect2(size.x - s - m, y, s, s),
	}
	var turns = {"left": -PI / 2, "right": PI / 2, "thrust": 0.0}
	for key in zones:
		var panel = zone_panels[key]
		panel.position = zones[key].position
		panel.size = zones[key].size
		var arrow = panel.get_node("Arrow")
		arrow.position = panel.size / 2.0
		arrow.rotation = turns[key]
		arrow.polygon = PackedVector2Array([Vector2(0, -0.22) * s, Vector2(0.22, 0.18) * s, Vector2(-0.22, 0.18) * s])
	_refresh_zones()

func show_play(visible_now: bool):
	play_hud.visible = visible_now
	clear_touches()

func update_values(ship, level: int, score: int, best: int, ships: int, max_speed: float):
	var ratio = ship.fuel / ship.max_fuel
	fuel_fill.size.x = fuel_back.size.x * ratio
	fuel_fill.color = Color.GREEN if ratio > 0.2 else Color.RED
	fuel_label.text = "COMBUSTIBLE %.0f%%" % (ratio * 100.0)
	speed_label.text = "VELOCIDAD %.0f/%.0f" % [abs(ship.velocity.y), max_speed]
	speed_label.modulate = Color.GREEN if abs(ship.velocity.y) <= max_speed else Color.ORANGE_RED
	level_label.text = "NIVEL %d  NAVES %s" % [level, "♥".repeat(ships)]
	score_label.text = "PUNTOS %d\nRÉCORD %d" % [score, best]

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
		zone_panels[key].modulate.a = 0.9 if is_zone_pressed(key) else 0.45

# ---------- Utilidades ----------

func _full_rect(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control

func _label(parent: Node) -> Label:
	var label = Label.new()
	label.add_theme_font_override("font", FONT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _font(control: Control, size: float):
	control.add_theme_font_size_override("font_size", int(size))
