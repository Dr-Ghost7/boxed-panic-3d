extends Node3D
class_name JeremyMonster
## Jeremy (The Darkness): Towering, gaunt shadow entity in a tattered suit.
## Fixed: no white chest squares, soft radial shadow blob (no square quad!),
## animated jerking monster stride (legs + clawed arms + sudden full-body twitches),
## eyes correctly facing -Z (toward the player!).

signal touched_player()

var is_active: bool = false
var move_speed: float = 2.40
var grace_pause: float = 0.0
var is_enraged: bool = false
var in_vent_chase: bool = false
var _approaching_vent: bool = false
var _vent_entrance: Vector3 = Vector3.ZERO
var allow_shadow_blink: bool = false  # Only enabled inside Backrooms/Poolrooms — fair in Factory!
var vent_waypoints: Array[Vector3] = []
var _vent_speed: float = 1.78

var _base_speed: float = 2.40
var _blink_cooldown: float = 5.0
var _eye_mat: StandardMaterial3D
var _aura_mesh: MeshInstance3D
var _visual: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _drone_player: AudioStreamPlayer3D
var _step_timer: float = 0.0
var _stride_t: float = 0.0
var _twitch_timer: float = 0.45
var _twitch_burst: float = 0.0


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_visual = Node3D.new()
	# Rotate 180° so face, eyes, and front silhouette face -Z (Godot look_at forward!)
	_visual.rotation.y = PI
	add_child(_visual)

	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.065, 0.060, 0.075)
	suit_mat.roughness = 0.94
	if ResourceLoader.exists("res://assets/textures/fabric039_color.jpg"):
		suit_mat.albedo_texture = load("res://assets/textures/fabric039_color.jpg")
		suit_mat.uv1_triplanar = true
		suit_mat.uv1_scale = Vector3(3.0, 3.0, 3.0)
	if ResourceLoader.exists("res://assets/textures/fabric039_normal.jpg"):
		suit_mat.normal_enabled = true
		suit_mat.normal_texture = load("res://assets/textures/fabric039_normal.jpg")
		suit_mat.normal_scale = 1.15
	if ResourceLoader.exists("res://assets/textures/fabric039_rough.jpg"):
		suit_mat.roughness_texture = load("res://assets/textures/fabric039_rough.jpg")

	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color(0.11, 0.10, 0.125)
	coat_mat.roughness = 0.94
	coat_mat.rim_enabled = true
	coat_mat.rim = 0.48
	if ResourceLoader.exists("res://assets/textures/fabric039_color.jpg"):
		coat_mat.albedo_texture = load("res://assets/textures/fabric039_color.jpg")
		coat_mat.uv1_triplanar = true
		coat_mat.uv1_scale = Vector3(2.8, 2.8, 2.8)
	if ResourceLoader.exists("res://assets/textures/fabric039_normal.jpg"):
		coat_mat.normal_enabled = true
		coat_mat.normal_texture = load("res://assets/textures/fabric039_normal.jpg")
		coat_mat.normal_scale = 1.35
	if ResourceLoader.exists("res://assets/textures/fabric039_rough.jpg"):
		coat_mat.roughness_texture = load("res://assets/textures/fabric039_rough.jpg")

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.055, 0.052, 0.062)
	skin_mat.roughness = 0.65
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.65

	# Soft radial-gradient shadow pool on floor (NO square quad!)
	var aura := MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(1.9, 1.9)
	aura.mesh = aq
	aura.rotation.x = -PI * 0.5
	aura.position = Vector3(0, 0.02, 0)
	var amat := StandardMaterial3D.new()
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ResourceLoader.exists("res://assets/textures/shadow_blob.png"):
		amat.albedo_texture = load("res://assets/textures/shadow_blob.png")
	else:
		amat.albedo_color = Color(0, 0, 0, 0.0)
	aura.material_override = amat
	_aura_mesh = aura
	_visual.add_child(aura)

	# Animated hip-pivoted gaunt legs for creepy stalking stride!
	_left_leg = _build_leg(-0.15, suit_mat)
	_right_leg = _build_leg(0.15, suit_mat)
	_visual.add_child(_left_leg)
	_visual.add_child(_right_leg)

	# Upper body pivot for hunched twitches
	_torso_pivot = Node3D.new()
	_torso_pivot.position = Vector3(0, 1.38, 0)
	_visual.add_child(_torso_pivot)

	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.23
	tm.height = 1.06
	tm.radial_segments = 16
	torso.mesh = tm
	torso.position = Vector3(0, 0.46, 0.02)
	torso.rotation.x = 0.11
	torso.scale = Vector3(1.10, 1.0, 0.62)
	torso.material_override = coat_mat
	_torso_pivot.add_child(torso)

	# Two clean split coattails hanging behind hips
	for fx in [-0.135, 0.135]:
		var flap := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.20, 0.60, 0.032)
		flap.mesh = fm
		flap.position = Vector3(fx, -0.24, -0.13)
		flap.rotation.z = fx * 0.24
		flap.material_override = coat_mat
		_torso_pivot.add_child(flap)

	# Smooth sloping shoulders
	for sx in [-0.26, 0.26]:
		var sh := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.135
		sm.height = 0.270
		sm.radial_segments = 12
		sh.mesh = sm
		sh.position = Vector3(sx, 0.86, 0.04)
		sh.scale = Vector3(1.15, 0.72, 0.92)
		sh.material_override = coat_mat
		_torso_pivot.add_child(sh)

	# Subtle dark charcoal lapel V-trim (NO glowing white squares on chest!)
	var lapel_mat := StandardMaterial3D.new()
	lapel_mat.albedo_color = Color(0.10, 0.10, 0.12)
	lapel_mat.roughness = 0.82
	for lx in [-0.075, 0.075]:
		var lap := MeshInstance3D.new()
		var lpm := BoxMesh.new()
		lpm.size = Vector3(0.055, 0.36, 0.025)
		lap.mesh = lpm
		lap.position = Vector3(lx, 0.72, 0.16)
		lap.rotation.z = 0.22 if lx < 0 else -0.22
		lap.material_override = lapel_mat
		_torso_pivot.add_child(lap)

	# Impossibly long clawed arms
	_left_arm = _build_arm(-0.34, coat_mat, skin_mat)
	_right_arm = _build_arm(0.34, coat_mat, skin_mat)
	_torso_pivot.add_child(_left_arm)
	_torso_pivot.add_child(_right_arm)

	# Crooked long neck + angular skull-like head with 2 crisp glowing white eyes
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 1.00, 0.06)
	_head_pivot.rotation.z = 0.18
	_torso_pivot.add_child(_head_pivot)

	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.056
	nm.bottom_radius = 0.068
	nm.height = 0.24
	nm.radial_segments = 12
	neck.mesh = nm
	neck.position = Vector3(0, 0.08, 0)
	neck.material_override = skin_mat
	_head_pivot.add_child(neck)

	var skull := MeshInstance3D.new()
	var hbm := SphereMesh.new()
	hbm.radius = 0.135
	hbm.height = 0.36
	hbm.radial_segments = 16
	hbm.rings = 8
	skull.mesh = hbm
	skull.position = Vector3(0, 0.32, 0.02)
	skull.scale = Vector3(0.92, 1.0, 0.96)
	skull.material_override = skin_mat
	_head_pivot.add_child(skull)

	# Creepy dark shadow-suit fedora perched slightly tilted over his glowing eyes!
	var hat_root := Node3D.new()
	hat_root.position = Vector3(0, 0.48, 0.02)
	hat_root.rotation = Vector3(-0.08, 0.0, 0.06)
	_head_pivot.add_child(hat_root)

	var hat_mat := StandardMaterial3D.new()
	hat_mat.albedo_color = Color(0.022, 0.020, 0.028)
	hat_mat.roughness = 0.88
	hat_mat.rim_enabled = true
	hat_mat.rim = 0.55

	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.09, 0.08, 0.11)
	band_mat.roughness = 0.72

	var brim := MeshInstance3D.new()
	var brm := CylinderMesh.new()
	brm.top_radius = 0.29
	brm.bottom_radius = 0.30
	brm.height = 0.022
	brim.mesh = brm
	brim.material_override = hat_mat
	hat_root.add_child(brim)

	var crown := MeshInstance3D.new()
	var crm := CylinderMesh.new()
	crm.top_radius = 0.125
	crm.bottom_radius = 0.155
	crm.height = 0.21
	crown.mesh = crm
	crown.position = Vector3(0, 0.11, -0.01)
	crown.material_override = hat_mat
	hat_root.add_child(crown)

	var band := MeshInstance3D.new()
	var bndm := CylinderMesh.new()
	bndm.top_radius = 0.150
	bndm.bottom_radius = 0.158
	bndm.height = 0.036
	band.mesh = bndm
	band.position = Vector3(0, 0.028, -0.01)
	band.material_override = band_mat
	hat_root.add_child(band)

	# Crisp unshaded pure white eyes — always visible in pitch blackness with ZERO light spill on his face or walls!
	var eye_glint_mat := StandardMaterial3D.new()
	eye_glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_glint_mat.disable_receive_shadows = true
	eye_glint_mat.albedo_color = Color(0.98, 0.99, 1.0)
	_eye_mat = eye_glint_mat
	for ex in [-0.066, 0.066]:
		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.056, 0.022, 0.018)
		eye.mesh = em
		eye.position = Vector3(ex, 0.35, 0.148)
		eye.rotation.z = 0.08 if ex < 0 else -0.08
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.material_override = eye_glint_mat
		_head_pivot.add_child(eye)

	_drone_player = AudioStreamPlayer3D.new()
	_drone_player.max_distance = 26.0
	_drone_player.unit_size = 4.5
	_drone_player.volume_db = -3.0
	var s := AudioManager.load_sound("res://assets/sfx/jeremy_drone.wav")
	if s:
		_drone_player.stream = s
	add_child(_drone_player)
	_drone_player.finished.connect(func():
		if is_active and _drone_player.stream:
			_drone_player.play()
	)


