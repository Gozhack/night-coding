# Dibujos del tablero y de los botones. Un carácter = un píxel (ver PixelArt.gd).

const PALETTE = {
	"k": Color("#0b1026"), "w": Color("#e8ecff"), "m": Color("#9aa6d6"), "d": Color("#5b6799"),
	"c": Color("#38bdf8"), "o": Color("#ff9a3d"), "y": Color("#ffe14d"),
}

const FUEL = [
	".oooo.w.",
	".o..o.ww",
	"oooooooo",
	"oyyyyyyo",
	"oooooooo",
	"oyyyyyyo",
	"oooooooo",
	"oooooooo",
]

const FALL = [
	"..wwww..",
	"..wwww..",
	"........",
	"..wwww..",
	"wwwwwwww",
	".wwwwww.",
	"..wwww..",
	"...ww...",
]

const SHIP = [
	"...ww...",
	"..wccw..",
	"..wccw..",
	".wwwwwm.",
	".wwwwwm.",
	"..mmmm..",
	".d.oo.d.",
	"dd....dd",
]

const LEFT = [
	".....ww.....",
	"....www.....",
	"...wwww.....",
	"..wwwwwwwwww",
	".wwwwwwwwwww",
	"wwwwwwwwwwww",
	".wwwwwwwwwww",
	"..wwwwwwwwww",
	"...wwww.....",
	"....www.....",
	".....ww.....",
]

const THRUST = [
	".....ww.....",
	"....wwww....",
	"...wwwwww...",
	"..wwwwwwww..",
	".wwwwwwwwww.",
	"....wwww....",
	"....wwww....",
	"............",
	"...oooooo...",
	"..ooyyyyoo..",
	"..oyywwyyo..",
	"...oyyyyo...",
	"....oyyo....",
	".....oo.....",
]
