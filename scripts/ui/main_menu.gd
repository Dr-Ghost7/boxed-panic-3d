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
	# Top-left corner: Cash readout
	var cash_box := _make_corner_pill()
	cash_box.position = Vector2(30, 26)
	_cash_lbl = Label.new()
	_cash_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_cash_lbl.add_theme_font_size_override("font_size", 18)
	_cash_lbl.add_theme_color_override("font_color", ACCENT)
	cash_box.add_child(_cash_lbl)
	add_child(cash_box)

	# Top-right corner: Current night readout
	var lvl_box := _make_corner_pill()
	lvl_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lvl_box.offset_left = -168
	lvl_box.offset_right = -30
	lvl_box.offset_top = 26
	lvl_box.offset_bottom = 66
	_level_lbl = Label.new()
	_level_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_level_lbl.add_theme_font_size_override("font_size", 16)
	_level_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	lvl_box.add_child(_level_lbl)
	add_child(lvl_box)

	# Champion Trophy Cup button beside the top-right Night readout (opens Steam-style Achievements!)
	var cup_btn := Button.new()
	cup_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cup_btn.offset_left = -298
	cup_btn.offset_right = -180
	cup_btn.offset_top = 26
	cup_btn.offset_bottom = 66
	cup_btn.tooltip_text = "Achievements"
	UIStyle.style_button(cup_btn, false, 14, Vector2(118, 40))
	var chb := HBoxContainer.new()
	chb.set_anchors_preset(Control.PRESET_FULL_RECT)
	chb.alignment = BoxContainer.ALIGNMENT_CENTER
	chb.add_theme_constant_override("separation", 8)
	chb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cup_btn.add_child(chb)
	var cup_icon := UIStyle.create_trophy_icon(18.0, UIStyle.ACCENT_SORT)
	chb.add_child(cup_icon)
	var cup_lbl := Label.new()
	cup_lbl.text = "%d / %d" % [GameState.get_unlocked_achievement_count(), GameState.ACHIEVEMENTS.size()]
	cup_lbl.add_theme_font_override("font", UIStyle.slim_font())
	cup_lbl.add_theme_font_size_override("font_size", 15)
	cup_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	cup_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chb.add_child(cup_lbl)
	cup_btn.mouse_entered.connect(func():
		cup_lbl.add_theme_color_override("font_color", UIStyle.TEXT_DARK)
		(cup_icon as UIStyle.TrophyIcon).icon_color = UIStyle.TEXT_DARK
		cup_icon.queue_redraw()
	)
	cup_btn.mouse_exited.connect(func():
		cup_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
		(cup_icon as UIStyle.TrophyIcon).icon_color = UIStyle.ACCENT_SORT
		cup_icon.queue_redraw()
	)
	cup_btn.pressed.connect(func():
		UIStyle.open_achievements_modal(self)
	)
	add_child(cup_btn)

	# Left-aligned minimal title + monochrome button stack (keeps the spotlighted 3D box clear)
	var left := VBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left.offset_left = 76
	left.offset_right = 386
	left.offset_top = -152
	left.offset_bottom = 190
	left.add_theme_constant_override("separation", 10)
	add_child(left)

	var slim := UIStyle.slim_font()
	var sub := Label.new()
	sub.text = "S.O.R.T."
	sub.add_theme_font_override("font", slim)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.90))
	left.add_child(sub)

	var title := Label.new()
	title.text = "BOXED PANIC"
	title.add_theme_font_override("font", slim)
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.65))
	title.add_theme_constant_override("outline_size", 3)
	left.add_child(title)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 18)
	left.add_child(sp)

	var btn_play := _make_styled_button("PLAY")
	btn_play.pressed.connect(func():
		_modes_backdrop.visible = true
		_modes_panel.visible = true
	)
	left.add_child(btn_play)

	var btn_shop := _make_styled_button("SHOP")
	btn_shop.pressed.connect(func():
		_rebuild_shop()
		_shop_backdrop.visible = true
		_shop_panel.visible = true
	)
	left.add_child(btn_shop)

	var btn_settings := _make_styled_button("SETTINGS")
	btn_settings.pressed.connect(func():
		_settings.visible = true
	)
	left.add_child(btn_settings)

	var btn_quit := _make_styled_button("QUIT")
	btn_quit.pressed.connect(func(): get_tree().quit())
	left.add_child(btn_quit)

	_build_creator_badge()
	_build_modes_panel()
	_build_shop_panel()
	_build_confirm_reset_panel()

	_settings = SettingsPanel.new()
	_settings.visible = false
	add_child(_settings)

	_refresh_corners()


