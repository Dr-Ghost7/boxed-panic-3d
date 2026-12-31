extends Node3D
## Ending 3 (FIND OUT) — Playable dark room scene with AmbientCG Tiles 143 floor.
## Player picks up the Box Cutter beside the calm ANM-04 Pink Box on the wooden table,
## cuts it open, and discovers what was really inside: a tiny cute white-eyed Moth Critter!

var _player: CharacterBody3D
var _head: Node3D
var _cam: Camera3D
var _ray: RayCast3D
var _held_cutter_visual: Node3D
var _table_cutter: Node3D
var _cutter_inter: StaticBody3D
var _box_inter: StaticBody3D
var _flap_l: Node3D
var _flap_r: Node3D
var _critter: Node3D
var _moth_head: Node3D
var _moth_wings: Array[Node3D] = []
var _moth_eyes: Array[Node3D] = []
var _moth_pollen: Array[Dictionary] = []
var _pollen_spawn_cd: float = 0.0
var _pollen_mat: StandardMaterial3D
var _lamp_spot: SpotLight3D
var _bulb_glow: OmniLight3D
var _cinematic_cam: Camera3D
var _box_root_node: Node3D
var _reveal_light: OmniLight3D
var _fill_light: OmniLight3D

var _has_cutter: bool = false
var _box_opened: bool = false
var _open_t: float = 0.0
var _cut_anim_t: float = 0.0
var _cut_flash: float = 0.0
var _last_cut: int = 0
var _blink_cd: float = 1.6
var _blink_t: float = 0.0
var _wing_phase: float = 0.0
var _prev_moth_pos: Vector3 = Vector3.ZERO
var _flutter_chirped: bool = false
var _prompt_lbl: Label
var _fade_rect: ColorRect
var _title_lbl: Label
var _sub_lbl: Label
var _btn_row: HBoxContainer
var _done_ui: bool = false
var _chirped: bool = false


func _ready() -> void:
	AudioManager.stop_music()
	AudioManager.play_ambience_buffered("res://assets/sfx/dream_hum.wav", -24.0, 0.35, 0.65)
	_build_room()
	_build_table_and_props()
	_build_player()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_room() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.014, 0.015, 0.020)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.13, 0.16)
	env.ambient_light_energy = 0.38
	env.fog_enabled = true
	env.fog_light_color = Color(0.018, 0.018, 0.024)
	env.fog_density = 0.042
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	# AmbientCG Tiles 143 floor
	var fmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles143_color.png"):
		fmat.albedo_texture = load("res://assets/textures/tiles143_color.png")
		fmat.albedo_color = Color(0.76, 0.76, 0.80)
		if ResourceLoader.exists("res://assets/textures/tiles143_normal.png"):
			fmat.normal_enabled = true
			fmat.normal_texture = load("res://assets/textures/tiles143_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles143_rough.png"):
			fmat.roughness_texture = load("res://assets/textures/tiles143_rough.png")
		fmat.uv1_triplanar = true
		fmat.uv1_world_triplanar = true
		fmat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	else:
		fmat.albedo_color = Color(0.20, 0.21, 0.23)

	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.08, 0.082, 0.095)
	wmat.roughness = 0.94

	# Solid enclosed dark room (6.4m x 6.4m x 3.2m)
	_make_solid(Vector3(0, -0.1, 0), Vector3(6.8, 0.2, 6.8), fmat)
	_make_solid(Vector3(0, 3.25, 0), Vector3(6.8, 0.2, 6.8), wmat)
	_make_solid(Vector3(0, 1.6, -3.2), Vector3(6.8, 3.4, 0.2), wmat)
	_make_solid(Vector3(0, 1.6, 3.2), Vector3(6.8, 3.4, 0.2), wmat)
	_make_solid(Vector3(-3.2, 1.6, 0), Vector3(0.2, 3.4, 6.8), wmat)
	_make_solid(Vector3(3.2, 1.6, 0), Vector3(0.2, 3.4, 6.8), wmat)

	# Cozy finished overhead pendant lamp (canopy rose + cord + open-bottom shade + glowing bulb!)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.08, 0.082, 0.09)
	cmat.metallic = 0.55
	cmat.roughness = 0.45

	var shade_inner_mat := StandardMaterial3D.new()
	shade_inner_mat.albedo_color = Color(0.95, 0.80, 0.56)
	shade_inner_mat.emission_enabled = true
	shade_inner_mat.emission = Color(1.0, 0.82, 0.52)
	shade_inner_mat.emission_energy_multiplier = 0.75
	shade_inner_mat.cull_mode = BaseMaterial3D.CULL_FRONT

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb_mat.albedo_color = Color(1.0, 0.93, 0.78)

	var canopy := MeshInstance3D.new()
	var cnm := CylinderMesh.new(); cnm.top_radius = 0.09; cnm.bottom_radius = 0.07; cnm.height = 0.05
	canopy.mesh = cnm; canopy.position = Vector3(0, 3.13, -1.55); canopy.material_override = cmat
	add_child(canopy)

	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.011; cm.bottom_radius = 0.011; cm.height = 0.72
	cord.mesh = cm; cord.position = Vector3(0, 2.76, -1.55); cord.material_override = cmat
	add_child(cord)

	var socket := MeshInstance3D.new()
	var skm := CylinderMesh.new(); skm.top_radius = 0.042; skm.bottom_radius = 0.055; skm.height = 0.10
	socket.mesh = skm; socket.position = Vector3(0, 2.38, -1.55); socket.material_override = cmat
	add_child(socket)

	# Hollow open-bottom flared cone shade (outer dark metal + warm lit inner face!)
	var shade_out := MeshInstance3D.new()
	var som := CylinderMesh.new()
	som.top_radius = 0.058; som.bottom_radius = 0.29; som.height = 0.20; som.cap_bottom = false
	shade_out.mesh = som; shade_out.position = Vector3(0, 2.27, -1.55); shade_out.material_override = cmat
	add_child(shade_out)

	var shade_in := MeshInstance3D.new()
	var sim := CylinderMesh.new()
	sim.top_radius = 0.055; sim.bottom_radius = 0.285; sim.height = 0.196; sim.cap_bottom = false; sim.cap_top = false
	shade_in.mesh = sim; shade_in.position = Vector3(0, 2.27, -1.55); shade_in.material_override = shade_inner_mat
	add_child(shade_in)

	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new(); bm.radius = 0.058; bm.height = 0.125
	bulb.mesh = bm; bulb.position = Vector3(0, 2.23, -1.55); bulb.material_override = bulb_mat
	add_child(bulb)

	_bulb_glow = OmniLight3D.new()
	_bulb_glow.position = Vector3(0, 2.18, -1.55)
	_bulb_glow.light_color = Color(1.0, 0.86, 0.64)
	_bulb_glow.light_energy = 1.45
	_bulb_glow.omni_range = 5.4
	add_child(_bulb_glow)

	_lamp_spot = SpotLight3D.new()
	_lamp_spot.position = Vector3(0, 2.20, -1.55)
	_lamp_spot.rotation.x = -PI * 0.5
	_lamp_spot.light_color = Color(1.0, 0.89, 0.72)
	_lamp_spot.light_energy = 6.0
	_lamp_spot.spot_range = 9.0
	_lamp_spot.spot_angle = 50.0
	_lamp_spot.shadow_enabled = true
	add_child(_lamp_spot)

	# Soft warm fill so the velvet moth, collar fluff & pink wing eyespots read clearly
	_fill_light = OmniLight3D.new()
	_fill_light.position = Vector3(0.42, 1.38, -0.78)
	_fill_light.light_color = Color(1.0, 0.88, 0.76)
	_fill_light.light_energy = 0.75
	_fill_light.omni_range = 4.5
	add_child(_fill_light)

	_cinematic_cam = Camera3D.new()
	_cinematic_cam.fov = 46.0
	_cinematic_cam.position = Vector3(0.0, 1.50, 0.95)
	_cinematic_cam.current = false
	add_child(_cinematic_cam)


