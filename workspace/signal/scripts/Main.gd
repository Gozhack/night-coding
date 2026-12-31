extends Control

# Signal: memoria de colores estilo Simón. Observa la secuencia y repítela.
# Cada ronda agrega un color. Un error termina la partida, después de mostrar cuál era.

const Screens = preload("res://scripts/Screens.gd")
const Pad = preload("res://scripts/Pad.gd")
const Arcade = preload("res://scripts/Arcade.gd")
const Console = preload("res://scripts/Console.gd")
const Robot = preload("res://scripts/Robot.gd")
const Hud = preload("res://scripts/Hud.gd")
const Mood = Robot.Mood

# Por dificultad: colores al empezar, luz inicial, luz mínima y pausa entre colores.
const TUNING = [
	{"start": 1, "on": 0.55, "min": 0.3, "gap": 0.2},
	{"start": 2, "on": 0.42, "min": 0.2, "gap": 0.14},
	{"start": 4, "on": 0.3, "min": 0.14, "gap": 0.09},
]

enum State { MENU, SHOWING, INPUT, REVEAL, OVER }

const COLORS := [Color("#ff3355"), Color("#3dff8b"), Color("#38bdf8"), Color("#ffe14d")]
const TONES := [330.0, 392.0, 494.0, 587.0]  # un tono por color
const NAMES := ["ROJO (CÍRCULO)", "VERDE (TRIÁNGULO)", "AZUL (CUADRADO)", "AMARILLO (ROMBO)"]
const HELP = "Mira la secuencia y repítela\nCada ronda agrega un color\nToca o usa las teclas 1 a 4"
const GAP = 20.0
const YELLOW = Color("#ffe14d")
const GREEN = Color("#3dff8b")

var save_path = Arcade.DEFAULT_PATH  # los tests usan otro archivo
var arcade
var old_save_path = "user://signal_best.save"

var pads: Array = []
var sequence: Array[int] = []
var input_index: int = 0
var level: int = 0
var state: State = State.MENU
var console: Node2D
var robot: Node2D
var hud: CanvasLayer
var screens: CanvasLayer
var _run = 0  # cambia en cada partida: cancela las esperas de la anterior

var audio_player: AudioStreamPlayer
var generator: AudioStreamGeneratorPlayback
var sample_rate: float = 22050.0

func _ready():
	_setup_audio()
	arcade = Arcade.new("signal", [5, 9, 14], save_path, _legacy_best())
	console = Console.new()
	add_child(console)
	for i in COLORS.size():
		var pad = Pad.new()
		pad.color = COLORS[i]
		pad.shape = i
		pad.tapped.connect(_on_pad.bind(i))
		add_child(pad)
		pads.append(pad)
	robot = Robot.new()
	add_child(robot)
	hud = Hud.new()
	add_child(hud)
	resized.connect(_layout)
	_layout()
	screens = Screens.new()
	screens.setup("SIGNAL", Color("#38bdf8"), HELP, start_game, arcade)
	add_child(screens)
	hud.visible = screens.hud_label.visible
	screens.hud_label.visibility_changed.connect(func(): hud.visible = screens.hud_label.visible)

func _layout():
	var side = min((size.x - 60.0 - GAP) / 2.0, (size.y - 150.0 - GAP) / 2.0, 280.0)
	var origin = Vector2(size.x / 2.0 - side - GAP / 2.0, 110.0 + (size.y - 130.0 - side * 2.0 - GAP) / 2.0)
	for i in pads.size():
		pads[i].size = Vector2(side, side)
		pads[i].position = origin + Vector2(i % 2, i / 2) * (side + GAP)
	var board = Rect2(origin, Vector2.ONE * (side * 2.0 + GAP))
	console.layout(size, board)
	# El robot va donde sobra espacio: a la izquierda en horizontal, arriba en vertical.
	var free = Rect2(0, 110, board.position.x - 24.0, size.y - 120.0)
	if size.y > size.x:
		free = Rect2(0, 110, size.x, board.position.y - 24.0 - 110.0)
	robot.layout(free if min(free.size.x, free.size.y) >= 170.0 else Rect2())

# ---------- Partida ----------

