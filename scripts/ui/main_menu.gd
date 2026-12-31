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
var _trophy_lbl: Label
var _punch_title_lbl: Label
var _punch_dots: Array[Panel] = []
var _menu_buttons: Array[Dictionary] = []
var _flicker_timer: float = 7.5
var _flicker_restore_timer: float = 0.0
var _flicker_target: Dictionary = {}
var _shop_backdrop: ColorRect
var _shop_panel: PanelContainer
var _shop_grid: GridContainer
var _shop_tabs_slot: HBoxContainer
var _shop_pad_slot: VBoxContainer
var _shop_tab: String = "utility"
var _shop_cash_lbl: Label
var _modes_backdrop: ColorRect
var _modes_panel: PanelContainer
var _confirm_backdrop: ColorRect
var _confirm_panel: PanelContainer
var _settings: SettingsPanel

const ACCENT := UIStyle.ACCENT_BONE


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_ambience()
	AudioManager.set_pause_duck(false)
	AudioManager.play_music_buffered(AudioManager.MENU_MUSIC, 2.0, 0.1, 0.25)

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

	# Lonely cardboard box stamped with the S.O.R.T. logo on its visible front-left face!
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

	if ResourceLoader.exists("res://assets/textures/sort_logo.png"):
		var logo_tex: Texture2D = load("res://assets/textures/sort_logo.png")
		var lmat := StandardMaterial3D.new()
		lmat.albedo_texture = logo_tex
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lmat.roughness = 0.86
		lmat.albedo_color = Color(0.92, 0.90, 0.86)  # Slightly matte so it feels printed on cardboard

		# Main logo printed on the front-left (-X) face pointing toward the camera & light
		var decal_l := MeshInstance3D.new()
		var qm_l := QuadMesh.new()
		qm_l.size = Vector2(0.48, 0.48)
		decal_l.mesh = qm_l
		decal_l.position = Vector3(-0.465, 0.02, 0.0)
		decal_l.rotation.y = -PI * 0.5
		decal_l.material_override = lmat
		box.add_child(decal_l)

		# Secondary smaller logo on the front-right (+Z) face
		var decal_f := MeshInstance3D.new()
		var qm_f := QuadMesh.new()
		qm_f.size = Vector2(0.42, 0.42)
		decal_f.mesh = qm_f
		decal_f.position = Vector3(0.0, 0.02, 0.465)
		decal_f.material_override = lmat
		box.add_child(decal_f)

	# Flickering overhead-front spotlight focused onto the box (angled slightly forward so box sides & logo are lit!)
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.35, 4.95, 2.05)
	_spot.look_at_from_position(_spot.position, Vector3(1.15, 0.35, 0.0), Vector3.UP)
	_spot.light_color = Color(1.0, 0.92, 0.78)
	_spot.light_energy = 8.2
	_spot.spot_range = 12.5
	_spot.spot_angle = 29.0
	_spot.spot_angle_attenuation = 1.45
	_spot.shadow_enabled = true
	root.add_child(_spot)

	# Subtle low front fill light so the cardboard sides & printed S.O.R.T. logo never crush to pure black
	var box_fill := OmniLight3D.new()
	box_fill.position = Vector3(-0.25, 1.15, 2.35)
	box_fill.light_color = Color(0.96, 0.90, 0.80)
	box_fill.light_energy = 1.35
	box_fill.omni_range = 6.2
	box_fill.shadow_enabled = false
	root.add_child(box_fill)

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
	# Top-left: standalone Balance pill
	var cash_box := PanelContainer.new()
	cash_box.position = Vector2(30, 26)
	var csb := UIStyle.panel_style(0.80, 10, 0.18)
	csb.content_margin_left = 16
	csb.content_margin_right = 16
	csb.content_margin_top = 8
	csb.content_margin_bottom = 8
	csb.set_corner_radius_all(0)
	cash_box.add_theme_stylebox_override("panel", csb)
	_cash_lbl = Label.new()
	_cash_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_cash_lbl.add_theme_font_size_override("font_size", 18)
	_cash_lbl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	cash_box.add_child(_cash_lbl)
	add_child(cash_box)

	# Top-right: standalone Night Shift Strip
	var punch := PanelContainer.new()
	punch.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	punch.offset_left = -184
	punch.offset_right = -30
	punch.offset_top = 26
	punch.offset_bottom = 78
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.052, 0.050, 0.048, 0.80)
	psb.border_color = Color(0.86, 0.82, 0.74, 0.18)
	psb.set_border_width_all(1)
	psb.content_margin_left = 14
	psb.content_margin_right = 14
	psb.content_margin_top = 7
	psb.content_margin_bottom = 7
	psb.set_corner_radius_all(0)
	punch.add_theme_stylebox_override("panel", psb)
	add_child(punch)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 5)
	punch.add_child(pvb)

	var p_hdr := HBoxContainer.new()
	pvb.add_child(p_hdr)
	_punch_title_lbl = Label.new()
	_punch_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_punch_title_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_punch_title_lbl.add_theme_font_size_override("font_size", 16)
	_punch_title_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	p_hdr.add_child(_punch_title_lbl)

	var p_of := Label.new()
	p_of.text = "/ 7"
	p_of.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	p_of.add_theme_font_override("font", UIStyle.mono_font())
	p_of.add_theme_font_size_override("font_size", 14)
	p_of.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	p_hdr.add_child(p_of)

	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 8)
	pvb.add_child(dots_row)
	_punch_dots.clear()
	for _i in range(7):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(9, 9)
		dots_row.add_child(dot)
		_punch_dots.append(dot)

	# Top-right (separate button beside Night strip): Champion Trophy Achievements button
	var cup_btn := Button.new()
	cup_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cup_btn.offset_left = -310
	cup_btn.offset_right = -196
	cup_btn.offset_top = 26
	cup_btn.offset_bottom = 66
	cup_btn.tooltip_text = "Achievements"
	UIStyle.style_button(cup_btn, false, 14, Vector2(114, 40))
	var chb := HBoxContainer.new()
	chb.set_anchors_preset(Control.PRESET_FULL_RECT)
	chb.alignment = BoxContainer.ALIGNMENT_CENTER
	chb.add_theme_constant_override("separation", 8)
	chb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cup_btn.add_child(chb)
	var cup_icon := UIStyle.create_trophy_icon(16.0, UIStyle.ACCENT_SORT)
	cup_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chb.add_child(cup_icon)
	_trophy_lbl = Label.new()
	_trophy_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_trophy_lbl.add_theme_font_size_override("font_size", 15)
	_trophy_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_trophy_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chb.add_child(_trophy_lbl)
	cup_btn.mouse_entered.connect(func():
		_trophy_lbl.add_theme_color_override("font_color", UIStyle.TEXT_DARK)
		(cup_icon as UIStyle.TrophyIcon).icon_color = UIStyle.TEXT_DARK
		cup_icon.queue_redraw()
	)
	cup_btn.mouse_exited.connect(func():
		_trophy_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
		(cup_icon as UIStyle.TrophyIcon).icon_color = UIStyle.ACCENT_SORT
		cup_icon.queue_redraw()
	)
	cup_btn.pressed.connect(func():
		UIStyle.open_achievements_modal(self, func(): _refresh_corners())
	)
	add_child(cup_btn)

	# Left-aligned clean straight title + uniform dark buttons (grow & highlight bone on hover!)
	var left_anchor := Control.new()
	left_anchor.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_anchor.offset_left = 68
	left_anchor.offset_right = 440
	left_anchor.offset_top = -170
	left_anchor.offset_bottom = 220
	left_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_anchor)

	# Tilted anti-aliased S-O-R-T badge + terminal sub-tag, flush left
	var brand_row := HBoxContainer.new()
	brand_row.position = Vector2(-5, 0)
	brand_row.add_theme_constant_override("separation", 10)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	brand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_anchor.add_child(brand_row)

	brand_row.add_child(UIStyle.create_sort_logo_tiles(24.0, false))

	var term_lbl := Label.new()
	term_lbl.text = "SUB-LEVEL 04"
	term_lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	term_lbl.add_theme_font_override("font", UIStyle.mono_font())
	term_lbl.add_theme_font_size_override("font_size", 15)
	term_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	term_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_child(term_lbl)

	# Clean aligned title (no crooked boxes, no stray red lines!)
	var title := Label.new()
	title.text = "BOXED PANIC"
	title.position = Vector2(0, 36)
	title.add_theme_font_override("font", UIStyle.slim_font())
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_anchor.add_child(title)

	# Single uniform hairline rule matching exact button width (256px)
	var title_rule := ColorRect.new()
	title_rule.color = Color(0.86, 0.82, 0.74, 0.22)
	title_rule.position = Vector2(0, 118)
	title_rule.size = Vector2(256, 1)
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_anchor.add_child(title_rule)

	# Uniform resting button stack: ALL buttons grow, slide right, light bone & show red tab on hover!
	var btn_stack := VBoxContainer.new()
	btn_stack.position = Vector2(0, 144)
	btn_stack.custom_minimum_size = Vector2(340, 220)
	btn_stack.add_theme_constant_override("separation", 10)
	left_anchor.add_child(btn_stack)

	var btn_play := _make_drawer_button("PLAY", "primary", Vector2(256, 46))
	btn_play.pressed.connect(func():
		_modes_backdrop.visible = true
		_modes_panel.visible = true
	)
	btn_stack.add_child(btn_play.get_parent())

	var btn_shop := _make_drawer_button("SHOP", "secondary", Vector2(256, 42))
	btn_shop.pressed.connect(func():
		_rebuild_shop()
		_shop_backdrop.visible = true
		_shop_panel.visible = true
	)
	btn_stack.add_child(btn_shop.get_parent())

	var btn_settings := _make_drawer_button("SETTINGS", "secondary", Vector2(256, 42))
	btn_settings.pressed.connect(func():
		_settings.visible = true
	)
	btn_stack.add_child(btn_settings.get_parent())

	var quit_gap := Control.new()
	quit_gap.custom_minimum_size = Vector2(0, 8)
	btn_stack.add_child(quit_gap)

	var btn_quit := _make_drawer_button("QUIT", "quit", Vector2(104, 34))
	btn_quit.pressed.connect(func(): get_tree().quit())
	btn_stack.add_child(btn_quit.get_parent())

	_build_creator_badge()
	_build_modes_panel()
	_build_shop_panel()
	_build_confirm_reset_panel()

	_settings = SettingsPanel.new()
	_settings.visible = false
	add_child(_settings)

	_refresh_corners()


