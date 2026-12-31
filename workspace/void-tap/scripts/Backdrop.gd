extends Node2D

# Viaje por el espacio: nebulosa, estrellas lejanas y cercanas que bajan a distinta
# velocidad, y un astro de vez en cuando. Cada capa se dibuja una sola vez en dos
# copias apiladas; luego solo se mueve la posición de los nodos.

const PixelArt = preload("res://scripts/PixelArt.gd")
const Art = preload("res://scripts/BackdropArt.gd")

const TILE = 2000.0        # lado de cada copia: cubre teléfonos altos y pantallas anchas
const NEBULA_CELLS = 200   # manchas de 10 px
const IDLE_SPEED = 8.0
const CRUISE_SPEED = 90.0
const MAX_BOOST = 2.0
const FACTORS = {"nebula": 0.25, "far": 0.5, "near": 1.3}
const BODY_FACTOR = 0.4
const FADE = 2.5           # segundos para pasar de una paleta a otra

# Una por nivel, en rueda. Sin rojos, dorados ni aqua: esos colores son del juego.
const PALETTES = [
	{"sky": Color("#070a1a"), "nebula": Color("#24366f"), "stars": Color("#c4d2ff"), "body": Color("#3d4e82")},
	{"sky": Color("#0e0719"), "nebula": Color("#452468"), "stars": Color("#e0ccff"), "body": Color("#5d4280")},
	{"sky": Color("#041115"), "nebula": Color("#174652"), "stars": Color("#c6e4ee"), "body": Color("#335c6c")},
	{"sky": Color("#090820"), "nebula": Color("#322d7c"), "stars": Color("#d0ccff"), "body": Color("#4b478c")},
	{"sky": Color("#0a0d14"), "nebula": Color("#34405a"), "stars": Color("#dbe3f2"), "body": Color("#505c74")},
]

var sky: ColorRect  # el fondo liso, lo pone Main
var speed = IDLE_SPEED
var target_speed = IDLE_SPEED
var layers = {}
var body = Sprite2D.new()
var bodies = []
var next_body = 0
var wait = 0.0
var rng = RandomNumberGenerator.new()  # propio: no altera randi()
var _fade: Tween

func setup(sky_rect: ColorRect):
	sky = sky_rect
	texture_filter = TEXTURE_FILTER_NEAREST
	rng.randomize()
	var nebula = _nebula_texture()
	var seeds = {"far": rng.randi(), "near": rng.randi()}
	_add_layer("nebula", func(tile): tile.draw_texture_rect(nebula, Rect2(0, 0, TILE, TILE), false))
	_add_layer("far", _draw_stars.bind(seeds.far, 560, [2.0, 2.0, 3.0], 0.55))
	for art in [Art.GIANT, Art.GALAXY, Art.PLANET, Art.MOON]:
		bodies.append(PixelArt.texture(art, Art.PALETTE))
	body.scale = Vector2(5, 5)
	add_child(body)
	_add_layer("near", _draw_stars.bind(seeds.near, 110, [3.0, 4.0], 0.85))
	_launch_body()
	body.position.y = get_viewport_rect().size.y * 0.25  # en el inicio ya se ve uno
	_paint(PALETTES[0])

# Partida en marcha: más rápido y de otro color en cada nivel.
func cruise(level: int):
	target_speed = CRUISE_SPEED * min(1.0 + (level - 1) * 0.08, MAX_BOOST)
	var palette = PALETTES[(level - 1) % PALETTES.size()]
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(sky, "color", palette.sky, FADE)
	_fade.tween_property(layers.nebula, "modulate", palette.nebula, FADE)
	_fade.tween_property(layers.far, "modulate", palette.stars, FADE)
	_fade.tween_property(layers.near, "modulate", palette.stars, FADE)
	_fade.tween_property(body, "modulate", palette.body, FADE)

func idle():
	target_speed = IDLE_SPEED

func _paint(palette: Dictionary):
	sky.color = palette.sky
	layers.nebula.modulate = palette.nebula
	layers.far.modulate = palette.stars
	layers.near.modulate = palette.stars
	body.modulate = palette.body

func _process(delta):
	speed = lerp(speed, target_speed, 1.0 - exp(-2.0 * delta))
	for key in layers:
		layers[key].position.y = fposmod(layers[key].position.y + speed * FACTORS[key] * delta, TILE)
	if body.visible:
		body.position.y += speed * BODY_FACTOR * delta
		if body.position.y > get_viewport_rect().size.y + 120.0:
			body.visible = false
			wait = rng.randf_range(3.0, 9.0)
	else:
		wait -= delta
		if wait <= 0.0:
			_launch_body()

func _launch_body():
	body.texture = bodies[next_body]
	next_body = (next_body + 1) % bodies.size()
	# A los lados: el centro es donde más se juega.
	var side = rng.randf_range(0.08, 0.28)
	body.position = Vector2(get_viewport_rect().size.x * (side if rng.randf() < 0.5 else 1.0 - side), -120.0).round()
	body.visible = true

func _add_layer(key: String, draw_tile: Callable):
	var layer = Node2D.new()
	layer.position.y = rng.randf_range(0.0, TILE)
	add_child(layer)
	layers[key] = layer
	for i in 2:
		var tile = Node2D.new()
		tile.position = Vector2(-20, -TILE * i)
		tile.draw.connect(func(): draw_tile.call(tile))
		layer.add_child(tile)

func _draw_stars(tile: Node2D, star_seed: int, amount: int, sizes: Array, strength: float):
	var stars = RandomNumberGenerator.new()
	stars.seed = star_seed  # las dos copias salen iguales
	for i in amount:
		var at = Vector2(stars.randf_range(0, TILE), stars.randf_range(10, TILE - 10)).round()
		var size = sizes[stars.randi() % sizes.size()]
		var color = Color(1, 1, 1, stars.randf_range(0.25, 1.0) * strength)
		tile.draw_rect(Rect2(at, Vector2(size, size)), color)
		if stars.randf() < 0.06:  # algunas con destello en cruz
			color.a *= 0.45
			tile.draw_rect(Rect2(at - Vector2(size, 0), Vector2(size * 3, size)), color)
			tile.draw_rect(Rect2(at - Vector2(0, size), Vector2(size, size * 3)), color)

# Manchas en tres tonos. El ruido se recorre en círculo para que arriba y abajo empalmen.
func _nebula_texture() -> ImageTexture:
	var noise = FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.016
	noise.fractal_octaves = 3
	var image = Image.create(NEBULA_CELLS, NEBULA_CELLS, false, Image.FORMAT_RGBA8)
	var ring = NEBULA_CELLS / TAU
	for y in NEBULA_CELLS:
		var turn = Vector2.from_angle(y / ring) * ring
		for x in NEBULA_CELLS:
			var value = noise.get_noise_3d(x, turn.x, turn.y) + (0.025 if (x + y) % 2 else 0.0)  # tramado
			var alpha = 0.5 if value > 0.3 else 0.32 if value > 0.17 else 0.16 if value > 0.04 else 0.0
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)
