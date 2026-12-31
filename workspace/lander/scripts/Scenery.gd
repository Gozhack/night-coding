extends Node2D

# Escenario: cielo, montañas lejanas, suelo y plataforma. Solo dibuja: la colisión
# la pone Main con los mismos puntos. Lo fijo se dibuja una vez por nivel; las
# estrellas que titilan y las luces de la plataforma van en nodos aparte.

const PixelArt = preload("res://scripts/PixelArt.gd")
const Art = preload("res://scripts/SceneryArt.gd")

const GREEN = Color("#3dff8b")
const PX = 2.0         # un píxel del dibujo, en unidades del mundo
const FAR_PX = 4.0     # lo lejano, más grueso
const STRIP = 8.0      # ancho de los escalones del subsuelo
const OUTSIDE = 3000.0 # el mundo sigue fuera de los bordes
const DETAIL = 700.0   # hasta dónde se ponen detalles fuera de los bordes
const LAYERS = [16.0, 52.0, 120.0, 230.0, 420.0]  # profundidad de cada capa
const BLINK = 0.25     # segundos por cuadro de animación

# Una por nivel, en rueda. soil: de la superficie hacia abajo.
const PALETTES = [
	{"sky": ["#070b1d", "#1d2756"], "far": ["#202a5a", "#192149"], "rim": "#aab6ee",
		"soil": ["#5a648f", "#444c74", "#323859", "#242943", "#191d31"], "gem": "#5ad7ff", "planet": "#8a78c8"},
	{"sky": ["#12070f", "#4a1d2c"], "far": ["#51222f", "#3f1a27"], "rim": "#ffa277",
		"soil": ["#96483a", "#74352f", "#552627", "#3b1a1f", "#281217"], "gem": "#ffd35a", "planet": "#c98a5a"},
	{"sky": ["#041019", "#114052"], "far": ["#15475a", "#103747"], "rim": "#9be6f7",
		"soil": ["#37778f", "#295c72", "#1e4557", "#15313f", "#0e222d"], "gem": "#d08bff", "planet": "#d98aa0"},
	{"sky": ["#0d0619", "#3b1c5a"], "far": ["#422162", "#33194e"], "rim": "#dda6ff",
		"soil": ["#744499", "#593378", "#41255a", "#2d1a40", "#1e112c"], "gem": "#ff7ac0", "planet": "#5f9ad0"},
	{"sky": ["#0d0a08", "#40301f"], "far": ["#483722", "#38291a"], "rim": "#ffdb8c",
		"soil": ["#8c6c3a", "#6c522d", "#4f3b22", "#372919", "#251b11"], "gem": "#ff8a5a", "planet": "#6fa3a0"},
]

var points = PackedVector2Array()
var pad = PackedVector2Array()
var world = Vector2.ZERO
var colors = {}
var rng = RandomNumberGenerator.new()  # propio: no altera randi()
var terrain_seed = 0
var frame = 0
var clock = 0.0
var twinkles = []
var textures = []  # draw_texture no las retiene: sin esto salen en blanco
var sky_layer = Node2D.new()
var pad_layer = Node2D.new()

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(sky_layer)
	add_child(pad_layer)
	sky_layer.draw.connect(_draw_twinkles)
	pad_layer.draw.connect(_draw_lights)

func build(terrain_points: PackedVector2Array, platform: PackedVector2Array, world_size: Vector2, seed_value: int, level: int):
	points = terrain_points
	pad = platform
	world = world_size
	terrain_seed = seed_value
	colors = PALETTES[(level - 1) % PALETTES.size()]
	_place_twinkles()
	queue_redraw()
	sky_layer.queue_redraw()
	pad_layer.queue_redraw()

func _process(delta):
	clock += delta
	if clock >= BLINK:
		clock = fmod(clock, BLINK)
		frame += 1
		sky_layer.queue_redraw()
		pad_layer.queue_redraw()

func _draw():
	if points.is_empty():
		return
	rng.seed = terrain_seed
	textures.clear()
	_draw_sky()
	_draw_mountains(world.y * 0.46, 90.0, Color(colors.far[0]))
	_draw_mountains(world.y * 0.62, 70.0, Color(colors.far[1]))
	_draw_ground()
	_draw_pad()

# ---------- Cielo ----------

