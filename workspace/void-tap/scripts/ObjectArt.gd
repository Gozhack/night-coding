# Dibujos de obstáculos y orbes: un carácter = un píxel = 2 unidades (ver PixelArt.gd).
# R = rojo de peligro, p = brillo, r = rojo medio, d y k = sombras, o e y = brasa o luz (parpadean).

const PixelArt = preload("res://scripts/PixelArt.gd")

const PIXEL = 2.0
const DANGER = {
	"R": Color("#ff2244"), "p": Color("#ff8796"), "r": Color("#b81a3c"), "d": Color("#6b1230"), "k": Color("#2b0a1d"),
	"m": Color("#a8506e"), "n": Color("#5c2a48"), "o": Color("#ff9a3d"), "y": Color("#ffe14d"),
}
# Segundo cuadro: las brasas y luces se apagan.
const DIMMED = {"o": Color("#c23a2e"), "y": Color("#ff9a3d")}

# Cada tipo es un marco: orillas de EDGE píxeles fijas y un centro que se repite hasta
# llenar el tamaño exacto. `badge` va encima, centrado. El meteorito (METEOR) se genera.
const EDGE = 4
const METEOR = 3
const KINDS = [
	{"frame": [  # chatarra de nave
		"RRRRRRRRRRRRRRRR",
		"RppppppppppppprR",
		"RpmmmmmmdmmmmmrR",
		"RpnnnnnndmnnnnrR",
		"RpnnnnnndmnnnnrR",
		"RpnnnkkndmnnnnrR",
		"RpnnnnnndmnnnnrR",
		"RpddddddddddddrR",
		"RpmmmmmmdmmmmmrR",
		"RpnnnnnndmnnnnrR",
		"RrrrrrrrrrrrrrrR",
		"RRRRRRRRRRRRRRRR",
	], "badge": [
		"RRRRRRRRRRRRR",
		"RkkkkkkkkkkkR",
		"RkyokkyokkyoR",
		"RkookkookkooR",
		"RkkkkkkkkkkkR",
		"RRRRRRRRRRRRR",
	]},
	{"frame": [  # bloque con púas: los dientes miden justo lo que la colisión perdona
		"R....RR....RR..R",
		".RR.RRRR..RRRRR.",
		".RRRRRRRRRRRRRR.",
		"..RpppppppppprR.",
		".RRprrrrrrrrdRR.",
		"RRRprrrrrrrrdRRR",
		"RRRprrrrrrrrdRRR",
		".RRprrrrrrrrdRR.",
		"..RprrrrrrrrdR..",
		".RRRRRRRRRRRRRR.",
		".RR.RRRR..RRRRR.",
		"R....RR....RR..R",
	], "badge": [
		"..kkkkkkk..",
		".kpppppppk.",
		".kpkkpkkpk.",
		".kpppkpppk.",
		"..kpppppk..",
		"..kpkpkpk..",
		"...kkkkk...",
	]},
	{"frame": [  # mina
		".RRRRRRRRRRRRRR.",
		"RRpppppppppppprR",
		"RprrrrrrrrrrrrdR",
		"RprprrrrrrrrprdR",
		"RprrrrrrrrrrrrdR",
		"RprrrrrrrrrrrrdR",
		"RprrrrrrrrrrrrdR",
		"RprrrrrrrrrrrrdR",
		"RprprrrrrrrrprdR",
		"RprrrrrrrrrrrrdR",
		"RRddddddddddddRR",
		".RRRRRRRRRRRRRR.",
	], "badge": [
		"......kkkk......",
		"kkk.kkRRRRkk.kkk",
		"kRkkRRkkkkRRkkRk",
		"kRRRRkkookkRRRRk",
		"kRRRRkoyyokRRRRk",
		"kRRRRkoyyokRRRRk",
		"kRRRRkkookkRRRRk",
		"kRkkRRkkkkRRkkRk",
		"kkk.kkRRRRkk.kkk",
		"......kkkk......",
	]},
]

