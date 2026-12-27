extends Control
## Atmospheric Live-3D Main Menu for Boxed Panic 3D.
## Hero background: a lonely unlabeled cardboard box on the Tiles012 PBR floor,
## lit by a flickering overhead spotlight with drifting dust mote particles.
## Top-left: Cash. Top-right: Last/Current Night. Includes accessible Locker Shop & Settings.

var _spot: SpotLight3D
var _spot_timer: float = 0.0
var _camera: Camera3D
var _cam_t: float = 0.0
var _cash_lbl: Label
var _level_lbl: Label
var _shop_panel: PanelContainer
var _shop_grid: GridContainer
var _shop_cash_lbl: Label
var _settings: SettingsPanel

const ACCENT := Color(0.88, 0.70, 0.24)
const PANEL_BG := Color(0.055, 0.06, 0.07, 0.88)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_ambience()
	AudioManager.play_music(AudioManager.MENU_MUSIC, 2.0)

	_build_3d_backdrop()
	_build_ui()


func _build_3d_backdrop() -> void:
	var vp_cont := SubViewportContainer.new()
	vp_cont.stretch = true
	vp_cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_cont)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_cont.add_child(vp)

	var root := Node3D.new()
	vp.add_child(root)

	# Dark atmospheric world with faint misty depth
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.013, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.06, 0.065, 0.075)
	env.ambient_light_energy = 0.20
	env.fog_enabled = true
	env.fog_light_color = Color(0.018, 0.020, 0.024)
	env.fog_density = 0.055
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root.add_child(we)

	# Tiles012 PBR Floor (exact same texture the user chose for the main factory!)
	var floor_mesh := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(28.0, 28.0)
	floor_mesh.mesh = fp
	var fmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles012_color.png"):
		fmat.albedo_texture = load("res://assets/textures/tiles012_color.png")
		fmat.albedo_color = Color(0.74, 0.76, 0.78)
		if ResourceLoader.exists("res://assets/textures/tiles012_normal.png"):
			fmat.normal_enabled = true
			fmat.normal_texture = load("res://assets/textures/tiles012_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles012_rough.png"):
			fmat.roughness_texture = load("res://assets/textures/tiles012_rough.png")
			fmat.roughness = 1.0
		fmat.uv1_triplanar = true
		fmat.uv1_world_triplanar = true
		fmat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	else:
		fmat.albedo_color = Color(0.24, 0.25, 0.26)
		fmat.roughness = 0.90
	floor_mesh.material_override = fmat
	root.add_child(floor_mesh)

	# Lonely unlabeled cardboard box slightly right-of-center so UI frames it cleanly!
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.92, 0.76, 0.92)
	box.mesh = bm
	box.position = Vector3(1.15, 0.38, 0.0)
	box.rotation.y = 0.42
	var bmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/crate_cardboard.png"):
		bmat.albedo_texture = load("res://assets/textures/crate_cardboard.png")
	else:
		bmat.albedo_color = Color(0.46, 0.36, 0.25)
	bmat.roughness = 0.92
	box.material_override = bmat
	root.add_child(box)

	# Flickering overhead spotlight focused tightly onto the box
	_spot = SpotLight3D.new()
	_spot.position = Vector3(1.15, 5.2, 0.45)
	_spot.look_at_from_position(Vector3(1.15, 5.2, 0.45), Vector3(1.15, 0.35, 0.0), Vector3.FORWARD)
	_spot.light_color = Color(1.0, 0.92, 0.76)
	_spot.light_energy = 7.5
	_spot.spot_range = 12.0
	_spot.spot_angle = 26.0
	_spot.spot_angle_attenuation = 1.65
	_spot.shadow_enabled = true
	root.add_child(_spot)

	# Drifting dust mote particles inside the spotlight cone!
	var dust := CPUParticles3D.new()
	dust.position = Vector3(1.15, 2.2, 0.0)
	dust.amount = 65
	dust.lifetime = 5.5
	dust.preprocess = 3.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(2.1, 2.1, 2.1)
	dust.gravity = Vector3(0.0, -0.04, 0.0)
	dust.initial_velocity_min = 0.04
	dust.initial_velocity_max = 0.14
	dust.direction = Vector3(0.25, -0.35, 0.15)
	dust.spread = 180.0
	var pm := SphereMesh.new()
	pm.radius = 0.014
	pm.height = 0.028
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.94, 0.80, 0.55)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = pmat
	dust.mesh = pm
	root.add_child(dust)

	# Subtle slow-breathing cinematic camera
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.position = Vector3(-0.65, 1.92, 4.15)
	_camera.look_at_from_position(_camera.position, Vector3(0.35, 0.46, 0.0), Vector3.UP)
	root.add_child(_camera)


