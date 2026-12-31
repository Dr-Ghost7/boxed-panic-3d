extends Node3D
class_name PinkAnomaly
## ANM-04 Breach Entity — Original S.O.R.T. industrial containment horror.
## Towering jagged matte pitch-black void husk (~2.85m tall) dragging torn shadow tendrils,
## crooked rebar-like back spines, a cracked muted cardboard remnant fused inside its chest
## (the breached Pink Box!), and 6 narrow monochrome horizontal slit eyes.
## Features:
## - Fair hunt speed (2.10 m/s, 2.8s head start) & clean doorway-graph routing
## - Last-seen-area investigation + full Wing A & Wing B locker patrol
## - Asymmetric stay duration (~21–44s, centered around ~30s)
## - Two distinct vent speeds: fast decon escape (~4.1s total) vs tense slow U-duct vent pincer

signal caught_player(reason: String, focus_pos: Vector3)
signal escaped_to_chute()
signal killed_by_decon()

enum State { IDLE, EMERGING, HUNTING, VENT_ESCAPE, VENT_PINCER, RETREATING }

var state: int = State.IDLE
var is_active: bool = false
var breach_kind: String = "auto"
var escapes_left: int = 0

var hunt_elapsed: float = 0.0
var hide_elapsed: float = 0.0
var _stay_limit: float = 31.0
var _phase_t: float = 0.0
var _anim_t: float = 0.0
var _patrol_idx: int = 0
var _patrol_wait: float = 0.0
var _patrol_seeded: bool = false
var _stare_locker: bool = false
var _last_seen_pos: Vector3 = Vector3.ZERO
var _has_last_seen: bool = false
var _investigating_last_seen: bool = false
var _escape_from_wing: String = ""
var _escape_to_wing: String = ""
var _glitch_tick: float = 0.0

# U-shaped vent arc coordinates (0.0 = Wing A hatch, 53.1 = Wing B hatch)
var _pincer_lead_s: float = 0.0
var _pincer_rear_s: float = 0.0
var _rear_in_vent: bool = false
var _lead_in_vent: bool = false
var _rear_target_wing: String = "A"
var _lead_target_wing: String = "B"
var _rear_rattle_cd: float = 0.0
var _lead_rattle_cd: float = 0.0

var _visual: Node3D
var _core_nodes: Array[Dictionary] = []
var _tendrils: Array[Array] = []
var _slit_eyes: Array[Dictionary] = []
var _split_clone: Node3D
var _amb_player: AudioStreamPlayer3D
var _kill_lunge_t: float = -1.0
var _abyss_mat: StandardMaterial3D