func _make_drawer_button(txt: String, kind: String, sz: Vector2) -> Button:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(sz.x + 48.0, sz.y + 8.0)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var b := Button.new()
	b.text = txt
	b.position = Vector2(0.0, 4.0)
	b.size = sz
	b.pivot_offset = Vector2(0.0, sz.y * 0.5)
	b.alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT if kind != "quit" else HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UIStyle.slim_font())
	b.add_theme_font_size_override("font_size", 20 if kind == "primary" else (18 if kind == "secondary" else 14))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	# Resting crimson tab strip (thin subtle indicator when idle, widens cleanly on hover!)
	var tab := ColorRect.new()
	tab.color = UIStyle.ACCENT_SORT if kind != "quit" else Color(0.76, 0.18, 0.18, 0.85)
	tab.position = Vector2.ZERO
	tab.size = Vector2(0.0, sz.y)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tab)

	var norm := StyleBoxFlat.new()
	if kind == "quit":
		norm.bg_color = Color(0.055, 0.036, 0.036, 0.78)
		norm.border_color = Color(0.56, 0.067, 0.082, 0.36)
		norm.set_border_width_all(1)
		norm.content_margin_left = 10; norm.content_margin_right = 10
		b.add_theme_color_override("font_color", Color(0.78, 0.34, 0.32))
	else:
		# All main menu buttons rest in the same restrained dark glass state!
		norm.bg_color = Color(0.048, 0.046, 0.044, 0.82)
		norm.border_color = Color(0.86, 0.82, 0.74, 0.22 if kind == "primary" else 0.14)
		norm.border_width_left = 2
		norm.border_width_top = 1
		norm.border_width_right = 1
		norm.border_width_bottom = 1
		norm.content_margin_left = 22; norm.content_margin_right = 18
		b.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY if kind == "primary" else Color(0.80, 0.78, 0.73))
	norm.set_corner_radius_all(0)
	b.add_theme_stylebox_override("normal", norm)

	# Hover state: lights up parchment bone (or crimson for Quit) with dark crisp ink!
	var hov := StyleBoxFlat.new()
	if kind == "quit":
		hov.bg_color = UIStyle.ACCENT_SORT
		hov.border_color = Color(0.88, 0.24, 0.22)
		hov.set_border_width_all(1)
		hov.content_margin_left = 10; hov.content_margin_right = 10
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
	else:
		hov.bg_color = UIStyle.ACCENT_BONE
		hov.border_color = UIStyle.ACCENT_BONE
		hov.set_border_width_all(0)
		hov.content_margin_left = 28; hov.content_margin_right = 18
		b.add_theme_color_override("font_hover_color", UIStyle.SORT_INK)
		b.add_theme_color_override("font_pressed_color", UIStyle.SORT_INK)
	hov.set_corner_radius_all(0)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_focus_color", UIStyle.TEXT_PRIMARY)

	var apply_hover := func(active: bool):
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if active:
			tw.tween_property(b, "position:x", 14.0 if kind != "quit" else 6.0, 0.12)
			tw.tween_property(b, "scale", Vector2(1.08, 1.08) if kind != "quit" else Vector2(1.05, 1.05), 0.12)
			if kind != "quit":
				tw.tween_property(tab, "size:x", 9.0, 0.12)
			if ResourceLoader.exists("res://assets/sfx/chute_clunk.wav"):
				AudioManager.play_sfx("res://assets/sfx/chute_clunk.wav", -21.0)
		else:
			tw.tween_property(b, "position:x", 0.0, 0.13)
			tw.tween_property(b, "scale", Vector2.ONE, 0.13)
			if kind != "quit":
				tw.tween_property(tab, "size:x", 0.0, 0.13)

	b.mouse_entered.connect(func(): apply_hover.call(true))
	b.mouse_exited.connect(func(): apply_hover.call(false))

	wrap.add_child(b)
	if kind != "quit":
		_menu_buttons.append({"btn": b, "text": txt, "tab": tab})
	return b


