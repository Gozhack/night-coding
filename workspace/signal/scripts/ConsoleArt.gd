# Piezas de la consola: un carácter = un píxel = 2 unidades (ver PixelArt.gd).

const PixelArt = preload("res://scripts/PixelArt.gd")

const PIXEL = 2.0
const PALETTE = {
	"k": Color("#05070f"), "d": Color("#161d38"), "b": Color("#2c3760"), "m": Color("#46527f"),
	"l": Color("#5b6799"), "h": Color("#9aa6d6"), "w": Color("#e8ecff"),
}

const SCREW = [
	".kkkk.",
	"khhmmk",
	"khmkmk",
	"kmkmbk",
	"kmmbbk",
	".kkkk.",
]
# Foquito: base fija y luz blanca que se tiñe con el color que suena.
const LAMP = [
	".kkkk.",
	"kbbbbk",
	"kbmbbk",
	"kbbbdk",
	"kbbddk",
	".kkkk.",
]
const LAMP_LIGHT = [
	"......",
	".wwww.",
	".wwww.",
	".wwww.",
	".wwww.",
	"......",
]
const KNOB = [
	"....kkkkkk....",
	"..kkhhhhllkk..",
	".khhllllllmmk.",
	".khlllllwlmmk.",
	"khlllllwwllmmk",
	"khllllwwlllmmk",
	"khllllwllllmmk",
	"khlllllllllmbk",
	"klllllllllmmbk",
	"kllllllllmmbbk",
	".klmmmmmmmbbk.",
	".kmmmmmmbbbdk.",
	"..kkbbbbbdkk..",
	"....kkkkkk....",
]
const DISH_SIZE = Vector2i(60, 56)
const DISH_FOCUS = Vector2(43, 11)  # píxel de donde salen las ondas

static var cache = {}  # cada textura se crea una sola vez

static func textures() -> Dictionary:
	if cache.is_empty():
		for item in [["screw", SCREW], ["lamp", LAMP], ["light", LAMP_LIGHT], ["knob", KNOB], ["dish", _dish()]]:
			cache[item[0]] = PixelArt.texture(item[1], PALETTE)
	return cache

# Antena parabólica que mira arriba a la derecha, sobre un mástil.
static func _dish() -> Array:
	var rows = []
	var axis = Vector2(1, -1).normalized()   # hacia dónde apunta
	var side = Vector2(1, 1).normalized()
	var center = Vector2(29, 25)
	for y in DISH_SIZE.y:
		var row = ""
		for x in DISH_SIZE.x:
			var p = Vector2(x + 0.5, y + 0.5) - center
			var a = p.dot(axis)
			var s = p.dot(side)
			var key = "."
			# Mástil y pie.
			if y > 30 and abs(x - 24) <= 3:
				key = "k" if abs(x - 24) == 3 else "h" if x < 23 else "l" if x < 25 else "b"
			if y >= 48 and abs(x - 24) <= y - 40:
				key = "k" if y in [48, 55] or abs(x - 24) == y - 40 else "l" if y == 49 else "b"
			# Casco por detrás y boca elíptica por delante.
			var back = Vector2(s / 24.0, a / 15.0).length()
			var mouth = Vector2(s / 24.0, a / 8.0).length()
			if a < 0.0 and back <= 1.0:
				key = "k" if back > 0.93 else "m" if s < -4.0 else "b" if s < 12.0 else "d"
			if mouth <= 1.0:
				key = "k" if mouth > 0.96 else "h" if mouth > 0.84 else "l" if s > 9.0 else "m" if s > -4.0 else "b"
			# Brazo y receptor.
			if a > 0.0 and a < 19.0 and abs(s) < 1.0:
				key = "h"
			if (p - (DISH_FOCUS - center)).length() < 3.4:
				key = "w" if (p - (DISH_FOCUS - center)).length() < 1.6 else "l" if (p - (DISH_FOCUS - center)).length() < 2.5 else "k"
			row += key
		rows.append(row)
	return rows