func _build_table_and_props() -> void:
	var wood_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/wood018_color.png"):
		wood_mat.albedo_texture = load("res://assets/textures/wood018_color.png")
		wood_mat.albedo_color = Color(0.42, 0.34, 0.28)
	else:
		wood_mat.albedo_color = Color(0.22, 0.16, 0.12)
	wood_mat.roughness = 0.78

	# Cozy sturdy wooden table at z = -1.55
	_make_solid(Vector3(0.0, 0.82, -1.55), Vector3(1.65, 0.08, 0.92), wood_mat)
	for lx in [-0.72, 0.72]:
		for lz in [-1.92, -1.18]:
			_make_solid(Vector3(lx, 0.40, lz), Vector3(0.09, 0.80, 0.09), wood_mat)

	# Sealed calm Pink Box centered on table (articulated top flaps!)
	var box_pos := Vector3(-0.14, 0.86, -1.55)
	var pink_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/label_pink.png"):
		pink_mat.albedo_texture = load("res://assets/textures/label_pink.png")
	else:
		pink_mat.albedo_color = Color(0.84, 0.28, 0.62)
	pink_mat.roughness = 0.78

	var dark_in := StandardMaterial3D.new()
	dark_in.albedo_color = Color(0.06, 0.04, 0.05)

	var box_root := Node3D.new()
	box_root.position = box_pos
	_box_root_node = box_root
	add_child(box_root)

	for p in [
		[Vector3(0, 0.02, 0), Vector3(0.54, 0.04, 0.54), dark_in],
		[Vector3(0, 0.24, -0.25), Vector3(0.54, 0.44, 0.04), pink_mat],
		[Vector3(0, 0.24, 0.25), Vector3(0.54, 0.44, 0.04), pink_mat],
		[Vector3(-0.25, 0.24, 0), Vector3(0.04, 0.44, 0.46), pink_mat],
		[Vector3(0.25, 0.24, 0), Vector3(0.04, 0.44, 0.46), pink_mat],
	]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = p[1]
		m.mesh = bm; m.position = p[0]; m.material_override = p[2]
		box_root.add_child(m)

	# Hinged left & right top flaps
	_flap_l = Node3D.new()
	_flap_l.position = Vector3(-0.26, 0.46, 0.0)
	var flm := MeshInstance3D.new()
	var flb := BoxMesh.new(); flb.size = Vector3(0.26, 0.03, 0.52)
	flm.mesh = flb; flm.position = Vector3(0.13, 0.0, 0.0); flm.material_override = pink_mat
	_flap_l.add_child(flm)
	box_root.add_child(_flap_l)

	_flap_r = Node3D.new()
	_flap_r.position = Vector3(0.26, 0.46, 0.0)
	var frm := MeshInstance3D.new()
	var frb := BoxMesh.new(); frb.size = Vector3(0.26, 0.03, 0.52)
	frm.mesh = frb; frm.position = Vector3(-0.13, 0.0, 0.0); frm.material_override = pink_mat
	_flap_r.add_child(frm)
	box_root.add_child(_flap_r)

	# Warm soft golden-pink light inside box revealed when opened
	_reveal_light = OmniLight3D.new()
	_reveal_light.position = Vector3(0.0, 0.36, 0.0)
	_reveal_light.light_color = Color(1.0, 0.82, 0.90)
	_reveal_light.light_energy = 0.0
	_reveal_light.omni_range = 3.8
	box_root.add_child(_reveal_light)

	_pollen_mat = StandardMaterial3D.new()
	_pollen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pollen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pollen_mat.albedo_color = Color(1.0, 0.68, 0.86, 0.82)

	# ANM-04 Anomaly Moth — plush dark-velvet body, cream neck mane, feathered antennae,
	# wide smoky-plum wings with glowing pink-and-cream ANM-04 eyespots, and 3 blinking pink-pupil eyes!
	_critter = Node3D.new()
	_critter.position = Vector3(0.0, 0.22, 0.0)
	_critter.visible = false
	box_root.add_child(_critter)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.16, 0.135, 0.19)
	body_mat.roughness = 0.94
	if ResourceLoader.exists("res://assets/textures/fabric084_color.jpg"):
		body_mat.albedo_texture = load("res://assets/textures/fabric084_color.jpg")
		if ResourceLoader.exists("res://assets/textures/fabric084_normal.jpg"):
			body_mat.normal_enabled = true
			body_mat.normal_scale = 0.95
			body_mat.normal_texture = load("res://assets/textures/fabric084_normal.jpg")
		body_mat.uv1_triplanar = true
		body_mat.uv1_scale = Vector3(3.4, 3.4, 3.4)
	body_mat.rim_enabled = true
	body_mat.rim = 0.48
	body_mat.rim_tint = 0.55

	var mane_mat := StandardMaterial3D.new()
	mane_mat.albedo_color = Color(0.92, 0.87, 0.80)
	mane_mat.roughness = 0.96
	if ResourceLoader.exists("res://assets/textures/fabric084_color.jpg"):
		mane_mat.albedo_texture = load("res://assets/textures/fabric084_color.jpg")
		if ResourceLoader.exists("res://assets/textures/fabric084_normal.jpg"):
			mane_mat.normal_enabled = true
			mane_mat.normal_scale = 0.90
			mane_mat.normal_texture = load("res://assets/textures/fabric084_normal.jpg")
		mane_mat.uv1_triplanar = true
		mane_mat.uv1_scale = Vector3(4.0, 4.0, 4.0)

	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.42, 0.32, 0.42)
	wing_mat.roughness = 0.92
	if ResourceLoader.exists("res://assets/textures/ground094b_color.jpg"):
		wing_mat.albedo_texture = load("res://assets/textures/ground094b_color.jpg")
		if ResourceLoader.exists("res://assets/textures/ground094b_normal.jpg"):
			wing_mat.normal_enabled = true
			wing_mat.normal_scale = 0.55
			wing_mat.normal_texture = load("res://assets/textures/ground094b_normal.jpg")
		wing_mat.uv1_triplanar = true
		wing_mat.uv1_scale = Vector3(2.8, 2.8, 2.8)
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.rim_enabled = true
	wing_mat.rim = 0.38

	var wing_trim_mat := StandardMaterial3D.new()
	wing_trim_mat.albedo_color = Color(0.82, 0.76, 0.70)
	wing_trim_mat.roughness = 0.88
	wing_trim_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pink_spot_mat := StandardMaterial3D.new()
	pink_spot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pink_spot_mat.albedo_color = Color(0.95, 0.32, 0.66)

	var eye_white_mat := StandardMaterial3D.new()
	eye_white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_white_mat.albedo_color = Color(0.98, 0.96, 0.94)

	var pupil_pink_mat := StandardMaterial3D.new()
	pupil_pink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pupil_pink_mat.albedo_color = Color(0.92, 0.24, 0.60)

	# Plush fuzzy moth thorax & tapered abdomen (faces -Z for forward flight!)
	var thorax := MeshInstance3D.new()
	var thm := SphereMesh.new(); thm.radius = 0.088; thm.height = 0.18; thm.radial_segments = 16; thm.rings = 10
	thorax.mesh = thm; thorax.scale = Vector3(1.0, 0.92, 1.18); thorax.material_override = body_mat
	_critter.add_child(thorax)

	var abd := MeshInstance3D.new()
	var abm := CapsuleMesh.new(); abm.radius = 0.068; abm.height = 0.22; abm.radial_segments = 14
	abd.mesh = abm; abd.position = Vector3(0.0, -0.042, 0.14); abd.rotation.x = 1.24
	abd.material_override = body_mat
	_critter.add_child(abd)

	# Soft pale-cream collar mane puffs around its neck (makes silhouette super readable!)
	for mi in range(7):
		var ang := (float(mi) / 7.0) * TAU
		var puff := MeshInstance3D.new()
		var pm := SphereMesh.new(); pm.radius = 0.046; pm.height = 0.078
		puff.mesh = pm
		puff.position = Vector3(cos(ang) * 0.078, sin(ang) * 0.056 + 0.015, -0.068)
		puff.material_override = mane_mat
		_critter.add_child(puff)

	# Tiny sharp-tipped tapered moth legs matching the cute pfp silhouette (3 pairs!)
	for lx in [-0.040, 0.040]:
		for lz in [-0.028, 0.028, 0.084]:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.017
			lm.bottom_radius = 0.002
			lm.height = 0.078
			lm.radial_segments = 10
			leg.mesh = lm
			leg.position = Vector3(lx, -0.095, lz)
			leg.rotation = Vector3(0.28, 0.0, 0.08 * signf(lx))
			leg.material_override = body_mat
			_critter.add_child(leg)

	# Fluffy round moth head + feathered curved antennae + 3 eerie-cute blinking eyes!
	_moth_head = Node3D.new()
	_moth_head.position = Vector3(0.0, 0.032, -0.118)
	_critter.add_child(_moth_head)

	var head_m := MeshInstance3D.new()
	var hsm := SphereMesh.new(); hsm.radius = 0.076; hsm.height = 0.142; hsm.radial_segments = 16; hsm.rings = 10
	head_m.mesh = hsm; head_m.scale = Vector3(1.12, 0.94, 0.96); head_m.material_override = body_mat
	_moth_head.add_child(head_m)

	# Sweeping feathered cream-tipped antennae
	for sx in [-1.0, 1.0]:
		var ant := Node3D.new()
		ant.position = Vector3(sx * 0.038, 0.062, -0.012)
		ant.rotation = Vector3(-0.35, 0.0, -sx * 0.42)
		_moth_head.add_child(ant)
		var stalk := MeshInstance3D.new()
		var stm := CapsuleMesh.new(); stm.radius = 0.008; stm.height = 0.155
		stalk.mesh = stm; stalk.position = Vector3(0.0, 0.075, 0.0); stalk.material_override = mane_mat
		ant.add_child(stalk)
		for fi in range(4):
			var fy := 0.045 + float(fi) * 0.028
			var fw: float = 0.042 - absf(float(fi) - 1.5) * 0.009
			var feather := MeshInstance3D.new()
			var fm := BoxMesh.new(); fm.size = Vector3(fw, 0.008, 0.006)
			feather.mesh = fm; feather.position = Vector3(sx * fw * 0.5, fy, 0.0); feather.rotation.z = sx * 0.32
			feather.material_override = mane_mat
			ant.add_child(feather)

	# 3 anomaly eyes: two wide expressive white eyes with bright pink pupils + tiny third forehead eye!
	_moth_eyes.clear()
	for ed in [
		[Vector3(-0.042, 0.006, -0.064), 0.026, 0.013],
		[Vector3(0.042, 0.006, -0.064), 0.026, 0.013],
		[Vector3(0.0, 0.038, -0.062), 0.016, 0.0085],
	]:
		var eroot := Node3D.new()
		eroot.position = ed[0]
		_moth_head.add_child(eroot)
		var ew := MeshInstance3D.new()
		var ewm := SphereMesh.new(); ewm.radius = ed[1]; ewm.height = ed[1] * 2.0
		ew.mesh = ewm; ew.scale = Vector3(1.0, 1.0, 0.52); ew.material_override = eye_white_mat
		eroot.add_child(ew)
		var ep := MeshInstance3D.new()
		var epm := SphereMesh.new(); epm.radius = ed[2]; epm.height = ed[2] * 2.0
		ep.mesh = epm; ep.position = Vector3(0.0, 0.0, -ed[1] * 0.42); ep.scale = Vector3(0.85, 1.05, 0.40)
		ep.material_override = pupil_pink_mat
		eroot.add_child(ep)
		var gl := MeshInstance3D.new()
		var glm := SphereMesh.new(); glm.radius = ed[1] * 0.24; glm.height = ed[1] * 0.48
		gl.mesh = glm; gl.position = Vector3(ed[1] * 0.30, ed[1] * 0.32, -ed[1] * 0.58); gl.material_override = eye_white_mat
		eroot.add_child(gl)
		_moth_eyes.append(eroot)

	# 4 broad sculpted moth wings with glowing pink ANM-04 eyespot rings on the forewings!
	_moth_wings.clear()
	for sx in [-1.0, 1.0]:
		var wpiv := Node3D.new()
		wpiv.position = Vector3(sx * 0.065, 0.045, -0.01)
		_critter.add_child(wpiv)

		# Broad forewing
		var fw := MeshInstance3D.new()
		var fwm := CylinderMesh.new(); fwm.top_radius = 0.20; fwm.bottom_radius = 0.20; fwm.height = 0.012; fwm.radial_segments = 16
		fw.mesh = fwm; fw.position = Vector3(sx * 0.20, 0.0, -0.015)
		fw.scale = Vector3(1.18, 1.0, 0.68); fw.rotation.y = sx * -0.18
		fw.material_override = wing_mat
		wpiv.add_child(fw)

		# Cream pale outer trim arc accent
		var trim := MeshInstance3D.new()
		var trm := CylinderMesh.new(); trm.top_radius = 0.09; trm.bottom_radius = 0.09; trm.height = 0.014; trm.radial_segments = 12
		trim.mesh = trm; trim.position = Vector3(sx * 0.34, 0.002, -0.035)
		trim.scale = Vector3(0.95, 1.0, 0.72); trim.material_override = wing_trim_mat
		wpiv.add_child(trim)

		# Glowing ANM-04 pink-and-cream eyespot on BOTH top & bottom faces of each forewing!
		for fy in [0.009, -0.009]:
			var ring := MeshInstance3D.new()
			var rm := CylinderMesh.new(); rm.top_radius = 0.068; rm.bottom_radius = 0.068; rm.height = 0.004; rm.radial_segments = 14
			ring.mesh = rm; ring.position = Vector3(sx * 0.22, fy, -0.018); ring.material_override = eye_white_mat
			wpiv.add_child(ring)
			var core := MeshInstance3D.new()
			var crm := CylinderMesh.new(); crm.top_radius = 0.044; crm.bottom_radius = 0.044; crm.height = 0.006; crm.radial_segments = 12
			core.mesh = crm; core.position = Vector3(sx * 0.22, fy, -0.018); core.material_override = pink_spot_mat
			wpiv.add_child(core)

		# Scalloped hindwing with soft tapered tail streamer
		var hw := MeshInstance3D.new()
		var hwm := CylinderMesh.new(); hwm.top_radius = 0.135; hwm.bottom_radius = 0.135; hwm.height = 0.011; hwm.radial_segments = 14
		hw.mesh = hwm; hw.position = Vector3(sx * 0.125, -0.005, 0.115)
		hw.scale = Vector3(0.92, 1.0, 1.15); hw.rotation.y = sx * 0.24
		hw.material_override = wing_mat
		wpiv.add_child(hw)

		var hspot := MeshInstance3D.new()
		var hsm2 := CylinderMesh.new(); hsm2.top_radius = 0.028; hsm2.bottom_radius = 0.028; hsm2.height = 0.015; hsm2.radial_segments = 10
		hspot.mesh = hsm2; hspot.position = Vector3(sx * 0.13, 0.0, 0.145); hspot.material_override = pink_spot_mat
		wpiv.add_child(hspot)

		_moth_wings.append(wpiv)

	# Box Cutter resting cleanly right beside the Pink Box on the table!
	_table_cutter = _make_box_cutter_mesh()
	_table_cutter.position = Vector3(0.46, 0.88, -1.42)
	_table_cutter.rotation = Vector3(0.0, -0.58, 0.0)
	add_child(_table_cutter)

	_cutter_inter = StaticBody3D.new()
	_cutter_inter.collision_layer = 8; _cutter_inter.collision_mask = 0
	_cutter_inter.set_meta("prompt", "[E / LMB] Pick up Box Cutter")
	_cutter_inter.set_meta("kind", "cutter")
	var ccol := CollisionShape3D.new(); var csh := BoxShape3D.new(); csh.size = Vector3(0.38, 0.18, 0.30)
	ccol.shape = csh; _cutter_inter.add_child(ccol)
	_cutter_inter.position = Vector3(0.46, 0.90, -1.42)
	add_child(_cutter_inter)

	_box_inter = StaticBody3D.new()
	_box_inter.collision_layer = 8; _box_inter.collision_mask = 0
	_box_inter.set_meta("prompt", "[E / LMB] Open Box")
	_box_inter.set_meta("kind", "box")
	var bcol := CollisionShape3D.new(); var bsh := BoxShape3D.new(); bsh.size = Vector3(0.60, 0.52, 0.60)
	bcol.shape = bsh; _box_inter.add_child(bcol)
	_box_inter.position = box_pos + Vector3(0, 0.24, 0)
	add_child(_box_inter)