# Compuerta: el centro se repite y cada extremo lleva un emisor que marca el hueco.
const GATE = [
	"RRRRRRRRRRRRRRRR",
	"pppppppppppppppp",
	"rrrrrrrrrrrrrrrr",
	"rrkorrrrrrrrrrrr",
	"dddddddddddddddd",
	"RRRRRkkkkkkkkRRR",
	"RRRRkkkkkkkkRRRR",
	"RRRkkkkkkkkRRRRR",
	"RRkkkkkkkkRRRRRR",
	"RkkkkkkkkRRRRRRR",
	"kkkkkkkkRRRRRRRR",
	"dddddddddddddddd",
	"rrrrrrrrrrkorrrr",
	"rrrrrrrrrrrrrrrr",
	"dddddddddddddddd",
	"RRRRRRRRRRRRRRRR",
]
const GATE_END = [
	"RRRRRRRR",
	"RppppppR",
	"RpkkkkrR",
	"RpkyykrR",
	"RpkyokrR",
	"RpkkkkrR",
	"RpkyykrR",
	"RpkyokrR",
	"RpkyokrR",
	"RpkookrR",
	"RpkkkkrR",
	"RpkyykrR",
	"RpkookrR",
	"RpkkkkrR",
	"RrrrrrrR",
	"RRRRRRRR",
]

const SHIELD = [
	"........kk........",
	".kkkk..kggk..kkkk.",
	"kggggkkggggkkggggk",
	"kgwwggggwwggggggsk",
	"kgwbbbbbbbbbbbbgsk",
	"kgwbbbbbwwbbbbbgsk",
	"kgwbbbbbwwbbbbbgsk",
	"kggbbbbbwwbbbbbgsk",
	"kggbbwwwwwwwwbbgsk",
	"kggbbwwwwwwwwbbgsk",
	"kggbbbbbwwbbbbbgsk",
	"kggbbbbbwwbbbbbgsk",
	".kggbbbbwwbbbbgsk.",
	".kggbbbbwwbbbbgsk.",
	"..kggbbbbbbbbgsk..",
	"..kgggbbbbbbggsk..",
	"...kkggbbbbgskk...",
	".....kkggggkk.....",
	"......kkggkk......",
	"........kk........",
]
const GOLD = {"g": Color("#ffcc33"), "s": Color("#c98a1e"), "b": Color("#8a5510"), "w": Color("#fff2b0"), "k": Color("#3a2208")}
const AQUA = {"0": Color("#d8fff6"), "1": Color("#5cf5dc"), "2": Color("#00d9b4"), "3": Color("#009e93"), "4": Color("#04666e"), "k": Color("#03343f")}
# Medio ancho del cristal en cada renglón.
const CRYSTAL = [1, 2, 3, 4, 5, 6, 7, 8, 8, 8, 8, 8, 8, 7, 6, 5, 4, 3, 2, 1]

# Tamaños de los obstáculos sueltos. Son pocos para poder tener todas las texturas listas:
# crear una en plena partida puede trabar un teléfono.
const WIDTHS = [50, 58, 66, 74, 82]
const HEIGHTS = [24, 32, 40]

static var cache = {}  # compartida: cada textura se crea una sola vez
static var _warmed = 0

static func random_size() -> Vector2:
	return Vector2(WIDTHS.pick_random(), HEIGHTS.pick_random())

# Prepara una textura por llamada; Main la llama en cada cuadro del menú.
static func warm() -> bool:
	var kinds = KINDS.size() + 1  # más el meteorito
	var step = _warmed
	if step >= WIDTHS.size() * HEIGHTS.size() * kinds * 2:
		return false
	_warmed += 1
	var frame = step % 2
	step /= 2
	var kind = step % kinds
	step /= kinds
	obstacle(kind, Vector2(WIDTHS[step % WIDTHS.size()], HEIGHTS[step / WIDTHS.size()]), frame)
	return true

# Obstáculo suelto del tamaño exacto (en unidades, múltiplos de 2).
static func obstacle(kind: int, size: Vector2, frame: int) -> Texture2D:
	var key = [kind, size, frame]
	if not cache.has(key):
		var width = int(size.x / PIXEL)
		var height = int(size.y / PIXEL)
		cache[key] = PixelArt.texture(_rock(width, height) if kind == METEOR else _fill(KINDS[kind], width, height), _danger(frame))
	return cache[key]