func _build_leg(x_off: float, suit_mat: Material) -> Node3D:
	var piv := Node3D.new()
	piv.position = Vector3(x_off, 1.38, 0)
	var leg := MeshInstance3D.new()
	var lm := CapsuleMesh.new()
	lm.radius = 0.068
	lm.height = 1.42
	lm.radial_segments = 12
	leg.mesh = lm
	leg.position = Vector3(0, -0.70, 0)
	leg.material_override = suit_mat
	piv.add_child(leg)
	return piv


func _build_arm(x_off: float, coat_mat: Material, skin_mat: Material) -> Node3D:
	var piv := Node3D.new()
	piv.position = Vector3(x_off, 0.84, 0.04)

	var sleeve := MeshInstance3D.new()
	var sm := CapsuleMesh.new()
	sm.radius = 0.052
	sm.height = 1.10
	sm.radial_segments = 12
	sleeve.mesh = sm
	sleeve.position = Vector3(0, -0.54, 0)
	sleeve.material_override = coat_mat
	piv.add_child(sleeve)

	var hand := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.056
	hm.height = 0.18
	hm.radial_segments = 12
	hand.mesh = hm
	hand.position = Vector3(0, -1.14, 0.02)
	hand.scale = Vector3(0.92, 1.0, 0.56)
	hand.material_override = skin_mat
	piv.add_child(hand)

	for fi in range(4):
		var cl := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.010
		cm.height = 0.17 + (0.04 if fi == 1 else 0.0)
		cm.radial_segments = 8
		cl.mesh = cm
		cl.position = Vector3(-0.028 + float(fi) * 0.018, -1.28, 0.02)
		cl.rotation.x = 0.22
		cl.material_override = skin_mat
		piv.add_child(cl)

	return piv