func _make_box_cutter_mesh() -> Node3D:
	var root := Node3D.new()
	var body_mat := StandardMaterial3D.new(); body_mat.albedo_color = Color(0.86, 0.66, 0.14); body_mat.roughness = 0.42
	var grip_mat := StandardMaterial3D.new(); grip_mat.albedo_color = Color(0.10, 0.10, 0.12); grip_mat.roughness = 0.85
	var blade_mat := StandardMaterial3D.new(); blade_mat.albedo_color = Color(0.84, 0.86, 0.88); blade_mat.metallic = 0.92; blade_mat.roughness = 0.18

	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.20, 0.032, 0.048)
	body.mesh = bm; body.material_override = body_mat; root.add_child(body)
	var slider := MeshInstance3D.new(); var slm := BoxMesh.new(); slm.size = Vector3(0.055, 0.018, 0.028)
	slider.mesh = slm; slider.position = Vector3(0.02, 0.022, 0.0); slider.material_override = grip_mat; root.add_child(slider)
	var blade := MeshInstance3D.new(); var blm := BoxMesh.new(); blm.size = Vector3(0.075, 0.008, 0.030)
	blade.mesh = blm; blade.position = Vector3(0.125, 0.0, 0.0); blade.material_override = blade_mat; root.add_child(blade)
	return root


