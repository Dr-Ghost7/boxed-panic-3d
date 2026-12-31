extends Node3D
class_name StaticBug
## Eerie Backrooms/Poolrooms flying parasite that latches onto you back into the factory.
## Jagged void-black chitin husk with twitching segmented legs, tattered translucent wings,
## faint flickering pale eye-slits & low analog-chitter audio.
## Triggers a brief B&W static glitch flash on touch and dies in a blue electric burst when swatted.

signal touched_player(bug: StaticBug)
signal disturbed(bug: StaticBug)
signal expired(bug: StaticBug)

var life_left: float = 65.0
var is_dead: bool = false
var endless_in_dream: bool = false
var aggroed: bool = true
var home_pos: Vector3 = Vector3.ZERO
var aggro_radius: float = 4.6
var cluster_id: int = 0
var patrol_axis: Vector3 = Vector3.RIGHT
var patrol_span: float = 0.0
var _patrol_t: float = 0.0
var _nest_radius: float = 0.55
var _nest_speed: float = 1.6

var _orbit_ang: float = 0.0
var _orbit_rad: float = 0.95
var _orbit_y_off: float = 0.0
var _dart_cd: float = 3.2
var _darting: bool = false
var _dart_t: float = 0.0
var _wing_t: float = 0.0
var _twitch_cd: float = 0.25
var _wings: Array[MeshInstance3D] = []
var _body_parts: Array[MeshInstance3D] = []
var _eye_nodes: Array[MeshInstance3D] = []
var _leg_pivots: Array[Node3D] = []
var _body_root: Node3D
var _buzz_player: AudioStreamPlayer3D
var _zap_timer: float = -1.0
var _spark_light: OmniLight3D


func _ready() -> void:
	_orbit_ang = randf() * TAU
	_orbit_rad = randf_range(0.75, 1.25)
	_orbit_y_off = randf_range(-0.18, 0.16)
	_dart_cd = randf_range(3.0, 5.8)
	_nest_radius = randf_range(0.28, 0.72)
	_nest_speed = randf_range(1.2, 2.3)
	_build_visuals()