func _build_ui() -> void:
	# Subtle edge vignette frame
	var top_bar := ColorRect.new()
	top_bar.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.55)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 3
	add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.40)
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -3
	add_child(bot_bar)

	# Top-left corner: Cash badge
	var cash_box := _make_corner_pill()
	cash_box.position = Vector2(28, 24)
	_cash_lbl = Label.new()
	_cash_lbl.add_theme_font_size_override("font_size", 18)
	_cash_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.40))
	cash_box.add_child(_cash_lbl)
	add_child(cash_box)

	# Top-right corner: Last/Saved level badge
	var lvl_box := _make_corner_pill()
	lvl_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lvl_box.offset_left = -220
	lvl_box.offset_right = -28
	lvl_box.offset_top = 24
	lvl_box.offset_bottom = 68
	_level_lbl = Label.new()
	_level_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.add_theme_font_size_override("font_size", 16)
	_level_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.86))
	lvl_box.add_child(_level_lbl)
	add_child(lvl_box)

	# Left-aligned sleek title + buttons (keeps the right-side spotlighted 3D box clear!)
	var left := VBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left.offset_left = 72
	left.offset_right = 432
	left.offset_top = -210
	left.offset_bottom = 220
	left.add_theme_constant_override("separation", 12)
	add_child(left)

	var sub := Label.new()
	sub.text = "SUB-LEVEL 04  //  NIGHT SHIFT"
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.92))
	left.add_child(sub)

	var title := Label.new()
	title.text = "BOXED PANIC"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("outline_size", 4)
	left.add_child(title)

	var tag := Label.new()
	tag.text = "3D"
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", Color(0.72, 0.74, 0.70))
	left.add_child(tag)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	left.add_child(sp)

	if GameState.has_save:
		var btn_cont := _make_styled_button("CONTINUE  —  NIGHT %d" % GameState.current_night, Color(0.16, 0.30, 0.20, 0.92), Color(0.45, 0.86, 0.54))
		btn_cont.pressed.connect(func():
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		left.add_child(btn_cont)

	var btn_new := _make_styled_button("NEW CONTRACT", Color(0.10, 0.11, 0.13, 0.90), ACCENT)
	btn_new.pressed.connect(func():
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	left.add_child(btn_new)

	var btn_shop := _make_styled_button("LOCKER SHOP", Color(0.12, 0.11, 0.10, 0.90), ACCENT)
	btn_shop.pressed.connect(func():
		_rebuild_shop()
		_shop_panel.visible = true
	)
	left.add_child(btn_shop)

	var btn_settings := _make_styled_button("SETTINGS", Color(0.10, 0.11, 0.13, 0.90), Color(0.62, 0.66, 0.70))
	btn_settings.pressed.connect(func():
		_settings.visible = true
	)
	left.add_child(btn_settings)

	var btn_quit := _make_styled_button("QUIT", Color(0.18, 0.08, 0.08, 0.90), Color(0.84, 0.34, 0.32))
	btn_quit.pressed.connect(func(): get_tree().quit())
	left.add_child(btn_quit)

	_build_shop_panel()

	_settings = SettingsPanel.new()
	_settings.visible = false
	add_child(_settings)

	_refresh_corners()


func _make_corner_pill() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.62)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.set_corner_radius_all(3)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _make_styled_button(txt: String, bg: Color, accent: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(320, 44)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))

	var norm := StyleBoxFlat.new()
	norm.bg_color = bg
	norm.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	norm.border_width_left = 4
	norm.border_width_top = 1
	norm.border_width_right = 1
	norm.border_width_bottom = 1
	norm.content_margin_left = 18
	norm.set_corner_radius_all(2)
	b.add_theme_stylebox_override("normal", norm)

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = bg.lightened(0.16)
	hov.border_color = accent
	hov.border_width_left = 6
	b.add_theme_stylebox_override("hover", hov)

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = bg.darkened(0.18)
	prs.border_color = accent.lightened(0.25)
	b.add_theme_stylebox_override("pressed", prs)
	return b