func _build_modes_panel() -> void:
	_modes_backdrop = ColorRect.new()
	_modes_backdrop.color = Color(0.01, 0.01, 0.014, 0.84)
	_modes_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modes_backdrop.visible = false
	_modes_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_modes_backdrop.visible = false
			_modes_panel.visible = false
	)
	add_child(_modes_backdrop)

	_modes_panel = PanelContainer.new()
	_modes_panel.set_anchors_preset(Control.PRESET_CENTER)
	_modes_panel.offset_left = -470
	_modes_panel.offset_right = 470
	_modes_panel.offset_top = -270
	_modes_panel.offset_bottom = 270
	var msb := StyleBoxFlat.new()
	msb.bg_color = UIStyle.SORT_PANEL
	msb.border_color = Color(0.86, 0.82, 0.74, 0.22)
	msb.set_border_width_all(1)
	msb.set_content_margin_all(0)
	msb.set_corner_radius_all(0)
	_modes_panel.add_theme_stylebox_override("panel", msb)
	_modes_panel.visible = false
	add_child(_modes_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 0)
	_modes_panel.add_child(root_vb)

	# Header band: S-O-R-T tiles + SELECT MODE + FORM 1-C
	var hdr_band := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.044, 0.042, 0.040, 1.0)
	hsb.border_width_bottom = 1
	hsb.border_color = Color(0.86, 0.82, 0.74, 0.14)
	hsb.content_margin_left = 26; hsb.content_margin_right = 26
	hsb.content_margin_top = 18; hsb.content_margin_bottom = 18
	hdr_band.add_theme_stylebox_override("panel", hsb)
	root_vb.add_child(hdr_band)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 20)
	hdr_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hdr_band.add_child(hdr_row)

	hdr_row.add_child(UIStyle.create_sort_logo_tiles(40.0))

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 0)
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_child(title_col)

	var hdr := Label.new()
	hdr.text = "SELECT MODE"
	hdr.add_theme_font_override("font", UIStyle.slim_font())
	hdr.add_theme_font_size_override("font_size", 32)
	hdr.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	title_col.add_child(hdr)

	var sub_hdr := Label.new()
	sub_hdr.text = "S.O.R.T. SHIFT ASSIGNMENT  /  FORM 1-C"
	sub_hdr.add_theme_font_override("font", UIStyle.mono_font())
	sub_hdr.add_theme_font_size_override("font_size", 15)
	sub_hdr.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	title_col.add_child(sub_hdr)

	# Body with 3 cards
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 26)
	body_pad.add_theme_constant_override("margin_right", 26)
	body_pad.add_theme_constant_override("margin_top", 22)
	body_pad.add_theme_constant_override("margin_bottom", 18)
	root_vb.add_child(body_pad)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	body_pad.add_child(row)

	var unlocked := GameState.modes_unlocked

	# Card 1: STORY MODE (bone card, crimson CONTINUE + black NEW SHIFT)
	var story_actions := VBoxContainer.new()
	story_actions.add_theme_constant_override("separation", 6)
	if GameState.has_save:
		var btn_cont := Button.new()
		btn_cont.text = "CONTINUE NIGHT %d" % GameState.current_night
		UIStyle.style_crimson_button(btn_cont, 15, Vector2(0, 38))
		btn_cont.pressed.connect(func():
			GameState.game_mode = "story"
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		story_actions.add_child(btn_cont)
	var btn_new := Button.new()
	btn_new.text = "NEW SHIFT"
	UIStyle.style_button(btn_new, false, 15, Vector2(0, 36))
	var newsb := StyleBoxFlat.new()
	newsb.bg_color = UIStyle.SORT_INK
	newsb.set_corner_radius_all(0)
	btn_new.add_theme_stylebox_override("normal", newsb)
	var newh := newsb.duplicate() as StyleBoxFlat
	newh.bg_color = Color(0.16, 0.15, 0.14)
	btn_new.add_theme_stylebox_override("hover", newh)
	btn_new.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	btn_new.add_theme_color_override("font_hover_color", Color.WHITE)
	btn_new.pressed.connect(func():
		GameState.game_mode = "story"
		if GameState.has_save:
			_modes_backdrop.visible = false
			_modes_panel.visible = false
			_confirm_backdrop.visible = true
			_confirm_panel.visible = true
		else:
			GameState.reset_new_run()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	story_actions.add_child(btn_new)
	row.add_child(_make_mode_card(
		"STORY MODE",
		"7 nights · 22:00 to 06:00\nSort boxes and survive.",
		"res://assets/textures/mode_story.jpg",
		story_actions,
		true,
		"story"
	))

	# Card 2: RELAX MODE (dark slate card, bone PLAY RELAX)
	var relax_actions := VBoxContainer.new()
	relax_actions.add_theme_constant_override("separation", 6)
	var btn_relax := Button.new()
	btn_relax.text = "PLAY RELAX" if unlocked else "LOCKED"
	btn_relax.disabled = not unlocked
	if unlocked:
		UIStyle.style_bone_button(btn_relax, 15, Vector2(0, 38))
	else:
		UIStyle.style_button(btn_relax, false, 15, Vector2(0, 38))
	btn_relax.pressed.connect(func():
		GameState.game_mode = "relax"
		GameState.clear_dream_snapshot()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	relax_actions.add_child(btn_relax)
	var relax_note := Label.new()
	relax_note.text = ("Best: %d sorted" % GameState.relax_best_sorted) if unlocked else "Clear Story Mode to unlock"
	relax_note.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	relax_note.add_theme_font_override("font", UIStyle.mono_font())
	relax_note.add_theme_font_size_override("font_size", 15)
	relax_note.add_theme_color_override("font_color", Color(0.76, 0.75, 0.72) if unlocked else UIStyle.TEXT_MUTED)
	relax_actions.add_child(relax_note)
	row.add_child(_make_mode_card(
		"RELAX MODE",
		"No monsters. No clock.\nEvents & hazards stay on.",
		"res://assets/textures/mode_relax.jpg",
		relax_actions,
		unlocked,
		"relax"
	))

	# Card 3: RUSH MODE (dark rust card, bone PLAY RUSH)
	var rush_actions := VBoxContainer.new()
	rush_actions.add_theme_constant_override("separation", 6)
	var btn_rush := Button.new()
	btn_rush.text = "PLAY RUSH" if unlocked else "LOCKED"
	btn_rush.disabled = not unlocked
	if unlocked:
		UIStyle.style_bone_button(btn_rush, 15, Vector2(0, 38))
	else:
		UIStyle.style_button(btn_rush, false, 15, Vector2(0, 38))
	btn_rush.pressed.connect(func():
		GameState.game_mode = "rush"
		GameState.clear_dream_snapshot()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	rush_actions.add_child(btn_rush)
	var bt_txt := "Clear Story Mode to unlock"
	if unlocked:
		bt_txt = ("Best: %d:%02d" % [int(GameState.rush_best_time) / 60, int(GameState.rush_best_time) % 60]) if GameState.rush_best_time > 0.0 else "No clear yet"
	var rush_note := Label.new()
	rush_note.text = bt_txt
	rush_note.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	rush_note.add_theme_font_override("font", UIStyle.mono_font())
	rush_note.add_theme_font_size_override("font_size", 15)
	rush_note.add_theme_color_override("font_color", Color(0.84, 0.72, 0.68) if unlocked else UIStyle.TEXT_MUTED)
	rush_actions.add_child(rush_note)
	row.add_child(_make_mode_card(
		"RUSH MODE",
		"26 boxes in 3:05. Zero mistakes.\nPerks: Speed, lighter Red Boxes, [Q] Zapper.",
		"res://assets/textures/mode_rush.jpg",
		rush_actions,
		unlocked,
		"rush"
	))

	# Bottom bar: BACK button only (NO red footer note on Select Mode per user request!)
	var foot_band := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.044, 0.042, 0.040, 1.0)
	fsb.border_width_top = 1
	fsb.border_color = Color(0.86, 0.82, 0.74, 0.14)
	fsb.content_margin_left = 26; fsb.content_margin_right = 26
	fsb.content_margin_top = 12; fsb.content_margin_bottom = 12
	foot_band.add_theme_stylebox_override("panel", fsb)
	root_vb.add_child(foot_band)

	var foot_row := HBoxContainer.new()
	foot_row.alignment = BoxContainer.ALIGNMENT_END
	foot_band.add_child(foot_row)
	var btn_back := Button.new()
	btn_back.text = "BACK"
	UIStyle.style_button(btn_back, false, 15, Vector2(104, 38))
	btn_back.pressed.connect(func():
		_modes_backdrop.visible = false
		_modes_panel.visible = false
	)
	foot_row.add_child(btn_back)


func _make_mode_card(title_txt: String, desc_txt: String, img_path: String, actions_box: Control, is_unlocked: bool, variant: String) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(284, 354)
	var sb := StyleBoxFlat.new()
	if variant == "story":
		sb.bg_color = UIStyle.ACCENT_BONE
	elif variant == "relax":
		sb.bg_color = UIStyle.SORT_SLATE
	else:
		sb.bg_color = UIStyle.SORT_RUST
	sb.border_color = Color(0.0, 0.0, 0.0, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 12; sb.content_margin_right = 12
	sb.content_margin_top = 12; sb.content_margin_bottom = 14
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(260, 146)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(img_path):
		img.texture = load(img_path)
	if not is_unlocked:
		img.modulate = Color(0.38, 0.38, 0.40, 0.85)
	vb.add_child(img)

	var redact := ColorRect.new()
	redact.color = Color(0.04, 0.04, 0.04)
	redact.custom_minimum_size = Vector2(54, 10)
	redact.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(redact)

	var is_light := (variant == "story")
	var tl := Label.new()
	tl.text = title_txt
	tl.add_theme_font_override("font", UIStyle.slim_font())
	tl.add_theme_font_size_override("font_size", 24)
	tl.add_theme_color_override("font_color", UIStyle.SORT_INK if is_light else (UIStyle.TEXT_PRIMARY if is_unlocked else Color(0.60, 0.59, 0.56)))
	vb.add_child(tl)

	var dl := Label.new()
	dl.text = desc_txt
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.add_theme_font_override("font", UIStyle.mono_font())
	dl.add_theme_font_size_override("font_size", 16)
	dl.add_theme_color_override("font_color", Color(0.24, 0.22, 0.19) if is_light else (Color(0.76, 0.75, 0.72) if is_unlocked else Color(0.50, 0.49, 0.46)))
	vb.add_child(dl)

	vb.add_child(actions_box)
	return pc


func _build_creator_badge() -> void:
	# Original clickable bottom-right creator plate linking to Miss_StaticMoth's itch.io page
	var btn := Button.new()
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = -222
	btn.offset_right = -28
	btn.offset_top = -74
	btn.offset_bottom = -24
	btn.tooltip_text = "https://missstaticmoth.itch.io/"
	UIStyle.style_button(btn, true, 13, Vector2(194, 50))
	btn.pressed.connect(func():
		OS.shell_open("https://missstaticmoth.itch.io/")
	)
	add_child(btn)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -10
	hb.offset_top = 6
	hb.offset_bottom = -6
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	if ResourceLoader.exists("res://assets/textures/creator_pfp.png"):
		var pfp := TextureRect.new()
		pfp.texture = load("res://assets/textures/creator_pfp.png")
		pfp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pfp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pfp.custom_minimum_size = Vector2(36, 36)
		pfp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(pfp)

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = "Miss_StaticMoth"
	name_lbl.add_theme_font_override("font", UIStyle.slim_font())
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_lbl)

	var by_lbl := Label.new()
	by_lbl.text = "itch.io"
	by_lbl.add_theme_font_override("font", UIStyle.slim_font())
	by_lbl.add_theme_font_size_override("font_size", 11)
	by_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	by_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(by_lbl)

	btn.mouse_entered.connect(func():
		name_lbl.add_theme_color_override("font_color", UIStyle.TEXT_DARK)
		by_lbl.add_theme_color_override("font_color", Color(0.22, 0.22, 0.24))
	)
	btn.mouse_exited.connect(func():
		name_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
		by_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	)


func _build_shop_panel() -> void:
	_shop_backdrop = ColorRect.new()
	_shop_backdrop.color = Color(0.01, 0.01, 0.014, 0.84)
	_shop_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_backdrop.visible = false
	_shop_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_shop_backdrop.visible = false
			_shop_panel.visible = false
	)
	add_child(_shop_backdrop)

	_shop_panel = PanelContainer.new()
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.offset_left = -434
	_shop_panel.offset_right = 434
	_shop_panel.offset_top = -312
	_shop_panel.offset_bottom = 312
	var psb := StyleBoxFlat.new()
	psb.bg_color = UIStyle.SORT_PANEL
	psb.border_color = Color(0.86, 0.82, 0.74, 0.22)
	psb.set_border_width_all(1)
	psb.set_content_margin_all(0)
	psb.set_corner_radius_all(0)
	_shop_panel.add_theme_stylebox_override("panel", psb)
	_shop_panel.visible = false
	add_child(_shop_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 0)
	_shop_panel.add_child(root_vb)

	# Header band: S-O-R-T tiles + REQUISITION + FORM 7-B + bone BALANCE box
	var hdr_band := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.044, 0.042, 0.040, 1.0)
	hsb.border_width_bottom = 1
	hsb.border_color = Color(0.86, 0.82, 0.74, 0.14)
	hsb.content_margin_left = 26; hsb.content_margin_right = 26
	hsb.content_margin_top = 16; hsb.content_margin_bottom = 16
	hdr_band.add_theme_stylebox_override("panel", hsb)
	root_vb.add_child(hdr_band)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 20)
	hdr_band.add_child(hdr_row)

	hdr_row.add_child(UIStyle.create_sort_logo_tiles(40.0))

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 0)
	hdr_row.add_child(title_col)

	var hdr := Label.new()
	hdr.text = "REQUISITION"
	hdr.add_theme_font_override("font", UIStyle.slim_font())
	hdr.add_theme_font_size_override("font_size", 32)
	hdr.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	title_col.add_child(hdr)

	var sub := Label.new()
	sub.text = "S.O.R.T. EMPLOYEE SUPPLY  /  FORM 7-B"
	sub.add_theme_font_override("font", UIStyle.mono_font())
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	title_col.add_child(sub)

	var bal_card := PanelContainer.new()
	bal_card.custom_minimum_size = Vector2(114, 58)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = UIStyle.ACCENT_BONE
	bsb.content_margin_left = 14; bsb.content_margin_right = 14
	bsb.content_margin_top = 6; bsb.content_margin_bottom = 6
	bsb.set_corner_radius_all(0)
	bal_card.add_theme_stylebox_override("panel", bsb)
	hdr_row.add_child(bal_card)

	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", -4)
	bal_card.add_child(bvb)
	var bal_k := Label.new()
	bal_k.text = "BALANCE"
	bal_k.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	bal_k.add_theme_font_override("font", UIStyle.slim_font())
	bal_k.add_theme_font_size_override("font_size", 12)
	bal_k.add_theme_color_override("font_color", Color(0.28, 0.25, 0.22))
	bvb.add_child(bal_k)
	_shop_cash_lbl = Label.new()
	_shop_cash_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	_shop_cash_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_shop_cash_lbl.add_theme_font_size_override("font_size", 28)
	_shop_cash_lbl.add_theme_color_override("font_color", UIStyle.SORT_INK)
	bvb.add_child(_shop_cash_lbl)

	# Body
	var body_pad := MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 26)
	body_pad.add_theme_constant_override("margin_right", 26)
	body_pad.add_theme_constant_override("margin_top", 16)
	body_pad.add_theme_constant_override("margin_bottom", 14)
	root_vb.add_child(body_pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	body_pad.add_child(vb)

	var tabs_wrap := VBoxContainer.new()
	tabs_wrap.add_theme_constant_override("separation", 0)
	vb.add_child(tabs_wrap)
	_shop_tabs_slot = HBoxContainer.new()
	_shop_tabs_slot.alignment = BoxContainer.ALIGNMENT_BEGIN
	tabs_wrap.add_child(_shop_tabs_slot)
	var tab_rule := ColorRect.new()
	tab_rule.color = UIStyle.ACCENT_BONE
	tab_rule.custom_minimum_size = Vector2(0, 2)
	tabs_wrap.add_child(tab_rule)

	_shop_grid = GridContainer.new()
	_shop_grid.columns = 3
	_shop_grid.add_theme_constant_override("h_separation", 14)
	_shop_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(_shop_grid)

	_shop_pad_slot = VBoxContainer.new()
	vb.add_child(_shop_pad_slot)

	# Footer band
	var foot_band := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.044, 0.042, 0.040, 1.0)
	fsb.border_width_top = 1
	fsb.border_color = Color(0.86, 0.82, 0.74, 0.14)
	fsb.content_margin_left = 26; fsb.content_margin_right = 26
	fsb.content_margin_top = 12; fsb.content_margin_bottom = 12
	foot_band.add_theme_stylebox_override("panel", fsb)
	root_vb.add_child(foot_band)

	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 14)
	foot_band.add_child(foot_row)

	foot_row.add_child(UIStyle.make_red_note_footer("Issued equipment remains company property. Recovered or not."))

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UIStyle.style_button(close_btn, false, 15, Vector2(104, 38))
	close_btn.pressed.connect(func():
		_shop_backdrop.visible = false
		_shop_panel.visible = false
	)
	foot_row.add_child(close_btn)


