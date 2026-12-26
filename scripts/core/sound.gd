extends Node
## Music and effects. Files are made by tools/make_audio.py.

var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var current := ""
var _next := 0
var _cache := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	for i in 8:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	apply()

func apply() -> void:
	music.volume_db = linear_to_db(maxf(0.0001, Config.values.music))

func _load(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]

func play_music(name: String) -> void:
	if name == current:
		return
	current = name
	var s := _load("res://assets/music/%s.ogg" % name)
	music.stop()
	if s != null:
		if s is AudioStreamOggVorbis:
			s.loop = name != "victory"
		music.stream = s
		apply()
		music.play()

func sfx(name: String, pitch := 1.0) -> void:
	var s := _load("res://assets/sounds/%s.wav" % name)
	if s == null:
		return
	var v := voices[_next]
	_next = (_next + 1) % voices.size()
	v.stream = s
	v.pitch_scale = pitch
	v.volume_db = linear_to_db(maxf(0.0001, Config.values.sfx))
	v.play()
