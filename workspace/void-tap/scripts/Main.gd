extends Node2D

# Void-Tap: flujo de la partida, efectos y temblor de cámara.

const Screens = preload("res://scripts/Screens.gd")
const Hud = preload("res://scripts/Hud.gd")
const ObjectArt = preload("res://scripts/ObjectArt.gd")
const HELP = "Arrastra, haz clic o usa flechas\nEsquiva lo ROJO, agarra lo CELESTE (+5)\nDORADO = escudo. Rozar da +2"
const DEATH_DELAY = 0.9  # deja ver qué te golpeó

const SHAKE_MARGIN = 20.0  # el fondo sobresale para que el temblor no enseñe la orilla

var screens: CanvasLayer
var hud: CanvasLayer
var _message: Tween
var shake_intensity: float = 0.0
var shake_decay: float = 5.0
var _death_timer: float = -1.0

@onready var spawner: Node2D = $Spawner
@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player
@onready var backdrop: Node2D = $Backdrop
@onready var background: ColorRect = $Background

func _ready():
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE  # si no, se queda con los clics
	background.position = -Vector2.ONE * SHAKE_MARGIN
	backdrop.setup(background)
	VoidGameManager.player_died.connect(_on_player_died)
	VoidGameManager.score_updated.connect(_on_score_updated)
	VoidGameManager.level_up.connect(_on_level_up)
	VoidGameManager.effect.connect(_on_effect)
	screens = Screens.new()
	screens.setup("VOID-TAP", Color("#00ffcc"), HELP, start_game, VoidGameManager.arcade)
	add_child(screens)
	hud = Hud.new()
	add_child(hud)
	# El marcador reemplaza a la etiqueta común y se ve cuando ella se vería.
	hud.visible = screens.hud_label.visible
	screens.hud_label.visibility_changed.connect(func(): hud.visible = screens.hud_label.visible)
	screens.message_label.offset_top = 120
	screens.message_label.add_theme_font_size_override("font_size", 34)
	player.reset()
	player.enabled = false

func start_game():
	for child in get_children():
		if child is Area2D:
			child.queue_free()
	_death_timer = -1.0
	screens.show_play()
	player.reset()
	AudioManager.resume_audio()  # el navegador exige un gesto antes del sonido
	VoidGameManager.start_game()
	spawner.start_spawning()

func _process(delta):
	if screens.mode != Screens.Mode.PLAY:
		ObjectArt.warm()
	background.size = get_viewport_rect().size + Vector2.ONE * SHAKE_MARGIN * 2.0
	if shake_intensity > 0.1:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_intensity
		shake_intensity = lerp(shake_intensity, 0.0, shake_decay * delta)
	else:
		shake_intensity = 0.0
		camera.offset = Vector2.ZERO
	if _death_timer > 0.0:
		_death_timer -= delta
		if _death_timer <= 0.0:
			_show_game_over()

func _on_player_died():
	player.enabled = false
	spawner.stop_spawning()
	backdrop.idle()
	_flash()
	_burst(player.global_position, Color("#ff2244"), 16)  # la nave pone su explosión
	shake_intensity = 15.0
	_death_timer = DEATH_DELAY

func _show_game_over():
	screens.show_over("GOLPE", Color("#ff3355"), "AGUANTASTE %d SEGUNDOS\n%s" % [
		int(VoidGameManager.survival_time), VoidGameManager.arcade.summary(VoidGameManager.score())])

func _on_score_updated(score, high_score):
	hud.update_values(score, high_score, VoidGameManager.difficulty_level)

func _on_level_up(level):
	backdrop.cruise(level)
	hud.update_values(VoidGameManager.score(), VoidGameManager.arcade.high_score(), level)
	var label = screens.message_label
	label.text = "NIVEL %d" % level if level == 1 else "¡NIVEL %d!\nMÁS RÁPIDO" % level
	label.modulate = Color("#e8ecff")
	if _message:
		_message.kill()
	_message = create_tween()
	for i in 3:  # parpadeo a golpes
		_message.tween_property(label, "modulate:a", 0.25, 0.0).set_delay(0.15)
		_message.tween_property(label, "modulate:a", 1.0, 0.0).set_delay(0.1)
	_message.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.7)

# --- Juice (orbs, shields, near-misses, death) ---

func _on_effect(kind: String, world_pos: Vector2):
	match kind:
		"collect":
			_burst(world_pos, Color("#00ffcc"), 16)
			_popup("+5", world_pos, Color("#00ffcc"))
		"shield":
			_burst(world_pos, Color("#ffcc33"), 24)
			_popup("ESCUDO", world_pos, Color("#ffcc33"))
		"near_miss":
			_popup("+2 ¡CERCA!", world_pos + Vector2(0, -40), Color("#aaffff"))

# Cuadritos que se apagan por pasos, como en una consola vieja.
func _burst(pos: Vector2, color: Color, amount: int = 18):
	var p = CPUParticles2D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 260.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	var g = Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 0.85])
	g.colors = PackedColorArray([Color.WHITE, color, Color(color, 0.6), Color(color, 0.25)])
	p.color_ramp = g
	add_child(p)
	p.finished.connect(p.queue_free)

func _popup(text: String, pos: Vector2, color: Color):
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", Screens.FONT)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_outline_color", Color("#0b1026"))
	l.add_theme_constant_override("outline_size", 8)
	l.modulate = color
	l.z_index = 100
	add_child(l)
	# Centrado sobre el punto, sin salirse por los lados.
	var width = l.get_minimum_size().x
	l.position = Vector2(clamp(pos.x - width / 2.0, 8.0, get_viewport_rect().size.x - width - 8.0), pos.y - 30.0).round()
	var tw = create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.tween_callback(l.queue_free)

# Destello de pantalla completa, muy breve.
func _flash():
	var light = ColorRect.new()
	light.color = Color(1, 1, 1, 0.45)
	light.size = background.size
	light.position = background.position
	light.z_index = 50
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(light)
	var tw = create_tween()
	tw.tween_property(light, "color:a", 0.0, 0.18)
	tw.tween_callback(light.queue_free)
