extends Node
## Original pre-generated effects; audio and haptics have independent saved switches.
signal sound_played(event: String)
signal haptic_requested(duration_ms: int, amplitude: float)
const EVENTS := ["countdown_3", "countdown_2", "countdown_1", "go", "deploy", "land", "crash", "browse", "ui_click", "ui_open", "ui_back", "ui_toggle", "purchase", "equip", "error", "victory", "podium", "reward"]
const HAPTICS := {"countdown_3": [10,0.2], "countdown_2": [10,0.2], "countdown_1": [10,0.2], "go": [28,0.6], "deploy": [22,0.4], "land": [32,0.5], "crash": [70,0.8], "browse": [8,0.18], "purchase": [30,0.5], "equip": [14,0.3], "victory": [45,0.6], "reward": [45,0.6]}
var game: Node
var voices: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var voice_index := 0
var last_ui_at := -1000
var last_haptic_at := -1000
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	rng.randomize()
	for event in EVENTS: streams[event] = load("res://assets/audio/sfx/%s.wav" % event)
	for index in range(6):
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		voices.append(voice)

func play_event(event: String) -> void:
	if not streams.has(event): return
	var at := Time.get_ticks_msec()
	var ui := event.begins_with("ui_") or event == "browse"
	if game.sound_enabled and (not ui or at - last_ui_at >= 40):
		if ui: last_ui_at = at
		var voice: AudioStreamPlayer = voices[voice_index]
		voice_index = (voice_index + 1) % voices.size()
		voice.stop()
		voice.stream = streams[event]
		voice.volume_db = -14.0 if ui else -9.0
		voice.pitch_scale = rng.randf_range(0.97, 1.03) if event == "browse" else 1.0
		voice.play()
		sound_played.emit(event)
	if game.vibration_enabled and HAPTICS.has(event) and at - last_haptic_at >= 60:
		last_haptic_at = at
		var pattern: Array = HAPTICS[event]
		game._vibrate(int(pattern[0]), float(pattern[1]))
		haptic_requested.emit(int(pattern[0]), float(pattern[1]))

func stop_all() -> void:
	for voice in voices: voice.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: stop_all()

func _exit_tree() -> void:
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	streams.clear()
