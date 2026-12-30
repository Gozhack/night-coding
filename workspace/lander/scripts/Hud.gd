extends CanvasLayer

# HUD, pantalla de inicio y controles táctiles. Se dibuja en coordenadas de pantalla,
# separado del mundo, y se reacomoda cuando cambia el tamaño de la ventana.

signal play_requested
signal menu_requested

const LandingClassifier = preload("res://scripts/LandingClassifier.gd")
const PORTRAIT_SCALE = 1.8  # en vertical el lienzo se ve mucho más chico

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
var menu_button: Button
var start_panel: Control
var start_box: VBoxContainer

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

	start_panel = _full_rect(Control.new())
	add_child(start_panel)
	var dim = _full_rect(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.65)
	start_panel.add_child(dim)
	start_box = VBoxContainer.new()
	start_box.add_theme_constant_override("separation", 24)
	start_panel.add_child(start_box)
	var title = _label(start_box)
	title.text = "LANDER"
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color("#38bdf8")
	var help = _label(start_box)
	help.name = "Help"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.text = "Aterriza despacio en la plataforma VERDE\nTeclado: flechas o A / D, y W o espacio para frenar\nTeléfono: botones en pantalla\nCuida el combustible"
	var play = Button.new()
	play.name = "Play"
	play.text = "START"
	play.focus_mode = Control.FOCUS_NONE
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func(): play_requested.emit())
	start_box.add_child(play)

	# Al final, para quedar por encima de la pantalla de inicio.
	menu_button = Button.new()
	menu_button.text = "Menu"
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.pressed.connect(func(): menu_requested.emit())
	add_child(menu_button)

func ui_scale() -> float:
	var size = get_viewport().get_visible_rect().size
	return PORTRAIT_SCALE if size.y > size.x else 1.0

func layout():
	var size = get_viewport().get_visible_rect().size
	var u = ui_scale()
	var m = 16.0 * u

	fuel_back.position = Vector2(m, m)
	fuel_back.size = Vector2(160, 18) * u
	fuel_fill.position = fuel_back.position
	fuel_fill.size.y = fuel_back.size.y
	for item in [[fuel_label, 38], [speed_label, 62], [level_label, 86]]:
		_font(item[0], 18 * u)
		item[0].position = Vector2(m, item[1] * u)
	_font(score_label, 22 * u)
	score_label.size = Vector2(300 * u, 60 * u)
	score_label.position = Vector2((size.x - 300 * u) / 2.0, m)

	_font(menu_button, 18 * u)
	menu_button.size = Vector2(110, 44) * u
	menu_button.position = Vector2(size.x - 110 * u - m, m)

	var s = 120.0 * u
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

	_font(start_box.get_node("Title"), 72 * u)
	_font(start_box.get_node("Help"), 22 * u)
	var play = start_box.get_node("Play")
	_font(play, 28 * u)
	play.custom_minimum_size = Vector2(240, 76) * u
	start_box.reset_size()
	start_box.size = start_box.get_combined_minimum_size()
	start_box.position = (size - start_box.size) / 2.0

func show_start():
	start_panel.visible = true
	play_hud.visible = false
	clear_touches()

func show_play():
	start_panel.visible = false
	play_hud.visible = true
	clear_touches()

func update_values(ship, level: int, score: int, best: int):
	var ratio = ship.fuel / ship.max_fuel
	fuel_fill.size.x = fuel_back.size.x * ratio
	fuel_fill.color = Color.GREEN if ratio > 0.2 else Color.RED
	fuel_label.text = "FUEL: %.0f%%" % (ratio * 100.0)
	speed_label.text = "V: %.0f px/s" % abs(ship.velocity.y)
	speed_label.modulate = Color.GREEN if abs(ship.velocity.y) <= LandingClassifier.MAX_SPEED else Color.ORANGE_RED
	level_label.text = "LEVEL: %d" % level
	score_label.text = "SCORE: %d\nBEST: %d" % [score, best]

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
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _font(control: Control, size: float):
	control.add_theme_font_size_override("font_size", int(size))