func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.position = Vector3(0.0, 0.0, 0.95)
	_player.collision_layer = 4; _player.collision_mask = 1
	var col := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.30; cap.height = 1.65
	col.shape = cap; col.position = Vector3(0, 0.825, 0); _player.add_child(col)
	_head = Node3D.new(); _head.position = Vector3(0, 1.50, 0); _player.add_child(_head)
	_cam = Camera3D.new(); _cam.fov = 66.0; _head.add_child(_cam)
	_cam.make_current()
	_ray = RayCast3D.new(); _ray.target_position = Vector3(0, 0, -3.0); _ray.collision_mask = 8; _ray.hit_from_inside = true
	_cam.add_child(_ray)

	# Hold Box Cutter blade pointing FORWARD (-Z) toward the box, naturally angled in right hand!
	_held_cutter_visual = _make_box_cutter_mesh()
	_held_cutter_visual.position = Vector3(0.28, -0.22, -0.44)
	_held_cutter_visual.rotation = Vector3(0.08, 1.48, -0.06)
	_held_cutter_visual.visible = false
	_cam.add_child(_held_cutter_visual)
	add_child(_player)


func _build_ui() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	var dot := ColorRect.new(); dot.name = "CrosshairDot"; dot.color = Color(1, 1, 1, 0.72); dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER); dot.offset_left = -2; dot.offset_top = -2; dot.offset_right = 2; dot.offset_bottom = 2
	cl.add_child(dot)

	_prompt_lbl = Label.new()
	_prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_lbl.offset_left = -240; _prompt_lbl.offset_right = 240
	_prompt_lbl.offset_top = -96; _prompt_lbl.offset_bottom = -60
	_prompt_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_override("font", UIStyle.body_font())
	_prompt_lbl.add_theme_font_size_override("font_size", 18)
	_prompt_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	cl.add_child(_prompt_lbl)

	_fade_rect = ColorRect.new(); _fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT); _fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -360; vbox.offset_right = 360; vbox.offset_top = -120; vbox.offset_bottom = 120
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER; vbox.add_theme_constant_override("separation", 18)
	cl.add_child(vbox)

	_title_lbl = Label.new(); _title_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_title_lbl.modulate.a = 0.0; vbox.add_child(_title_lbl)

	_sub_lbl = Label.new(); _sub_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", UIStyle.body_font())
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	_sub_lbl.modulate.a = 0.0; vbox.add_child(_sub_lbl)

	_btn_row = HBoxContainer.new(); _btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 16); _btn_row.visible = false; vbox.add_child(_btn_row)
	var b_menu := Button.new(); b_menu.text = "MAIN MENU"; b_menu.custom_minimum_size = Vector2(168, 42)
	UIStyle.style_button(b_menu)
	b_menu.pressed.connect(func():
		AudioManager.stop_music()
		AudioManager.stop_ambience()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_btn_row.add_child(b_menu)
	var b_new := Button.new(); b_new.text = "NEW SHIFT"; b_new.custom_minimum_size = Vector2(168, 42)
	UIStyle.style_button(b_new)
	b_new.pressed.connect(func():
		AudioManager.stop_music()
		AudioManager.stop_ambience()
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	_btn_row.add_child(b_new)


func _make_solid(pos: Vector3, size: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; sb.collision_layer = 1
	var col := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size
	col.shape = sh; sb.add_child(col)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	m.mesh = bm; m.material_override = mat; sb.add_child(m)
	add_child(sb)


func _unhandled_input(event: InputEvent) -> void:
	if _done_ui:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_player.rotate_y(-event.relative.x * GameState.mouse_sensitivity)
		_head.rotate_x(-event.relative.y * GameState.mouse_sensitivity)
		_head.rotation.x = clampf(_head.rotation.x, -1.15, 1.15)
	if event.is_action_pressed("interact") and not _box_opened:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		var col := _ray.get_collider() if _ray.is_colliding() else null
		if col == _cutter_inter and not _has_cutter:
			_has_cutter = true
			_table_cutter.visible = false
			_cutter_inter.collision_layer = 0
			_held_cutter_visual.visible = true
			AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -6.0, 1.35)
		elif col == _box_inter:
			if not _has_cutter:
				_prompt_lbl.text = "Need the box cutter."
			else:
				_box_opened = true
				_cut_anim_t = 0.0
				_box_inter.collision_layer = 0
				_critter.visible = true
				AudioManager.play_sfx("res://assets/sfx/box_crack.wav", -4.0, 1.45)


func _physics_process(delta: float) -> void:
	if _done_ui:
		return
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (_player.transform.basis * Vector3(iv.x, 0, iv.y)).normalized()
	_player.velocity.x = lerpf(_player.velocity.x, dir.x * 2.35, delta * 10.0)
	_player.velocity.z = lerpf(_player.velocity.z, dir.z * 2.35, delta * 10.0)
	_player.move_and_slide()

	if not _box_opened:
		var col := _ray.get_collider() if _ray.is_colliding() else null
		if col == _cutter_inter and not _has_cutter:
			_prompt_lbl.text = "[E / LMB] Pick up Box Cutter"
		elif col == _box_inter:
			_prompt_lbl.text = "[E / LMB] Cut open box" if _has_cutter else "Need the box cutter."
		else:
			_prompt_lbl.text = ""
	else:
		_prompt_lbl.text = ""


func _process(delta: float) -> void:
	# Drift soft glowing pink pollen motes released during the moth's flight
	for pi in range(_moth_pollen.size() - 1, -1, -1):
		var pd: Dictionary = _moth_pollen[pi]
		var mn: MeshInstance3D = pd["node"]
		pd["age"] = float(pd["age"]) + delta
		if float(pd["age"]) >= float(pd["life"]) or not is_instance_valid(mn):
			if is_instance_valid(mn):
				mn.queue_free()
			_moth_pollen.remove_at(pi)
		else:
			mn.position += (pd["vel"] as Vector3) * delta
			var ratio := 1.0 - float(pd["age"]) / float(pd["life"])
			mn.scale = Vector3.ONE * maxf(0.05, ratio)

	if not _box_opened:
		return
	_open_t += delta
	_cut_anim_t += delta
	if _cut_flash > 0.0:
		_cut_flash = maxf(0.0, _cut_flash - delta * 4.5)
	if _cut_anim_t < 0.45:
		_held_cutter_visual.position = Vector3(lerpf(0.28, -0.06, _cut_anim_t / 0.45), -0.18, -0.46)
	else:
		_held_cutter_visual.position = _held_cutter_visual.position.lerp(Vector3(0.32, -0.34, -0.40), delta * 6.0)

	# Flaps curl wide open & warm pink-gold light rises
	var open_p := clampf((_open_t - 0.35) / 1.15, 0.0, 1.0)
	var ease_p := 1.0 - pow(1.0 - open_p, 3.0)
	_flap_l.rotation.z = lerpf(0.0, 2.05, ease_p)
	_flap_r.rotation.z = lerpf(0.0, -2.05, ease_p)
	_reveal_light.light_energy = lerpf(0.0, 2.4, ease_p)

	if _open_t > 0.65 and not _chirped:
		_chirped = true
		AudioManager.stop_ambience()
		AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -6.0, 1.72)
		AudioManager.play_music_buffered("res://assets/audio/ending_pet.wav", 0.90, 0.10, 0.60)

	# Gentle natural wingbeats (faster while joyfully flying around!)
	var is_flying := _open_t >= 2.85 and _open_t < 11.2
	_wing_phase += delta * (24.0 if is_flying else 10.5)
	var flap_amp := 0.72 if is_flying else 0.36
	if _moth_wings.size() == 2:
		var ang := sin(_wing_phase) * flap_amp + 0.18
		_moth_wings[0].rotation.z = ang
		_moth_wings[1].rotation.z = -ang

	# Soft blinking across all 3 anomaly eyes!
	_blink_cd -= delta
	if _blink_cd <= 0.0:
		_blink_t = 0.14
		_blink_cd = randf_range(2.0, 3.6)
	var eye_sy := 0.08 if _blink_t > 0.0 else 1.0
	if _blink_t > 0.0:
		_blink_t -= delta
	for e in _moth_eyes:
		e.scale.y = lerpf(e.scale.y, eye_sy, delta * 24.0)

	# Spawn delicate glowing pink pollen trail while emerging & flying!
	if _open_t > 1.2 and _open_t < 14.5:
		_pollen_spawn_cd -= delta
		if _pollen_spawn_cd <= 0.0:
			_pollen_spawn_cd = 0.09 if is_flying else 0.22
			var pm := MeshInstance3D.new()
			var sp := SphereMesh.new(); sp.radius = randf_range(0.008, 0.016); sp.height = sp.radius * 2.0
			pm.mesh = sp; pm.material_override = _pollen_mat
			pm.position = _box_root_node.global_position + _critter.position + Vector3(randf_range(-0.18, 0.18), randf_range(-0.06, 0.08), randf_range(-0.14, 0.14))
			add_child(pm)
			_moth_pollen.append({
				"node": pm,
				"vel": Vector3(randf_range(-0.08, 0.08), randf_range(0.04, 0.18), randf_range(-0.08, 0.08)),
				"age": 0.0,
				"life": randf_range(1.1, 2.0),
			})

	# Anomaly Moth flight path: rise gently -> joyful figure-8 orbit up near lamp -> return & perch facing YOU!
	var prev_pos := _critter.position
	if _open_t < 2.85:
		_critter.position = Vector3(0.0, lerpf(0.22, 0.68, ease_p) + sin(_open_t * 3.2) * 0.018 * ease_p, 0.0)
		_critter.rotation = Vector3(-0.08, PI, sin(_open_t * 2.0) * 0.10)  # Faces player (+Z)
	elif _open_t < 11.2:
		if not _flutter_chirped:
			_flutter_chirped = true
			AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -8.5, 1.92)
		var ft := _open_t - 2.85
		var rise := clampf(ft / 1.8, 0.0, 1.0)
		var settle := clampf((_open_t - 9.6) / 1.6, 0.0, 1.0)
		# Joyful swooping figure-8 looping around the warm pendant lamp & box
		var fx := sin(ft * 1.32) * 0.72 * (1.0 - settle * 0.72)
		var fz := sin(ft * 2.64) * 0.34 * (1.0 - settle * 0.65)
		var fy := lerpf(0.68, 1.06, rise) + sin(ft * 2.1) * 0.16
		var target := Vector3(fx, fy, fz).lerp(Vector3(0.18, 0.48, 0.42), settle * settle)
		_critter.position = target
		var vel := target - prev_pos
		if vel.length() > 0.0005:
			var forward_dir := vel.normalized()
			var yaw := atan2(-forward_dir.x, -forward_dir.z)
			_critter.rotation.y = lerp_angle(_critter.rotation.y, yaw, delta * 9.0)
			_critter.rotation.x = clampf(forward_dir.y * 0.35, -0.25, 0.25)
			_critter.rotation.z = clampf(-forward_dir.x * 0.28, -0.30, 0.30)
	else:
		# Perches peacefully hovering right at front table edge, tilts head & blinks its 3 eyes at you!
		var hover_y := 0.42 + sin(_open_t * 3.0) * 0.025
		_critter.position = _critter.position.lerp(Vector3(0.18, hover_y, 0.40), delta * 4.5)
		_critter.rotation.y = lerp_angle(_critter.rotation.y, PI + sin(_open_t * 1.6) * 0.12, delta * 4.5)
		_critter.rotation.x = lerpf(_critter.rotation.x, -0.10, delta * 4.0)
		_critter.rotation.z = lerpf(_critter.rotation.z, sin(_open_t * 1.7) * 0.14, delta * 4.0)

	# Quiet anomaly ending beat: lamp gently dims to cozy warm twilight after the moth lands!
	if _open_t > 12.6:
		var dim := 1.0 - clampf((_open_t - 12.6) / 2.2, 0.0, 0.62)
		_lamp_spot.light_energy = 6.0 * dim
		_bulb_glow.light_energy = 1.45 * dim
		_fill_light.light_energy = 0.75 * dim
		_reveal_light.light_energy = lerpf(2.4, 1.35, clampf((_open_t - 12.6) / 2.0, 0.0, 1.0))

	# Multi-angle cinematic montage after 2.85s!
	if _open_t >= 2.85:
		if not _cinematic_cam.current:
			_cinematic_cam.make_current()
			_held_cutter_visual.visible = false
			var ch := find_child("CrosshairDot", true, false) as Control
			if ch:
				ch.visible = false
		var cut_idx := 1 if _open_t < 6.7 else (2 if _open_t < 10.9 else 3)
		if cut_idx != _last_cut:
			_last_cut = cut_idx
			_cut_flash = 0.65
		var moth_world := _box_root_node.global_position + _critter.position
		if cut_idx == 1:
			# Shot 1: Low side-table shot watching the Anomaly Moth lift off in joyful spirals!
			var p := clampf((_open_t - 2.85) / 3.85, 0.0, 1.0)
			_cinematic_cam.fov = 50.0
			_cinematic_cam.position = Vector3(lerpf(-1.25, -0.82, p), lerpf(1.38, 1.62, p), lerpf(-0.35, -0.70, p))
			_cinematic_cam.look_at_from_position(_cinematic_cam.position, moth_world, Vector3.UP)
		elif cut_idx == 2:
			# Shot 2: Close-up circling shot showing its glowing pink wing eyespots & 3 blinking eyes!
			var p := clampf((_open_t - 6.7) / 4.2, 0.0, 1.0)
			var ang := lerpf(-0.6, 0.7, p)
			_cinematic_cam.fov = 44.0
			_cinematic_cam.position = moth_world + Vector3(sin(ang) * 0.98, 0.24, cos(ang) * 0.98)
			_cinematic_cam.look_at_from_position(_cinematic_cam.position, moth_world, Vector3.UP)
		else:
			# Shot 3: Intimate front close-up as it hovers back toward you & the lamp dims softly to pink-lit twilight!
			var p := clampf((_open_t - 10.9) / 4.2, 0.0, 1.0)
			_cinematic_cam.fov = 42.0
			_cinematic_cam.position = Vector3(lerpf(0.28, 0.08, p), 1.38, lerpf(-0.08, -0.32, p))
			_cinematic_cam.look_at_from_position(_cinematic_cam.position, moth_world + Vector3(0.0, 0.02, 0.0), Vector3.UP)

	var end_a := clampf((_open_t - 14.8) / 1.35, 0.0, 1.0)
	_fade_rect.color.a = maxf(_cut_flash, end_a)
	if _open_t > 16.15 and not _done_ui:
		_done_ui = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.unlock_achievement("ending_home")
		_title_lbl.text = "NEW PET"
		_sub_lbl.text = "Ending 3 of 3. You brought the box home and cut it open. Three eyes blinked back, and the lights felt warmer."
		_btn_row.visible = true
	if _done_ui:
		_title_lbl.modulate.a = minf(1.0, _title_lbl.modulate.a + delta * 1.4)
		_sub_lbl.modulate.a = minf(1.0, _sub_lbl.modulate.a + delta * 1.1)
