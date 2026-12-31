# Dibujos del operador: un carácter = un píxel (ver PixelArt.gd).
# Va por piezas para combinar ánimos: antena, cabeza, ojos, cuerpo y brazos.
# w, m, d = casco; c, b = celeste; v, u = visor; e = luz blanca que se tiñe al dibujar.

const PixelArt = preload("res://scripts/PixelArt.gd")

const COLORS = {
	"k": Color("#1b2f5e"), "w": Color("#e8ecff"), "m": Color("#9aa6d6"), "d": Color("#5b6799"),
	"c": Color("#38bdf8"), "b": Color("#1c78bd"), "v": Color("#0b1026"), "u": Color("#1a2547"),
	"e": Color.WHITE, "f": Color("#c4c9dc"), "s": Color(0, 0, 0.02, 0.45),
}

const HEAD = [  # con la diadema de los audífonos
	"........bccccccccccccccb........",
	".....bcckkwwwwwwwwwwwwkkccb.....",
	"....bckwwwwwwwwwwwwwwwwwmkcb....",
	"...bckwwwwwwwwwwwwwwwwwwmmkcb...",
	"..bckwwwwwwwwwwwwwwwwwwwwmmkcb..",
	"..bckwwwkkkkkkkkkkkkkkkkwmmkcb..",
	"..kkkwwkuuuuuuvvvvvvvvvvkmmkkk..",
	".kccbkwkuuuvvvvvvvvvvvvvkmkbcck.",
	".kccbkwkuvvvvvvvvvvvvvvvkmkbcck.",
	".kccbkwkvvvvvvvvvvvvvvvvkmkbcck.",
	".kccbkwkvvvvvvvvvvvvvvvvkmkbcck.",
	".kccbkwkvvvvvvvvvvvvvvvvkmkbcck.",
	".kbbbkwkvvvvvvvvvvvvvvvvkmkbbbk.",
	"..kkkwwkvvvvvvvvvvvvvvvvkmmkkk..",
	"..d.kwmmkkkkkkkkkkkkkkkkmddk....",
	"..d.kmmmmmmmmmmmmmmmmmmmmddk....",
	"...ddkkmmmmmmmmmmmmmmmmddkk.....",
	".....ddkkkkkkkkkkkkkkkkkk.......",
]
const BODY = [
	"......kcck..kddddddk............",
	"......kkkkkkkkkkkkkkkkkk........",
	".......kwwwwwwwwwwwwwwwmk.......",
	".......kwwwwkkkkkkkkwwwmk.......",
	".......kwwwwkvcvcvckwwmmk.......",
	".......kwwwwkvcvcvckwwmmk.......",
	".......kwwwwkkkkkkkkwwmmk.......",
	".......kmmmmmmmmmmmmmmddk.......",
	"........kbbbbbbbbbbbbbbk........",
	"........kkkkkkkkkkkkkkkk........",
	".........kcck......kcck.........",
	".........kbbk......kbbk.........",
	"........kwwwwk....kwwwwk........",
	"........kkkkkk....kkkkkk........",
]
const SHADOW = [
	"....ssssssssssssssss....",
	".ssssssssssssssssssssss.",
	"....ssssssssssssssss....",
]

# Ojos: 16 x 8, el interior del visor.
const EYES = {
	"open": ["", "", "...eee....eee...", "...eee....eee...", "...eee....eee...", "...eee....eee..."],
	"wide": ["", "...eee....eee...", "..eeeee..eeeee..", "..eeeee..eeeee..", "..eeeee..eeeee..", "..eeeee..eeeee..", "...eee....eee..."],
	"blink": ["", "", "", "", "...eee....eee..."],
	"happy": ["", "...ee......ee...", "..eeee....eeee..", ".ee..ee..ee..ee.", "", ".....e....e.....", "......eeee......"],
	"cross": ["", "..e...e..e...e..", "...e.e....e.e...", "....e......e....", "...e.e....e.e...", "..e...e..e...e.."],
}

# Antena: 32 x 6, encima de la cabeza. La bola se tiñe; el mástil no.
const MAST = ["", "", "", "", "...............dd...............", "...............dd..............."]
const BALL = ["...............ee...............", "..............eeef..............", "..............eeff..............", "...............ff..............."]
const MAST_BENT = ["", "", "", "..................dd............", "................dd..............", "...............dd..............."]
const BALL_BENT = ["", "....................ee..........", "...................eeef.........", "...................eeff.........", "....................ff.........."]
# Ondas a los lados de la bola: cercanas y lejanas.
const WAVES = [
	["...........e........e...........", "..........e..........e..........", "..........e..........e..........", "...........e........e..........."],
	[".......e................e.......", "......e..................e......", "......e..................e......", ".......e................e......."],
]

# Brazos: 40 de ancho (4 más por lado que la cabeza). ARMS_TOP = renglón donde empiezan.
const ARMS_TOP = 8
const ARM_DOWN = [
	"", "", "", "", "", "", "", "", "", "", "", "",
	"........kkk", ".......kcck", ".......kcck", ".......kbbk", ".......kwwk", ".......kwwk", "........kk",
]
const ARM_UP = [
	"..kkkk", ".kwwwwk", ".kwwwwk", "..kwwk", "..kcck", "..kcck", "..kcck", "...kcck", "...kcck",
	"....kcck", ".....kcck", "......kcckk", ".......kcck", "........kkk",
]
const ARM_EAR = [  # la mano en el audífono
	"", "", ".....kkkk", "....kwwwwk", "....kwwwwk", "....kwwwwk", ".....kwwk", ".....kcck", ".....kcck",
	".....kcck", "......kcck", "......kcckk", ".......kcck", "........kkk",
]

static var cache = {}  # compartida: cada textura se crea una sola vez

# Crea todo al abrir el juego, para no trabar la partida.
static func warm():
	if not cache.is_empty():
		return
	var pieces = {"head": HEAD, "body": BODY, "shadow": SHADOW, "mast": MAST, "ball": BALL,
		"mast_bent": MAST_BENT, "ball_bent": BALL_BENT, "wave_0": WAVES[0], "wave_1": WAVES[1],
		"arm_down": ARM_DOWN, "arm_up": ARM_UP, "arm_ear": ARM_EAR}
	for key in EYES:
		pieces["eyes_" + key] = EYES[key]
	for key in pieces:
		cache[key] = PixelArt.texture(pieces[key], COLORS)
