extends Node3D
class_name PinkAnomaly
## ANM-04 Breach Entity: Glossy obsidian-black writhing mass of segmented tendrils
## studded with independent blinking pale eyes.
## Smart AI: doorway-aware routing, vent-escape on late nights (decon evasion),
## waits outside preemptive decon gas, splits into a vent death-trap pincer if the
## player crawls into a duct, impales from anywhere after 22s unhidden, and climbs
## back into the chute if the player hides in a locker (flashlight OFF!) for ~20s.

signal caught_player(reason: String, focus_pos: Vector3)
signal escaped_to_chute()
signal killed_by_decon()

enum State { IDLE, EMERGING, HUNTING, VENT_ESCAPE, VENT_PINCER, WAIT_DECON, RETREATING }

var state: int = State.IDLE
var is_active: bool = false
var breach_kind: String = "auto"  # "drop" or "auto"
var escapes_left: int = 0

var hunt_elapsed: float = 0.0       # Unhidden hunt timer (>22s -> tendril spike impale!)
var hide_elapsed: float = 0.0       # Player safely hidden timer (>=19.5s -> retreats to chute!)
var _phase_t: float = 0.0
var _anim_t: float = 0.0
var _patrol_target: Vector3 = Vector3(0.0, 0.0, 0.0)
var _patrol_wait: float = 0.0
var _escape_from_wing: String = ""
var _escape_to_wing: String = ""
var _wait_wing: String = ""