func summon(spawn_pos: Vector3, speed: float = 2.40, initial_grace: float = 0.0) -> void:
	is_active = true
	is_enraged = false
	_base_speed = speed
	move_speed = speed
	grace_pause = initial_grace
	_blink_cooldown = 4.5
	if _eye_mat:
		_eye_mat.albedo_color = Color(0.98, 0.99, 1.0)
	global_position = spawn_pos
	visible = true
	if _drone_player and _drone_player.stream and not _drone_player.playing:
		_drone_player.pitch_scale = 1.0
		_drone_player.play()


func set_enraged(enraged: bool) -> void:
	if is_enraged == enraged:
		return
	is_enraged = enraged
	move_speed = _base_speed + (0.52 if enraged else 0.0)
	if _eye_mat:
		_eye_mat.albedo_color = Color(1.0, 0.88, 0.86) if enraged else Color(0.98, 0.99, 1.0)
	if _drone_player:
		_drone_player.pitch_scale = 1.18 if enraged else 1.0
	if enraged:
		_blink_cooldown = minf(_blink_cooldown, 1.5)
		AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -3.5, 28.0, 0.68)


func set_peek_pose(lean_side: float, lean_amt: float, twitch: float = 0.0, lunge_amt: float = 0.0) -> void:
	# Subtle psychological doorway stare: leans just enough past the concrete jamb that his
	# half torso, crooked fedora head & both glowing white eyes quietly watch the player!
	if _visual:
		_visual.position.y = -0.10 * lean_amt - 0.14 * lunge_amt
	if _torso_pivot:
		_torso_pivot.rotation.z = lean_side * 0.24 * lean_amt + twitch * (0.012 + 0.04 * lunge_amt)
		_torso_pivot.rotation.x = 0.12 * lean_amt + 0.18 * lunge_amt
	if _head_pivot:
		_head_pivot.rotation.z = lean_side * 0.28 * lean_amt + twitch * (0.016 + 0.06 * lunge_amt)
		_head_pivot.rotation.x = -0.06 * lean_amt - 0.10 * lunge_amt
	if _right_arm:
		_right_arm.rotation.x = -0.32 * lean_amt - 0.72 * lunge_amt
		_right_arm.rotation.z = 0.08 * lean_amt
	if _left_arm:
		_left_arm.rotation.x = -0.24 * lean_amt - 0.64 * lunge_amt
		_left_arm.rotation.z = -0.08 * lean_amt


