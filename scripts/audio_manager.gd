class_name AudioManager
extends Node
## CC0 audio only: Kenney Sci-Fi Sounds (CC0 1.0, kenney.nl).
## Files copied under assets/audio/kenney_scifi_sounds/ with the bundled License.txt.
## No paid / unclear-license audio is used.

var _players: Dictionary = {}
var _engine_player: AudioStreamPlayer


func _ready() -> void:
	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EngineHum"
	_engine_player.stream = _load_sound("engineCircular_000.ogg")
	_engine_player.volume_db = -18.0
	_engine_player.bus = "Master"
	add_child(_engine_player)
	if _engine_player.stream != null:
		_engine_player.play()


func _load_sound(file_name: String) -> AudioStream:
	var path := "res://assets/audio/kenney_scifi_sounds/" + file_name
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null


func play(name: String, file_name: String, volume_db: float = -8.0) -> void:
	var stream := _load_sound(file_name)
	if stream == null:
		return
	var p: AudioStreamPlayer
	if _players.has(name):
		p = _players[name]
	else:
		p = AudioStreamPlayer.new()
		p.name = "SFX_" + name
		add_child(p)
		_players[name] = p
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func play_dock() -> void:
	play("dock", "forceField_000.ogg", -8.0)


func play_load() -> void:
	play("load", "doorOpen_000.ogg", -8.0)


func play_unload() -> void:
	play("unload", "doorClose_000.ogg", -8.0)


func play_alert() -> void:
	play("alert", "computerNoise_000.ogg", -10.0)


func play_damage() -> void:
	play("damage", "impactMetal_000.ogg", -6.0)


func play_emergency() -> void:
	play("emergency", "explosionCrunch_000.ogg", -10.0)


func set_engine_level(level: float) -> void:
	# level 0..1 — engine hum follows speed.
	if _engine_player != null and _engine_player.stream != null:
		_engine_player.volume_db = -22.0 + level * 10.0
		_engine_player.pitch_scale = 0.9 + level * 0.35
