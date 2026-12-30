extends CharacterBody2D

# Player for Void-Tap: relative drag (the finger never covers the ship), smooth movement, screen clamping, procedural drawing,
# and a shield power-up that absorbs one hit.

const DRAG_GAIN = 1.2      # la nave avanza un poco más que el dedo
const KEY_SPEED = 620.0
const MAX_SPEED = 2400.0   # sin tope, un salto podía atravesar obstáculos
const FOLLOW = 18.0

var enabled: bool = false
var _finger: int = -1

var target_position: Vector2
var screen_size: Vector2
var radius: float = 25.0
var trail: CPUParticles2D
var has_shield: bool = false

func _ready():
	screen_size = get_viewport_rect().size
	target_position = position
	add_to_group("player")
	_setup_trail()

func _setup_trail():
	trail = CPUParticles2D.new()
	add_child(trail)
	trail.show_behind_parent = true

	trail.amount = 20
	trail.lifetime = 0.5
	trail.explosiveness = 0.0
	trail.randomness = 0.5
	trail.local_coords = false
	trail.draw_order = CPUParticles2D.DRAW_ORDER_LIFETIME
	trail.spread = 180.0
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = 10.0
	trail.initial_velocity_max = 30.0
	trail.scale_amount_min = 5.0
	trail.scale_amount_max = 10.0

	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color("#00ffcc"), Color("#00ffcc", 0.0)])  # Gradient.new() trae negro y blanco
	trail.color_ramp = gradient
	trail.emitting = true

	if has_node("ColorRect"):
		get_node("ColorRect").visible = false

func give_shield():
	has_shield = true
	queue_redraw()

# Returns true if a shield absorbed the hit (player survives), false otherwise.
func hit() -> bool:
	if has_shield:
		has_shield = false
		queue_redraw()
		return true
	return false

func reset():
	screen_size = get_viewport_rect().size
	position = Vector2(screen_size.x / 2.0, screen_size.y * 0.8)
	target_position = position
	has_shield = false
	enabled = true
	_finger = -1
	queue_redraw()

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			drag(event.relative)

# Ratón: la nave va a donde haces clic y sigue al cursor mientras lo mantienes.
# Es "unhandled" para que un clic en PAUSA no mueva la nave.
func _unhandled_input(event):
	if not enabled or not event is InputEventMouse or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var clicked = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var held = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if clicked or held:
		target_position = _inside(event.position)

func drag(relative: Vector2):
	if enabled:
		target_position = _inside(target_position + relative * DRAG_GAIN)

func _inside(at: Vector2) -> Vector2:
	var margin = Vector2(radius, radius)
	return at.clamp(margin, screen_size - margin)

func _keys() -> Vector2:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	direction.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	return direction.limit_length(1.0)

func _physics_process(delta):
	if not enabled:
		return
	screen_size = get_viewport_rect().size
	target_position = _inside(target_position + _keys() * KEY_SPEED * delta)
	var step = (target_position - position) * (1.0 - exp(-FOLLOW * delta))
	position = _inside(position + step.limit_length(MAX_SPEED * delta))

func _draw():
	draw_circle(Vector2.ZERO, radius, Color("#00ffcc"))
	draw_circle(Vector2.ZERO, radius * 0.7, Color("#aaffff", 0.5))
	if has_shield:
		draw_arc(Vector2.ZERO, radius + 10.0, 0.0, TAU, 28, Color("#ffcc33", 0.9), 3.0)
