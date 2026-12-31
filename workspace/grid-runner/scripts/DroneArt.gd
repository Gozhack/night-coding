# Dibujos del dron: un carácter = un píxel = 2 unidades (ver PixelArt.gd).
# Las cuchillas se generan girando; el cuerpo, el ojo y los párpados van encima.

const PixelArt = preload("res://scripts/PixelArt.gd")

const PIXEL = 2.0
const SIZE = 27        # píxeles de lado: 54 unidades con las puntas
const TEETH = 8
const FRAMES = 4       # cuadros para que cada cuchilla avance hasta la siguiente
const NORMAL = {
	"k": Color("#0b1026"), "R": Color("#ff3355"), "p": Color("#ff8fa0"), "r": Color("#a81c40"),
	"w": Color("#c3cbee"), "h": Color("#6f7cae"), "d": Color("#3f4a78"), "n": Color("#2b0a1d"),
	"y": Color("#ffe14d"), "o": Color("#ff9a3d"),
}
# El que te atrapó: cuchillas blancas y cuerpo encendido.
const HIT = {
	"R": Color("#ffffff"), "p": Color("#ffffff"), "r": Color("#ffe14d"),
	"w": Color("#ffb3bf"), "h": Color("#ff3355"), "d": Color("#a81c40"),
}

const BODY = [
	".....kkkkkkk.....",
	"...kkwwwwwhhkk...",
	"..kwwwwhhhhhhdk..",
	".kwwhhhhhhhhhhdk.",
	".kwhhhhhhhhhhhdk.",
	"kwhhkkkkkkkkkhhdk",
	"kwhknnnnnnnnnkhdk",
	"kwhknnnnnnnnnkhdk",
	"kwhknnnnnnnnnkhdk",
	"khhknnnnnnnnnkddk",
	"khhknnnnnnnnnkddk",
	"khhhkknnnnnkkhddk",
	".khhhhkkkkkhhddk.",
	".khdhhhhhhhhhddk.",
	"..kddkRkRkRkddk..",
	"...kkddddddddk...",
	".....kkkkkkk.....",
]
const EYE = [
	".RRR.",
	"RpooR",
	"RoyoR",
	"RoooR",
	".RRR.",
]
# Párpados en V: le dan la mirada de enojo.
const BROW = [
	"kk.......kk",
	"kwwk...kwwk",
	".kkhhkhhkk.",
	"...kkdkk...",
]

static var _sets = {}  # compartida: cada textura se crea una sola vez, con el primer dron

static func textures(hit: bool) -> Dictionary:
	if _sets.is_empty():
		for state in [false, true]:
			var palette = NORMAL.merged(HIT, true) if state else NORMAL
			_sets[state] = {
				"blades": range(FRAMES).map(func(i): return PixelArt.texture(_blades(i), palette)),
				"body": PixelArt.texture(BODY, palette),
				"eye": PixelArt.texture(EYE, palette),
				"brow": PixelArt.texture(BROW, palette),
				"shadow": PixelArt.texture(_shadow(), {"s": Color(0, 0, 0, 0.4)}),
			}
	return _sets[hit]

# Sierra: el borde sube poco a poco y cae de golpe, así se nota hacia dónde gira.
static func _blades(frame: int) -> Array:
	var rows = []
	for y in SIZE:
		var row = ""
		for x in SIZE:
			var at = Vector2(x, y) - Vector2.ONE * (SIZE / 2)
			var tooth = fposmod(at.angle() / TAU * TEETH - float(frame) / FRAMES, 1.0)
			var gap = 10.4 + 3.4 * tooth - at.length()
			if gap < 0.0:
				row += "."
			elif at.length() < 9.0:
				row += "k"
			else:
				row += "p" if tooth > 0.86 else "R" if tooth > 0.2 else "r"
		rows.append(row)
	return rows

static func _shadow() -> Array:
	var rows = []
	for y in 13:
		var row = ""
		for x in 25:
			row += "s" if Vector2((x - 12) / 12.5, (y - 6) / 6.5).length() <= 1.0 else "."
		rows.append(row)
	return rows
