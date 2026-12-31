extends Node3D
## Night 7 Ending Cinematic — Ending 1 (SORT) & Ending 2 (BURN).
## Ending 1 ("SORTED") uses the factory checkered floor (tiles012) + real scrolling Pink Belt conveyor.
## Ending 2 ("ASHES") uses the dark Tiles 143 floor with charred embers & rising ash.

var _choice: String = "sort"
var _camera: Camera3D
var _box_root: Node3D
var _belt_mat: StandardMaterial3D
var _ember_light: OmniLight3D
var _ash_particles: Array[MeshInstance3D] = []
var _fade_rect: ColorRect
var _title_lbl: Label
var _sub_lbl: Label
var _btn_row: HBoxContainer
var _t: float = 0.0
var _done_ui: bool = false
var _last_cut: int = 0
var _cut_flash: float = 0.0
var _tunnel_depth: float = 0.0
var _ash_drift: Array[float] = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	_choice = "burn" if GameState.ending_choice == "burn" else "sort"
	var track := "res://assets/audio/ending_burn.wav" if _choice == "burn" else "res://assets/audio/ending_sort.wav"
	AudioManager.play_music_buffered(track, 0.92, 0.20, 0.65)
	_build_env()
	_build_stage()
	_build_ui()


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.014, 0.014, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.14, 0.15) if _choice == "sort" else Color(0.11, 0.10, 0.12)
	env.ambient_light_energy = 0.42 if _choice == "sort" else 0.32
	env.fog_enabled = true
	env.fog_light_color = Color(0.016, 0.016, 0.020)
	env.fog_density = 0.045
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	# Ending 1 matches the factory checkered floor (tiles012); Ending 2 uses Tiles 143!
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(22.0, 22.0)
	fl.mesh = pm
	var fmat := StandardMaterial3D.new()
	if _choice == "sort" and ResourceLoader.exists("res://assets/textures/tiles012_color.png"):
		fmat.albedo_texture = load("res://assets/textures/tiles012_color.png")
		fmat.albedo_color = Color(0.76, 0.78, 0.80)
		if ResourceLoader.exists("res://assets/textures/tiles012_normal.png"):
			fmat.normal_enabled = true
			fmat.normal_texture = load("res://assets/textures/tiles012_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles012_rough.png"):
			fmat.roughness_texture = load("res://assets/textures/tiles012_rough.png")
			fmat.roughness = 1.0
		if ResourceLoader.exists("res://assets/textures/tiles012_ao.png"):
			fmat.ao_enabled = true
			fmat.ao_texture = load("res://assets/textures/tiles012_ao.png")
		fmat.uv1_triplanar = true
		fmat.uv1_world_triplanar = true
		fmat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	elif ResourceLoader.exists("res://assets/textures/tiles143_color.png"):
		fmat.albedo_texture = load("res://assets/textures/tiles143_color.png")
		fmat.albedo_color = Color(0.72, 0.72, 0.75)
		if ResourceLoader.exists("res://assets/textures/tiles143_normal.png"):
			fmat.normal_enabled = true
			fmat.normal_texture = load("res://assets/textures/tiles143_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles143_rough.png"):
			fmat.roughness_texture = load("res://assets/textures/tiles143_rough.png")
		fmat.uv1_triplanar = true
		fmat.uv1_world_triplanar = true
		fmat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	else:
		fmat.albedo_color = Color(0.18, 0.18, 0.20)
	fl.material_override = fmat
	add_child(fl)

	var spot := SpotLight3D.new()
	if _choice == "sort":
		spot.position = Vector3(0.6, 4.4, 1.8)
		spot.look_at_from_position(spot.position, Vector3(0.0, 0.75, -1.2), Vector3.UP)
		spot.light_color = Color(0.92, 0.94, 0.86)
		spot.light_energy = 7.4
	else:
		spot.position = Vector3(0.0, 4.6, 1.4)
		spot.look_at_from_position(spot.position, Vector3(0.0, 0.25, 0.0), Vector3.UP)
		spot.light_color = Color(1.0, 0.62, 0.34)
		spot.light_energy = 7.2
	spot.spot_range = 16.0
	spot.spot_angle = 40.0
	spot.shadow_enabled = true
	add_child(spot)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	if _choice == "sort":
		_camera.position = Vector3(1.85, 1.72, 2.85)
		_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.95, -1.35), Vector3.UP)
	else:
		_camera.position = Vector3(0.0, 1.45, 3.2)
		_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.34, 0.0), Vector3.UP)
	add_child(_camera)


