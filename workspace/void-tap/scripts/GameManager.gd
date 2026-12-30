extends Node

# Void-Tap GameManager
# Score = survival time + collected bonus points. DIFFICULTY ramps on survival time only,
# so grabbing orbs (bonus points) doesn't distort the difficulty curve.

signal player_died
signal score_updated(score, high_score)
signal level_up(level)
signal effect(kind, world_pos)  # kind: "collect" | "shield" | "near_miss" | "death"

var is_playing: bool = false
var survival_time: float = 0.0
var bonus_points: int = 0
var arcade  # dificultad y marcas
var difficulty_level: int = 1
var _last_tick: int = 0

const Arcade = preload("res://scripts/Arcade.gd")
const OLD_SAVE = "user://voidtap_highscore.save"

# Por dificultad: velocidad, tiempo entre obstáculos, escudos, segundos por nivel
# y segundo en que empiezan los patrones.
const TUNING = [
	{"speed": 0.8, "interval": 1.2, "shield": 0.25, "level_time": 12, "patterns": 35.0},
	{"speed": 1.1, "interval": 0.9, "shield": 0.16, "level_time": 10, "patterns": 18.0},
	{"speed": 1.35, "interval": 0.68, "shield": 0.1, "level_time": 8, "patterns": 8.0},
]

func _ready():
	arcade = Arcade.new("void-tap", [30, 75, 150], Arcade.DEFAULT_PATH, _legacy_best())

func tuning() -> Dictionary:
	return TUNING[arcade.difficulty]

func score() -> int:
	return int(survival_time) + bonus_points

func start_game():
	survival_time = 0.0
	bonus_points = 0
	difficulty_level = 1
	_last_tick = 0
	arcade.start_run()
	is_playing = true
	score_updated.emit(0, arcade.high_score())
	level_up.emit(1)

func _process(delta):
	if is_playing:
		survival_time += delta
		score_updated.emit(score(), arcade.high_score())

		var t = int(survival_time)
		if t > _last_tick:
			_last_tick = t
			if AudioManager:
				AudioManager.play_beep(880.0, 0.05)
			# Sube de nivel cada tantos segundos, según la dificultad.
			if t % tuning().level_time == 0:
				difficulty_level += 1
				level_up.emit(difficulty_level)
				if AudioManager:
					AudioManager.play_level_up(difficulty_level)

# Award bonus points (orbs, near-misses) and fire a visual/audio effect at world_pos.
func add_points(p: int, world_pos: Vector2, kind: String = "collect"):
	if not is_playing:
		return
	bonus_points += p
	score_updated.emit(score(), arcade.high_score())
	if AudioManager:
		if kind == "collect":
			AudioManager.play_collect()
		elif kind == "near_miss":
			AudioManager.play_near_miss()
	effect.emit(kind, world_pos)

# Shield pickup: no points, just SFX + effect (the shield state lives on the Player).
func grant_shield(world_pos: Vector2):
	if AudioManager:
		AudioManager.play_shield()
	effect.emit("shield", world_pos)

# Fire a visual effect without points/SFX (e.g. an obstacle absorbed by a shield).
func notify_effect(kind: String, world_pos: Vector2):
	effect.emit(kind, world_pos)

func game_over():
	if not is_playing:
		return
	is_playing = false
	if AudioManager:
		AudioManager.play_death()
	arcade.submit(score())
	# Sin pausar el árbol: así suenan y se ven el choque y el temblor.
	player_died.emit()

func _legacy_best() -> int:
	var file = FileAccess.open(OLD_SAVE, FileAccess.READ)
	return file.get_32() if file else 0
