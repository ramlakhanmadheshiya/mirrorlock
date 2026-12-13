extends Node
## Sound effects and music, honouring the player's settings.
## Effects play from a small pool of players so quick sounds can overlap.

const SFX_DIR: String = "res://assets/audio/sfx/"
const MUSIC_DIR: String = "res://assets/audio/music/"
const POOL_SIZE: int = 8
const MUSIC_DB: float = -16.0

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music: AudioStreamPlayer
var _music_name: String = ""


var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	Profile.settings_changed.connect(_apply_settings)


## Releases playing streams on quit so nothing is left referenced.
func _exit_tree() -> void:
	stop_all()


func stop_all() -> void:
	_music.stop()
	_music.stream = null
	for p: AudioStreamPlayer in _pool:
		p.stop()
		p.stream = null
	_streams.clear()


func _stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path: String = SFX_DIR + name + ".wav"
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
	return _streams[name]


## Player volume settings (0..1).
func _volume(key: String) -> float:
	return clampf(float(Profile.setting(key, 0.8)), 0.0, 1.0)


func play(name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var vol: float = _volume("sound_volume")
	# Headless runs (tests, CI) have no audio output.
	if vol <= 0.01 or _headless:
		return
	var s: AudioStream = _stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = volume_db + linear_to_db(vol)
	p.play()


func music(name: String) -> void:
	_music_name = name
	# Headless runs (tests, CI) have no audio output; skip the long-lived stream.
	if _volume("music_volume") <= 0.01 or DisplayServer.get_name() == "headless":
		_music.stop()
		return
	var path: String = MUSIC_DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if _music.stream == s and _music.playing:
		return
	if s is AudioStreamWAV:
		var w: AudioStreamWAV = s
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	_music.stream = s
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", _music_db(), 1.5)


## Silences music while a full-screen video plays; it fades back on the next track.
func stop_music_briefly() -> void:
	_music.stop()


func _music_db() -> float:
	return MUSIC_DB + linear_to_db(maxf(0.001, _volume("music_volume")))


func _apply_settings() -> void:
	if _volume("music_volume") <= 0.01:
		_music.stop()
	elif not _music.playing:
		if not _music_name.is_empty():
			music(_music_name)
	else:
		_music.volume_db = _music_db()
