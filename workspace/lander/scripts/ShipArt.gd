# Dibujos de la nave: un carácter = un píxel (ver PixelArt.gd).

const PixelArt = preload("res://scripts/PixelArt.gd")

const PALETTE = {
	"k": Color("#0b1026"), "w": Color("#e8ecff"), "a": Color("#9aa6d6"), "d": Color("#5b6799"),
	"v": Color("#38bdf8"), "o": Color("#ff9a3d"), "y": Color("#ffe14d"),
	"g": Color("#3dff8b"), "r": Color("#ff3355"),
}

const BODY = [
	"........a........",
	"........a........",
	"......kkkkk......",
	".....kwwwaak.....",
	"....kwkkkkkak....",
	"....kwkwvvkak....",
	"....kwkvvvkak....",
	"....kwwkkkaak....",
	"...kwwaaaaaddk...",
	"..kwwoooooooadk..",
	"..kwwaaaaaaaddk..",
	"..kkdddddddddkk..",
	".waa.kkkkkkk.aad.",
	".wa...kaddk...ad.",
	"wa....kaddk....ad",
	"w...............d",
	"wwaa.........aadd",
]

const FLAMES = [
	["ooyoo", "oywyo", "oywyo", ".oyo.", ".oyo.", "..o.."],
	["ooyoo", "oywyo", "oywyo", "oywyo", ".oyo.", ".oyo.", "..o..", "..r.."],
	["ooyoo", "oywyo", ".oyo.", ".oyo.", "..o.."],
]

# Chorro lateral: sale hacia la derecha; al otro lado se dibuja en espejo.
const JETS = [["wyo.", "yyoo"], ["wyyo", "yo.."]]

const FLAGS = [
	["wggggg.", "wggwggg", "wggggg.", "w......", "w......", "w......", "w......"],
	["w.ggggg", "wggwggg", "wgg.ggg", "w......", "w......", "w......", "w......"],
]

static func one(rows: Array) -> Texture2D:
	return PixelArt.texture(rows, PALETTE)

static func many(drawings: Array) -> Array:
	return drawings.map(one)
