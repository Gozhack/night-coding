extends CanvasLayer

# Pantallas comunes: inicio, pausa, fin de partida y barra superior.
# Este archivo es idéntico en los 4 juegos (cada uno es un proyecto aparte);
# scripts/run-tests.sh falla si las copias difieren.

enum Mode { START, PLAY, PAUSED, OVER }

const LANDSCAPE = Vector2i(1152, 648)
const PORTRAIT = Vector2i(648, 1152)

var mode = Mode.START
var game_title = ""
var accent = Color.WHITE
var help = ""
var on_play: Callable     # empieza una partida nueva
var primary: Callable     # lo que hace el botón principal (y Enter)

var panel: Control
var title_label: Label
var body_label: Label
var buttons: VBoxContainer
var pause_button: Button
var hud_label: Label
var message_label: Label

func setup(title: String, color: Color, help_text: String, play: Callable):
	game_title = title
	accent = color
	help = help_text
	on_play = play

func _ready():
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_tree().root.size_changed.connect(fit)
	fit()
	show_start()

# En vertical se usa un lienzo más angosto, para que todo se vea grande en el teléfono.
func fit():
	var root = get_tree().root
	var base = PORTRAIT if root.size.y > root.size.x else LANDSCAPE
	if root.content_scale_size != base:
		root.content_scale_size = base
	body_label.custom_minimum_size.x = min(get_viewport().get_visible_rect().size.x - 60.0, 700.0)

func _build():
	hud_label = _label(self, 26)
	hud_label.position = Vector2(16, 12)
	message_label = _label(self, 24)
	message_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message_label.offset_top = 64
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	pause_button = _button("PAUSA", 20, Vector2(110, 48))
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -126
	pause_button.offset_right = -16
	pause_button.offset_top = 12
	pause_button.offset_bottom = 60
	pause_button.pressed.connect(toggle_pause)
	add_child(pause_button)

	panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var dim = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	title_label = _label(box, 68)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label = _label(box, 25)
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(buttons)

func _label(parent: Node, size: int) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label

func _button(text: String, size: int, dims: Vector2) -> Button:
	var button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE  # espacio y flechas son del juego
	button.custom_minimum_size = dims
	button.add_theme_font_size_override("font_size", size)
	return button

# ---------- Cambios de pantalla ----------

func show_start():
	get_tree().paused = false
	_open(Mode.START, game_title, accent, help, [["JUGAR", on_play], ["SALIR", exit_game]])

func show_play():
	get_tree().paused = false
	mode = Mode.PLAY
	panel.visible = false
	pause_button.visible = true
	hud_label.visible = true
	message_label.visible = true

func show_over(title: String, color: Color, body: String, primary_text: String = "REINTENTAR", action: Callable = Callable()):
	var go = action if action.is_valid() else on_play
	_open(Mode.OVER, title, color, body, [[primary_text, go], ["SALIR", exit_game]])

func toggle_pause():
	if mode == Mode.PLAY:
		get_tree().paused = true
		_open(Mode.PAUSED, "PAUSA", accent, help,
			[["CONTINUAR", show_play], ["REINICIAR", on_play], ["SALIR", exit_game]])
	elif mode == Mode.PAUSED:
		show_play()

func _open(new_mode: int, title: String, color: Color, body: String, options: Array):
	mode = new_mode
	title_label.text = title
	title_label.modulate = color
	body_label.text = body
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	for i in options.size():
		var button = _button(options[i][0], 28 if i == 0 else 22, Vector2(280, 74 if i == 0 else 58))
		if i == 0:
			var box = StyleBoxFlat.new()
			box.bg_color = accent.darkened(0.55)
			box.set_corner_radius_all(12)
			for style in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(style, box)
		button.pressed.connect(options[i][1])
		buttons.add_child(button)
	primary = options[0][1]
	panel.visible = true
	pause_button.visible = false
	hud_label.visible = false
	message_label.visible = false

func exit_game():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '../index.html'")
	else:
		get_tree().quit()

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		toggle_pause()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and mode != Mode.PLAY:
		primary.call()

# Si cambias de app o de pestaña, el juego te espera.
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready() and mode == Mode.PLAY:
		toggle_pause()