func set_ambush_pose(intensity: float, twitch: float = 0.0) -> void:
	# Sudden close-quarters lunge: stooped right down to player eye level so his crooked fedora,
	# burning white eyes, hunched shoulders & reaching arms fill the viewport cleanly!
	if _visual:
		_visual.position.y = -0.52 * intensity
	if _torso_pivot:
		_torso_pivot.rotation.x = 0.18 * intensity
		_torso_pivot.rotation.z = twitch * 0.08
	if _head_pivot:
		_head_pivot.rotation.z = 0.30 * intensity + twitch * 0.12
		_head_pivot.rotation.x = -0.14 * intensity + twitch * 0.05
	if _right_arm:
		_right_arm.rotation.x = -1.35 * intensity + twitch * 0.09
		_right_arm.rotation.z = 0.18 * intensity
	if _left_arm:
		_left_arm.rotation.x = -1.25 * intensity - twitch * 0.09
		_left_arm.rotation.z = -0.18 * intensity


func reset_peek_pose() -> void:
	if _visual:
		_visual.position.y = 0.0
	if _torso_pivot:
		_torso_pivot.rotation = Vector3.ZERO
	if _head_pivot:
		_head_pivot.rotation = Vector3(0.0, 0.0, 0.18)
	if _right_arm:
		_right_arm.rotation = Vector3.ZERO
	if _left_arm:
		_left_arm.rotation = Vector3.ZERO