func _build_modes_panel() -> void:
	_modes_backdrop = ColorRect.new()
	_modes_backdrop.color = Color(0.01, 0.01, 0.014, 0.78)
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
	_modes_panel.offset_left = -456
	_modes_panel.offset_right = 456
	_modes_panel.offset_top = -224
	_modes_panel.offset_bottom = 224
	_modes_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.96, 22, 0.28))
	_modes_panel.visible = false
	add_child(_modes_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	_modes_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "SELECT MODE"
	hdr.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", UIStyle.slim_font())
	hdr.add_theme_font_size_override("font_size", 28)
	hdr.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(hdr)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)

	var unlocked := GameState.modes_unlocked

	# Card 1: STORY MODE (with Continue & New Shift directly underneath!)
	var story_actions := VBoxContainer.new()
	story_actions.add_theme_constant_override("separation", 6)
	if GameState.has_save:
		var btn_cont := Button.new()
		btn_cont.text = "CONTINUE NIGHT %d" % GameState.current_night
		UIStyle.style_button(btn_cont, false, 14, Vector2(0, 34))
		btn_cont.pressed.connect(func():
			GameState.game_mode = "story"
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		story_actions.add_child(btn_cont)
	var btn_new := Button.new()
	btn_new.text = "NEW SHIFT"
	UIStyle.style_button(btn_new, false, 14, Vector2(0, 34))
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
		true
	))

	# Card 2: RELAX MODE
	var relax_actions := VBoxContainer.new()
	relax_actions.add_theme_constant_override("separation", 6)
	var btn_relax := Button.new()
	btn_relax.text = "PLAY RELAX" if unlocked else "LOCKED"
	btn_relax.disabled = not unlocked
	UIStyle.style_button(btn_relax, false, 14, Vector2(0, 34))
	btn_relax.pressed.connect(func():
		GameState.game_mode = "relax"
		GameState.clear_dream_snapshot()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	relax_actions.add_child(btn_relax)
	var relax_note := Label.new()
	relax_note.text = ("Best: %d sorted" % GameState.relax_best_sorted) if unlocked else "Clear Story Mode to unlock"
	relax_note.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	relax_note.add_theme_font_override("font", UIStyle.body_font())
	relax_note.add_theme_font_size_override("font_size", 11)
	relax_note.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	relax_actions.add_child(relax_note)
	row.add_child(_make_mode_card(
		"RELAX MODE",
		"No monsters. No clock.\nEvents & hazards stay on.",
		"res://assets/textures/mode_relax.jpg",
		relax_actions,
		unlocked
	))

	# Card 3: RUSH MODE
	var rush_actions := VBoxContainer.new()
	rush_actions.add_theme_constant_override("separation", 6)
	var btn_rush := Button.new()
	btn_rush.text = "PLAY RUSH" if unlocked else "LOCKED"
	btn_rush.disabled = not unlocked
	UIStyle.style_button(btn_rush, false, 14, Vector2(0, 34))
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
	rush_note.add_theme_font_override("font", UIStyle.body_font())
	rush_note.add_theme_font_size_override("font_size", 11)
	rush_note.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	rush_actions.add_child(rush_note)
	row.add_child(_make_mode_card(
		"RUSH MODE",
		"20 boxes in 3:30.\nZero mistakes allowed.",
		"res://assets/textures/mode_rush.jpg",
		rush_actions,
		unlocked
	))

	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(close_row)
	var btn_back := Button.new()
	btn_back.text = "BACK"
	UIStyle.style_button(btn_back, false, 14, Vector2(150, 36))
	btn_back.pressed.connect(func():
		_modes_backdrop.visible = false
		_modes_panel.visible = false
	)
	close_row.add_child(btn_back)


func _make_mode_card(title_txt: String, desc_txt: String, img_path: String, actions_box: Control, is_unlocked: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(276, 316)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.082, 0.080, 0.076, 0.96)
	sb.border_color = Color(0.86, 0.82, 0.74, 0.24 if is_unlocked else 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(254, 143)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(img_path):
		img.texture = load(img_path)
	if not is_unlocked:
		img.modulate = Color(0.35, 0.35, 0.37, 0.85)
	vb.add_child(img)

	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_override("font", UIStyle.slim_font())
	tl.add_theme_font_size_override("font_size", 20)
	tl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY if is_unlocked else UIStyle.TEXT_MUTED)
	vb.add_child(tl)

	var dl := Label.new()
	dl.text = desc_txt
	dl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.add_theme_font_override("font", UIStyle.body_font())
	dl.add_theme_font_size_override("font_size", 12)
	dl.add_theme_color_override("font_color", Color(0.68, 0.66, 0.62) if is_unlocked else Color(0.42, 0.42, 0.40))
	vb.add_child(dl)

	vb.add_child(actions_box)
	return pc


func _build_creator_badge() -> void:
	# Clean clickable bottom-right creator badge linking to Miss_StaticMoth's itch.io page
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


func _make_corner_pill() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := UIStyle.panel_style(0.76, 8, 0.16)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _make_styled_button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	UIStyle.style_button(b, true, 16, Vector2(280, 42))
	return b


func _build_shop_panel() -> void:
	# Dimmed modal backdrop prevents background text from bleeding through behind shop cards
	_shop_backdrop = ColorRect.new()
	_shop_backdrop.color = Color(0.01, 0.01, 0.014, 0.78)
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
	_shop_panel.offset_left = -398
	_shop_panel.offset_right = 398
	_shop_panel.offset_top = -290
	_shop_panel.offset_bottom = 290
	_shop_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.98, 28, 0.24))
	_shop_panel.visible = false
	add_child(_shop_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_shop_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "SHOP"
	hdr.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", UIStyle.slim_font())
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(hdr)

	_shop_cash_lbl = Label.new()
	_shop_cash_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_shop_cash_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_shop_cash_lbl.add_theme_font_size_override("font_size", 18)
	_shop_cash_lbl.add_theme_color_override("font_color", ACCENT)
	vb.add_child(_shop_cash_lbl)

	vb.add_child(UIStyle.hairline_divider(0.14))

	_shop_tabs_slot = HBoxContainer.new()
	_shop_tabs_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_shop_tabs_slot)

	_shop_grid = GridContainer.new()
	_shop_grid.columns = 3
	_shop_grid.add_theme_constant_override("h_separation", 14)
	_shop_grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(_shop_grid)

	_shop_pad_slot = VBoxContainer.new()
	vb.add_child(_shop_pad_slot)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UIStyle.style_button(close_btn, false, 15, Vector2(180, 38))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func():
		_shop_backdrop.visible = false
		_shop_panel.visible = false
	)
	vb.add_child(close_btn)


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
	_shop_grid.columns = 3
	for item in items:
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
		var card := UIStyle.build_shop_card(item, lvl, max_lvl, cost, GameState.money >= cost, func():
			if GameState.try_buy_upgrade(id_copy):
				AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0)
				_refresh_corners()
				_rebuild_shop()
				if id_copy == "desk_bobble":
					UIStyle.open_plushie_name_modal(self, func(): _rebuild_shop())
		, extra_txt, extra_cb)
		_shop_grid.add_child(card)

	for c in _shop_pad_slot.get_children():
		c.queue_free()
	if _shop_tab == "decor":
		var pad_lvl: int = int(GameState.upgrades.get("sticky_pad", 0))
		var pad_cost: int = GameState.get_upgrade_cost("sticky_pad")
		var pad_bar := UIStyle.build_sticky_pad_bar(pad_lvl, pad_cost, GameState.money >= pad_cost, func():
			if GameState.try_buy_upgrade("sticky_pad"):
				AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0)
				_refresh_corners()
				_rebuild_shop()
		)
		_shop_pad_slot.add_child(pad_bar)


func _build_confirm_reset_panel() -> void:
	_confirm_backdrop = ColorRect.new()
	_confirm_backdrop.color = Color(0.01, 0.01, 0.014, 0.78)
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
	UIStyle.style_button(btn_reset, false, 14, Vector2(150, 38))
	btn_reset.pressed.connect(func():
		_confirm_backdrop.visible = false
		_confirm_panel.visible = false
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	row.add_child(btn_reset)


func _refresh_corners() -> void:
	_cash_lbl.text = "$%d" % GameState.money
	if GameState.has_save:
		_level_lbl.text = "NIGHT  %d" % GameState.current_night
	else:
		_level_lbl.text = "NIGHT  1"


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