const VENT_LEN := 53.10
const SEARCH_ROUTE: Array[Vector3] = [
	Vector3(-7.6, 0.0, 5.1),   # 0: Wing A locker
	Vector3(-13.0, 0.0, 1.2),  # 1: Wing A belts
	Vector3(0.0, 0.0, 0.0),    # 2: Hub center
	Vector3(7.6, 0.0, 5.1),    # 3: Wing B locker
	Vector3(13.0, 0.0, 1.2),   # 4: Wing B belts
	Vector3(0.0, 0.0, 2.8),    # 5: Hub south
]


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	# PITCH-BLACK MELTING VOID — matte non-shiny obsidian/tar (no clearcoat gloss, no tan albedo!)
	# with subtle Ground 097 horizontal melting ridges scrolling slowly downward.
	_abyss_mat = StandardMaterial3D.new()
	_abyss_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_abyss_mat.albedo_color = Color(0.009, 0.007, 0.011)
	_abyss_mat.roughness = 0.90
	_abyss_mat.metallic = 0.0
	_abyss_mat.clearcoat_enabled = false
	_abyss_mat.rim_enabled = true
	_abyss_mat.rim = 0.14
	_abyss_mat.rim_tint = 0.10
	if ResourceLoader.exists("res://assets/textures/ground097_normal.jpg"):
		_abyss_mat.normal_enabled = true
		_abyss_mat.normal_texture = load("res://assets/textures/ground097_normal.jpg")
		_abyss_mat.normal_scale = 1.25
		_abyss_mat.uv1_triplanar = true
		_abyss_mat.uv1_scale = Vector3(1.05, 1.20, 1.05)
	if ResourceLoader.exists("res://assets/textures/ground097_rough.jpg"):
		_abyss_mat.roughness_texture = load("res://assets/textures/ground097_rough.jpg")

	var flap_mat := StandardMaterial3D.new()
	flap_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flap_mat.disable_receive_shadows = true
	flap_mat.albedo_color = Color(0.14, 0.10, 0.12)

	var tape_mat := StandardMaterial3D.new()
	tape_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tape_mat.disable_receive_shadows = true
	tape_mat.albedo_color = Color(0.24, 0.21, 0.18)

	# Soft floor shadow aura grounding the towering husk
	var aura := MeshInstance3D.new()
	var aq := QuadMesh.new(); aq.size = Vector2(3.2, 3.2)
	aura.mesh = aq; aura.rotation.x = -PI * 0.5; aura.position = Vector3(0, 0.02, 0)
	var amat := StandardMaterial3D.new()
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ResourceLoader.exists("res://assets/textures/shadow_blob.png"):
		amat.albedo_texture = load("res://assets/textures/shadow_blob.png")
	else:
		amat.albedo_color = Color(0, 0, 0, 0.65)
	aura.material_override = amat
	_visual.add_child(aura)

	# Organic sculpted melting void-husk (~2.85m tall) — rounded blobs & slumped drips, NO flat cubes!
	var core_defs := [
		[Vector3(0.0, 0.44, 0.0), Vector3(0.76, 0.92, 0.62), Vector3(0.0, 0.12, 0.04)],
		[Vector3(-0.34, 0.68, 0.08), Vector3(0.50, 0.96, 0.48), Vector3(0.08, -0.22, 0.14)],
		[Vector3(0.36, 0.72, -0.06), Vector3(0.48, 0.92, 0.46), Vector3(-0.06, 0.18, -0.12)],
		[Vector3(0.02, 1.24, -0.02), Vector3(0.62, 0.86, 0.54), Vector3(0.14, 0.06, -0.08)],
		[Vector3(-0.46, 1.62, 0.08), Vector3(0.54, 0.72, 0.46), Vector3(0.10, 0.25, 0.28)],
		[Vector3(0.48, 1.56, -0.08), Vector3(0.50, 0.68, 0.44), Vector3(-0.08, -0.20, -0.26)],
		[Vector3(0.0, 2.02, 0.12), Vector3(0.58, 0.82, 0.52), Vector3(0.24, 0.08, 0.06)],
		[Vector3(-0.18, 2.40, 0.06), Vector3(0.36, 0.68, 0.34), Vector3(0.18, -0.15, 0.22)],
		[Vector3(0.22, 2.34, 0.02), Vector3(0.30, 0.58, 0.32), Vector3(0.12, 0.24, -0.18)],
		[Vector3(0.0, 2.66, 0.12), Vector3(0.28, 0.48, 0.26), Vector3(0.22, 0.0, 0.08)],
	]
	for i in range(core_defs.size()):
		var cd = core_defs[i]
		var m := MeshInstance3D.new()
		var sm_blob := SphereMesh.new()
		sm_blob.radius = 0.5
		sm_blob.height = 1.0
		sm_blob.radial_segments = 14
		sm_blob.rings = 8
		m.mesh = sm_blob; m.position = cd[0]; m.scale = cd[1]; m.rotation = cd[2]
		m.material_override = _abyss_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(m)
		_core_nodes.append({"node": m, "base_pos": cd[0], "base_scale": cd[1], "phase": float(i) * 0.91})

	# Drooping melted-tar lobes hanging off shoulders & lower mass for a slumped melting silhouette
	for dd in [
		[Vector3(-0.50, 1.18, 0.12), 0.095, 0.54],
		[Vector3(0.52, 1.12, -0.04), 0.085, 0.48],
		[Vector3(-0.18, 1.72, 0.22), 0.070, 0.38],
		[Vector3(0.22, 1.68, 0.20), 0.065, 0.34],
		[Vector3(0.0, 0.14, 0.28), 0.16, 0.26],
	]:
		var drip := MeshInstance3D.new()
		var dm := CapsuleMesh.new()
		dm.radius = dd[1]; dm.height = dd[2]; dm.radial_segments = 10
		drip.mesh = dm; drip.position = dd[0]; drip.material_override = _abyss_mat
		drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(drip)

	# Crooked jagged void spires / antlers erupting asymmetrically from its shoulders & spine
	var spire_defs := [
		[Vector3(-0.56, 2.08, -0.12), Vector3(0.10, 0.96, 0.10), Vector3(-0.28, 0.1, 0.42)],
		[Vector3(0.60, 1.98, -0.16), Vector3(0.09, 0.84, 0.09), Vector3(-0.22, -0.1, -0.36)],
		[Vector3(-0.24, 2.66, -0.18), Vector3(0.07, 0.72, 0.07), Vector3(-0.44, 0.08, 0.28)],
		[Vector3(0.28, 2.58, -0.14), Vector3(0.07, 0.58, 0.07), Vector3(-0.36, -0.06, -0.26)],
	]
	for sp in spire_defs:
		var sm := MeshInstance3D.new()
		var cym := CylinderMesh.new()
		cym.top_radius = 0.01; cym.bottom_radius = sp[1].x; cym.height = sp[1].y; cym.radial_segments = 5
		sm.mesh = cym; sm.position = sp[0]; sm.rotation = sp[2]
		sm.material_override = _abyss_mat
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(sm)

	# Cracked torn cardboard flaps & pale tape fused into its chest cavity
	var flap_defs := [
		[Vector3(-0.26, 1.44, 0.28), Vector3(0.26, 0.40, 0.04), Vector3(-0.18, 0.42, 0.16), flap_mat],
		[Vector3(0.28, 1.40, 0.26), Vector3(0.28, 0.36, 0.04), Vector3(-0.12, -0.48, -0.14), flap_mat],
		[Vector3(-0.04, 1.14, 0.29), Vector3(0.46, 0.16, 0.04), Vector3(0.32, 0.08, -0.08), flap_mat],
		[Vector3(0.18, 1.56, 0.30), Vector3(0.22, 0.06, 0.03), Vector3(0.0, 0.0, 0.38), tape_mat],
		[Vector3(-0.22, 1.28, 0.31), Vector3(0.18, 0.05, 0.03), Vector3(0.0, 0.0, -0.26), tape_mat],
	]
	for fd in flap_defs:
		var fm := MeshInstance3D.new()
		var fbm := BoxMesh.new(); fbm.size = fd[1]
		fm.mesh = fbm; fm.position = fd[0]; fm.rotation = fd[2]; fm.material_override = fd[3]
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(fm)

	# 12 smooth organic tapered tentacles (8 overlapping rounded segments each -> curving fleshy octopus-shadow arms, NO spiky sticks!)
	for i in range(12):
		var ang := (float(i) / 12.0) * TAU + (0.18 if i % 2 == 1 else 0.0)
		var tier_y := 0.30 + float(i % 3) * 0.56
		var rad_out := 0.42 if tier_y < 1.1 else 0.36
		var joints: Array = []
		var parent_node: Node3D = Node3D.new()
		parent_node.position = Vector3(cos(ang) * rad_out, tier_y, sin(ang) * rad_out)
		parent_node.rotation = Vector3(0.0, -ang, 0.0)
		_visual.add_child(parent_node)
		var seg_lens := [0.22, 0.21, 0.20, 0.19, 0.18, 0.16, 0.14, 0.12]
		var seg_rads := [0.118, 0.104, 0.090, 0.076, 0.062, 0.048, 0.036, 0.022]
		for ji in range(seg_lens.size()):
			var piv := Node3D.new()
			if ji > 0:
				piv.position = Vector3(0.0, seg_lens[ji - 1] * 0.72, 0.0)
			parent_node.add_child(piv)
			var seg := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = seg_rads[ji]; cm.height = seg_lens[ji] + seg_rads[ji] * 1.9; cm.radial_segments = 10
			seg.mesh = cm; seg.position = Vector3(0.0, seg_lens[ji] * 0.36, 0.0)
			seg.material_override = _abyss_mat
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(seg)
			joints.append(piv)
			parent_node = piv
		_tendrils.append([joints, float(i) * 0.78, randf_range(2.6, 4.1)])

	# 6 stark wide-set monochrome eyes with BIG scary readable vertical-slit pupils!
	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sclera_mat.disable_receive_shadows = true
	sclera_mat.albedo_color = Color(0.96, 0.94, 0.90)

	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pupil_mat.disable_receive_shadows = true
	pupil_mat.albedo_color = Color(0.95, 0.24, 0.62)

	var slit_defs := [
		[Vector3(-0.14, 2.20, 0.38), 0.25, 0.088, 0.12],
		[Vector3(0.19, 2.04, 0.37), 0.20, 0.072, -0.15],
		[Vector3(0.00, 1.44, 0.32), 0.36, 0.118, 0.03],
		[Vector3(-0.22, 1.58, 0.33), 0.17, 0.062, -0.18],
		[Vector3(0.24, 1.24, 0.33), 0.16, 0.056, 0.14],
		[Vector3(0.02, 2.08, -0.35), 0.28, 0.088, -0.05],
	]
	for sd in slit_defs:
		var eroot := Node3D.new()
		eroot.position = sd[0]
		eroot.rotation.z = sd[3]
		if sd[0].z < 0.0:
			eroot.rotation.y = PI
		_visual.add_child(eroot)

		var sc := MeshInstance3D.new()
		var scm := SphereMesh.new(); scm.radius = 0.5; scm.height = 1.0; scm.radial_segments = 12; scm.rings = 6
		sc.mesh = scm; sc.scale = Vector3(sd[1], sd[2], 0.03); sc.material_override = sclera_mat
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eroot.add_child(sc)

		var pu := MeshInstance3D.new()
		var pum := SphereMesh.new(); pum.radius = 0.5; pum.height = 1.0; pum.radial_segments = 10; pum.rings = 5
		pu.mesh = pum; pu.scale = Vector3(sd[2] * 0.56, sd[2] * 0.94, 0.045)
		pu.position = Vector3(0.0, 0.0, 0.014); pu.material_override = pupil_mat
		pu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eroot.add_child(pu)

		_slit_eyes.append({
			"root": eroot,
			"base_pos": sd[0],
			"base_rot_z": sd[3],
			"pupil": pu,
			"base_pu_scale": pu.scale,
			"max_dart": sd[1] * 0.28,
			"blink_t": 0.0,
			"blink_cd": randf_range(0.6, 3.2),
			"dart_t": randf_range(0.25, 1.2),
			"glitch_t": 0.0,
		})

	# Secondary organic-void split mass (only visible during Vent Death-Trap pincer)
	_split_clone = Node3D.new()
	_split_clone.visible = false
	for sp_d in [[Vector3(0, 0.42, 0), Vector3(0.62, 0.68, 0.52)], [Vector3(0.18, 0.64, 0.06), Vector3(0.36, 0.48, 0.36)], [Vector3(-0.20, 0.58, -0.06), Vector3(0.34, 0.44, 0.34)]]:
		var cm := MeshInstance3D.new()
		var csm := SphereMesh.new(); csm.radius = 0.5; csm.height = 1.0; csm.radial_segments = 12; csm.rings = 6
		cm.mesh = csm; cm.scale = sp_d[1]; cm.position = sp_d[0]; cm.material_override = _abyss_mat
		_split_clone.add_child(cm)
	for ce_d in [[Vector3(0, 0.56, 0.28), 0.24, 0.05], [Vector3(0, 0.56, -0.28), 0.24, 0.05]]:
		var ce := MeshInstance3D.new()
		var cem := BoxMesh.new(); cem.size = Vector3(ce_d[1], ce_d[2], 0.015)
		ce.mesh = cem; ce.position = ce_d[0]; ce.material_override = sclera_mat
		_split_clone.add_child(ce)
		var cp := MeshInstance3D.new()
		var cpm := BoxMesh.new(); cpm.size = Vector3(0.032, ce_d[2] * 0.95, 0.022)
		cp.mesh = cpm; cp.position = ce_d[0] + Vector3(0, 0, 0.006 if ce_d[0].z > 0.0 else -0.006); cp.material_override = pupil_mat
		_split_clone.add_child(cp)
	_split_clone.top_level = true
	add_child(_split_clone)

	_amb_player = AudioStreamPlayer3D.new()
	_amb_player.max_distance = 24.0
	_amb_player.unit_size = 4.2
	_amb_player.volume_db = -1.0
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
	_phase_t = 2.8
	hunt_elapsed = 0.0
	hide_elapsed = 0.0
	# Longer asymmetric stay time (34-58s) so players realize decontamination is the real answer!
	var r := randf()
	if r < 0.25:
		_stay_limit = randf_range(34.0, 40.0)
	elif r < 0.75:
		_stay_limit = randf_range(44.0, 50.0)
	else:
		_stay_limit = randf_range(52.0, 58.0)
	_patrol_idx = 0
	_patrol_wait = 0.0
	_patrol_seeded = false
	_stare_locker = false
	_has_last_seen = false
	_investigating_last_seen = false
	_escape_from_wing = ""
	_escape_to_wing = ""
	if night_num >= 6:
		escapes_left = 1 + (randi() % 2)
	elif night_num >= 5:
		escapes_left = 1 if randf() < 0.75 else 0
	else:
		escapes_left = 0
	global_position = Vector3(pos.x, 0.0, pos.z)
	_visual.scale = Vector3(0.25, 0.08, 0.25)
	_split_clone.visible = false
	visible = true
	AudioManager.play_sfx_3d("res://assets/sfx/anomaly_breach.wav", global_position, get_tree().current_scene, 2.5, 34.0)
	if _amb_player and _amb_player.stream:
		_amb_player.play()


