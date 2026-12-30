extends Node2D

# Void-Tap: flujo de la partida, efectos y temblor de cámara.

const Screens = preload("res://scripts/Screens.gd")
const HELP = "Arrastra el dedo en cualquier parte: la nave copia el movimiento.\nTambién con ratón, flechas o WASD.\nEsquiva lo ROJO. Agarra lo CELESTE (+5). DORADO = escudo.\nPasar rozando un obstáculo da +2."
const DEATH_DELAY = 0.9  # deja ver qué te golpeó

var screens: CanvasLayer
var shake_intensity: float = 0.0
var shake_decay: float = 5.0
var _death_timer: float = -1.0

@onready var spawner: Node2D = $Spawner
@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player
@onready var background: ColorRect = $Background

func _ready():
	background.color = Color("#0a0a0a")
	VoidGameManager.player_died.connect(_on_player_died)
	VoidGameManager.score_updated.connect(_on_score_updated)
	VoidGameManager.level_up.connect(_on_level_up)
	VoidGameManager.effect.connect(_on_effect)
	screens = Screens.new()
	screens.setup("VOID-TAP", Color("#00ffcc"), HELP, start_game)
	add_child(screens)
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
	background.size = get_viewport_rect().size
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
	_burst(player.global_position, Color("#ff2244"), 40)
	shake_intensity = 15.0
	_death_timer = DEATH_DELAY

func _show_game_over():
	var points = VoidGameManager.score()
	var best = "Récord: %d" % VoidGameManager.high_score
	if VoidGameManager.is_new_best:
		best = "¡NUEVO RÉCORD!"
	elif points < VoidGameManager.high_score:
		best += "  (te faltaron %d)" % (VoidGameManager.high_score - points)
	screens.show_over("GOLPE", Color("#ff2244"), "Puntos: %d\nAguantaste %d segundos\n%s" % [
		points, int(VoidGameManager.survival_time), best])

func _on_score_updated(score, high_score):
	screens.hud_label.text = "PUNTOS %d    RÉCORD %d    NIVEL %d" % [score, high_score, VoidGameManager.difficulty_level]

func _on_level_up(level):
	screens.message_label.text = "NIVEL %d" % level
	screens.message_label.modulate = Color("#00ffff")
	create_tween().tween_property(screens.message_label, "modulate:a", 0.0, 1.5).set_delay(0.8)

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
	p.initial_velocity_max = 220.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	var g = Gradient.new()
	g.colors = PackedColorArray([color, Color(color.r, color.g, color.b, 0.0)])
	p.color_ramp = g
	add_child(p)
	p.finished.connect(p.queue_free)

func _popup(text: String, pos: Vector2, color: Color):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 28)
	l.modulate = color
	l.z_index = 100
	l.position = pos - Vector2(20, 20)
	add_child(l)
	var tw = create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)
