# Dibujos del corredor: un carácter = un píxel = 2 unidades (ver PixelArt.gd).
# Cada figura son dos piezas de 24 de ancho: TORSO (cabeza y cuerpo) y LEGS.
# w, m, d = casco; c, b = celeste; v = visor; e = ojos; k = contorno.

const PixelArt = preload("res://scripts/PixelArt.gd")

const PIXEL = 2.0
const COLORS = {
	"k": Color("#1b2f5e"), "w": Color("#e8ecff"), "m": Color("#9aa6d6"), "d": Color("#5b6799"),
	"c": Color("#38bdf8"), "b": Color("#1c78bd"), "v": Color("#0b1026"), "e": Color("#8ff0ff"),
}
# Golpe: se enciende en rojo y blanco.
const HIT_COLORS = {
	"k": Color("#5c0f2a"), "w": Color("#ffffff"), "m": Color("#ffb3c0"), "d": Color("#ff7a90"),
	"c": Color("#ff3355"), "b": Color("#b81a3c"), "v": Color("#2b0a1d"), "e": Color("#ffffff"),
}

const TOP = [
	".......kkkkkkkkkk.......",
	".....kkwwwwwwwwwwkk.....",
	"....kwwwwwwwwwwwwmmk....",
	"...kwwwwwwwwwwwwwwmmk...",
]
const CHIN = [
	"....kmmmmmmmmmmmmddk....",
	".....kkkkkkkkkkkkkk.....",
]
const ANTENNA = [
	"...........cc...........",
	"...........cc...........",
]
const ANTENNA_SIDE = [
	"........cc..............",
	"........cc..............",
]
const ANTENNA_BENT = [
	"..............cc........",
	"............cc..........",
]
const VISOR = [
	"...kwwkkkkkkkkkkkkmmk...",
	"..kcwkvvvvvvvvvvvvkmck..",
	"..kcwkvveevvvveevvkmck..",
	"..kcwkvveevvvveevvkmck..",
	"..kcwkvveevvvveevvkmck..",
	"..kcwkvvvvvvvvvvvvkmck..",
	"...kwwkkkkkkkkkkkkmmk...",
]
const VISOR_CROSSED = [
	"...kwwkkkkkkkkkkkkmmk...",
	"..kcwkvvvvvvvvvvvvkmck..",
	"..kcwkvevevvvvevevkmck..",
	"..kcwkvvevvvvvvevvkmck..",
	"..kcwkvevevvvvevevkmck..",
	"..kcwkvvvvvvvvvvvvkmck..",
	"...kwwkkkkkkkkkkkkmmk...",
]
const VISOR_SIDE = [
	"...kwwwwwwkkkkkkkkkkk...",
	"...kmwwcckvvvvvvvvvvvk..",
	"...kmwcbbkvvvveevveevk..",
	"...kmwcbbkvvvveevveevk..",
	"...kmwcbbkvvvveevveevk..",
	"...kmwwcckvvvvvvvvvvvk..",
	"...kmmmmmmkkkkkkkkkkk...",
]
const NAPE = [
	"...kwwwwwwwwwwwwwwmmk...",
	"..kcwwwwwwwwwwwwwwmmck..",
	"..kcwwwkkkkkkkkkkwmmck..",
	"..kcwwwkcccccccckwmmck..",
	"..kcwwwkkkkkkkkkkwmmck..",
	"..kcwmmmmmmmmmmmmmmdck..",
	"...kmmmmmmmmmmmmmmddk...",
]
const BODY = [
	"....kcckwwwwwwmmkcck....",
	"....kcckwwccccmmkcck....",
	"....kwwkmmccccddkwwk....",
	".....kkkbbbbbbbbkkk.....",
]
const BODY_RUN = [  # un brazo sube y el otro baja
	"....kcckwwwwwwmmkcck....",
	"....kwwkwwccccmmkcck....",
	"....kkkkmmccccddkcck....",
	".......kbbbbbbbbkwwk....",
]
const BODY_BACK = [
	"....kcckbccccccbkcck....",
	"....kcckbcwwwwcbkcck....",
	"....kwwkbccccccbkwwk....",
	".....kkkbbbbbbbbkkk.....",
]
const BODY_BACK_RUN = [
	"....kcckbccccccbkcck....",
	"....kwwkbcwwwwcbkcck....",
	"....kkkkbccccccbkcck....",
	".......kbbbbbbbbkwwk....",
]
const BODY_SIDE = [
	"........kwwwwwwmk.......",
	".......kkwkcckwmk.......",
	".......kkmkcckmdk.......",
	"........kkbwwbbk........",
]
const BODY_SIDE_RUN = [
	"......kkkwwwwwwmk.......",
	".....kcckwwwwkcckk......",
	"....kwwkkmmmmkkcwwk.....",
	"....kkk.kbbbbbbkkkk.....",
]
const BODY_HIT = [  # brazos en alto
	".kwwkkkkwwwwwwmmkkkwwk..",
	".kkcccckwwccccmmkcccck..",
	"...kkkkkmmccccddkkkkk...",
	".......kbbbbbbbbk.......",
]

