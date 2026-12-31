# Dibujos de la celda de energía y la salida: un carácter = un píxel = 2 unidades.

const PixelArt = preload("res://scripts/PixelArt.gd")

const PIXEL = 2.0
const CELL_FRAMES = 8     # el brillo cruza en los primeros; en el resto descansa
const PORTAL_FRAMES = 4
const PORTAL = 30         # píxeles de lado

const BATTERY = [
	"....kkkkkkk....",
	"....kwwhhdk....",
	".kkkkkkkkkkkkk.",
	"kwwwhhhhhhhhddk",
	"khhhhhhhhhdddnk",
	"kkkkkkkkkkkkkkk",
	"kcyyyyyyyyyyyok",
	"kcyyyyyykyyyyok",
	"kcyyyyykkyyyyok",
	"kcyyyykkyyyyyok",
	"kcyyykkkkkyyyok",
	"kcyyyyykkyyyyok",
	"kcyyyykkyyyyyok",
	"kcyyyykyyyyyyok",
	"kcyyyyyyyyyyyok",
	"kyooooooooooook",
	"kkkkkkkkkkkkkkk",
	"kwwwhhhhhhhhddk",
	"khhhhhhhhhdddnk",
	".kkkkkkkkkkkkk.",
]
const BATTERY_COLORS = {
	"k": Color("#0b1026"), "y": Color("#ffe14d"), "c": Color("#fff6c2"), "o": Color("#ff9a3d"),
	"w": Color("#e8ecff"), "h": Color("#9aa6d6"), "d": Color("#5b6799"), "n": Color("#3a4470"),
}

const LOCK = [
	"...kkkkkk...",
	"..kwwhhhdk..",
	".kwhkkkkhdk.",
	".kwhk..khdk.",
	".kwhk..khdk.",
	"kkkkkkkkkkkk",
	"kwhhhhhhhhdk",
	"khhhhkkhhhdk",
	"khhhhkkhhhdk",
	"khhhhkkhhhdk",
	"khddddddddnk",
	"kkkkkkkkkkkk",
]
const GATE_COLORS = {
	"k": Color("#0b1026"), "g": Color("#2f7a5a"), "l": Color("#4f9c7a"), "s": Color("#1c4a3c"),
	"a": Color("#2a3558"), "b": Color("#35426b"), "c": Color("#1c2444"),
	"w": Color("#e8ecff"), "h": Color("#9aa6d6"), "d": Color("#5b6799"), "n": Color("#3a4470"),
}
const OPEN_COLORS = {
	"k": Color("#0b1026"), "g": Color("#3dff8b"), "l": Color("#d6ffe6"), "s": Color("#17a85a"),
	"0": Color("#eafff2"), "1": Color("#3dff8b"), "2": Color("#17a85a"), "3": Color("#0b5a3a"),
}

static var _all = {}  # compartida: cada textura se crea una sola vez

static func textures() -> Dictionary:
	if _all.is_empty():
		_all = {
			"cell": range(CELL_FRAMES).map(func(i): return PixelArt.texture(_shine(i), BATTERY_COLORS)),
			"glow": PixelArt.texture(_glow(), {"1": Color("#ffe14d", 0.10), "2": Color("#ffe14d", 0.20)}),
			"frame": PixelArt.texture(_gate_frame(), GATE_COLORS),
			"frame_open": PixelArt.texture(_gate_frame(), OPEN_COLORS),
			"door": PixelArt.texture(_door(), GATE_COLORS),
			"lock": PixelArt.texture(LOCK, GATE_COLORS),
			"portal": range(PORTAL_FRAMES).map(func(i): return PixelArt.texture(_portal(i), OPEN_COLORS)),
		}
	return _all

# Un brillo cruza la batería en diagonal.
static func _shine(frame: int) -> Array:
	var rows = BATTERY.duplicate()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] in "yo" and x + y - 3 - frame * 7 in [0, 1, 2]:
				rows[y][x] = "c"
	return rows

static func _glow() -> Array:
	var rows = []
	for y in 28:
		var row = ""
		for x in 28:
			var away = Vector2(x - 13.5, y - 13.5).length()
			row += "2" if away < 10.5 else "1" if away < 14.0 else "."
		rows.append(row)
	return rows

# Distancia al borde, en píxeles.
static func _edge(x: int, y: int) -> int:
	return min(min(x, y), PORTAL - 1 - max(x, y))

static func _gate_frame() -> Array:
	var rows = []
	for y in PORTAL:
		var row = ""
		for x in PORTAL:
			var edge = _edge(x, y)
			var corner = min(x, PORTAL - 1 - x) + min(y, PORTAL - 1 - y)
			var lit = x + y < PORTAL - 1
			if corner < 2 or edge > 4:
				row += "."
			elif edge == 0 or edge == 4 or corner == 2:
				row += "k"
			else:
				row += ("l" if edge == 1 else "g") if lit else ("s" if edge == 1 else "g")
		rows.append(row)
	return rows

# Hoja izquierda; la derecha es la misma en espejo.
static func _door() -> Array:
	var rows = []
	for y in 20:
		var row = ""
		for x in 10:
			row += "c" if x == 9 or y % 5 == 4 else "b" if y % 5 == 0 else "a"
		rows.append(row)
	return rows

# Anillos cuadrados que avanzan hacia el centro: invitan a entrar.
static func _portal(frame: int) -> Array:
	var rows = []
	for y in 20:
		var row = ""
		for x in 20:
			var ring = min(min(x, y), 19 - max(x, y))
			row += "0" if ring >= 8 else str((frame - ring + 12) % 4)
		rows.append(row)
	return rows