func start_game():
	_run += 1
	sequence.clear()
	level = 0
	arcade.start_run()
	for i in tuning().start - 1:
		sequence.append(randi() % 4)
	for pad in pads:
		pad.flash(0.0)
	screens.show_play()
	_next_round()

func tuning() -> Dictionary:
	return TUNING[arcade.difficulty]

func completed() -> int:
	return max(level - 1, 0)

func _say(text: String, color: Color):
	hud.update_values({"level": level, "best": arcade.high_score(), "step": input_index, "total": sequence.size()}, text, color)

# Un color encendido en el botón, el mueble y el robot.
func _light(index: int, seconds: float):
	pads[index].flash(seconds)
	console.pulse(COLORS[index], seconds)
	robot.pulse(COLORS[index], seconds)

# Espera que se detiene con la pausa. Devuelve false si esa partida ya no existe.
func _wait(seconds: float, run: int) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return run == _run

func _next_round():
	sequence.append(randi() % 4)
	level += 1
	state = State.SHOWING
	input_index = 0
	_say("OBSERVA", YELLOW)
	robot.show_mood(Mood.WATCH)
	var run = _run
	if not await _wait(0.7, run):
		return
	var on_time = maxf(tuning().min, tuning().on - level * 0.012)
	for index in sequence:
		_light(index, on_time)
		_play_tone(TONES[index], on_time, 0.25)
		if not await _wait(on_time + tuning().gap, run):
			return
	state = State.INPUT
	robot.show_mood(Mood.LISTEN)
	_say_turn()

func _say_turn():
	_say("TU TURNO", GREEN)

func _on_pad(index: int):
	if state == State.SHOWING and input_index == 0:
		_say("ESPERA, AÚN NO TERMINA", YELLOW)
	if state != State.INPUT:
		return
	_light(index, 0.18)
	if index != sequence[input_index]:
		_fail()
		return
	_play_tone(TONES[index], 0.18, 0.25)
	input_index += 1
	_say_turn()
	if input_index >= sequence.size():
		state = State.SHOWING
		_say("¡BIEN!", GREEN)
		robot.show_mood(Mood.GOOD)
		if await _wait(0.6, _run):
			_next_round()

func _fail():
	state = State.REVEAL
	_play_error()
	robot.show_mood(Mood.FAIL)
	var right = sequence[input_index]
	_say("ERA %s" % NAMES[right], COLORS[right].lightened(0.3))
	var run = _run
	if not await _wait(0.35, run):
		return
	for i in 3:
		_light(right, 0.2)
		if not await _wait(0.33, run):
			return
	_game_over(right)

func _game_over(right: int):
	state = State.OVER
	arcade.submit(completed())
	screens.show_over("FALLASTE", Color("#ff3355"), "ERA %s, PASO %d DE %d\n%s" % [
		NAMES[right], input_index + 1, sequence.size(), arcade.summary(completed())])

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		_on_pad(event.keycode - KEY_1)

# ---------- Audio (procedural tones) ----------

func _setup_audio():
	audio_player = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = 0.6
	audio_player.stream = stream
	# El sonido se genera al vuelo: en web no puede reproducirse como muestra.
	audio_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(audio_player)

func _resume_audio():
	if audio_player and not audio_player.playing:
		audio_player.play()
		generator = audio_player.get_stream_playback()

func _play_tone(freq: float, duration: float, volume: float):
	_resume_audio()
	if not generator:
		return
	var frames = min(int(duration * sample_rate), generator.get_frames_available())
	var phase = 0.0
	var increment = freq / sample_rate
	for i in range(frames):
		var sample = sin(phase * TAU) * volume
		if i < 200:
			sample *= i / 200.0
		if i > frames - 200:
			sample *= float(frames - i) / 200.0
		generator.push_frame(Vector2(sample, sample))
		phase = fmod(phase + increment, 1.0)

func _play_error():
	_resume_audio()
	if not generator:
		return
	var frames = min(int(0.4 * sample_rate), generator.get_frames_available())
	for i in range(frames):
		var env = float(frames - i) / float(frames)
		generator.push_frame(Vector2(randf_range(-0.4, 0.4) * env, randf_range(-0.4, 0.4) * env))

# El récord viejo contaba también la ronda fallada.
func _legacy_best() -> int:
	var file = FileAccess.open(old_save_path, FileAccess.READ)
	return max(file.get_32() - 1, 0) if file else 0
