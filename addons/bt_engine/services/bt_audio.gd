class_name BTAudio
extends Node
## Small voice pool for effects plus one looping ambience track.

const VOICES := 8
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _streams := {}
var _next := 0
var _settings: BTSettings

func setup(settings: BTSettings) -> void:
	_settings = settings
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	settings.changed.connect(func(_k: String) -> void: _apply_music())

func register(id: String, path: String) -> void:
	if ResourceLoader.exists(path):
		_streams[id] = load(path)

func play(id: String, pitch := 1.0, volume := 1.0) -> void:
	var level := float(_settings.get_value("sound")) * volume
	if level <= 0.01 or not _streams.has(id):
		return
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[id]
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = linear_to_db(level)
	p.play()

func music(id: String) -> void:
	if _streams.has(id):
		_music.stream = _streams[id]
		_apply_music()

func _apply_music() -> void:
	var level := float(_settings.get_value("music"))
	if level <= 0.01 or _music.stream == null:
		_music.stop()
		return
	_music.volume_db = linear_to_db(level)
	if not _music.playing:
		_music.play()