func play_kill_lunge() -> void:
	# Dramatic thrashing lunge right before the death glitch — swells, snaps eyes wide, flails tendrils!
	_kill_lunge_t = 0.0
	visible = true


func dismiss() -> void:
	is_active = false
	_kill_lunge_t = -1.0
	state = State.IDLE
	visible = false
	_split_clone.visible = false
	if _amb_player:
		_amb_player.stop()


func get_current_wing() -> String:
	return _wing_of_x(global_position.x)


func _wing_of_x(wx: float) -> String:
	if wx < -6.05:
		return "A"
	if wx > 6.05:
		return "B"
	return "HUB"


func get_min_door_dist(door_pos: Vector3) -> float:
	var d := Vector2(global_position.x - door_pos.x, global_position.z - door_pos.z).length()
	if _split_clone and _split_clone.visible and not _lead_in_vent:
		var dc := Vector2(_split_clone.global_position.x - door_pos.x, _split_clone.global_position.z - door_pos.z).length()
		d = minf(d, dc)
	return d


func notify_decon_started(wing: String) -> void:
	if not is_active or state == State.RETREATING or state == State.VENT_ESCAPE:
		return
	if get_current_wing() == wing:
		if escapes_left > 0:
			escapes_left -= 1
			state = State.VENT_ESCAPE
			_escape_from_wing = wing
			_escape_to_wing = "B" if wing == "A" else "A"
			_phase_t = 0.0
			var vx := -20.0 if wing == "A" else 20.0
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", Vector3(vx, 0.8, 5.20), get_tree().current_scene, 3.0, 38.0, 0.96)
		else:
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_die.wav", global_position, get_tree().current_scene, 3.0, 36.0)
			dismiss()
			emit_signal("killed_by_decon")


