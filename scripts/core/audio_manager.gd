extends Node
## Centralized music and SFX manager.
## Includes frame-settled buffered playback + smooth fade-ins so scene loads
## never cause distorted/stuttery audio transients.

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _current_music_path: String = ""
var _base_music_db: float = -4.0
var _base_amb_db: float = -18.0
var _pause_duck_db: float = 0.0
var _scare_duck_db: float = 0.0
var _music_gain: float = 0.85
var _music_tween: Tween
var _amb_tween: Tween
var _music_req_id: int = 0
var _amb_req_id: int = 0

const MENU_MUSIC := "res://assets/audio/BoxedPanic Mainmenu.mp3"
const INGAME_MUSIC := "res://assets/audio/Ingame.mp3"
const BLACKOUT_MUSIC := "res://assets/audio/blackout_beepbox.mp3"
const BACKROOMS_CHASE_MUSIC := "res://assets/audio/backrooms_beepbox.mp3"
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


func _target_music_db() -> float:
	return -80.0 if _music_gain <= 0.005 else (_base_music_db + _pause_duck_db + _scare_duck_db + linear_to_db(_music_gain))


func set_scare_duck(ducked: bool, fade_sec: float = 0.18) -> void:
	_scare_duck_db = -42.0 if ducked else 0.0
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	if _amb_tween:
		_amb_tween.kill()
		_amb_tween = null
	if _music_player != null and _music_player.playing:
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", _target_music_db(), fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if not ducked else Tween.EASE_IN)
	if _ambience_player != null and _ambience_player.playing:
		var amb_target := (_base_amb_db - 40.0) if ducked else _base_amb_db
		_amb_tween = create_tween()
		_amb_tween.tween_property(_ambience_player, "volume_db", amb_target, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if not ducked else Tween.EASE_IN)


func set_pause_duck(paused: bool) -> void:
	_pause_duck_db = -9.0 if paused else 0.0
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	if _music_player != null and _music_player.playing:
		_music_player.volume_db = _target_music_db()


func play_music(path: String, volume_db: float = -4.0) -> void:
	_music_req_id += 1
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	_base_music_db = volume_db
	var final_db := _target_music_db()
	if _current_music_path == path and _music_player.playing:
		_music_player.volume_db = final_db
		return
	var stream := load_sound(path)
	if not stream:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(stream as AudioStreamWAV).loop_begin = 0
		(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * (stream as AudioStreamWAV).mix_rate)
	_current_music_path = path
	_music_player.stream = stream
	_music_player.volume_db = final_db
	_music_player.play()


func play_music_buffered(path: String, volume_db: float = -4.0, delay_sec: float = 0.55, fade_sec: float = 0.85) -> void:
	_music_req_id += 1
	var my_id := _music_req_id
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	_base_music_db = volume_db
	if _current_music_path == path and _music_player.playing:
		_music_player.volume_db = _target_music_db()
		return
	_music_player.stop()
	_current_music_path = ""
	# Let initial shader/texture upload frames finish before starting the audio stream
	for _i in range(4):
		await get_tree().process_frame
		if my_id != _music_req_id:
			return
	if delay_sec > 0.0:
		await get_tree().create_timer(delay_sec, true).timeout
		if my_id != _music_req_id:
			return
	var stream := load_sound(path)
	if not stream:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(stream as AudioStreamWAV).loop_begin = 0
		(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * (stream as AudioStreamWAV).mix_rate)
	_current_music_path = path
	_music_player.stream = stream
	var target_db := _target_music_db()
	if _music_gain <= 0.005:
		_music_player.volume_db = -80.0
		_music_player.play()
		return
	_music_player.volume_db = minf(target_db - 26.0, -30.0)
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func apply_music_gain(gain: float) -> void:
	_music_gain = clampf(gain, 0.0, 1.5)
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	if _music_player != null:
		_music_player.volume_db = _target_music_db()


func stop_music() -> void:
	_music_req_id += 1
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	_current_music_path = ""
	_music_player.stop()


func play_ambience(path: String, volume_db: float = -18.0) -> void:
	_amb_req_id += 1
	if _amb_tween:
		_amb_tween.kill()
		_amb_tween = null
	var stream := load_sound(path)
	if not stream:
		return
	_base_amb_db = volume_db
	if _ambience_player.stream == stream and _ambience_player.playing:
		_ambience_player.volume_db = volume_db + _scare_duck_db
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db + _scare_duck_db
	_ambience_player.play()


func play_ambience_buffered(path: String, volume_db: float = -18.0, delay_sec: float = 0.50, fade_sec: float = 0.90) -> void:
	_amb_req_id += 1
	_base_amb_db = volume_db
	var my_id := _amb_req_id
	if _amb_tween:
		_amb_tween.kill()
		_amb_tween = null
	_ambience_player.stop()
	_ambience_player.stream = null
	for _i in range(4):
		await get_tree().process_frame
		if my_id != _amb_req_id:
			return
	if delay_sec > 0.0:
		await get_tree().create_timer(delay_sec, true).timeout
		if my_id != _amb_req_id:
			return
	var stream := load_sound(path)
	if not stream:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = minf(volume_db - 26.0, -40.0)
	_ambience_player.play()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_ambience_player, "volume_db", volume_db, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func stop_ambience() -> void:
	_amb_req_id += 1
	if _amb_tween:
		_amb_tween.kill()
		_amb_tween = null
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