func _draw_sky():
	var top = Color(colors.sky[0])
	var low = Color(colors.sky[1])
	draw_rect(Rect2(-OUTSIDE, -OUTSIDE, world.x + OUTSIDE * 2.0, OUTSIDE * 2.0), top)
	var bands = 9
	var start = -260.0
	var height = snappedf((world.y * 0.75 - start) / bands, FAR_PX)
	for i in bands:
		var y = start + i * height
		var color = top.lerp(low, float(i + 1) / bands)
		draw_rect(Rect2(-OUTSIDE, y, world.x + OUTSIDE * 2.0, height if i < bands - 1 else OUTSIDE), color)
	for i in 330:
		var at = _sky_point()
		var size = [2.0, 2.0, 2.0, 3.0, 3.0, 4.0][rng.randi() % 6]
		draw_rect(Rect2(at, Vector2(size, size)), Color(1, 1, 1, rng.randf_range(0.2, 0.65)))

	# Lejos del centro superior (marcador) y de la esquina izquierda (combustible).
	var base = Color(colors.planet)
	var shades = _shades(base.lerp(low, 0.25))
	shades["r"] = base.lightened(0.35)
	shades["s"] = base.darkened(0.15)
	var moon = _shades(Color("#9aa0b8").lerp(low, 0.4))
	var side = rng.randf_range(0.70, 0.76)
	_stamp(PixelArt.texture(Art.PLANET, shades), Vector2(world.x * side, 100.0), FAR_PX)
	# Estas solo se ven en vertical, donde sobra cielo.
	_stamp(PixelArt.texture(Art.MOON, moon), Vector2(world.x * rng.randf_range(0.12, 0.3), 40.0 - world.x * 0.29), FAR_PX * 1.5)

func _sky_point() -> Vector2:
	return Vector2(rng.randf_range(-DETAIL, world.x + DETAIL), rng.randf_range(-1100.0, world.y * 0.6)).snapped(Vector2(PX, PX))

func _place_twinkles():
	rng.seed = terrain_seed + 1
	twinkles.clear()
	for i in 26:
		twinkles.append(_sky_point())

func _draw_twinkles():
	for i in twinkles.size():
		var at = twinkles[i]
		if at.y > _height(at.x) - 170.0:
			continue
		var phase = (frame + i * 3) % 12
		var arm = 4.0 if phase == 0 else (2.0 if phase in [1, 11] else 0.0)
		sky_layer.draw_rect(Rect2(at.x - arm, at.y, PX + arm * 2.0, PX), Color(1, 1, 1, 0.7))
		sky_layer.draw_rect(Rect2(at.x, at.y - arm, PX, PX + arm * 2.0), Color(1, 1, 1, 0.7))

func _draw_mountains(base: float, amplitude: float, color: Color):
	var a = rng.randf_range(0.0, TAU)
	var b = rng.randf_range(0.0, TAU)
	var x = -DETAIL
	while x < world.x + DETAIL:
		# Dos ondas triangulares dan picos, no colinas.
		var h = abs(fposmod(x / 340.0 + a, 2.0) - 1.0) * 0.7 + abs(fposmod(x / 118.0 + b, 2.0) - 1.0) * 0.3
		var y = snappedf(base - (h - 0.5) * 2.0 * amplitude, FAR_PX)
		draw_rect(Rect2(x, y, FAR_PX * 2.0, OUTSIDE - y), color)
		x += FAR_PX * 2.0

# ---------- Suelo ----------

func _draw_ground():
	var soil = colors.soil.map(func(c): return Color(c))
	soil.append(soil[-1].darkened(0.25))
	var line = points.duplicate()
	line.insert(0, Vector2(-OUTSIDE, points[0].y))
	line.append(Vector2(world.x + OUTSIDE, points[-1].y))
	for i in line.size() - 1:
		var p = line[i]
		var q = line[i + 1]
		if q.x - p.x > 0.01:
			draw_colored_polygon(PackedVector2Array([p, q, Vector2(q.x, OUTSIDE), Vector2(p.x, OUTSIDE)]), soil[0])

	# Capas en escalones, cada una más oscura.
	var x = -DETAIL
	while x < world.x + DETAIL:
		var y = snappedf(_lowest(x, x + STRIP), 4.0)
		var tops = LAYERS.map(func(depth): return y + depth + rng.randi_range(0, 2) * 4.0)
		tops.append(OUTSIDE)
		for i in LAYERS.size():
			draw_rect(Rect2(x, tops[i], STRIP, tops[i + 1] - tops[i]), soil[i + 1])
		x += STRIP
	for far_x in [-OUTSIDE, world.x + DETAIL]:
		draw_rect(Rect2(far_x, _lowest(far_x, far_x) + LAYERS[0], OUTSIDE - DETAIL, OUTSIDE), soil[-1])
	_draw_buried(soil)

	# Borde iluminado, siempre hacia adentro: su canto exterior es la colisión.
	var rim = Color(colors.rim)
	for i in line.size() - 1:
		var p = line[i]
		var q = line[i + 1]
		if q.x - p.x > 0.01:
			var drop = Vector2(0, min(4.0 * p.distance_to(q) / (q.x - p.x), 24.0))
			draw_colored_polygon(PackedVector2Array([p, q, q + drop, p + drop]), rim)
		elif p.y != q.y:  # pared: el suelo queda a la derecha si sube, a la izquierda si baja
			var left = p.x if q.y < p.y else p.x - 4.0
			var top = max(min(p.y, q.y), _height(p.x + 4.0 if q.y < p.y else left))  # sin asomar sobre el pico
			draw_rect(Rect2(left, top, 4.0, max(p.y, q.y) + 4.0 - top), rim)