func dismiss() -> void:
	is_active = false
	is_enraged = false
	in_vent_chase = false
	_approaching_vent = false
	vent_waypoints.clear()
	reset_peek_pose()
	if _visual:
		_visual.scale = Vector3.ONE
		_visual.rotation.x = 0.0
		_visual.position.y = 0.0
	if _aura_mesh:
		_aura_mesh.visible = true
	visible = false
	if _drone_player:
		_drone_player.stop()


func enter_vent_chase(entrance_pos: Vector3, path_pts: Array[Vector3], crawl_speed: float = 1.72) -> void:
	if not is_active or in_vent_chase:
		return
	# Walk physically up to the vent entrance first — never teleport!
	in_vent_chase = true
	_approaching_vent = true
	_vent_entrance = entrance_pos
	vent_waypoints = path_pts.duplicate()
	_vent_speed = crawl_speed
	grace_pause = 0.0


func notify_player_left_vent() -> void:
	if not in_vent_chase:
		return
	# If Jeremy hasn't entered the vent yet, cancel cleanly and stalk normally in the room!
	# If he IS already inside the duct, DO NOT teleport/phase through walls — force him to
	# finish crawling all the way out to the exit hatch before standing up!
	if _approaching_vent:
		exit_vent_chase()


func exit_vent_chase() -> void:
	if not in_vent_chase:
		return
	in_vent_chase = false
	_approaching_vent = false
	vent_waypoints.clear()
	if _visual:
		_visual.scale = Vector3.ONE
		_visual.rotation.x = 0.0
		_visual.position.y = 0.0
	if _aura_mesh:
		_aura_mesh.visible = true


