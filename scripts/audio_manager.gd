class_name GameAudio
extends Node
## AudioManager — BGM + SFX with volume buses done simply.

var bgm_player: AudioStreamPlayer
var sfx_players: Array = []
const SFX_POOL := 6

const SFX := {
	"click": "res://assets/audio/sfx/click.ogg",
	"confirm": "res://assets/audio/sfx/confirm.ogg",
	"perfect": "res://assets/audio/sfx/perfect.ogg",
	"magnet": "res://assets/audio/sfx/dock_magnet.ogg",
	"impact": "res://assets/audio/sfx/impact.ogg",
	"load": "res://assets/audio/kenney_scifi_sounds/doorOpen_000.ogg",
	"unload": "res://assets/audio/kenney_scifi_sounds/doorClose_000.ogg",
	"alarm": "res://assets/audio/kenney_scifi_sounds/computerNoise_000.ogg",
	"engine": "res://assets/audio/kenney_scifi_sounds/engineCircular_000.ogg",
	"explosion": "res://assets/audio/kenney_scifi_sounds/explosionCrunch_000.ogg",
}

var _engine_player: AudioStreamPlayer

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = load("res://assets/audio/bgm/space_ambience.ogg")
	bgm_player.volume_db = -14.0
	add_child(bgm_player)
	for i in SFX_POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)
	_engine_player = AudioStreamPlayer.new()
	_engine_player.stream = load(SFX["engine"])
	_engine_player.volume_db = -18.0
	add_child(_engine_player)

func play_bgm() -> void:
	if bgm_player.stream and not bgm_player.playing:
		bgm_player.play()

func engine_on(on: bool) -> void:
	if on and not _engine_player.playing:
		_engine_player.play()
	elif not on and _engine_player.playing:
		_engine_player.stop()

func set_engine_pitch(speed_ratio: float) -> void:
	_engine_player.pitch_scale = clampf(0.8 + speed_ratio * 0.6, 0.8, 1.6)

func play_sfx(name: String) -> void:
	var path: String = SFX.get(name, "")
	if path.is_empty():
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = load(path)
			p.play()
			return
