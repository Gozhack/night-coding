# Dibujos de la nave: un carácter = un píxel (ver PixelArt.gd).

const PixelArt = preload("res://scripts/PixelArt.gd")

const PALETTE = {
	"k": Color("#0b1026"), "w": Color("#e8ecff"), "a": Color("#9aa6d6"), "d": Color("#5b6799"),
	"g": Color("#00ffcc"), "t": Color("#00b89c"), "v": Color("#38bdf8"), "b": Color("#1c6fb0"),
	"s": Color("#ffcc33"), "l": Color("#fff2b0"), "h": Color(1.0, 0.8, 0.2, 0.13),
}

const BODY = [
	"..........kkkkk..........",
	".........kwwwaak.........",
	"........kwgggggak........",
	".......kwgggggggak.......",
	"......kwgggggggggak......",
	"......kwggkkkkkggak......",
	".....kwggkvvvvvkgtak.....",
	".....kwgkvvvbvvvktak.....",
	"....kwggkvbbbbbvkttak....",
	"...kkwggkvbbbbbvkttakk...",
	"..kwkwggkvbbbbbvkttakak..",
	".kwakwgggkvvvvvkgttakdak.",
	".kwaakwgggkkkkkgttakddak.",
	".kwaakwgggggggggttakddak.",
	"kwaaakwggwwwwaaattakdddak",
	"kwgaakwggaaaadddttakddtak",
	"kwggakwgggggggggttakdttak",
	"kgggakkwggggggggtakkdtttk",
	"kgggaadkwgggggggakdddtttk",
	"kggkaaddkwgggggakddddkttk",
	".kkkkddddkkkkkkkddddkkkk.",
	"....kkkddkdddddkddkkk....",
	"......kkkkdddddkkkk......",
	".........kkkkkkk.........",
]

# Propulsor: tres cuadros normales y tres largos, para cuando sube.
const FLAMES = [
	["vgwwwgv", ".vgwgv.", "..vgv..", "...v..."],
	["vgwwwgv", ".vgwgv.", ".vgwgv.", "..vgv..", "...v..."],
	["vgwwwgv", "..vgv..", "..vgv..", "...v..."],
	["vgwwwgv", "vgwwwgv", ".vgwgv.", ".vgwgv.", "..vgv..", "..vgv..", "...v...", "...v..."],
	["vgwwwgv", "vgwwwgv", ".vgwgv.", ".vgwgv.", ".vgwgv.", "..vgv..", "..vgv..", "...v...", "...v..."],
	["vgwwwgv", ".vgwgv.", ".vgwgv.", "..vgv..", "..vgv..", "...v...", "...v..."],
]

const SHIELD_FRAMES = 4
const SHIELD_SIZE = 37

static func one(rows: Array) -> Texture2D:
	return PixelArt.texture(rows, PALETTE)

# Alabeo: el ala del lado al que gira se ve más corta y baja un píxel.
static func banked(to_right: bool) -> Texture2D:
	var rows = []
	for row in BODY:
		var line = row.reverse() if to_right else row
		line = "." + line[0] + line[2] + line[4] + line.substr(5)
		rows.append(line)
	var size = rows[0].length()
	var tilted = []
	for y in rows.size() + 1:
		var line = ""
		for x in size:
			var from = y - 1 if x < 5 else y
			line += rows[from][x] if from >= 0 and from < rows.size() else "."
		tilted.append(line.reverse() if to_right else line)
	return one(tilted)

# Burbuja pixelada con tramos brillantes que giran.
static func shield() -> Array:
	var frames = []
	var middle = Vector2.ONE * (SHIELD_SIZE - 1) / 2.0
	for frame in SHIELD_FRAMES:
		var rows = []
		for y in SHIELD_SIZE:
			var row = ""
			for x in SHIELD_SIZE:
				var at = Vector2(x, y) - middle
				var turn = fposmod(at.angle() / TAU * 3.0 - float(frame) / SHIELD_FRAMES, 1.0)
				var far = at.length()
				if far > 18.2:
					row += "."
				elif far > 16.2:
					row += "l" if turn < 0.3 else "s"
				else:
					row += "s" if far > 15.2 and turn < 0.3 else "h"
			rows.append(row)
		frames.append(one(rows))
	return frames
