extends Node
## Centralized music and SFX manager.
## Reuses the original 2D handmade tracks and layers synthesized horror SFX.

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _current_music_path: String = ""
var _base_music_db: float = -4.0
var _music_gain: float = 0.85

const MENU_MUSIC := "res://assets/audio/BoxedPanic Mainmenu.mp3"
const INGAME_MUSIC := "res://assets/audio/Ingame.mp3"
const ACCEPT_SFX := "res://assets/audio/Accept.mp3"
const REJECT_SFX := "res://assets/audio/Reject.mp3"
const CHUTE_LURKER_SFX := "res://assets/audio/ChutekLurker.mp3"


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Master"
	add_child(_ambience_player)

	_music_player.finished.connect(func():
		if _current_music_path != "":
			_music_player.play()
	)
	_ambience_player.finished.connect(func():
		if _ambience_player.stream != null:
			_ambience_player.play()
	)


func load_sound(path: String) -> AudioStream:
	if _sfx_cache.has(path):
		return _sfx_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream:
		_sfx_cache[path] = stream
	return stream


func play_music(path: String, volume_db: float = -4.0) -> void:
	_base_music_db = volume_db
	var final_db: float = -80.0 if _music_gain <= 0.005 else (volume_db + linear_to_db(_music_gain))
	if _current_music_path == path and _music_player.playing:
		_music_player.volume_db = final_db
		return
	var stream := load_sound(path)
	if not stream:
		return
	_current_music_path = path
	_music_player.stream = stream
	_music_player.volume_db = final_db
	_music_player.play()


func apply_music_gain(gain: float) -> void:
	_music_gain = clampf(gain, 0.0, 1.0)
	if _music_player != null:
		_music_player.volume_db = -80.0 if _music_gain <= 0.005 else (_base_music_db + linear_to_db(_music_gain))


func stop_music() -> void:
	_current_music_path = ""
	_music_player.stop()


func play_ambience(path: String, volume_db: float = -18.0) -> void:
	var stream := load_sound(path)
	if not stream:
		return
	if _ambience_player.stream == stream and _ambience_player.playing:
		_ambience_player.volume_db = volume_db
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db
	_ambience_player.play()


func stop_ambience() -> void:
	_ambience_player.stop()
	_ambience_player.stream = null


func set_music_volume(volume_db: float) -> void:
	_music_player.volume_db = volume_db


func play_sfx(path: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream := load_sound(path)
	if not stream:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_sfx_3d(path: String, pos: Vector3, parent: Node, volume_db: float = 0.0, max_distance: float = 18.0, pitch_scale: float = 1.0) -> void:
	var stream := load_sound(path)
	if not stream or not is_instance_valid(parent):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.unit_size = 3.5
	p.pitch_scale = pitch_scale
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