var _visual: Node3D
var _core_nodes: Array[MeshInstance3D] = []
var _tendrils: Array[Array] = []    # Array of [base_piv, mid_piv, tip_piv, phase, speed]
var _eyes: Array[Dictionary] = []   # {node, base_pos, blink_t, blink_cd, dart_t, base_scale}
var _split_clone: Node3D
var _amb_player: AudioStreamPlayer3D
var _tar_mat: StandardMaterial3D


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	_tar_mat = StandardMaterial3D.new()
	_tar_mat.albedo_color = Color(0.014, 0.012, 0.018)
	_tar_mat.roughness = 0.14
	_tar_mat.metallic = 0.35
	_tar_mat.rim_enabled = true
	_tar_mat.rim = 0.70
	_tar_mat.rim_tint = 0.20

	# Organic oil-slick pooling base
	var puddle := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.62; pm.bottom_radius = 0.78; pm.height = 0.06
	pm.radial_segments = 20
	puddle.mesh = pm
	puddle.position = Vector3(0, 0.03, 0)
	puddle.material_override = _tar_mat
	_visual.add_child(puddle)

	# Clustered morphing obsidian core blobs (smooth spheres, zero blocky shapes!)
	var core_defs := [
		[Vector3(0.0, 0.56, 0.0), 0.38],
		[Vector3(0.22, 0.44, 0.14), 0.28],
		[Vector3(-0.24, 0.48, -0.10), 0.29],
		[Vector3(0.06, 0.88, -0.06), 0.27],
		[Vector3(-0.14, 0.78, 0.16), 0.23],
		[Vector3(0.18, 0.74, -0.14), 0.22],
	]
	for cd in core_defs:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = cd[1]; sm.height = cd[1] * 2.0
		sm.radial_segments = 16; sm.rings = 10
		m.mesh = sm
		m.position = cd[0]
		m.material_override = _tar_mat
		_visual.add_child(m)
		_core_nodes.append(m)

	# 10 smooth segmented writhing tendrils curling up & outward like living black ink!
	for i in range(10):
		var ang := (float(i) / 10.0) * TAU
		var base_piv := Node3D.new()
		base_piv.position = Vector3(cos(ang) * 0.26, 0.36 + (i % 3) * 0.14, sin(ang) * 0.26)
		base_piv.rotation = Vector3(0.0, -ang, 0.0)
		_visual.add_child(base_piv)

		var seg1 := MeshInstance3D.new()
		var c1 := CapsuleMesh.new(); c1.radius = 0.072; c1.height = 0.58; c1.radial_segments = 10
		seg1.mesh = c1; seg1.position = Vector3(0.0, 0.24, 0.0); seg1.material_override = _tar_mat
		base_piv.add_child(seg1)

		var mid_piv := Node3D.new()
		mid_piv.position = Vector3(0.0, 0.48, 0.0)
		base_piv.add_child(mid_piv)

		var seg2 := MeshInstance3D.new()
		var c2 := CapsuleMesh.new(); c2.radius = 0.048; c2.height = 0.52; c2.radial_segments = 10
		seg2.mesh = c2; seg2.position = Vector3(0.0, 0.22, 0.0); seg2.material_override = _tar_mat
		mid_piv.add_child(seg2)

		var tip_piv := Node3D.new()
		tip_piv.position = Vector3(0.0, 0.44, 0.0)
		mid_piv.add_child(tip_piv)

		var seg3 := MeshInstance3D.new()
		var c3 := CapsuleMesh.new(); c3.radius = 0.026; c3.height = 0.46; c3.radial_segments = 8
		seg3.mesh = c3; seg3.position = Vector3(0.0, 0.19, 0.0); seg3.material_override = _tar_mat
		tip_piv.add_child(seg3)

		_tendrils.append([base_piv, mid_piv, tip_piv, float(i) * 0.85, randf_range(2.2, 3.8)])

	# 6 unshaded staring pale eyes with pitch-black void pupils (blink & dart independently!)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eye_mat.disable_receive_shadows = true
	eye_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if ResourceLoader.exists("res://assets/textures/anomaly_eye.png"):
		eye_mat.albedo_texture = load("res://assets/textures/anomaly_eye.png")
	else:
		eye_mat.albedo_color = Color(0.95, 0.94, 0.90)

	var eye_spots := [
		[Vector3(0.0, 0.94, 0.26), 0.22],
		[Vector3(0.24, 0.72, 0.24), 0.15],
		[Vector3(-0.26, 0.78, 0.22), 0.16],
		[Vector3(0.16, 0.56, -0.26), 0.14],
		[Vector3(-0.20, 0.62, -0.24), 0.15],
		[Vector3(0.0, 1.12, -0.06), 0.17],
	]
	for es in eye_spots:
		var em := MeshInstance3D.new()
		var qm := QuadMesh.new(); qm.size = Vector2(es[1], es[1])
		em.mesh = qm
		em.position = es[0]
		em.material_override = eye_mat
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(em)
		_eyes.append({
			"node": em,
			"base_pos": es[0],
			"blink_t": 0.0,
			"blink_cd": randf_range(0.8, 3.2),
			"dart_t": randf_range(0.4, 2.0),
		})

	# Secondary dark split tendril clone (only shown during Vent Death-Trap pincer!)
	_split_clone = Node3D.new()
	_split_clone.visible = false
	var cm := MeshInstance3D.new()
	var csm := SphereMesh.new(); csm.radius = 0.34; csm.height = 0.68
	cm.mesh = csm; cm.position = Vector3(0, 0.36, 0); cm.material_override = _tar_mat
	_split_clone.add_child(cm)
	var ce := MeshInstance3D.new()
	var ceq := QuadMesh.new(); ceq.size = Vector2(0.24, 0.24)
	ce.mesh = ceq; ce.position = Vector3(0, 0.42, 0.30); ce.material_override = eye_mat
	_split_clone.add_child(ce)
	_split_clone.top_level = true
	add_child(_split_clone)

	_amb_player = AudioStreamPlayer3D.new()
	_amb_player.max_distance = 24.0
	_amb_player.unit_size = 4.0
	_amb_player.volume_db = -1.5
	var amb := AudioManager.load_sound("res://assets/sfx/anomaly_amb.wav")
	if amb:
		if amb is AudioStreamWAV:
			(amb as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(amb as AudioStreamWAV).loop_begin = 0
			(amb as AudioStreamWAV).loop_end = int((amb as AudioStreamWAV).get_length() * (amb as AudioStreamWAV).mix_rate)
		_amb_player.stream = amb
	add_child(_amb_player)


func spawn_breach(pos: Vector3, night_num: int, kind: String = "auto") -> void:
	is_active = true
	breach_kind = kind
	state = State.EMERGING
	_phase_t = 2.2
	hunt_elapsed = 0.0
	hide_elapsed = 0.0
	_escape_from_wing = ""
	_escape_to_wing = ""
	_wait_wing = ""
	# Random smart vent escape budget on late nights (Night 5: 0..1, Night 6-7: 1..2)
	if night_num >= 6:
		escapes_left = 1 + (randi() % 2)
	elif night_num >= 5:
		escapes_left = 1 if randf() < 0.75 else 0
	else:
		escapes_left = 0
	global_position = Vector3(pos.x, 0.0, pos.z)
	_visual.scale = Vector3(0.2, 0.08, 0.2)
	_split_clone.visible = false
	visible = true
	AudioManager.play_sfx_3d("res://assets/sfx/anomaly_breach.wav", global_position, get_tree().current_scene, 2.5, 34.0)
	if _amb_player and _amb_player.stream:
		_amb_player.play()


func dismiss() -> void:
	is_active = false
	state = State.IDLE
	visible = false
	_split_clone.visible = false
	if _amb_player:
		_amb_player.stop()


func get_current_wing() -> String:
	if global_position.x < -6.15:
		return "A"
	if global_position.x > 6.15:
		return "B"
	return "HUB"


func notify_decon_started(wing: String) -> void:
	if not is_active or state == State.RETREATING or state == State.VENT_ESCAPE:
		return
	if get_current_wing() == wing:
		if escapes_left > 0:
			# SMART ESCAPE: Rattle through the duct and burst out of the opposite wing!
			escapes_left -= 1
			state = State.VENT_ESCAPE
			_escape_from_wing = wing
			_escape_to_wing = "B" if wing == "A" else "A"
			_phase_t = 0.0
			var vx := -20.0 if wing == "A" else 20.0
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", Vector3(vx, 0.8, 5.20), get_tree().current_scene, 3.0, 38.0, 0.96)
		else:
			# Trapped with zero escapes left -> KILLED by decontamination gas!
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_die.wav", global_position, get_tree().current_scene, 3.0, 36.0)
			dismiss()
			emit_signal("killed_by_decon")


func tick_anomaly(delta: float, player_pos: Vector3, player_in_locker: bool, player_flashlight_on: bool, player_in_vent: bool, doors_state: Dictionary) -> void:
	if not is_active:
		return
	_anim_t += delta
	_animate_body(delta)

	if state == State.EMERGING:
		_phase_t -= delta
		var et := clampf(1.0 - (_phase_t / 2.2), 0.0, 1.0)
		var ease_s := 1.0 - pow(1.0 - et, 3.0)
		_visual.scale = Vector3(lerpf(0.3, 1.0, ease_s), lerpf(0.1, 1.0, ease_s), lerpf(0.3, 1.0, ease_s))
		if _phase_t <= 0.0:
			state = State.HUNTING
		return

	if state == State.VENT_ESCAPE:
		_phase_t += delta
		var from_vx := -19.8 if _escape_from_wing == "A" else 19.8
		var to_vx := -19.8 if _escape_to_wing == "A" else 19.8
		var from_pt := Vector3(from_vx, 0.0, 5.20)
		if _phase_t < 0.85:
			# Dart rapidly to its wing's vent
			var d := from_pt - global_position
			d.y = 0.0
			if d.length() > 0.15:
				global_position += d.normalized() * 8.5 * delta
			_visual.scale = Vector3(0.75, 0.55, 0.75)
		elif _phase_t < 2.6:
			# Hidden rushing inside duct with violent rattling SFX!
			visible = false
			if fmod(_phase_t, 0.65) < delta:
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", Vector3(lerpf(from_vx, to_vx, (_phase_t - 0.85) / 1.75), 0.7, 9.2), get_tree().current_scene, 2.5, 42.0, randf_range(0.92, 1.18))
		else:
			# Burst out of the opposite wing's vent!
			visible = true
			global_position = Vector3(to_vx + (1.2 if _escape_to_wing == "A" else -1.2), 0.0, 5.20)
			_visual.scale = Vector3.ONE
			state = State.HUNTING
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_breach.wav", global_position, get_tree().current_scene, 1.5, 32.0, 1.15)
		return

	if state == State.RETREATING:
		var chute_pt := Vector3(0.0, 0.0, -4.85)
		var rd := chute_pt - global_position
		rd.y = 0.0
		if rd.length() < 0.85:
			AudioManager.play_sfx_3d("res://assets/sfx/shutter_slam.wav", chute_pt, get_tree().current_scene, -3.0, 26.0, 0.65)
			dismiss()
			emit_signal("escaped_to_chute")
			return
		global_position += rd.normalized() * 3.8 * delta
		_visual.scale = _visual.scale.lerp(Vector3(0.65, 0.65, 0.65), delta * 4.0)
		return

	# VENT DEATH TRAP: If player crawls into a vent during breach, it splits & pincers them!
	if player_in_vent and state != State.VENT_PINCER:
		state = State.VENT_PINCER
		_phase_t = 0.0
		_split_clone.visible = true
		var entry_x := -21.4 if player_pos.x < 0.0 else 21.4
		var opp_x := 21.4 if player_pos.x < 0.0 else -21.4
		global_position = Vector3(entry_x, 0.0, 9.20)
		_split_clone.global_position = Vector3(opp_x, 0.0, 9.20)
		AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", player_pos, get_tree().current_scene, 4.0, 42.0, 1.18)

	if state == State.VENT_PINCER:
		_phase_t += delta
		var p1 := Vector3(player_pos.x, 0.0, 9.20)
		var d1 := p1 - global_position
		if d1.length() > 0.1:
			global_position += d1.normalized() * 4.4 * delta
		var d2 := p1 - _split_clone.global_position
		if d2.length() > 0.1:
			_split_clone.global_position += d2.normalized() * 4.6 * delta
		if global_position.distance_to(p1) < 1.1 or _split_clone.global_position.distance_to(p1) < 1.1 or _phase_t > 2.2:
			var fpos := global_position + Vector3(0, 0.5, 0)
			AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.0)
			emit_signal("caught_player", "vent_pincer", fpos)
		return

	# Track locker hiding vs active exposed hunt!
	var safely_hidden := player_in_locker and (not player_flashlight_on)
	if safely_hidden:
		hide_elapsed += delta
		# Slowly sweep Hub / Wings looking for player!
		_patrol_wait -= delta
		if _patrol_wait <= 0.0 or global_position.distance_to(_patrol_target) < 1.2:
			_patrol_wait = randf_range(2.2, 3.8)
			var spots := [Vector3(0, 0, -1.5), Vector3(-11.0, 0, 1.5), Vector3(11.0, 0, 1.5), Vector3(0, 0, 3.2)]
			_patrol_target = spots[randi() % spots.size()]
		var pd := _patrol_target - global_position
		pd.y = 0.0
		if pd.length() > 0.2:
			global_position += pd.normalized() * 2.2 * delta
		if hide_elapsed >= 19.5:
			# Gives up and climbs silently back into the chute!
			state = State.RETREATING
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_die.wav", global_position, get_tree().current_scene, -4.0, 26.0, 1.35)
		return

	# Exposed (or hiding WITH flashlight ON!):
	hide_elapsed = maxf(0.0, hide_elapsed - delta * 0.5)
	hunt_elapsed += delta

	# >22s active exposed hunt -> tendril spike impales player from WHEREVER it is!
	if hunt_elapsed >= 22.0:
		AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.5)
		emit_signal("caught_player", "spike", global_position + Vector3(0, 0.85, 0))
		return

	# Smart doorway-aware chase (never gets stuck on walls, waits outside preemptive decon gas!)
	var my_w := get_current_wing()
	var pl_w := "A" if player_pos.x < -6.15 else ("B" if player_pos.x > 6.15 else "HUB")
	var move_goal := Vector3(player_pos.x, 0.0, player_pos.z)
	if my_w != pl_w:
		if my_w == "HUB":
			var dw := pl_w
			var door_info: Dictionary = doors_state.get(dw, {})
			if float(door_info.get("decon_timer", 0.0)) > 0.0:
				# Smartly waits outside active decon gas instead of walking blindly inside!
				move_goal = Vector3(-4.2 if dw == "A" else 4.2, 0.0, 0.0)
			else:
				move_goal = Vector3(-6.4 if dw == "A" else 6.4, 0.0, 0.0)
		else:
			var door_info2: Dictionary = doors_state.get(my_w, {})
			if float(door_info2.get("decon_timer", 0.0)) > 0.0:
				move_goal = Vector3(-11.0 if my_w == "A" else 11.0, 0.0, 0.0)
			else:
				move_goal = Vector3(-5.5 if my_w == "A" else 5.5, 0.0, 0.0)

	var diff := move_goal - global_position
	diff.y = 0.0
	if diff.length() > 0.08:
		global_position += diff.normalized() * 3.10 * delta

	var pdist := Vector2(player_pos.x - global_position.x, player_pos.z - global_position.z).length()
	if pdist < (1.65 if player_in_locker else 1.25):
		AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.0)
		emit_signal("caught_player", "catch", global_position + Vector3(0, 0.85, 0))