func tick_jeremy(delta: float, player_pos: Vector3, player_forward: Vector3 = Vector3.FORWARD) -> float:
	if not is_active:
		return 0.0

	# TRUE crawling posture on belly/all-fours inside the vent (NOT a shrunken walking man!)
	var should_crawl := in_vent_chase and not _approaching_vent
	var target_pitch := (PI * 0.44) if should_crawl else 0.0
	var target_vy := 0.36 if should_crawl else 0.0
	var target_sc := Vector3(0.86, 0.90, 0.86) if should_crawl else Vector3.ONE
	_visual.rotation.x = lerpf(_visual.rotation.x, target_pitch, delta * 6.5)
	_visual.position.y = lerpf(_visual.position.y, target_vy, delta * 6.5)
	_visual.scale = _visual.scale.lerp(target_sc, delta * 6.5)
	if _aura_mesh:
		_aura_mesh.visible = not should_crawl

	var stride_rate := (7.4 if should_crawl else (5.8 if is_enraged else 4.9)) if grace_pause <= 0.0 else 1.2
	_stride_t += delta * stride_rate

	# Sharp unsettling full-body monster twitches (faster when enraged!)
	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(0.18, 0.72) if is_enraged else randf_range(0.32, 1.20)
		_twitch_burst = randf_range(0.08, 0.22)
		_head_pivot.rotation.z = randf_range(-0.62, 0.62)
		_head_pivot.rotation.y = randf_range(-0.42, 0.42)
		_torso_pivot.rotation.z = randf_range(-0.22, 0.22)
	elif _twitch_burst > 0.0:
		_twitch_burst -= delta
		_head_pivot.position.x = randf_range(-0.055, 0.055)
	else:
		_head_pivot.position.x = lerpf(_head_pivot.position.x, 0.0, delta * 14.0)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.18, delta * 3.5)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, delta * 4.0)
		_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, sin(_stride_t * 0.5) * (0.14 if should_crawl else 0.06), delta * 5.0)

	# Lift chin horizontally while crawling so glowing eyes stare straight down the duct!
	_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -PI * 0.36 if should_crawl else 0.0, delta * 7.0)

	# Crawling lunges vs upright stalking stride!
	var moving := grace_pause <= 0.0
	if should_crawl:
		var c_amp := 0.78 if moving else 0.10
		_left_leg.rotation.x = sin(_stride_t) * c_amp
		_right_leg.rotation.x = -sin(_stride_t) * c_amp
		_left_leg.rotation.z = -0.22
		_right_leg.rotation.z = 0.22
		_torso_pivot.position.y = 1.38 + sin(_stride_t * 2.0) * 0.04
		# Long clawed arms reach forward ahead of his head & pull himself down the duct!
		_left_arm.rotation.x = -1.65 + sin(_stride_t) * (0.62 if moving else 0.06)
		_right_arm.rotation.x = -1.65 - sin(_stride_t) * (0.62 if moving else 0.06)
		_left_arm.rotation.z = 0.24
		_right_arm.rotation.z = -0.24
	else:
		var amp := (0.64 if is_enraged else 0.55) if moving else 0.04
		_left_leg.rotation.x = sin(_stride_t) * amp
		_right_leg.rotation.x = -sin(_stride_t) * amp
		_left_leg.rotation.z = lerpf(_left_leg.rotation.z, 0.0, delta * 6.0)
		_right_leg.rotation.z = lerpf(_right_leg.rotation.z, 0.0, delta * 6.0)
		_torso_pivot.position.y = 1.38 + abs(sin(_stride_t)) * (0.11 if moving else 0.02)
		var arm_reach := (-0.65 if is_enraged else -0.48) if moving else -0.05
		_left_arm.rotation.x = arm_reach + sin(_stride_t + 0.4) * (0.56 if moving else 0.08)
		_right_arm.rotation.x = arm_reach - sin(_stride_t + 0.9) * (0.60 if moving else 0.08)
		_left_arm.rotation.z = 0.08 + sin(_stride_t * 1.4) * 0.14
		_right_arm.rotation.z = -0.08 - sin(_stride_t * 1.3) * 0.14

	var target := Vector3(player_pos.x, global_position.y, player_pos.z)
	var diff := target - global_position
	var dist := diff.length()
	if dist > 0.05:
		look_at(target, Vector3.UP)

	if grace_pause > 0.0:
		grace_pause -= delta
		# Extra violent bone-folding spasms while squeezing into the vent entrance!
		if in_vent_chase:
			_torso_pivot.rotation.z = sin(Time.get_ticks_msec() * 0.04) * 0.35
			_head_pivot.rotation.z = cos(Time.get_ticks_msec() * 0.05) * 0.48
		return clampf(1.0 - (dist / 16.0), 0.0, 0.75)

	# Inside / approaching the crawlspace vent!
	if in_vent_chase:
		var p_in_duct := (player_pos.x < -20.0 or player_pos.x > 20.0 or player_pos.z > 8.1)
		if _approaching_vent:
			var ent_flat := Vector3(_vent_entrance.x, global_position.y, _vent_entrance.z)
			var ediff := ent_flat - global_position
			ediff.y = 0.0
			var edist := ediff.length()
			if edist < 0.95:
				_approaching_vent = false
				global_position = ent_flat
				grace_pause = 2.8  # Bone-folding squeeze pause right at the hatch!
				AudioManager.play_sfx_3d("res://assets/sfx/bone_crack.wav", global_position, get_tree().current_scene, 2.5, 36.0, 1.0)
				return clampf(1.0 - (dist / 16.0), 0.0, 0.85)
			var approach_spd := maxf(move_speed, 2.95)
			look_at(global_position + ediff.normalized(), Vector3.UP)
			global_position += ediff.normalized() * approach_spd * delta
			_step_timer -= delta
			if _step_timer <= 0.0:
				_step_timer = 0.50
				AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -5.5, 24.0, 1.06)
			# NEVER catch a player who is already inside the vent before Jeremy crawls in!
			if (not p_in_duct) and dist < 1.15:
				dismiss()
				emit_signal("touched_player")
				return 1.0
			return clampf(1.0 - (dist / 16.0), 0.0, 0.85)

		var chase_target := Vector3(player_pos.x, global_position.y, player_pos.z)
		if not vent_waypoints.is_empty():
			var wp := vent_waypoints[0]
			var flat_wp := Vector3(wp.x, global_position.y, wp.z)
			if global_position.distance_to(flat_wp) < 0.28:
				vent_waypoints.pop_front()
			else:
				chase_target = flat_wp
		else:
			# Physically crawled ALL the way out the exit hatch — stand back up cleanly!
			exit_vent_chase()
			grace_pause = 0.95
			AudioManager.play_sfx_3d("res://assets/sfx/vent_slam.wav", global_position, get_tree().current_scene, -3.0, 24.0, 0.90)
			return clampf(1.0 - (dist / 15.0), 0.0, 0.85)
		var wdiff := chase_target - global_position
		wdiff.y = 0.0
		if wdiff.length() > 0.05:
			look_at(global_position + wdiff.normalized(), Vector3.UP)
			global_position += wdiff.normalized() * _vent_speed * delta
		# Keep Jeremy dead-center in the South run lane (z = 9.20) so he never hugs the North wall!
		if abs(global_position.x) < 20.6 and global_position.z > 8.4:
			global_position.z = lerpf(global_position.z, 9.20, delta * 8.0)
		elif abs(global_position.x) >= 20.6 and global_position.z < 8.7:
			var leg_x := -21.40 if global_position.x < 0.0 else 21.40
			global_position.x = lerpf(global_position.x, leg_x, delta * 8.0)
		_step_timer -= delta
		if _step_timer <= 0.0 and dist > 1.0:
			_step_timer = 0.46
			AudioManager.play_sfx_3d("res://assets/sfx/vent_slam.wav", global_position, get_tree().current_scene, -11.0, 26.0, randf_range(1.3, 1.7))
		# Only catch player if player is ALSO inside the duct (never through solid walls!)
		if p_in_duct and dist < 1.24:
			dismiss()
			emit_signal("touched_player")
			return 1.0
		return clampf(1.0 - (dist / 14.0), 0.0, 1.0)

	# Off-screen shadow blink ONLY when enabled (Backrooms/Poolrooms — NOT in Factory!)
	if allow_shadow_blink:
		_blink_cooldown -= delta
		var max_leash := 11.5 if is_enraged else 14.5
		if _blink_cooldown <= 0.0 and dist > max_leash:
			var flat_fwd := Vector3(player_forward.x, 0.0, player_forward.z)
			if flat_fwd.length() > 0.01:
				flat_fwd = flat_fwd.normalized()
			else:
				flat_fwd = Vector3.FORWARD
			var to_jeremy := (global_position - player_pos)
			to_jeremy.y = 0.0
			var dot_view := flat_fwd.dot(to_jeremy.normalized()) if to_jeremy.length() > 0.01 else -1.0
			if dot_view < 0.35:
				var side := flat_fwd.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
				var dest := player_pos - flat_fwd * randf_range(7.2, 9.2) + side * randf_range(1.2, 2.8)
				dest.x = clampf(dest.x, -18.2, 18.2)
				dest.z = clampf(dest.z, -4.4, 4.4)
				dest.y = 0.0
				global_position = dest
				_blink_cooldown = 4.2 if is_enraged else 6.2
				AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -5.0, 26.0, 0.62)
				diff = target - global_position
				dist = diff.length()
				if dist > 0.05:
					look_at(target, Vector3.UP)

	if dist > 0.05:
		var lunge_boost := 0.62 if is_enraged else 0.50
		var stutter := 1.0 + (lunge_boost if sin(_stride_t * 2.15) > 0.78 else -0.08)
		global_position += diff.normalized() * move_speed * stutter * delta

	_step_timer -= delta
	if _step_timer <= 0.0 and dist > 1.2:
		_step_timer = 0.54 if is_enraged else 0.66
		AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -6.0 if is_enraged else -7.0, 22.0, 1.06 if is_enraged else 1.0)

	var p_in_duct_outside := (not allow_shadow_blink) and (absf(player_pos.x) > 20.15 or player_pos.z > 8.15)
	if not p_in_duct_outside and dist < 1.38:
		dismiss()
		emit_signal("touched_player")
		return 1.0

	return clampf(1.0 - (dist / 15.0), 0.0, 1.0)