# Map any world position inside the U-shaped vent duct to 1D arc distance [0 .. 53.10].
func _vent_pos_to_s(p: Vector3) -> float:
	if p.z < 8.4:
		if p.x < 0.0:
			return 1.15 + clampf(p.z - 5.20, 0.0, 4.0)
		return 47.95 + clampf(9.20 - p.z, 0.0, 4.0)
	return 5.15 + clampf(p.x + 21.40, 0.0, 42.8)


func _vent_s_to_pos(s: float) -> Vector3:
	s = clampf(s, 0.0, VENT_LEN)
	if s <= 1.15:
		return Vector3(-20.25 - s, 0.0, 5.20)
	if s <= 5.15:
		return Vector3(-21.40, 0.0, 5.20 + (s - 1.15))
	if s <= 47.95:
		return Vector3(-21.40 + (s - 5.15), 0.0, 9.20)
	if s <= 51.95:
		return Vector3(21.40, 0.0, 9.20 - (s - 47.95))
	return Vector3(21.40 - (s - 51.95), 0.0, 5.20)


func _process(delta: float) -> void:
	if _abyss_mat and is_active:
		_abyss_mat.uv1_offset.y = fmod(_anim_t * 0.22, 100.0)
	if _kill_lunge_t >= 0.0:
		_kill_lunge_t += delta
		_anim_t += delta * 3.4
		_animate_body(delta)
		var swell := lerpf(1.0, 1.42, clampf(_kill_lunge_t / 0.85, 0.0, 1.0))
		_visual.scale = Vector3(swell + sin(_kill_lunge_t * 48.0) * 0.08, swell + cos(_kill_lunge_t * 42.0) * 0.08, swell)
		for e in _slit_eyes:
			var root: Node3D = e["root"]
			root.scale.y = 2.6 + sin(_kill_lunge_t * 54.0) * 0.6