const LEGS = [
	".......kcck..kcck.......",
	".......kbbk..kbbk.......",
	".......kwwk..kwwk.......",
	"......kwwwk..kwwwk......",
	"......kkkkk..kkkkk......",
]
const LEGS_RUN = [
	".......kcck..kcck.......",
	"......kwwwk..kbbk.......",
	"......kkkkk..kwwk.......",
	".............kwwwk......",
	".............kkkkk......",
]
const LEGS_SIDE = [
	".........kcccck.........",
	".........kbccck.........",
	".........kwwwwk.........",
	".........kwwwwwk........",
	".........kkkkkkk........",
]
const LEGS_SIDE_RUN = [
	"......kccckkkkccck......",
	"....kccckk...kkbbbk.....",
	"...kwwkk.......kwwwk....",
	"...kwwwk.......kwwwwk...",
	"...kkkkk.......kkkkkk...",
]
const LEGS_SIDE_PASS = [
	".........kccccck........",
	".......kkkbcck..........",
	"......kwwwkwwk..........",
	"......kkkkkwwwk.........",
	"..........kkkkk.........",
]
const LEGS_HIT = [
	"......kccck..kccck......",
	"....kccckk....kkccck....",
	"...kwwkk........kkwwk...",
	"..kwwwk..........kwwwk..",
	"..kkkkk..........kkkkk..",
]
const SHADOW = [
	"....ssssssssssss....",
	".ssssssssssssssssss.",
	"ssssssssssssssssssss",
	".ssssssssssssssssss.",
	"....ssssssssssss....",
]

static var cache = {}  # compartida: cada textura se crea una sola vez

# Crea todo de una vez al abrir el juego, para no trabar la partida.
static func warm():
	if not cache.is_empty():
		return
	var front = ANTENNA + TOP + VISOR + CHIN
	var back = ANTENNA + TOP + NAPE + CHIN
	var side = ANTENNA_SIDE + TOP + VISOR_SIDE + CHIN
	var pieces = {
		"down": front + BODY, "down_blink": _blink(front) + BODY, "down_run": front + BODY_RUN,
		"up": back + BODY_BACK, "up_run": back + BODY_BACK_RUN,
		"side": side + BODY_SIDE, "side_blink": _blink(side) + BODY_SIDE, "side_run": side + BODY_SIDE_RUN,
		"legs": LEGS, "legs_run": LEGS_RUN,
		"legs_side": LEGS_SIDE, "legs_side_run": LEGS_SIDE_RUN, "legs_side_pass": LEGS_SIDE_PASS,
	}
	for key in pieces:
		cache[key] = PixelArt.texture(pieces[key], COLORS)
	cache["hit"] = PixelArt.texture(ANTENNA_BENT + TOP + VISOR_CROSSED + CHIN + BODY_HIT, HIT_COLORS)
	cache["legs_hit"] = PixelArt.texture(LEGS_HIT, HIT_COLORS)
	cache["shadow"] = PixelArt.texture(SHADOW, {"s": Color(0, 0, 0.02, 0.5)})

# Ojos cerrados: solo queda el renglón de en medio.
static func _blink(rows: Array) -> Array:
	var closed = rows.duplicate()
	for y in [8, 10]:
		closed[y] = closed[y].replace("e", "v")
	return closed
