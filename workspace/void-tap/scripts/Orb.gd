extends Area2D

# Collectible orb. Cyan crystal = +points (risk/reward), golden emblem = shield power-up.
# Falls from the top; the player grabs it by overlapping.

const Art = preload("res://scripts/ObjectArt.gd")
const FRAME_TIME = 0.12

@export var is_shield: bool = false

var speed: float = 180.0
var radius: float = 20.0
var _t: float = 0.0
var _frame: int = 0

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	body_entered.connect(_on_body_entered)
	if is_shield:
		speed = 140.0

func _physics_process(delta):
	if VoidGameManager and not VoidGameManager.is_playing:
		return
	_t += delta
	position.y += speed * delta
	var now = int(_t / FRAME_TIME) % (12 if is_shield else 4)
	if now != _frame:
		_frame = now
		queue_redraw()
	if position.y > get_viewport().get_visible_rect().size.y + 60:
		queue_free()

func _draw():
	# El escudo brilla en 4 cuadros y descansa el resto.
	var texture = Art.orb(is_shield, min(_frame, 4))
	var extent = texture.get_size() * Art.PIXEL
	draw_texture_rect(texture, Rect2(-extent / 2.0, extent), false)

func _on_body_entered(body):
	if not (body.is_in_group("player") or body.name == "Player"):
		return
	if is_shield:
		if body.has_method("give_shield"):
			body.give_shield()
		if VoidGameManager:
			VoidGameManager.grant_shield(global_position)
	elif VoidGameManager:
		VoidGameManager.add_points(5, global_position, "collect")
	queue_free()