func tick_anomaly(delta: float, player_pos: Vector3, player_in_locker: bool, player_flashlight_on: bool, player_in_vent: bool, doors_state: Dictionary) -> void:
	if not is_active:
		return
	_anim_t += delta
	_animate_body(delta)

	if state == State.EMERGING:
		_phase_t -= delta
		var et := clampf(1.0 - (_phase_t / 2.8), 0.0, 1.0)
		var ease_s := 1.0 - pow(1.0 - et, 3.0)
		_visual.scale = Vector3(lerpf(0.28, 1.0, ease_s), lerpf(0.08, 1.0, ease_s), lerpf(0.28, 1.0, ease_s))
		if _phase_t <= 0.0:
			state = State.HUNTING
		return

	# FAST VENT ESCAPE (decontamination): visibly gone well before the 6.5s decon completes (~4.1s total)!
	if state == State.VENT_ESCAPE:
		_phase_t += delta
		var from_vx := -19.8 if _escape_from_wing == "A" else 19.8
		var to_vx := -19.8 if _escape_to_wing == "A" else 19.8
		var from_pt := Vector3(from_vx, 0.0, 5.20)
		if _phase_t < 0.95:
			var d := from_pt - global_position
			d.y = 0.0
			if d.length() > 0.15:
				global_position += d.normalized() * 7.5 * delta
			_visual.scale = Vector3(0.70, 0.48, 0.70)
		elif _phase_t < 4.05:
			visible = false
			if fmod(_phase_t, 0.58) < delta:
				var frac := (_phase_t - 0.95) / 3.10
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", Vector3(lerpf(from_vx, to_vx, frac), 0.7, 9.2), get_tree().current_scene, 2.5, 42.0, randf_range(0.92, 1.18))
		else:
			visible = true
			global_position = Vector3(to_vx + (1.3 if _escape_to_wing == "A" else -1.3), 0.0, 5.20)
			_visual.scale = Vector3.ONE
			state = State.HUNTING
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_breach.wav", global_position, get_tree().current_scene, 1.5, 32.0, 1.15)
		return

	if state == State.RETREATING:
		_move_routed(Vector3(0.0, 0.0, -4.85), 2.8, delta, doors_state)
		if Vector2(global_position.x, global_position.z + 4.85).length() < 1.1:
			AudioManager.play_sfx_3d("res://assets/sfx/shutter_slam.wav", Vector3(0, 1.0, -4.85), get_tree().current_scene, -3.0, 26.0, 0.65)
			dismiss()
			emit_signal("escaped_to_chute")
		return

	# FAIR SPLIT VENT AMBUSH: Splits right where it currently stands — NO teleporting!
	# Main mass runs to the hatch you entered; split half runs to the opposite hatch.
	# Both crawl inside STRICTLY slower than player's crawl speed (2.05 m/s) so you see both closing in!
	if player_in_vent and state != State.VENT_PINCER:
		state = State.VENT_PINCER
		_phase_t = 0.0
		_rear_target_wing = "A" if player_pos.x < 0.0 else "B"
		_lead_target_wing = "B" if _rear_target_wing == "A" else "A"
		_rear_in_vent = false
		_lead_in_vent = false
		_rear_rattle_cd = 0.35
		_lead_rattle_cd = 0.45
		_split_clone.global_position = global_position
		_split_clone.scale = Vector3.ONE
		_split_clone.visible = true
		AudioManager.play_sfx_3d("res://assets/sfx/anomaly_breach.wav", global_position, get_tree().current_scene, 2.5, 36.0, 1.25)

	if state == State.VENT_PINCER:
		if not player_in_vent:
			_split_clone.visible = false
			_visual.scale = Vector3.ONE
			_rear_in_vent = false
			_lead_in_vent = false
			state = State.HUNTING
			return

		_phase_t += delta
		var p_s := _vent_pos_to_s(player_pos)
		var p_flat := Vector3(player_pos.x, 0.0, player_pos.z)

		# --- Main mass: runs to the hatch the player entered, then crawls in at 1.80 m/s ---
		if not _rear_in_vent:
			var rh := Vector3(-19.2 if _rear_target_wing == "A" else 19.2, 0.0, 5.20)
			_move_node_routed(self, rh, 2.55, delta, doors_state)
			if Vector2(global_position.x - rh.x, global_position.z - rh.z).length() < 0.95:
				_rear_in_vent = true
				_pincer_rear_s = 0.0 if _rear_target_wing == "A" else VENT_LEN
				global_position = _vent_s_to_pos(_pincer_rear_s)
				_visual.scale = Vector3(0.56, 0.42, 0.56)
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", global_position, get_tree().current_scene, 4.0, 42.0, 1.05)
		else:
			var rear_dir := signf(p_s - _pincer_rear_s)
			_pincer_rear_s = clampf(_pincer_rear_s + rear_dir * 1.80 * delta, 0.0, VENT_LEN)
			var next_r := _vent_s_to_pos(_pincer_rear_s)
			var r_look := _vent_s_to_pos(_pincer_rear_s + rear_dir * 0.5)
			global_position = next_r
			if r_look.distance_to(next_r) > 0.02:
				look_at(r_look, Vector3.UP)
			_rear_rattle_cd -= delta
			if _rear_rattle_cd <= 0.0:
				_rear_rattle_cd = 0.95
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", global_position, get_tree().current_scene, 2.2, 36.0, randf_range(0.92, 1.12))

		# --- Split half: runs to the opposite wing hatch, then crawls in at 1.95 m/s ---
		if not _lead_in_vent:
			var lh := Vector3(-19.2 if _lead_target_wing == "A" else 19.2, 0.0, 5.20)
			_move_node_routed(_split_clone, lh, 2.85, delta, doors_state)
			if Vector2(_split_clone.global_position.x - lh.x, _split_clone.global_position.z - lh.z).length() < 0.95:
				_lead_in_vent = true
				_pincer_lead_s = 0.0 if _lead_target_wing == "A" else VENT_LEN
				_split_clone.global_position = _vent_s_to_pos(_pincer_lead_s)
				_split_clone.scale = Vector3(0.82, 0.72, 0.82)
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", _split_clone.global_position, get_tree().current_scene, 4.0, 42.0, 1.18)
		else:
			var lead_dir := signf(p_s - _pincer_lead_s)
			_pincer_lead_s = clampf(_pincer_lead_s + lead_dir * 1.95 * delta, 0.0, VENT_LEN)
			var next_l := _vent_s_to_pos(_pincer_lead_s)
			var l_look := _vent_s_to_pos(_pincer_lead_s + lead_dir * 0.5)
			_split_clone.global_position = next_l
			if l_look.distance_to(next_l) > 0.02:
				_split_clone.look_at(l_look, Vector3.UP)
			_lead_rattle_cd -= delta
			if _lead_rattle_cd <= 0.0:
				_lead_rattle_cd = 0.85
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_vent_rattle.wav", _split_clone.global_position, get_tree().current_scene, 2.4, 42.0, randf_range(0.96, 1.22))

		# Catch ONLY when one half physically enters the vent and reaches the player!
		var hit_rear := _rear_in_vent and (global_position.distance_to(p_flat) < 1.02 or absf(_pincer_rear_s - p_s) < 0.90)
		var hit_lead := _lead_in_vent and (_split_clone.global_position.distance_to(p_flat) < 1.02 or absf(_pincer_lead_s - p_s) < 0.90)
		if hit_rear or hit_lead:
			AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.0)
			var foc := global_position if hit_rear else _split_clone.global_position
			emit_signal("caught_player", "vent_pincer", foc + Vector3(0, 0.55, 0))
		return

	# Track locker hiding vs active exposed hunt!
	var safely_hidden := player_in_locker and (not player_flashlight_on)
	if safely_hidden:
		hide_elapsed += delta

		# Step 1: Finish checking the exact spot where it LAST SAW the player!
		if _has_last_seen and _investigating_last_seen:
			var ldist := Vector2(global_position.x - _last_seen_pos.x, global_position.z - _last_seen_pos.z).length()
			if _patrol_wait > 0.0:
				_patrol_wait -= delta
				if _patrol_wait <= 0.0:
					_investigating_last_seen = false
					_patrol_seeded = false
			elif ldist < 1.15:
				_patrol_wait = 1.4
			else:
				_move_routed(_last_seen_pos, 1.95, delta, doors_state)
			if hide_elapsed >= _stay_limit:
				state = State.RETREATING
				AudioManager.play_sfx_3d("res://assets/sfx/anomaly_die.wav", global_position, get_tree().current_scene, -4.0, 26.0, 1.35)
			return

		# Step 2: Seed patrol to sweep BOTH Wing A and Wing B evenly (never skipping Wing B!)
		if not _patrol_seeded:
			_patrol_seeded = true
			if get_current_wing() == "A":
				_patrol_idx = 3  # Already checked A -> go sweep Wing B!
			elif get_current_wing() == "B":
				_patrol_idx = 0  # Already checked B -> go sweep Wing A!
			else:
				_patrol_idx = 0 if randf() < 0.5 else 3

		var target_spot: Vector3 = SEARCH_ROUTE[_patrol_idx % SEARCH_ROUTE.size()]
		var dist_spot := Vector2(global_position.x - target_spot.x, global_position.z - target_spot.z).length()
		if _patrol_wait > 0.0:
			_patrol_wait -= delta
			if _stare_locker:
				look_at(Vector3(global_position.x, global_position.y, 7.0), Vector3.UP)
			if _patrol_wait <= 0.0:
				_stare_locker = false
				_patrol_idx = (_patrol_idx + 1) % SEARCH_ROUTE.size()
		elif dist_spot < 1.05:
			_stare_locker = (absf(target_spot.x) == 7.6)
			_patrol_wait = 2.1 if _stare_locker else 0.70
		else:
			_move_routed(target_spot, 1.85, delta, doors_state)
		if hide_elapsed >= _stay_limit:
			state = State.RETREATING
			AudioManager.play_sfx_3d("res://assets/sfx/anomaly_die.wav", global_position, get_tree().current_scene, -4.0, 26.0, 1.35)
		return

	# Exposed (or hiding WITH flashlight ON!): record last-seen position & reset investigation!
	_last_seen_pos = Vector3(player_pos.x, 0.0, player_pos.z)
	_has_last_seen = true
	_investigating_last_seen = true
	_patrol_wait = 0.0
	_stare_locker = false
	hide_elapsed = maxf(0.0, hide_elapsed - delta * 0.5)
	hunt_elapsed += delta

	# >22s unhidden -> tendril spike impales player from wherever it is!
	if hunt_elapsed >= 22.0:
		AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.5)
		emit_signal("caught_player", "spike", global_position + Vector3(0, 1.15, 0))
		return

	_move_routed(_last_seen_pos, 2.10, delta, doors_state)

	var pdist := Vector2(player_pos.x - global_position.x, player_pos.z - global_position.z).length()
	if pdist < (1.65 if player_in_locker else 1.25):
		AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.0)
		emit_signal("caught_player", "catch", global_position + Vector3(0, 1.15, 0))