func _build_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.offset_left = -380
	_shop_panel.offset_right = 380
	_shop_panel.offset_top = -230
	_shop_panel.offset_bottom = 230
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.06, 0.07, 0.96)
	sb.border_color = ACCENT
	sb.set_border_width_all(2)
	sb.set_content_margin_all(26)
	sb.set_corner_radius_all(4)
	_shop_panel.add_theme_stylebox_override("panel", sb)
	_shop_panel.visible = false
	add_child(_shop_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_shop_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "LOCKER SHOP"
	hdr.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", ACCENT)
	vb.add_child(hdr)

	_shop_cash_lbl = Label.new()
	_shop_cash_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_shop_cash_lbl.add_theme_font_size_override("font_size", 17)
	_shop_cash_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.44))
	vb.add_child(_shop_cash_lbl)

	_shop_grid = GridContainer.new()
	_shop_grid.columns = 3
	_shop_grid.add_theme_constant_override("h_separation", 12)
	_shop_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(_shop_grid)

	var close_btn := _make_styled_button("CLOSE", Color(0.14, 0.14, 0.16), ACCENT)
	close_btn.alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	close_btn.custom_minimum_size = Vector2(200, 38)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): _shop_panel.visible = false)
	vb.add_child(close_btn)


func _rebuild_shop() -> void:
	_shop_cash_lbl.text = "BANKED CASH: $%d" % GameState.money
	for c in _shop_grid.get_children():
		c.queue_free()

	for item in GameState.SHOP_ITEMS:
		var id: String = item["id"]
		var lvl: int = int(GameState.upgrades.get(id, 0))
		var max_lvl: int = int(item["max_level"])
		var cost: int = GameState.get_upgrade_cost(id)

		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(220, 118)
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.09, 0.10, 0.11)
		psb.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.42)
		psb.set_border_width_all(1)
		psb.set_content_margin_all(10)
		psb.set_corner_radius_all(3)
		pc.add_theme_stylebox_override("panel", psb)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 6)
		pc.add_child(ivb)

		var nm := Label.new()
		nm.text = "%s (%d/%d)" % [item["name"], lvl, max_lvl]
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
		ivb.add_child(nm)

		var ds := Label.new()
		ds.text = item["desc"]
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", Color(0.72, 0.74, 0.72))
		ivb.add_child(ds)

		var btn := Button.new()
		if cost < 0:
			btn.text = "OWNED"
			btn.disabled = true
		else:
			btn.text = "BUY  $%d" % cost
			btn.disabled = GameState.money < cost
			var id_copy: String = id
			btn.pressed.connect(func():
				if GameState.try_buy_upgrade(id_copy):
					AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0)
					_refresh_corners()
					_rebuild_shop()
			)
		ivb.add_child(btn)
		_shop_grid.add_child(pc)


func _refresh_corners() -> void:
	_cash_lbl.text = "CASH  $%d" % GameState.money
	if GameState.has_save:
		_level_lbl.text = "NIGHT  %d / %d" % [GameState.current_night, GameState.MAX_NIGHT]
	else:
		_level_lbl.text = "NIGHT  1 / %d" % GameState.MAX_NIGHT


func _process(delta: float) -> void:
	_cam_t += delta
	# Gentle breathing sway on the camera
	_camera.position.x = -0.65 + sin(_cam_t * 0.35) * 0.14
	_camera.position.y = 1.92 + sin(_cam_t * 0.25) * 0.05
	_camera.look_at_from_position(_camera.position, Vector3(0.35, 0.46, 0.0), Vector3.UP)

	# Eerie occasional overhead spotlight flicker
	_spot_timer -= delta
	if _spot_timer <= 0.0:
		if randf() < 0.22:
			_spot.light_energy = randf_range(0.6, 2.2)
			_spot_timer = randf_range(0.05, 0.14)
		else:
			_spot.light_energy = randf_range(6.8, 7.8)
			_spot_timer = randf_range(0.18, 0.95)
