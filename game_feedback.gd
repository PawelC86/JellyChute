extends Node
## Original pre-generated effects; audio and haptics have independent saved switches.
signal sound_played(event: String)
signal haptic_requested(duration_ms: int, amplitude: float)
const EVENTS := ["countdown_3", "countdown_2", "countdown_1", "go", "deploy", "land", "crash", "browse", "ui_click", "ui_open", "ui_back", "ui_toggle", "purchase", "equip", "error", "victory", "podium", "reward", "volume_preview"]
const HAPTICS := {"countdown_3": [35,0.75], "countdown_2": [35,0.75], "countdown_1": [35,0.75], "go": [110,1.0], "deploy": [90,1.0], "land": [110,1.0], "crash": [200,1.0], "browse": [25,0.7], "purchase": [100,1.0], "equip": [60,0.85], "victory": [150,1.0], "reward": [150,1.0], "vibration_test": [180,1.0]}
var game: Node
var voices: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var voice_index := 0
var last_ui_at := -1000
var last_haptic_at := -1000
var round_accent: AudioStreamPlayer
var music: AudioStreamPlayer
var music_level := 0.0
var music_tracks: Dictionary = {}
var wind: AudioStreamPlayer
var wind_level := 0.0
var foreground := true
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	rng.randomize()
	for event in EVENTS: streams[event] = load("res://assets/audio/sfx/%s.wav" % event)
	music = AudioStreamPlayer.new()
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	for track in ["cloud-cocktail", "mission-wobble-complete"]:
		var music_stream := load("res://assets/audio/music/%s.ogg" % track).duplicate() as AudioStreamOggVorbis
		music_stream.loop = true
		music_tracks[track] = music_stream
	music.stream = music_tracks["cloud-cocktail"]
	music.volume_db = -60.0
	add_child(music)
	round_accent = AudioStreamPlayer.new()
	round_accent.process_mode = Node.PROCESS_MODE_ALWAYS
	var accent_stream := load("res://assets/audio/music/round-complete-accent.ogg").duplicate() as AudioStreamOggVorbis
	accent_stream.loop = false
	round_accent.stream = accent_stream
	add_child(round_accent)
	wind = AudioStreamPlayer.new()
	wind.process_mode = Node.PROCESS_MODE_PAUSABLE
	var wind_stream := load("res://assets/audio/sfx/wind.wav").duplicate() as AudioStreamWAV
	wind_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind_stream.loop_begin = 0
	wind_stream.loop_end = int(wind_stream.get_length() * wind_stream.mix_rate)
	wind.stream = wind_stream
	wind.volume_db = -60.0
	add_child(wind)
	for index in range(6):
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		voices.append(voice)

func play_event(event: String, with_haptics: bool = true, gain_db: float = 0.0) -> void:
	if not streams.has(event): return
	var at := Time.get_ticks_msec()
	var ui := event.begins_with("ui_") or event == "browse"
	if game.sound_enabled and game.effects_volume > 0.0 and (not ui or at - last_ui_at >= 40):
		if ui: last_ui_at = at
		var voice: AudioStreamPlayer = voices[voice_index]
		voice_index = (voice_index + 1) % voices.size()
		voice.stop()
		voice.stream = streams[event]
		voice.volume_db = -14.0 if ui else -9.0
		if event.begins_with("countdown_") or event == "go": voice.volume_db = -14.0
		elif event == "volume_preview": voice.volume_db = -5.0
		voice.volume_db += gain_db
		voice.set_meta("base_volume_db", voice.volume_db)
		voice.volume_db += linear_to_db(maxf(game.effects_volume, 0.0001))
		voice.pitch_scale = rng.randf_range(0.97, 1.03) if event == "browse" else 1.0
		voice.play()
		sound_played.emit(event)
	if with_haptics: _play_haptic(event)

func _play_haptic(event: String, force: bool = false) -> void:
	var at := Time.get_ticks_msec()
	if not game.vibration_enabled or not HAPTICS.has(event): return
	if not force and at - last_haptic_at < 60: return
	last_haptic_at = at
	var pattern: Array = HAPTICS[event]
	game._vibrate(int(pattern[0]), float(pattern[1]))
	haptic_requested.emit(int(pattern[0]), float(pattern[1]))

func preview_vibration() -> void:
	_play_haptic("vibration_test", true)

func play_round_accent() -> void:
	if not foreground or not game.music_enabled or game.music_volume <= 0.0 or game.state != "results": return
	round_accent.volume_db = linear_to_db(game.music_volume) - 12.0
	round_accent.play()

func _process(delta: float) -> void:
	if round_accent.playing:
		if not foreground or not game.music_enabled or game.music_volume <= 0.0 or game.state != "results" or get_tree().paused:
			round_accent.stop()
		else:
			round_accent.volume_db = linear_to_db(game.music_volume) - 12.0
	update_effects_volume()
	var options_open: bool = game.options != null and game.options.busy()
	var menu_music: bool = foreground and game.music_enabled and game.music_volume > 0.0 and game.state in ["menu", "shop", "podium"] and (not get_tree().paused or options_open)
	if game.ads != null and game.ads.presenting: menu_music = false
	var track: String = "mission-wobble-complete" if game.state == "podium" else "cloud-cocktail"
	if menu_music and music.stream != music_tracks[track]:
		music.stop()
		music_level = 0.0
		music.stream = music_tracks[track]
	var music_target: float = game.music_volume if menu_music else 0.0
	music_level = move_toward(music_level, music_target, delta * 2.5)
	if music_level > 0.001:
		if not music.playing and menu_music: music.play()
		music.volume_db = linear_to_db(maxf(music_level, 0.0001)) - 12.0
	else:
		music.stop()
	var falling := false
	if foreground and game.sound_enabled and game.effects_volume > 0.0 and not get_tree().paused and game.state in ["race", "settle"] and not game.racers.is_empty():
		falling = not game.racers[0].open and not game.racers[0].done
	var target := 1.0 if falling else 0.0
	wind_level = move_toward(wind_level, target, delta / (0.25 if falling else 0.10))
	if wind_level > 0.001:
		if not wind.playing and falling: wind.play()
		wind.volume_db = linear_to_db(wind_level * game.effects_volume * 0.65 * db_to_linear(-23.0))
	else:
		wind.stop()

func update_effects_volume() -> void:
	for voice in voices:
		voice.volume_db = float(voice.get_meta("base_volume_db", -9.0)) + linear_to_db(maxf(game.effects_volume, 0.0001))
		if not game.sound_enabled: voice.volume_db = -80.0

func stop_all() -> void:
	round_accent.stop()
	music_level = 0.0
	music.stop()
	stop_effects()

func stop_effects() -> void:
	wind_level = 0.0
	wind.stop()
	for voice in voices: voice.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		foreground = false
		stop_all()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		foreground = true

func _exit_tree() -> void:
	if is_instance_valid(round_accent):
		round_accent.stop()
		round_accent.stream = null
	if is_instance_valid(music):
		music.stop()
		music.stream = null
	if is_instance_valid(wind):
		wind.stop()
		wind.stream = null
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	music_tracks.clear()
	streams.clear()