func _build_stage() -> void:
	_box_root = Node3D.new()
	add_child(_box_root)

	if _choice == "sort":
		var metal_mat := StandardMaterial3D.new()
		metal_mat.albedo_color = Color(0.11, 0.115, 0.125)
		metal_mat.metallic = 0.65
		metal_mat.roughness = 0.58

		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = NightConfigs.BOX_COLORS["pink"].darkened(0.18)
		stripe_mat.roughness = 0.62

		var black_mat := StandardMaterial3D.new()
		black_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black_mat.albedo_color = Color(0.006, 0.006, 0.008)

		var belt_len := 7.2
		var belt_w := 1.24
		var top_y := 0.86

		# Scrolling rubber conveyor deck
		var surf := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(belt_w, 0.10, belt_len)
		surf.mesh = sm; surf.position = Vector3(0.0, top_y, -1.35)
		_belt_mat = StandardMaterial3D.new()
		if ResourceLoader.exists("res://assets/textures/belt_rubber.png"):
			_belt_mat.albedo_texture = load("res://assets/textures/belt_rubber.png")
			_belt_mat.uv1_scale = Vector3(1.0, 5.5, 1.0)
		else:
			_belt_mat.albedo_color = Color(0.14, 0.15, 0.16)
		_belt_mat.roughness = 0.88
		surf.material_override = _belt_mat
		add_child(surf)

		# Steel side rails + muted pink ID stripes
		for sx in [-belt_w * 0.54, belt_w * 0.54]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new(); rm.size = Vector3(0.10, 0.18, belt_len)
			rail.mesh = rm; rail.position = Vector3(sx, top_y + 0.04, -1.35); rail.material_override = metal_mat
			add_child(rail)
			var stripe := MeshInstance3D.new()
			var stm := BoxMesh.new(); stm.size = Vector3(0.12, 0.055, belt_len - 0.2)
			stripe.mesh = stm; stripe.position = Vector3(sx, top_y + 0.05, -1.35); stripe.material_override = stripe_mat
			add_child(stripe)

		# Support legs grounded cleanly on the checkered floor
		for lz in [1.85, -0.25, -2.35]:
			for lx in [-belt_w * 0.48, belt_w * 0.48]:
				var leg := MeshInstance3D.new()
				var lm := BoxMesh.new(); lm.size = Vector3(0.11, top_y, 0.11)
				leg.mesh = lm; leg.position = Vector3(lx, top_y * 0.5, lz); leg.material_override = metal_mat
				add_child(leg)

		# Deeper pitch-black intake tunnel swallowing the box completely inside darkness!
		var tunnel_back := MeshInstance3D.new()
		var tbm := BoxMesh.new(); tbm.size = Vector3(1.88, 2.05, 0.25)
		tunnel_back.mesh = tbm; tunnel_back.position = Vector3(0.0, 1.02, -5.65); tunnel_back.material_override = black_mat
		add_child(tunnel_back)
		for tx in [-0.82, 0.82]:
			var tw := MeshInstance3D.new()
			var twm := BoxMesh.new(); twm.size = Vector3(0.24, 2.05, 2.25)
			tw.mesh = twm; tw.position = Vector3(tx, 1.02, -4.65); tw.material_override = metal_mat
			add_child(tw)
		var tt := MeshInstance3D.new()
		var ttm := BoxMesh.new(); ttm.size = Vector3(1.88, 0.28, 2.25)
		tt.mesh = ttm; tt.position = Vector3(0.0, 1.92, -4.65); tt.material_override = metal_mat
		add_child(tt)
		var mouth := MeshInstance3D.new()
		var mm := BoxMesh.new(); mm.size = Vector3(1.40, 1.12, 0.14)
		mouth.mesh = mm; mouth.position = Vector3(0.0, 1.32, -4.25); mouth.material_override = black_mat
		add_child(mouth)

		# Sealed calm ANM-04 Pink Box riding on top of the belt!
		var bm := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = Vector3(0.56, 0.52, 0.56)
		bm.mesh = b; bm.position = Vector3(0.0, top_y + 0.05 + 0.26, 0.0)
		var mat := StandardMaterial3D.new()
		if ResourceLoader.exists("res://assets/textures/label_pink.png"):
			mat.albedo_texture = load("res://assets/textures/label_pink.png")
		else:
			mat.albedo_color = Color(0.82, 0.28, 0.60)
		mat.roughness = 0.78
		bm.material_override = mat
		_box_root.add_child(bm)
		_box_root.position.z = 1.45
	else:
		# Charred scorched shell with glowing orange embers & slow rising ash
		var bm := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = Vector3(0.64, 0.44, 0.64)
		bm.mesh = b; bm.position = Vector3(0.0, 0.22, 0.0); bm.rotation = Vector3(0.05, 0.35, -0.04)
		var char_mat := StandardMaterial3D.new()
		char_mat.albedo_color = Color(0.06, 0.05, 0.05)
		char_mat.roughness = 0.96
		bm.material_override = char_mat
		_box_root.add_child(bm)

		_ember_light = OmniLight3D.new()
		_ember_light.position = Vector3(0.0, 0.42, 0.22)
		_ember_light.light_color = Color(1.0, 0.36, 0.08)
		_ember_light.light_energy = 2.6
		_ember_light.omni_range = 4.5
		add_child(_ember_light)

		var ash_mat := StandardMaterial3D.new()
		ash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ash_mat.albedo_color = Color(1.0, 0.52, 0.16)
		for i in range(18):
			var am := MeshInstance3D.new()
			var qm := BoxMesh.new(); qm.size = Vector3(0.025, 0.025, 0.025)
			am.mesh = qm
			am.position = Vector3(randf_range(-0.55, 0.55), randf_range(0.15, 1.8), randf_range(-0.4, 0.4))
			am.material_override = ash_mat
			add_child(am)
			_ash_particles.append(am)


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -360; vbox.offset_right = 360
	vbox.offset_top = -120; vbox.offset_bottom = 120
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	cl.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_title_lbl.modulate.a = 0.0
	vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", UIStyle.body_font())
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	_sub_lbl.modulate.a = 0.0
	vbox.add_child(_sub_lbl)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 16)
	_btn_row.visible = false
	vbox.add_child(_btn_row)

	var b_menu := Button.new()
	b_menu.text = "MAIN MENU"
	b_menu.custom_minimum_size = Vector2(168, 42)
	UIStyle.style_button(b_menu)
	b_menu.pressed.connect(func():
		AudioManager.stop_music()
		AudioManager.stop_ambience()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_btn_row.add_child(b_menu)

	var b_new := Button.new()
	b_new.text = "NEW SHIFT"
	b_new.custom_minimum_size = Vector2(168, 42)
	UIStyle.style_button(b_new)
	b_new.pressed.connect(func():
		AudioManager.stop_music()
		AudioManager.stop_ambience()
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	_btn_row.add_child(b_new)


func _process(delta: float) -> void:
	_t += delta
	if _cut_flash > 0.0:
		_cut_flash = maxf(0.0, _cut_flash - delta * 4.5)

	var end_fade_start := 9.8 if _choice == "sort" else 9.4
	if _choice == "sort":
		# Scroll conveyor belt continuously toward the pitch-black intake tunnel!
		if _belt_mat:
			_belt_mat.uv1_offset.y -= delta * 0.92
		var travel := clampf((_t - 0.30) / 6.1, 0.0, 1.0)
		var bz := lerpf(1.55, -5.25, travel)
		_box_root.position.z = bz
		# Fade box into complete darkness as it crosses the black tunnel mouth (z = -4.2) and vanishes!
		_box_root.visible = bz > -4.62
		var dark_p := clampf((-bz - 3.35) / 1.15, 0.0, 1.0)
		_box_root.scale = Vector3.ONE * lerpf(1.0, 0.88, dark_p)
		for ch in _box_root.get_children():
			if ch is MeshInstance3D and ch.material_override is StandardMaterial3D:
				(ch.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1).lerp(Color(0.02, 0.02, 0.03), dark_p)

		# 3-shot cinematic montage!
		var cut_idx := 0 if _t < 3.4 else (1 if _t < 6.9 else 2)
		if cut_idx != _last_cut:
			_last_cut = cut_idx
			_cut_flash = 0.72
		if cut_idx == 0:
			# Shot 1: Side 3/4 tracking shot following the box down the Pink Belt
			var p := clampf(_t / 3.4, 0.0, 1.0)
			_camera.fov = 50.0
			_camera.position = Vector3(lerpf(1.95, 1.55, p), 1.66, lerpf(2.85, 0.55, p))
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 1.06, bz - 0.35), Vector3.UP)
		elif cut_idx == 1:
			# Shot 2: Low belt-level shot watching the box enter total darkness and disappear!
			var p := clampf((_t - 3.4) / 3.5, 0.0, 1.0)
			_camera.fov = 44.0
			_camera.position = Vector3(lerpf(-0.92, -0.42, p), 1.18, lerpf(-1.05, -2.15, p))
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 1.16, -4.35), Vector3.UP)
		else:
			# Shot 3: High empty pull-back as the Pink Belt keeps humming into nothing
			var p := clampf((_t - 6.9) / 3.2, 0.0, 1.0)
			_camera.fov = 52.0
			_camera.position = Vector3(0.0, lerpf(2.35, 3.10, p), lerpf(1.2, 3.2, p))
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.92, -3.55), Vector3.UP)
	else:
		# Ending 2 ("ASHES"): 3-shot dying ember montage!
		var ember_fade := 1.0 - clampf((_t - 6.2) / 3.6, 0.0, 0.78)
		if _ember_light:
			_ember_light.light_energy = (2.2 + sin(_t * 7.5) * 0.55 + sin(_t * 15.2) * 0.25) * ember_fade
		for i in range(_ash_particles.size()):
			var am := _ash_particles[i]
			am.position.y += delta * (0.30 + float(i % 4) * 0.11)
			am.position.x += sin(_t * 1.8 + float(i)) * delta * 0.12
			if am.position.y > 2.4:
				am.position.y = 0.20

		var cut_idx := 0 if _t < 3.2 else (1 if _t < 6.4 else 2)
		if cut_idx != _last_cut:
			_last_cut = cut_idx
			_cut_flash = 0.70
		if cut_idx == 0:
			# Shot 1: Low tight push-in on charred shell & bright embers
			var p := clampf(_t / 3.2, 0.0, 1.0)
			_camera.fov = 48.0
			_camera.position = Vector3(0.0, 0.76, lerpf(2.25, 1.48, p))
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.26, 0.0), Vector3.UP)
		elif cut_idx == 1:
			# Shot 2: Slow side orbit across scorched corners & rising sparks
			var p := clampf((_t - 3.2) / 3.2, 0.0, 1.0)
			var ang := lerpf(0.55, 1.85, p)
			_camera.fov = 46.0
			_camera.position = Vector3(cos(ang) * 1.68, 0.62, sin(ang) * 1.68)
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.28, 0.0), Vector3.UP)
		else:
			# Shot 3: High overhead pull-back as embers cool into darkness
			var p := clampf((_t - 6.4) / 3.2, 0.0, 1.0)
			_camera.fov = 52.0
			_camera.position = Vector3(0.0, lerpf(1.65, 2.85, p), lerpf(1.95, 3.35, p))
			_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.20, 0.0), Vector3.UP)

	var end_a := clampf((_t - end_fade_start) / 1.15, 0.0, 1.0)
	_fade_rect.color.a = maxf(_cut_flash, end_a)
	if _t > end_fade_start + 1.15 and not _done_ui:
		_done_ui = true
		if _choice == "sort":
			GameState.unlock_achievement("ending_sort")
			_title_lbl.text = "SORTED"
			_sub_lbl.text = "Ending 1 of 3. You shipped the ANM-04 box down the Pink Belt. Another facility's problem now."
		else:
			GameState.unlock_achievement("ending_burn")
			_title_lbl.text = "ASHES"
			_sub_lbl.text = "Ending 2 of 3. You burned the box before clocking out. Whatever was inside didn't leave the furnace."
		_btn_row.visible = true
	if _done_ui:
		_title_lbl.modulate.a = minf(1.0, _title_lbl.modulate.a + delta * 1.4)
		_sub_lbl.modulate.a = minf(1.0, _sub_lbl.modulate.a + delta * 1.1)