func _move_routed(goal: Vector3, spd: float, delta: float, doors_state: Dictionary) -> void:
	_move_node_routed(self, goal, spd, delta, doors_state)


func _move_node_routed(actor: Node3D, goal: Vector3, spd: float, delta: float, doors_state: Dictionary) -> void:
	var my_w := _wing_of_x(actor.global_position.x)
	var g_w := _wing_of_x(goal.x)
	var steer := goal
	if my_w != g_w:
		var target_door := g_w if my_w == "HUB" else my_w
		var di: Dictionary = doors_state.get(target_door, {})
		var approach_x := (-4.3 if target_door == "A" else 4.3) if my_w == "HUB" else (-7.7 if target_door == "A" else 7.7)
		var through_x := (-7.5 if target_door == "A" else 7.5) if my_w == "HUB" else (-4.5 if target_door == "A" else 4.5)
		if bool(di.get("sealed", false)):
			steer = Vector3(approach_x, 0.0, 0.0)
		elif abs(actor.global_position.z) > 0.85:
			steer = Vector3(approach_x, 0.0, 0.0)
		else:
			steer = Vector3(through_x, 0.0, 0.0)

	var diff := steer - actor.global_position
	diff.y = 0.0
	if diff.length() > 0.08:
		var dir := diff.normalized()
		var next_pos := actor.global_position + dir * spd * delta
		if abs(next_pos.z) >= 1.25:
			if actor.global_position.x > -5.5 and next_pos.x < -5.35:
				next_pos.x = -5.35
			elif actor.global_position.x < 5.5 and next_pos.x > 5.35:
				next_pos.x = 5.35
			elif actor.global_position.x < -6.5 and next_pos.x > -6.65:
				next_pos.x = -6.65
			elif actor.global_position.x > 6.5 and next_pos.x < 6.65:
				next_pos.x = 6.65
		next_pos.x = clampf(next_pos.x, -19.6, 19.6)
		var z_lim := 5.2 if abs(next_pos.x) < 5.9 else 6.6
		next_pos.z = clampf(next_pos.z, -z_lim, z_lim)
		actor.global_position = next_pos
		actor.look_at(actor.global_position + dir, Vector3.UP)


