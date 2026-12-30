extends Control

# Signal: memoria de colores estilo Simón. Observa la secuencia y repítela.
# Cada ronda agrega un color. Un error termina la partida, después de mostrar cuál era.

const Screens = preload("res://scripts/Screens.gd")
const Pad = preload("res://scripts/Pad.gd")

enum State { MENU, SHOWING, INPUT, REVEAL, OVER }

const COLORS := [Color("#ef4444"), Color("#22c55e"), Color("#3b82f6"), Color("#eab308")]
const TONES := [330.0, 392.0, 494.0, 587.0]  # un tono por color
const NAMES := ["ROJO (círculo)", "VERDE (triángulo)", "AZUL (cuadrado)", "AMARILLO (rombo)"]
const HELP = "Observa la secuencia de colores y repítela tocando los botones.\nCada ronda agrega un color.\nEn computadora también puedes usar las teclas 1, 2, 3 y 4."
const GAP = 20.0

var save_path = "user://signal_rounds.save"
var old_save_path = "user://signal_best.save"  # contaba también la ronda fallada

var pads: Array = []
var sequence: Array[int] = []
var input_index: int = 0
var level: int = 0
var best: int = 0
var state: State = State.MENU
var screens: CanvasLayer
var _run = 0  # cambia en cada partida: cancela las esperas de la anterior

var audio_player: AudioStreamPlayer
var generator: AudioStreamGeneratorPlayback
var sample_rate: float = 22050.0

func _ready():
	_setup_audio()
	_load_best()
	for i in COLORS.size():
		var pad = Pad.new()
		pad.color = COLORS[i]
		pad.shape = i
		pad.tapped.connect(_on_pad.bind(i))
		add_child(pad)
		pads.append(pad)
	resized.connect(_layout)
	_layout()
	screens = Screens.new()
	screens.setup("SIGNAL", Color("#38bdf8"), HELP, start_game)
	add_child(screens)

func _layout():
	var side = min((size.x - 60.0 - GAP) / 2.0, (size.y - 150.0 - GAP) / 2.0, 280.0)
	var origin = Vector2(size.x / 2.0 - side - GAP / 2.0, 110.0 + (size.y - 130.0 - side * 2.0 - GAP) / 2.0)
	for i in pads.size():
		pads[i].size = Vector2(side, side)
		pads[i].position = origin + Vector2(i % 2, i / 2) * (side + GAP)

# ---------- Partida ----------

func start_game():
	_run += 1
	sequence.clear()
	for pad in pads:
		pad.flash(0.0)
	screens.show_play()
	_next_round()

func completed() -> int:
	return max(level - 1, 0)

func _say(text: String, color: Color):
	screens.hud_label.text = "RONDA %d    RÉCORD %d" % [level, best]
	screens.message_label.text = text
	screens.message_label.modulate = color

# Espera que se detiene con la pausa. Devuelve false si esa partida ya no existe.
func _wait(seconds: float, run: int) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return run == _run

func _next_round():
	sequence.append(randi() % 4)
	level = sequence.size()
	state = State.SHOWING
	input_index = 0
	_say("OBSERVA", Color("#facc15"))
	var run = _run
	if not await _wait(0.7, run):
		return
	var on_time = maxf(0.22, 0.5 - level * 0.015)
	for index in sequence:
		pads[index].flash(on_time)
		_play_tone(TONES[index], on_time, 0.25)
		if not await _wait(on_time + 0.18, run):
			return
	state = State.INPUT
	_say_turn()

func _say_turn():
	_say("TU TURNO  %d/%d" % [input_index, sequence.size()], Color("#22ff88"))

func _on_pad(index: int):
	if state == State.SHOWING and input_index == 0:
		_say("ESPERA, todavía no termina", Color("#facc15"))
	if state != State.INPUT:
		return
	pads[index].flash(0.18)
	if index != sequence[input_index]:
		_fail()
		return
	_play_tone(TONES[index], 0.18, 0.25)
	input_index += 1
	_say_turn()
	if input_index >= sequence.size():
		state = State.SHOWING
		_say("¡BIEN!", Color("#22ff88"))
		if await _wait(0.6, _run):
			_next_round()

func _fail():
	state = State.REVEAL
	_play_error()
	var right = sequence[input_index]
	_say("Era %s" % NAMES[right], COLORS[right].lightened(0.3))
	var run = _run
	if not await _wait(0.35, run):
		return
	for i in 3:
		pads[right].flash(0.2)
		if not await _wait(0.33, run):
			return
	_game_over(right)

func _game_over(right: int):
	state = State.OVER
	var is_record = completed() > best
	if is_record:
		best = completed()
		_save_best()
	screens.show_over("FALLASTE", Color("#ef4444"), "Era %s, paso %d de %d\nRondas completadas: %d\n%s" % [
		NAMES[right], input_index + 1, sequence.size(), completed(),
		"¡NUEVO RÉCORD!" if is_record else "Récord: %d" % best])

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

# ---------- Récord ----------

func _save_best():
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_32(best)

func _load_best():
	var old = not FileAccess.file_exists(save_path)
	var path = old_save_path if old else save_path
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			best = file.get_32()
			if old:
				best = max(best - 1, 0)