# Piedras, cráteres y cristales, siempre enterrados por completo.
func _draw_buried(soil: Array):
	var gem = Color(colors.gem)
	var gems = {"x": gem.lightened(0.45), "y": gem, "z": gem.darkened(0.4)}
	var kinds = [Art.ROCK, Art.PEBBLES, Art.CRATER, Art.PEBBLES, Art.ROCK]
	var cache = {}
	for i in 230:
		var kind = rng.randi() % kinds.size()
		var deep = rng.randf() < 0.55
		var is_gem = rng.randf() < 0.13
		var art = Art.CRYSTAL if is_gem else kinds[kind]
		var size = Vector2(art[0].length(), art.size()) * PX
		var x = snappedf(rng.randf_range(-DETAIL, world.x + DETAIL), PX)
		var top = _lowest(x, x + size.x)
		var depth = rng.randf_range(130.0, 1100.0) if deep else rng.randf_range(12.0, 130.0)
		if x + size.x > pad[0].x - 6.0 and x < pad[1].x + 6.0 and depth < 50.0:
			continue
		var layer = 0
		while layer < LAYERS.size() and depth > LAYERS[layer]:
			layer += 1
		var key = "gem" if is_gem else "%d-%d" % [kind, layer]
		if not cache.has(key):
			cache[key] = PixelArt.texture(art, gems if is_gem else _shades(soil[layer], 0.24))
		_stamp(cache[key], Vector2(x, snappedf(top + depth, PX)), PX)

# ---------- Plataforma ----------

func _draw_pad():
	var x = pad[0].x
	var y = pad[0].y
	var width = pad[1].x - x
	draw_rect(Rect2(x, y, width, 22), Color("#10131f"))
	draw_rect(Rect2(x, y, width, 4), GREEN)
	draw_rect(Rect2(x, y + 4, width, 2), Color("#e8ecff"))
	# Franjas de aviso, en escalera.
	for row in 4:
		var at = -16.0 + row * PX
		while at < width:
			var from = max(at, 0.0)
			var to = min(at + 8.0, width)
			if to > from:
				draw_rect(Rect2(x + from, y + 14 - row * PX, to - from, PX), Color("#ffe14d"))
			at += 16.0
	draw_rect(Rect2(x, y + 16, width, 6), Color("#6b7391"))
	draw_rect(Rect2(x, y + 20, width, 2), Color("#3c4260"))

func _draw_lights():
	if pad.is_empty():
		return
	var x = pad[0].x
	var y = pad[0].y
	var width = pad[1].x - x
	# Haz tenue: ayuda a encontrar la meta desde arriba.
	for i in 6:
		pad_layer.draw_rect(Rect2(x, y - (i + 1) * 20.0, width, 20.0), Color(GREEN, 0.13 * (1.0 - i / 6.0) * (1.0 if frame % 4 < 2 else 0.75)))
	# Luces que corren de las orillas al centro.
	var count = max(3, int(width / 14.0))
	for i in count:
		var from_edge = min(i, count - 1 - i)
		var on = (frame - from_edge) % 3 == 0
		var at = snappedf(x + 2.0 + (width - 8.0) * i / (count - 1), 1.0)
		pad_layer.draw_rect(Rect2(at, y + 17, 4, 4), GREEN if on else Color("#1c5a3c"))

# ---------- Utilidades ----------

func _stamp(texture: Texture2D, at: Vector2, pixel: float):
	textures.append(texture)
	draw_texture_rect(texture, Rect2(at, texture.get_size() * pixel), false)

func _shades(base: Color, step: float = 0.22) -> Dictionary:
	return {"a": base.lightened(step), "b": base, "c": base.darkened(step), "d": base.darkened(step * 2.0)}

# El punto más hondo de la superficie entre dos x (y crece hacia abajo).
func _lowest(from: float, to: float) -> float:
	var y = max(_height(from), _height(to))
	for p in points:
		if p.x >= from and p.x <= to:
			y = max(y, p.y)
	return y

func _height(x: float) -> float:
	if x <= points[0].x:
		return points[0].y
	for i in range(1, points.size()):
		if x <= points[i].x and points[i].x > points[i - 1].x:
			return remap(x, points[i - 1].x, points[i].x, points[i - 1].y, points[i].y)
	return points[-1].y