func _animate_body(delta: float) -> void:
	_glitch_tick -= delta
	var do_glitch := false
	if _glitch_tick <= 0.0:
		_glitch_tick = randf_range(0.07, 0.24)
		do_glitch = true

	for cdata in _core_nodes:
		var m: MeshInstance3D = cdata["node"]
		var bp: Vector3 = cdata["base_pos"]
		var bs: Vector3 = cdata["base_scale"]
		var ph: float = float(cdata["phase"])
		var pulse := 1.0 + sin(_anim_t * 2.8 + ph) * 0.08
		m.scale = Vector3(bs.x * pulse, bs.y / sqrt(pulse), bs.z * pulse)
		if do_glitch:
			m.position = bp + Vector3(randf_range(-0.04, 0.04), randf_range(-0.03, 0.03), randf_range(-0.04, 0.04))

	for tdata in _tendrils:
		var joints: Array = tdata[0]
		var ph: float = float(tdata[1])
		var sp: float = float(tdata[2])
		for ji in range(joints.size()):
			var jnode: Node3D = joints[ji]
			var lag := ph - float(ji) * 0.58
			var amp_z := 0.16 + float(ji) * 0.045
			var amp_x := 0.12 + float(ji) * 0.038
			var base_curl := 0.34 if ji == 0 else (0.14 if ji < 4 else -0.16)
			jnode.rotation.z = base_curl + sin(_anim_t * sp + lag) * amp_z
			jnode.rotation.x = cos(_anim_t * sp * 0.82 + lag * 1.1) * amp_x

	for e in _slit_eyes:
		var root: Node3D = e["root"]
		var pu: MeshInstance3D = e["pupil"]
		var base_pos: Vector3 = e["base_pos"]
		var base_rz: float = float(e["base_rot_z"])
		var base_ps: Vector3 = e["base_pu_scale"]
		e["blink_cd"] = float(e["blink_cd"]) - delta
		if float(e["blink_cd"]) <= 0.0:
			e["blink_t"] = randf_range(0.08, 0.18)
			e["blink_cd"] = randf_range(0.7, 3.2)
		if float(e["blink_t"]) > 0.0:
			e["blink_t"] = float(e["blink_t"]) - delta
			root.scale.y = 0.06
		else:
			root.scale.y = lerpf(root.scale.y, 1.0, delta * 18.0)

		# Erratic eye glitch: micro-jitter, horizontal slice jump & pink pupil flare!
		e["glitch_t"] = float(e["glitch_t"]) - delta
		if float(e["glitch_t"]) <= 0.0:
			if randf() < 0.22:
				e["glitch_t"] = randf_range(0.05, 0.14)
				root.position = base_pos + Vector3(randf_range(-0.075, 0.075), randf_range(-0.025, 0.025), 0.0)
				root.rotation.z = base_rz + randf_range(-0.18, 0.18)
				root.scale.x = randf_range(0.82, 1.28)
				pu.scale = Vector3(base_ps.x * randf_range(0.65, 1.65), base_ps.y * randf_range(0.85, 1.25), base_ps.z)
			else:
				e["glitch_t"] = randf_range(0.08, 0.30)
				root.position = base_pos
				root.rotation.z = base_rz
				root.scale.x = 1.0
				pu.scale = base_ps

		e["dart_t"] = float(e["dart_t"]) - delta
		if float(e["dart_t"]) <= 0.0:
			e["dart_t"] = randf_range(0.18, 0.95)
			var md: float = float(e["max_dart"])
			pu.position.x = randf_range(-md, md)
			pu.position.y = randf_range(-0.008, 0.008)
