# Dibujos del tablero: un carácter = un píxel = 2 unidades (ver PixelArt.gd).
# Piso, muro y fondo van en grises; Board.gd los tiñe con la paleta del nivel.

const PixelArt = preload("res://scripts/PixelArt.gd")

const TILE = 32  # píxeles por casilla

# De la junta más oscura (0) al filo más claro (9).
const GRAYS = {
	"0": Color("#2c2c2c"), "1": Color("#505050"), "2": Color("#646464"), "3": Color("#727272"), "4": Color("#7c7c7c"),
	"5": Color("#8c8c8c"), "6": Color("#a0a0a0"), "7": Color("#bcbcbc"), "8": Color("#dcdcdc"), "9": Color("#ffffff"),
}

# Detalles que se pegan sobre la placa lisa, desde el píxel (6, 6).
const DETAILS = [
	[],
	[],
	[  # pistas de circuito
		"55..................",
		"5255................",
		"....55555...........",
		".........5..........",
		".........5..........",
		".........555555.....",
		"...............5....",
		"...............5....",
		"..............555...",
		"..............525...",
		"..............555...",
	],
	[  # rejilla
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"....................",
		"........111111111111",
		"........555555555555",
		"....................",
		"........111111111111",
		"........555555555555",
		"....................",
		"........111111111111",
		"........555555555555",
	],
	[  # chip
		"....................",
		"....................",
		"....................",
		"....................",
		"......5.5.5.5.......",
		".....111111111......",
		"....51222222215.....",
		".....125222221......",
		"....51222222215.....",
		".....122222221......",
		"....51222222215.....",
		".....111111111......",
		"......5.5.5.5.......",
	],
	[  # pista al otro lado
		"....................",
		"................555.",
		"................525.",
		"................555.",
		".................5..",
		".................5..",
		"................5...",
		"...............5....",
		"...............5....",
		"...............5....",
		"..............5.....",
		"......55555555......",
		".....5..............",
		"....5...............",
		"...55...............",
		"...55...............",
	],
]

# Muro visto en corte, de fuera hacia dentro. Mide 6 píxeles, lo que deja la cámara.
const WALL = "168753"

# Riel horizontal: un tramo de una casilla, con franjas de peligro.
const RAIL = [
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
	"rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr",
	"dddddddddddddddddddddddddddddddd",
	"kkkkrrrrkkkkrrrrkkkkrrrrkkkkrrrr",
	"kkkrrrrkkkkrrrrkkkkrrrrkkkkrrrrk",
	"kkrrrrkkkkrrrrkkkkrrrrkkkkrrrrkk",
	"krrrrkkkkrrrrkkkkrrrrkkkkrrrrkkk",
	"dddddddddddddddddddddddddddddddd",
	"rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr",
	"kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
]
# Tope del extremo.
const STOP = [
	"..kkkkkkkkkkkk..",
	".krrrrrrrrrrrrk.",
	"krrpppppppppprrk",
	"krpddddddddddrrk",
	"krpdkkkkkkkkdrrk",
	"krpdkkrrrrkkdrrk",
	"krpdkrrpprrkdrrk",
	"krpdkrprrrrkdrrk",
	"krpdkrprrrrkdrrk",
	"krpdkrrrrrrkdrrk",
	"krpdkkrrrrkkdrrk",
	"krpdkkkkkkkkdrrk",
	"krpddddddddddrrk",
	"krrrrrrrrrrrrrrk",
	".krrrrrrrrrrrrk.",
	"..kkkkkkkkkkkk..",
]
const DANGER = {"p": Color("#c8405a"), "r": Color("#a32440"), "d": Color("#5a1630"), "k": Color("#1f0a18")}

# Un cuarto de la plataforma de inicio; los otros tres salen por simetría.
const PAD = [
	"..aaaaaaaa....",
	".abbbbbbbb....",
	"abbccccccc....",
	"abcddddddddddd",
	"abcdeeeeeeeeee",
	"abcdeeeeeeeeee",
	"abcdeeeeeeeeee",
	"abcdeeeeeeeccc",
	"abcdeeeeecccce",
	"abcdeeeeccceee",
	"...deeeecceeee",
	"...deeecceeeee",
	"...deeecceeeeb",
	"...deeeceeeebb",
]
const PAD_COLORS = {"a": Color("#8adcff"), "b": Color("#38bdf8"), "c": Color("#1f7fb4"), "d": Color("#14507c"), "e": Color("#0e2f52")}