func _rebuild_shop() -> void:
	_shop_cash_lbl.text = "$%d" % GameState.money
	for c in _shop_tabs_slot.get_children():
		c.queue_free()
	var tabs := UIStyle.build_shop_tabs(_shop_tab, func(sel: String):
		_shop_tab = sel
		_rebuild_shop()
	)
	_shop_tabs_slot.add_child(tabs)

	for c in _shop_grid.get_children():
		c.queue_free()

	var items: Array[Dictionary] = GameState.UTILITY_ITEMS if _shop_tab == "utility" else GameState.DECOR_ITEMS
	var prefix := "U" if _shop_tab == "utility" else "D"
	var card_sz := Vector2(260, 168)
	_shop_grid.columns = 3
	for idx in range(items.size()):
		var item := items[idx]
		var id: String = item["id"]
		var lvl: int = int(GameState.upgrades.get(id, 0))
		var max_lvl: int = int(item["max_level"])
		var cost: int = GameState.get_upgrade_cost(id)
		var id_copy: String = id
		var extra_txt := ""
		var extra_cb := Callable()
		if id == "desk_bobble" and cost < 0:
			var pname := GameState.get_plushie_display_name()
			extra_txt = ("RENAME (%s)" % pname) if pname != "" else "NAME PLUSHIE"
			extra_cb = func():
				UIStyle.open_plushie_name_modal(self, func(): _rebuild_shop())
		var code := "%s-%02d" % [prefix, idx + 1]
		var card := UIStyle.build_shop_card(item, lvl, max_lvl, cost, GameState.money >= cost, func():
			if GameState.try_buy_upgrade(id_copy):
				AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0)
				_refresh_corners()
				_rebuild_shop()
				if id_copy == "desk_bobble":
					UIStyle.open_plushie_name_modal(self, func(): _rebuild_shop())
		, extra_txt, extra_cb, code, card_sz)
		_shop_grid.add_child(card)

	for c in _shop_pad_slot.get_children():
		c.queue_free()


