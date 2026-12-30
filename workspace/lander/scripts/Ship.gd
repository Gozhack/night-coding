extends CharacterBody2D

# Nave: física, combustible y dibujo. No sabe nada del nivel ni del HUD: Main le pasa
# los controles y decide qué significa cada contacto.

const THRUST = 250.0
const LATERAL_SPEED = 150.0
const FUEL_BURN_RATE = 20.0  # unidades por segundo
const HALF_SIZE = Vector2(10, 15)

const COLOR_NORMAL = Color(0.75, 0.75, 0.75)
const COLOR_SUCCESS = Color(0.0, 1.0, 0.0)
const COLOR_CRASH = Color(1.0, 0.0, 0.0)

var body_points = PackedVector2Array([Vector2(0, -15), Vector2(10, 10), Vector2(-10, 10)])
var flame_points = PackedVector2Array([Vector2(-5, 12), Vector2(0, 24), Vector2(5, 12)])

var gravity = 100.0  # según la dificultad
var max_fuel = 100.0
var fuel = 100.0
var is_thrusting = false
var color = COLOR_NORMAL

func reset(start: Vector2, fuel_capacity: float) -> void:
	position = start
	velocity = Vector2.ZERO
	max_fuel = fuel_capacity
	fuel = fuel_capacity
	is_thrusting = false
	color = COLOR_NORMAL
	queue_redraw()

# Avanza un paso de física. Devuelve el choque, o null. `velocity` sigue siendo la del
# impacto: move_and_collide no la modifica (move_and_slide sí, y ocultaba los choques).
func step(delta: float, thrust: bool, lateral: float, world_width: float) -> KinematicCollision2D:
	is_thrusting = thrust and fuel > 0.0
	velocity.y += gravity * delta
	if is_thrusting:
		velocity.y -= THRUST * delta
		fuel = max(fuel - FUEL_BURN_RATE * delta, 0.0)
	velocity.x = clamp(lateral, -1.0, 1.0) * LATERAL_SPEED

	var collision = move_and_collide(velocity * delta)

	# Los bordes frenan la nave; dar la vuelta podía meterla dentro de un risco.
	position.x = clamp(position.x, HALF_SIZE.x, world_width - HALF_SIZE.x)
	if position.y < HALF_SIZE.y:
		position.y = HALF_SIZE.y
		velocity.y = max(velocity.y, 0.0)
	queue_redraw()
	return collision

func finish(success: bool) -> void:
	is_thrusting = false
	color = COLOR_SUCCESS if success else COLOR_CRASH
	queue_redraw()

func _draw():
	draw_colored_polygon(body_points, color)
	var outline = body_points.duplicate()
	outline.append(body_points[0])
	draw_polyline(outline, Color.WHITE, 1.0, true)
	if is_thrusting:
		draw_colored_polygon(flame_points, Color(1.0, 0.68, 0.2))
		draw_polyline(flame_points, Color(1.0, 0.94, 0.4), 1.0, true)
