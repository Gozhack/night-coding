extends RefCounted

# Dificultad, récord, última partida y medallas de un juego, guardados por dificultad.
# Archivo idéntico en los 4 juegos. En web copia las marcas a localStorage
# ("noct.<juego>") para que el hub pueda mostrarlas sin abrir el juego.

const DIFFICULTIES = ["FÁCIL", "NORMAL", "DIFÍCIL"]
const MEDALS = ["BRONCE", "PLATA", "ORO"]
const DEFAULT_PATH = "user://arcade.cfg"

var game_id = ""
var path = DEFAULT_PATH
var medal_scores = [1, 2, 3]
var difficulty = 1
var best = [0, 0, 0]
var last = [-1, -1, -1]  # -1 = sin jugar
var is_new_best = false

# legacy_best: récord del formato anterior; cuenta como NORMAL la primera vez.
func _init(id: String, medals: Array, save_path: String = DEFAULT_PATH, legacy_best: int = 0):
	game_id = id
	medal_scores = medals
	path = save_path
	var file = ConfigFile.new()
	if file.load(path) == OK:
		difficulty = clampi(int(file.get_value(game_id, "difficulty", 1)), 0, 2)
		for i in 3:
			best[i] = int(file.get_value(game_id, "best_%d" % i, 0))
			last[i] = int(file.get_value(game_id, "last_%d" % i, -1))
	else:
		best[1] = legacy_best
	save()

func save():
	var file = ConfigFile.new()
	file.load(path)
	file.set_value(game_id, "difficulty", difficulty)
	for i in 3:
		file.set_value(game_id, "best_%d" % i, best[i])
		file.set_value(game_id, "last_%d" % i, last[i])
	file.save(path)
	if OS.has_feature("web"):
		var data = JSON.stringify({"difficulty": difficulty, "best": best, "last": last, "medals": medal_scores})
		JavaScriptBridge.eval("try{localStorage.setItem('noct.%s',%s)}catch(e){}" % [game_id, JSON.stringify(data)])

func set_difficulty(value: int):
	difficulty = clampi(value, 0, 2)
	save()

func start_run():
	is_new_best = false

func high_score() -> int:
	return best[difficulty]

# Se puede llamar varias veces por partida (Lander guarda en cada aterrizaje).
func submit(score: int):
	last[difficulty] = score
	if score > best[difficulty]:
		best[difficulty] = score
		is_new_best = true
	save()

func medal_count(score: int) -> int:
	return medal_scores.filter(func(needed): return score >= needed).size()

func stars(score: int) -> String:
	var count = medal_count(score)
	return "★".repeat(count) + "☆".repeat(3 - count)

func next_medal(score: int) -> String:
	var count = medal_count(score)
	if count == 3:
		return "¡TIENES EL ORO!"
	return "%s A LOS %d" % [MEDALS[count], medal_scores[count]]

# Texto para la pantalla de inicio.
func status() -> String:
	var played = "-" if last[difficulty] < 0 else str(last[difficulty])
	return "RÉCORD %d    ÚLTIMA %s\n%s  %s" % [high_score(), played, stars(high_score()), next_medal(high_score())]

# Texto para el fin de partida.
func summary(score: int) -> String:
	var text = "PUNTOS %d    %s\n" % [score, stars(score)]
	if is_new_best:
		text += "¡NUEVO RÉCORD!"
	else:
		text += "RÉCORD %d" % high_score()
		if score < high_score():
			text += "  TE FALTARON %d" % (high_score() - score)
	var count = medal_count(score)
	if count < 3:
		text += "\n%s: FALTAN %d" % [MEDALS[count], medal_scores[count] - score]
	return text