func _build_confirm_reset_panel() -> void:
	_confirm_backdrop = ColorRect.new()
	_confirm_backdrop.color = Color(0.01, 0.01, 0.014, 0.84)
	_confirm_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_backdrop.visible = false
	_confirm_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_confirm_backdrop.visible = false
			_confirm_panel.visible = false
	)
	add_child(_confirm_backdrop)

	_confirm_panel = PanelContainer.new()
	_confirm_panel.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_panel.offset_left = -215
	_confirm_panel.offset_right = 215
	_confirm_panel.offset_top = -112
	_confirm_panel.offset_bottom = 112
	_confirm_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.98, 26, 0.28))
	_confirm_panel.visible = false
	add_child(_confirm_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_confirm_panel.add_child(vb)

	var title := Label.new()
	title.text = "NEW SHIFT"
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UIStyle.slim_font())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(title)

	var body := Label.new()
	body.text = "Start over from Night 1?\nYour cash, shop items, and notes will be reset."
	body.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", UIStyle.body_font())
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	vb.add_child(body)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var btn_cancel := Button.new()
	btn_cancel.text = "CANCEL"
	UIStyle.style_button(btn_cancel, false, 14, Vector2(150, 38))
	btn_cancel.pressed.connect(func():
		_confirm_backdrop.visible = false
		_confirm_panel.visible = false
	)
	row.add_child(btn_cancel)

	var btn_reset := Button.new()
	btn_reset.text = "RESET"
	UIStyle.style_crimson_button(btn_reset, 14, Vector2(150, 38))
	btn_reset.pressed.connect(func():
		_confirm_backdrop.visible = false
		_confirm_panel.visible = false
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	row.add_child(btn_reset)


func _refresh_corners() -> void:
	_cash_lbl.text = "$%d" % GameState.money
	_trophy_lbl.text = "%d / %d" % [GameState.get_unlocked_achievement_count(), GameState.ACHIEVEMENTS.size()]
	var cur_n := clampi(GameState.current_night if GameState.has_save else 1, 1, 7)
	_punch_title_lbl.text = "NIGHT %d" % cur_n
	for i in range(_punch_dots.size()):
		var dsb := StyleBoxFlat.new()
		dsb.set_corner_radius_all(5)
		if i + 1 < cur_n:
			dsb.bg_color = Color(0.86, 0.82, 0.74, 0.58)
		elif i + 1 == cur_n:
			dsb.bg_color = UIStyle.ACCENT_SORT
		else:
			dsb.bg_color = Color(0, 0, 0, 0)
			dsb.border_color = Color(0.86, 0.82, 0.74, 0.24)
			dsb.set_border_width_all(1)
		_punch_dots[i].add_theme_stylebox_override("panel", dsb)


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

	# Subtle rare "STAY" button flicker (only when no modal is open)
	if _flicker_restore_timer > 0.0:
		_flicker_restore_timer -= delta
		if _flicker_restore_timer <= 0.0 and not _flicker_target.is_empty():
			var fb: Button = _flicker_target["btn"]
			if is_instance_valid(fb):
				fb.text = _flicker_target["text"]
			_flicker_target = {}
	elif not _menu_buttons.is_empty() and not _modes_panel.visible and not _shop_panel.visible and not _settings.visible and not _confirm_panel.visible:
		_flicker_timer -= delta
		if _flicker_timer <= 0.0:
			_flicker_timer = randf_range(10.0, 20.0)
			if randf() < 0.65:
				var pick: Dictionary = _menu_buttons[randi() % _menu_buttons.size()]
				var fb: Button = pick["btn"]
				if is_instance_valid(fb):
					fb.text = "STAY"
					_flicker_target = pick
					_flicker_restore_timer = 0.11
