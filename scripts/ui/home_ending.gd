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
var _wing_l: Node3D
var _wing_r: Node3D
var _reveal_light: OmniLight3D

var _has_cutter: bool = false
var _box_opened: bool = false
var _open_t: float = 0.0
var _cut_anim_t: float = 0.0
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

	var bulb_glow := OmniLight3D.new()
	bulb_glow.position = Vector3(0, 2.18, -1.55)
	bulb_glow.light_color = Color(1.0, 0.86, 0.64)
	bulb_glow.light_energy = 1.1
	bulb_glow.omni_range = 4.2
	add_child(bulb_glow)

	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 2.20, -1.55)
	spot.rotation.x = -PI * 0.5
	spot.light_color = Color(1.0, 0.89, 0.72)
	spot.light_energy = 5.6
	spot.spot_range = 8.5
	spot.spot_angle = 46.0
	spot.shadow_enabled = true
	add_child(spot)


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
	add_child(box_root)

	for p in [
		[Vector3(0, 0.02, 0), Vector3(0.54, 0.04, 0.54), dark_in],
		[Vector3(0, 0.24, -0.25), Vector3(0.54, 0.44, 0.04), pink_mat],
		[Vector3(0, 0.24, 0.25), Vector3(0.54, 0.44, 0.04), pink_mat],
		[Vector3(-0.25, 0.24, 0), Vector3(0.04, 0.44, 0.54), pink_mat],
		[Vector3(0.25, 0.24, 0), Vector3(0.04, 0.44, 0.54), pink_mat],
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

	# Warm soft light inside box revealed when opened
	_reveal_light = OmniLight3D.new()
	_reveal_light.position = Vector3(0.0, 0.36, 0.0)
	_reveal_light.light_color = Color(1.0, 0.94, 0.80)
	_reveal_light.light_energy = 0.0
	_reveal_light.omni_range = 3.2
	box_root.add_child(_reveal_light)

	# Cute original tiny pale-eyed fluffy Moth Critter curled inside!
	_critter = Node3D.new()
	_critter.position = Vector3(0.0, 0.16, 0.0)
	_critter.visible = false
	box_root.add_child(_critter)

	var fluff_mat := StandardMaterial3D.new()
	fluff_mat.albedo_color = Color(0.92, 0.89, 0.82)
	fluff_mat.roughness = 0.88

	var body_m := MeshInstance3D.new()
	var bsm := SphereMesh.new(); bsm.radius = 0.115; bsm.height = 0.22
	body_m.mesh = bsm; body_m.scale = Vector3(1.0, 0.95, 1.08); body_m.material_override = fluff_mat
	_critter.add_child(body_m)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.06, 0.05, 0.06); eye_mat.roughness = 0.20
	var glint_mat := StandardMaterial3D.new()
	glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glint_mat.albedo_color = Color(1.0, 1.0, 1.0)
	for ex in [-0.044, 0.044]:
		var e := MeshInstance3D.new()
		var es := SphereMesh.new(); es.radius = 0.024; es.height = 0.048
		e.mesh = es; e.position = Vector3(ex, 0.032, 0.098); e.material_override = eye_mat
		_critter.add_child(e)
		var g := MeshInstance3D.new()
		var gs := SphereMesh.new(); gs.radius = 0.008; gs.height = 0.016
		g.mesh = gs; g.position = Vector3(ex + 0.007, 0.040, 0.118); g.material_override = glint_mat
		_critter.add_child(g)

	# Fuzzy little feathered moth antennae
	var ant_mat := StandardMaterial3D.new()
	ant_mat.albedo_color = Color(0.76, 0.62, 0.48); ant_mat.roughness = 0.9
	for ax in [-1.0, 1.0]:
		var ant := MeshInstance3D.new()
		var am := CapsuleMesh.new(); am.radius = 0.014; am.height = 0.11
		ant.mesh = am; ant.position = Vector3(ax * 0.055, 0.12, 0.04)
		ant.rotation = Vector3(0.2, 0.0, -ax * 0.48); ant.material_override = ant_mat
		_critter.add_child(ant)

	# Soft cream folded wings that flutter happily when freed
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.84, 0.78, 0.68); wing_mat.roughness = 0.85
	_wing_l = Node3D.new(); _wing_l.position = Vector3(-0.08, 0.02, -0.02)
	var wl := MeshInstance3D.new(); var wlm := SphereMesh.new(); wlm.radius = 0.12; wlm.height = 0.06
	wl.mesh = wlm; wl.position = Vector3(-0.08, 0.0, -0.03); wl.scale = Vector3(1.2, 0.5, 0.85); wl.material_override = wing_mat
	_wing_l.add_child(wl); _critter.add_child(_wing_l)

	_wing_r = Node3D.new(); _wing_r.position = Vector3(0.08, 0.02, -0.02)
	var wr := MeshInstance3D.new(); var wrm := SphereMesh.new(); wrm.radius = 0.12; wrm.height = 0.06
	wr.mesh = wrm; wr.position = Vector3(0.08, 0.0, -0.03); wr.scale = Vector3(1.2, 0.5, 0.85); wr.material_override = wing_mat
	_wing_r.add_child(wr); _critter.add_child(_wing_r)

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
	_ray = RayCast3D.new(); _ray.target_position = Vector3(0, 0, -3.0); _ray.collision_mask = 8; _ray.hit_from_inside = true
	_cam.add_child(_ray)

	_held_cutter_visual = _make_box_cutter_mesh()
	_held_cutter_visual.position = Vector3(0.28, -0.22, -0.44)
	_held_cutter_visual.rotation = Vector3(0.15, -1.15, 0.05)
	_held_cutter_visual.visible = false
	_cam.add_child(_held_cutter_visual)
	add_child(_player)