func _build_visuals() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	var void_mat := StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = Color(0.025, 0.024, 0.032)

	var rib_mat := StandardMaterial3D.new()
	rib_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rib_mat.albedo_color = Color(0.09, 0.088, 0.105)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(0.90, 0.94, 0.98)

	var wing_mat := StandardMaterial3D.new()
	wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.albedo_color = Color(0.42, 0.46, 0.52, 0.44)

	# Hunched asymmetric void thorax + segmented ribbed abdomen
	var thorax := MeshInstance3D.new()
	var tm := SphereMesh.new(); tm.radius = 0.056; tm.height = 0.125; tm.radial_segments = 7; tm.rings = 4
	thorax.mesh = tm; thorax.scale = Vector3(0.92, 0.85, 1.15); thorax.material_override = void_mat
	_body_root.add_child(thorax); _body_parts.append(thorax)

	for ai in range(3):
		var seg := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.044 - float(ai) * 0.011
		sm.bottom_radius = 0.036 - float(ai) * 0.010
		sm.height = 0.052; sm.radial_segments = 6
		seg.mesh = sm
		seg.position = Vector3(0.0, -0.022 - float(ai) * 0.036, 0.055 + float(ai) * 0.034)
		seg.rotation.x = 0.72 + float(ai) * 0.18
		seg.material_override = void_mat if ai % 2 == 0 else rib_mat
		_body_root.add_child(seg); _body_parts.append(seg)

	# Jagged head + 3 uneven narrow pale eye-slits (distinctive eerie Backrooms parasite!)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new(); hm.size = Vector3(0.068, 0.052, 0.056)
	head.mesh = hm; head.position = Vector3(0.0, 0.018, -0.064); head.rotation.z = 0.12
	head.material_override = void_mat
	_body_root.add_child(head); _body_parts.append(head)

	for ed in [
		[Vector3(-0.020, 0.026, -0.094), Vector3(0.022, 0.008, 0.008), 0.22],
		[Vector3(0.021, 0.020, -0.094), Vector3(0.018, 0.007, 0.008), -0.18],
		[Vector3(0.002, 0.006, -0.095), Vector3(0.010, 0.012, 0.008), 0.05],
	]:
		var e := MeshInstance3D.new()
		var es := BoxMesh.new(); es.size = ed[1]
		e.mesh = es; e.position = ed[0]; e.rotation.z = ed[2]; e.material_override = eye_mat
		_body_root.add_child(e); _eye_nodes.append(e)

	# 4 crooked dangling segmented insect limbs twitching underneath
	for li in range(4):
		var side := -1.0 if li % 2 == 0 else 1.0
		var row_z := -0.015 if li < 2 else 0.042
		var piv := Node3D.new()
		piv.position = Vector3(side * 0.042, -0.018, row_z)
		_body_root.add_child(piv)
		var l1 := MeshInstance3D.new()
		var lm1 := BoxMesh.new(); lm1.size = Vector3(0.009, 0.088, 0.009)
		l1.mesh = lm1; l1.position = Vector3(side * 0.026, -0.036, 0.0)
		l1.rotation.z = side * 0.52; l1.material_override = void_mat
		piv.add_child(l1); _body_parts.append(l1)
		var l2 := MeshInstance3D.new()
		var lm2 := BoxMesh.new(); lm2.size = Vector3(0.006, 0.095, 0.006)
		l2.mesh = lm2; l2.position = Vector3(side * 0.038, -0.105, 0.018)
		l2.rotation = Vector3(0.32, 0.0, -side * 0.24); l2.material_override = rib_mat
		piv.add_child(l2); _body_parts.append(l2)
		_leg_pivots.append(piv)

	# 4 tattered uneven translucent static-gray moth/fly wings!
	for wd in [
		[Vector3(-0.088, 0.032, -0.01), Vector2(0.165, 0.056), -0.18],
		[Vector3(0.088, 0.032, -0.01), Vector2(0.165, 0.056), 0.18],
		[Vector3(-0.068, 0.014, 0.045), Vector2(0.125, 0.038), -0.42],
		[Vector3(0.068, 0.014, 0.045), Vector2(0.125, 0.038), 0.42],
	]:
		var w := MeshInstance3D.new()
		var wm := QuadMesh.new(); wm.size = wd[1]
		w.mesh = wm; w.position = wd[0]
		w.rotation = Vector3(-PI * 0.44, wd[2], 0.0)
		w.material_override = wing_mat
		_body_root.add_child(w); _wings.append(w)

	_spark_light = OmniLight3D.new()
	_spark_light.light_color = Color(0.28, 0.72, 1.0)
	_spark_light.light_energy = 0.0
	_spark_light.omni_range = 3.2
	add_child(_spark_light)

	_buzz_player = AudioStreamPlayer3D.new()
	_buzz_player.max_distance = 10.0
	_buzz_player.unit_size = 1.4
	_buzz_player.volume_db = -11.5
	var stream := AudioManager.load_sound("res://assets/sfx/static_bug_buzz.wav")
	if stream:
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(stream as AudioStreamWAV).loop_begin = 0
			(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * (stream as AudioStreamWAV).mix_rate)
		_buzz_player.stream = stream
		_buzz_player.pitch_scale = randf_range(0.82, 1.18)
		add_child(_buzz_player)
		_buzz_player.play()
	else:
		add_child(_buzz_player)


func zap() -> void:
	if is_dead:
		return
	is_dead = true
	_zap_timer = 0.24
	if _buzz_player:
		_buzz_player.stop()
	var blue_mat := StandardMaterial3D.new()
	blue_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blue_mat.albedo_color = Color(0.32, 0.80, 1.0)
	for bp in _body_parts:
		if is_instance_valid(bp):
			bp.material_override = blue_mat
	_spark_light.light_energy = 4.2
	AudioManager.play_sfx_3d("res://assets/sfx/swatter_zap.wav", global_position, get_tree().current_scene, 0.5, 16.0, randf_range(0.92, 1.16))


