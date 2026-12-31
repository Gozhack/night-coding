extends Area2D

# Obstacle for Void-Tap: falls down, ends the run on contact (unless the player has a
# shield). Tracks its closest approach to award a near-miss bonus on a clean pass.

const Art = preload("res://scripts/ObjectArt.gd")

@export var base_min_speed: float = 250.0
@export var base_max_speed: float = 500.0

var speed: float
var size: Vector2 = Vector2(60, 30)
var _player: Node2D = null
var _closest: float = 99999.0  # hueco visible más chico entre nave y obstáculo
var fixed_width: float = 0.0
var killer: bool = false       # el que terminó la partida se resalta
var _t: float = randf()        # desfasa el parpadeo de cada uno
var _kind: int = randi() % (Art.METEOR + 1)
var _frame: int = 0

const NEAR_MISS_GAP = 30.0
const MAX_SPEED_MULTIPLIER = 2.0
const BLINK = 0.3  # segundos por cuadro
var _counted: bool = false

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	texture_repeat = TEXTURE_REPEAT_ENABLED  # la compuerta repite su centro
	var level = 1
	if VoidGameManager:
		level = VoidGameManager.difficulty_level
	var speed_multiplier = min(1.0 + (level - 1) * 0.1, MAX_SPEED_MULTIPLIER)
	speed_multiplier *= VoidGameManager.tuning().speed
	if fixed_width > 0.0:  # parte de un patrón: todas las piezas bajan juntas
		speed = base_min_speed * speed_multiplier
		size = Vector2(fixed_width, 32.0)
	else:
		speed = randf_range(base_min_speed, base_max_speed) * speed_multiplier
		size = Art.random_size()

	# La zona de choque sigue al dibujo, 4 px por dentro. Forma propia: el tamaño varía.
	var shape = RectangleShape2D.new()
	shape.size = size - Vector2(8, 8)
	$CollisionShape2D.shape = shape

	body_entered.connect(_on_body_entered)
	_player = get_tree().get_first_node_in_group("player")

	add_to_group("obstacle")
	if has_node("ColorRect"):
		get_node("ColorRect").visible = false

func gap_to(player: Node2D) -> float:
	var d = (player.global_position - global_position).abs() - size / 2.0
	return d.max(Vector2.ZERO).length() - player.radius

func _physics_process(delta):
	if VoidGameManager and not VoidGameManager.is_playing:
		if killer:
			_t += delta
			queue_redraw()
		return
	position.y += speed * delta
	_t += delta
	if int(_t / BLINK) % 2 != _frame:  # solo se redibuja al cambiar de cuadro
		_frame = 1 - _frame
		queue_redraw()
	if _player and is_instance_valid(_player) and not _counted:
		_closest = min(_closest, gap_to(_player))
		# Se premia en cuanto deja atrás a la nave, donde el jugador está mirando.
		if fixed_width == 0.0 and position.y - size.y / 2.0 > _player.position.y + 40.0:
			_counted = true
			if _closest < NEAR_MISS_GAP:
				VoidGameManager.add_points(2, _player.global_position, "near_miss")

	if position.y > get_viewport().get_visible_rect().size.y + 100:
		queue_free()

func _draw():
	var rect = Rect2(-size / 2.0, size)
	if killer and fmod(_t, 0.2) < 0.1:
		draw_rect(rect, Color.WHITE)
	elif fixed_width > 0.0:
		_draw_gate()
	else:
		draw_texture_rect(Art.obstacle(_kind, size, _frame), rect, false)
	if killer:
		draw_rect(rect.grow(10), Color.WHITE, false, 4.0)

# A escala 2: la repetición usa el tamaño real de la textura.
func _draw_gate():
	var parts = Art.gate(_frame)
	var full = size / Art.PIXEL
	var end = parts[1].get_size()
	draw_set_transform(-size / 2.0, 0.0, Vector2.ONE * Art.PIXEL)
	draw_texture_rect(parts[0], Rect2(end.x, 0, full.x - end.x * 2.0, full.y), true)
	draw_texture_rect(parts[1], Rect2(Vector2.ZERO, end), false)
	draw_texture_rect(parts[1], Rect2(Vector2(full.x - end.x, 0), end), false)
	draw_set_transform(Vector2.ZERO)

func _on_body_entered(body):
	if not (body.is_in_group("player") or body.name == "Player"):
		return
	if VoidGameManager and not VoidGameManager.is_playing:
		return
	_counted = true  # contact -> no near-miss credit
	if body.has_method("hit") and body.hit():
		# Shield absorbed it: pop the obstacle with a shield flash, no death.
		if VoidGameManager:
			VoidGameManager.notify_effect("shield", global_position)
		queue_free()
	elif VoidGameManager:
		killer = true
		z_index = 5
		VoidGameManager.game_over()