static func gate(frame: int) -> Array:
	var key = ["gate", frame]
	if not cache.has(key):
		cache[key] = [GATE, GATE_END].map(func(rows): return PixelArt.texture(rows, _danger(frame)))
	return cache[key]

static func orb(is_shield: bool, frame: int) -> Texture2D:
	var key = ["orb", is_shield, frame]
	if not cache.has(key):
		cache[key] = PixelArt.texture(_shine(frame) if is_shield else _crystal(frame), GOLD if is_shield else AQUA)
	return cache[key]

static func _danger(frame: int) -> Dictionary:
	return DANGER.merged(DIMMED, true) if frame else DANGER

static func _fill(kind: Dictionary, width: int, height: int) -> Array:
	var source = kind.frame
	var badge = kind.badge
	var rows = []
	for y in height:
		var row = ""
		var from = source[_wrap(y, height, source.size())]
		for x in width:
			row += from[_wrap(x, width, from.length())]
		rows.append(row)
	if badge.size() > 0:
		var left = (width - badge[0].length()) / 2
		var top = (height - badge.size()) / 2
		for y in badge.size():
			for x in badge[y].length():
				if badge[y][x] != ".":
					rows[top + y][left + x] = badge[y][x]
	return rows

# Meteorito: roca con luz arriba a la izquierda, cráteres y grietas de brasa.
static func _rock(width: int, height: int) -> Array:
	var rng = RandomNumberGenerator.new()  # propio: no altera randi()
	rng.seed = width * 100 + height
	var holes = []
	for i in width / 6:
		holes.append(Vector3((i + 0.5) * 6.0 + rng.randf_range(-1, 1), rng.randf_range(3, height - 4), rng.randf_range(1.6, 3.4)))
	var rows = []
	for y in height:
		var row = ""
		for x in width:
			var edge = min(x, width - 1 - x, y, height - 1 - y)
			var corner = min(x, width - 1 - x) + min(y, height - 1 - y)
			var light = x * 0.35 + y - rng.randf_range(0, 3)
			var key = "p" if light < 3.0 else "r" if light < height * 0.75 + 4.0 else "d"
			for hole in holes:
				var away = Vector2(x - hole.x, y - hole.y)
				if away.length() < hole.z:
					key = "k" if away.x + away.y < 0.6 else "d"
				elif away.length() < hole.z + 0.9 and away.x + away.y > 0.0:
					key = "R"
			if abs(x - width * 0.62 - sin(y * 0.9) * 2.0) < 0.8 or abs(y - height * 0.55 - sin(x * 0.7) * 1.6) < 0.7 and x > width * 0.25:
				key = "y" if rng.randf() < 0.35 else "o"
			if corner < 2 or (corner == 2 and rng.randf() < 0.4):
				key = "."
			elif edge == 0 or corner < 4 or (edge == 1 and rng.randf() < 0.35):
				key = "R"
			row += key
		rows.append(row)
	return rows

# Orillas fijas; en medio se repite el centro del dibujo.
static func _wrap(at: int, length: int, source: int) -> int:
	if at < EDGE:
		return at
	if at >= length - EDGE:
		return source - (length - at)
	return EDGE + (at - EDGE) % (source - EDGE * 2)

# Cristal de seis caras girando: la silueta queda quieta y las aristas avanzan.
static func _crystal(frame: int) -> Array:
	var side = PI / 3.0
	var rows = []
	for y in CRYSTAL.size():
		var half = CRYSTAL[y]
		var row = ".".repeat(9 - half) + "k"
		for x in range(1, half * 2 - 1):
			var angle = asin(clamp((x + 0.5 - half) / half, -1.0, 1.0))
			var face = floor((angle + frame * side / 4.0) / side)
			var facing = (face + 0.5) * side - frame * side / 4.0
			row += str(int(clamp((facing + 1.2) * 1.4 + (0.8 if y > 12 else -0.6 if y < 7 else 0.0), 0.0, 4.0)))
		rows.append(row + "k" + ".".repeat(9 - half))
	return rows

# Un brillo cruza el escudo en diagonal.
static func _shine(frame: int) -> Array:
	var rows = SHIELD.duplicate()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] in "gs" and int(x + y - frame * 9) in [2, 3, 4]:
				rows[y][x] = "w"
	return rows