func _build_ui() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	var dot := ColorRect.new(); dot.color = Color(1, 1, 1, 0.72); dot.size = Vector2(4, 4)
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
	if not _box_opened:
		return
	_open_t += delta
	_cut_anim_t += delta
	if _cut_anim_t < 0.45:
		_held_cutter_visual.position = Vector3(lerpf(0.28, -0.05, _cut_anim_t / 0.45), -0.18, -0.46)
	else:
		_held_cutter_visual.position = _held_cutter_visual.position.lerp(Vector3(0.32, -0.34, -0.40), delta * 6.0)

	# Flaps curl open smoothly, warm light rises, cute Moth Critter hops up blinking!
	var open_p := clampf((_open_t - 0.35) / 1.15, 0.0, 1.0)
	var ease_p := 1.0 - pow(1.0 - open_p, 3.0)
	_flap_l.rotation.z = lerpf(0.0, 2.05, ease_p)
	_flap_r.rotation.z = lerpf(0.0, -2.05, ease_p)
	_reveal_light.light_energy = lerpf(0.0, 2.2, ease_p)
	_critter.position.y = lerpf(0.16, 0.50, ease_p) + sin(_open_t * 3.2) * 0.018 * ease_p
	_wing_l.rotation.z = sin(_open_t * 6.5) * 0.28 * ease_p
	_wing_r.rotation.z = -sin(_open_t * 6.5) * 0.28 * ease_p
	if _open_t > 0.65 and not _chirped:
		_chirped = true
		AudioManager.stop_ambience()
		AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -6.0, 1.48)
		AudioManager.play_music_buffered("res://assets/audio/ending_pet.wav", 0.90, 0.10, 0.60)

	if _open_t > 4.6:
		_fade_rect.color.a = clampf((_open_t - 4.6) / 1.2, 0.0, 1.0)
	if _open_t > 5.8 and not _done_ui:
		_done_ui = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.unlock_achievement("ending_home")
		_title_lbl.text = "NEW PET"
		_sub_lbl.text = "Ending 3 of 3. You brought the box home and cut it open. It wasn't a monster at all."
		_btn_row.visible = true
	if _done_ui:
		_title_lbl.modulate.a = minf(1.0, _title_lbl.modulate.a + delta * 1.4)
		_sub_lbl.modulate.a = minf(1.0, _sub_lbl.modulate.a + delta * 1.1)
