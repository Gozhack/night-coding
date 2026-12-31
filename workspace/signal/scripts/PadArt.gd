# Dibujo de los botones: tapa de plástico sobre un aro de metal, con su símbolo.
# Se arma como texto (ver PixelArt.gd) para el número exacto de píxeles que cabe en
# el botón; así cada píxel mide siempre un número entero de unidades.

const PixelArt = preload("res://scripts/PixelArt.gd")

const HALO = 3     # píxeles que sale el halo del botón encendido
const RING = 4     # aro de metal
const RISE = 4     # lo que sobresale la tapa apagada; encendida, se hunde
const METAL = {
	"k": Color("#060916"), "m": Color("#5b6799"), "h": Color("#9aa6d6"), "n": Color("#333d66"),
	"w": Color.WHITE, "K": Color("#0b1026"),
}

static var cache = {}

# Lado de cada píxel del dibujo para un botón de ese tamaño.
static func pixel(side: float) -> int:
	return clampi(int(side / 52.0), 1, 6)

# {"off", "on"}: la textura encendida lleva HALO píxeles de más por lado.
static func textures(shape: int, color: Color, side: float) -> Dictionary:
	var count = int(side) / pixel(side)
	var key = [shape, color, count]
	if not cache.has(key):
		cache[key] = {
			"off": PixelArt.texture(_rows(shape, count, false), _palette(color, false)),
			"on": PixelArt.texture(_rows(shape, count, true), _palette(color, true)),
		}
	return cache[key]

static func _palette(color: Color, lit: bool) -> Dictionary:
	var tones = METAL.duplicate()
	if lit:
		tones.merge({
			"c": color, "l": color.lerp(Color.WHITE, 0.3), "b": color.lerp(Color.WHITE, 0.75), "d": color.darkened(0.2),
			"m": color, "h": color.lerp(Color.WHITE, 0.6), "n": color.darkened(0.3),
			"1": Color(color, 0.6), "2": Color(color, 0.35), "3": Color(color, 0.15),
		}, true)
	else:
		tones.merge({
			"c": color.darkened(0.62), "l": color.darkened(0.54), "b": color.darkened(0.25), "d": color.darkened(0.72),
			"s": color.darkened(0.82), "S": color.darkened(0.1), "e": color.darkened(0.84),
		})
	return tones

static func _rows(shape: int, count: int, lit: bool) -> Array:
	var margin = HALO if lit else 0
	var half = count / 2.0
	var cap = half - RING - 1.0                      # medio ancho de la tapa
	var center = Vector2(half, half + (0.0 if lit else -RISE / 2.0))
	var tall = Vector2(cap, cap - (0.0 if lit else RISE / 2.0))
	var symbol = floorf(count * 0.19)
	var rows = []
	for y in range(-margin, count + margin):
		var row = ""
		for x in range(-margin, count + margin):
			var at = Vector2(x + 0.5, y + 0.5)
			var out = _edge(at - Vector2(half, half), Vector2(half, half), 9.0)
			if out > 0.0:
				var step = ceili(out)
				row += str(step) if lit and step <= HALO else "."
			else:
				row += _inside(shape, at, center, tall, -out, symbol, count, lit)
		rows.append(row)
	return rows

static func _inside(shape: int, at: Vector2, center: Vector2, tall: Vector2, depth: float, symbol: float, count: int, lit: bool) -> String:
	if depth < 1.0:
		return "h" if lit else "k"
	if depth < RING:
		var light = at.x + at.y
		return "h" if light < count * 0.75 else "n" if light > count * 1.25 else "m"
	var from = at - center
	var top = -_edge(from, tall, 6.0)
	if top < 0.0:
		# Canto de la tapa levantada; lo demás es el hueco.
		return "s" if not lit and _edge(from - Vector2(0, RISE), tall, 6.0) <= 0.0 else "k"
	var mark = _symbol(shape, from, symbol)
	if mark <= 0.0:
		return "w" if lit else "S"
	if mark <= 2.0:
		return "K" if lit else "e"
	if top < 1.0:
		return "b" if lit or from.y < 0.0 else "d"
	if lit:
		return "l" if from.length() < symbol * 1.75 or top < 2.0 else "c"
	# Brillo del plástico: una raya arriba a la izquierda.
	if top >= 3.0 and top < 4.0 and from.y < 0.0 and from.x < tall.x * 0.1 and from.x + from.y < -tall.x * 0.55:
		return "b"
	return "l" if from.y < -tall.y * 0.35 else "d" if from.y > tall.y * 0.72 else "c"

# Distancia a la orilla de un rectángulo redondeado (negativa = dentro).
static func _edge(at: Vector2, half: Vector2, radius: float) -> float:
	var q = at.abs() - half + Vector2.ONE * radius
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius

# Distancia aproximada al símbolo, en píxeles (0 o menos = dentro).
static func _symbol(shape: int, at: Vector2, radius: float) -> float:
	match shape:
		0: return at.length() - radius + 0.4  # sin puntas de un píxel
		1:
			var side = (absf(at.x) * 2.0 - at.y - radius) / 2.0  # lados con pendiente 2:1
			return maxf(side, at.y - radius * 0.85)
		2: return maxf(absf(at.x), absf(at.y)) - radius * 0.9
	return absf(at.x) + absf(at.y) - radius * 1.25