static func floor_tiles() -> Array:
	return DETAILS.map(func(detail): return PixelArt.texture(_plate(detail), GRAYS))

# Placa con filo claro arriba y a la izquierda, junta oscura y un remache en cada esquina.
static func _plate(detail: Array) -> Array:
	var rows = []
	for y in TILE:
		var row = ""
		for x in TILE:
			var near = min(x, y)
			var far = max(x, y)
			if far == TILE - 1 or near == 0:
				row += "0"
			elif near == 1:
				row += "6"
			elif far == TILE - 2:
				row += "1"
			elif x in [4, 27] and y in [4, 27]:
				row += "6"
			elif x in [4, 5, 27, 28] and y in [4, 5, 27, 28]:
				row += "1"
			else:
				row += "3" if (x + y) % 16 or y % 3 else "4"
		rows.append(row)
	for y in detail.size():
		for x in detail[y].length():
			if detail[y][x] != ".":
				rows[6 + y][6 + x] = detail[y][x]
	return rows

# Marco completo con esquinas en inglete, pernos y una junta por casilla.
static func wall(size: Vector2i) -> Texture2D:
	var thick = WALL.length()
	var width = size.x * TILE + thick * 2
	var height = size.y * TILE + thick * 2
	var image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	for i in thick:
		var tone = GRAYS[WALL[i]]
		var shade = GRAYS[WALL[i]].darkened(0.35)  # abajo y a la derecha no da la luz
		image.fill_rect(Rect2i(i, i, width - i * 2, 1), tone)
		image.fill_rect(Rect2i(i, i, 1, height - i * 2), tone)
		image.fill_rect(Rect2i(i + 1, height - 1 - i, width - i * 2 - 1, 1), shade)
		image.fill_rect(Rect2i(width - 1 - i, i + 1, 1, height - i * 2 - 1), shade)
	for x in range(1, size.x):
		for y in [1, height - thick + 1]:
			image.fill_rect(Rect2i(thick + x * TILE - 1, y, 2, thick - 2), GRAYS["0"])
	for y in range(1, size.y):
		for x in [1, width - thick + 1]:
			image.fill_rect(Rect2i(x, thick + y * TILE - 1, thick - 2, 2), GRAYS["0"])
	return ImageTexture.create_from_image(image)

static func pad() -> Texture2D:
	var rows = PAD.map(func(row): return row + row.reverse())
	var bottom = rows.duplicate()
	bottom.reverse()
	return PixelArt.texture(rows + bottom, PAD_COLORS)

const SIDE = 128

static func _wrap(at: Vector2i) -> Vector2i:
	return Vector2i(posmod(at.x, SIDE), posmod(at.y, SIDE))

# Fondo: placa enorme de circuitos que se repite. Trazos en blanco translúcido.
static func backdrop(rng: RandomNumberGenerator) -> Texture2D:
	var image = Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var used = {}
	for i in 34:
		var at = Vector2i(rng.randi() % 16, rng.randi() % 16) * 8
		if used.has(at):
			continue
		var direction = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1), Vector2i(1, -1)][rng.randi() % 4]
		var ink = Color(1, 1, 1, rng.randf_range(0.35, 0.8))
		var spots = [at]
		for turn in rng.randi_range(2, 4):
			var blocked = false
			for step in rng.randi_range(1, 3) * 8:
				var next = at + direction
				if used.has(_wrap(next)):
					blocked = true
					break
				at = next
				spots.append(at)
			if blocked:
				break
			direction = Vector2i.RIGHT if direction.x and direction.y else Vector2i(1, [-1, 1][rng.randi() % 2])
		if spots.size() < 12:
			continue
		for spot in spots:
			used[_wrap(spot)] = true
			image.set_pixelv(_wrap(spot), ink)
		for end in [spots[0], spots[-1]]:  # una isla de soldadura en cada punta
			for x in range(-1, 2):
				for y in range(-1, 2):
					var spot = _wrap(end + Vector2i(x, y))
					used[spot] = true
					image.set_pixelv(spot, Color(1, 1, 1, 0.0 if x == 0 and y == 0 else 0.9))
	return ImageTexture.create_from_image(image)