func _process(delta: float) -> void:
	if _zap_timer >= 0.0:
		_zap_timer -= delta
		scale = Vector3.ONE * lerpf(1.35, 0.05, 1.0 - maxf(0.0, _zap_timer / 0.24))
		_spark_light.light_energy = maxf(0.0, _zap_timer * 18.0)
		if _zap_timer <= 0.0:
			queue_free()
		return
	if is_dead:
		return
	_wing_t += delta * 54.0
	for i in range(_wings.size()):
		var side := -1.0 if i % 2 == 0 else 1.0
		var freq := 1.0 if i < 2 else 1.24
		_wings[i].rotation.z = side * sin(_wing_t * freq) * 0.68
	for li in range(_leg_pivots.size()):
		_leg_pivots[li].rotation.x = sin(_wing_t * 0.22 + float(li) * 1.4) * 0.24
	# Subtle analog jitter & pale eye flicker
	_twitch_cd -= delta
	if _twitch_cd <= 0.0:
		_twitch_cd = randf_range(0.07, 0.24)
		_body_root.position = Vector3(randf_range(-0.016, 0.016), randf_range(-0.014, 0.014), 0.0)
		for en in _eye_nodes:
			en.visible = randf() > 0.14


func trigger_aggro() -> void:
	if aggroed:
		return
	aggroed = true
	_dart_cd = randf_range(1.4, 2.8)
	_darting = false
	emit_signal("disturbed", self)


func tick_bug(delta: float, cam: Camera3D, flashlight_on: bool = false) -> void:
	if is_dead or cam == null or not is_instance_valid(cam):
		return
	if not endless_in_dream:
		life_left -= delta
		if life_left <= 0.0:
			is_dead = true
			if _buzz_player:
				_buzz_player.stop()
			emit_signal("expired", self)
			queue_free()
			return

	var cam_pos := cam.global_position
	var cam_fwd := -cam.global_transform.basis.z
	var cam_right := cam.global_transform.basis.x
	var cam_up := cam.global_transform.basis.y

	# Calm drifting wasp-cluster behavior in Backrooms / Poolrooms until disturbed
	# (by walking close OR shining your flashlight directly onto the swarm!)
	if not aggroed:
		_orbit_ang += delta * _nest_speed
		_patrol_t += delta * 0.55
		var patrol_off := patrol_axis * (sin(_patrol_t) * patrol_span)
		var nest_center := home_pos + patrol_off
		var hover := Vector3(
			cos(_orbit_ang) * _nest_radius,
			sin(_orbit_ang * 1.4 + _orbit_y_off * 10.0) * 0.24,
			sin(_orbit_ang * 0.9) * _nest_radius
		)
		global_position = global_position.lerp(nest_center + hover, minf(1.0, delta * 5.0))
		look_at(nest_center + hover + Vector3(cos(_orbit_ang + 0.4), 0.0, sin(_orbit_ang + 0.4)), Vector3.UP)
		if cam_pos.distance_to(nest_center) <= aggro_radius or cam_pos.distance_to(global_position) <= aggro_radius * 0.88:
			trigger_aggro()
			return
		if flashlight_on:
			var to_nest := global_position - cam_pos
			var ndist := to_nest.length()
			if ndist <= 9.5 and ndist > 0.1 and cam_fwd.dot(to_nest / ndist) > 0.88:
				trigger_aggro()
				return
		return

	_dart_cd -= delta
	if not _darting and _dart_cd <= 0.0:
		_darting = true
		_dart_t = 0.0

	var target_pos: Vector3
	if _darting:
		_dart_t += delta
		target_pos = cam_pos + cam_fwd * 0.18
		global_position = global_position.lerp(target_pos, minf(1.0, delta * 9.5))
		if global_position.distance_to(cam_pos) < 0.34 or _dart_t > 0.75:
			_darting = false
			_dart_cd = randf_range(4.2, 7.6)
			_orbit_ang += PI * 0.85
			emit_signal("touched_player", self)
	else:
		_orbit_ang += delta * 1.45
		var bob := sin(_wing_t * 0.08 + _orbit_ang) * 0.12
		# Stay mostly in front hemisphere so the player can actually SEE & SWAT them!
		var side := sin(_orbit_ang) * _orbit_rad * 0.68
		var dist := 0.84 + cos(_orbit_ang * 1.3) * 0.28
		target_pos = cam_pos + cam_fwd * dist + cam_right * side + cam_up * (_orbit_y_off + bob)
		global_position = global_position.lerp(target_pos, minf(1.0, delta * 6.0))
	look_at(cam_pos, Vector3.UP)