func _animate_body(delta: float) -> void:
	# Organic pulsing tar blobs
	for i in range(_core_nodes.size()):
		var c := _core_nodes[i]
		var s := 1.0 + sin(_anim_t * 2.8 + float(i) * 1.1) * 0.08
		c.scale = Vector3(s, 1.0 / sqrt(s), s)

	# Smooth curling whip motion across all 10 tendrils
	for tdata in _tendrils:
		var bp: Node3D = tdata[0]
		var mp: Node3D = tdata[1]
		var tp: Node3D = tdata[2]
		var ph: float = float(tdata[3])
		var sp: float = float(tdata[4])
		bp.rotation.z = 0.42 + sin(_anim_t * sp + ph) * 0.28
		mp.rotation.z = 0.36 + cos(_anim_t * sp * 1.25 + ph) * 0.34
		tp.rotation.z = 0.30 + sin(_anim_t * sp * 1.7 + ph * 0.7) * 0.40
		bp.rotation.x = sin(_anim_t * sp * 0.65 + ph) * 0.22

	# Blinking & twitching darting eyes
	for e in _eyes:
		var node: MeshInstance3D = e["node"]
		e["blink_cd"] = float(e["blink_cd"]) - delta
		if float(e["blink_cd"]) <= 0.0:
			e["blink_t"] = 0.14
			e["blink_cd"] = randf_range(1.2, 4.0)
		if float(e["blink_t"]) > 0.0:
			e["blink_t"] = float(e["blink_t"]) - delta
			node.scale.y = 0.08
		else:
			node.scale.y = lerpf(node.scale.y, 1.0, delta * 18.0)
		e["dart_t"] = float(e["dart_t"]) - delta
		if float(e["dart_t"]) <= 0.0:
			e["dart_t"] = randf_range(0.35, 1.6)
			var bp: Vector3 = e["base_pos"]
			node.position = bp + Vector3(randf_range(-0.025, 0.025), randf_range(-0.025, 0.025), 0.0)
