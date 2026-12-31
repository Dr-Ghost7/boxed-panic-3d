extends PanelContainer
class_name SettingsPanel
## Industrial S.O.R.T. Workstation Calibration Settings panel (Form 2-A).
## Features 2-column layout, segmented bone meter bars, ON/OFF + FULLSCREEN/WINDOWED
## toggle pairs, bone keycap rebind buttons, and subtle red maintenance footer.

signal closed()

var _master_slider: HSlider
var _master_val: Label
var _master_segs: Array[ColorRect] = []
var _music_slider: HSlider
var _music_val: Label
var _music_segs: Array[ColorRect] = []
var _sens_slider: HSlider
var _sens_val: Label
var _sens_segs: Array[ColorRect] = []
var _cb_off_btn: Button
var _cb_on_btn: Button
var _disp_fs_btn: Button
var _disp_win_btn: Button
var _bind_buttons: Dictionary = {}
var _listening_action: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -450
	offset_right = 450
	offset_top = -278
	offset_bottom = 278

	var psb := StyleBoxFlat.new()
	psb.bg_color = UIStyle.SORT_PANEL
	psb.border_color = Color(0.24, 0.23, 0.21, 0.95)
	psb.set_border_width_all(1)
	psb.set_content_margin_all(0)
	psb.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", psb)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)

	# --- HEADER BAND ---
	var hdr_wrap := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.095, 0.091, 0.085, 1.0)
	hsb.border_color = Color(0.20, 0.19, 0.17, 1.0)
	hsb.border_width_bottom = 1
	hsb.content_margin_left = 26; hsb.content_margin_right = 26
	hsb.content_margin_top = 18; hsb.content_margin_bottom = 16
	hdr_wrap.add_theme_stylebox_override("panel", hsb)
	outer.add_child(hdr_wrap)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 18)
	hdr_wrap.add_child(hrow)
	hrow.add_child(UIStyle.create_sort_logo_tiles(38.0))

	var htext := VBoxContainer.new()
	htext.alignment = BoxContainer.ALIGNMENT_CENTER
	htext.add_theme_constant_override("separation", 0)
	hrow.add_child(htext)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_override("font", UIStyle.slim_font())
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color.WHITE)
	htext.add_child(title)

	var sub := Label.new()
	sub.text = "WORKSTATION CALIBRATION  /  FORM 2-A"
	sub.add_theme_font_override("font", UIStyle.mono_font())
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	htext.add_child(sub)

	# --- BODY: 2 COLUMNS ---
	var body_pad := MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 28)
	body_pad.add_theme_constant_override("margin_right", 28)
	body_pad.add_theme_constant_override("margin_top", 22)
	body_pad.add_theme_constant_override("margin_bottom", 18)
	outer.add_child(body_pad)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	body_pad.add_child(cols)

	# LEFT: SOUND & VIEW
	var lcol := VBoxContainer.new()
	lcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lcol.add_theme_constant_override("separation", 16)
	cols.add_child(lcol)

	lcol.add_child(_make_section_head("SOUND & VIEW"))

	var m_row := _make_meter_row("Master Volume", 0.0, 2.0, 0.05, GameState.master_volume)
	_master_slider = m_row["slider"]
	_master_val = m_row["label"]
	_master_segs = m_row["segs"]
	_master_slider.value_changed.connect(func(v: float):
		GameState.master_volume = v
		_master_val.text = "%d%%" % int(round(v * 100.0))
		_update_segs(_master_segs, v, 0.0, 2.0)
		GameState.apply_audio_settings()
		GameState.save_game()
	)
	_master_val.text = "%d%%" % int(round(GameState.master_volume * 100.0))
	_update_segs(_master_segs, GameState.master_volume, 0.0, 2.0)
	lcol.add_child(m_row["node"])

	var mu_row := _make_meter_row("Music Volume", 0.0, 1.5, 0.05, GameState.music_volume)
	_music_slider = mu_row["slider"]
	_music_val = mu_row["label"]
	_music_segs = mu_row["segs"]
	_music_slider.value_changed.connect(func(v: float):
		GameState.music_volume = v
		_music_val.text = "%d%%" % int(round(v * 100.0))
		_update_segs(_music_segs, v, 0.0, 1.5)
		GameState.apply_audio_settings()
		GameState.save_game()
	)
	_music_val.text = "%d%%" % int(round(GameState.music_volume * 100.0))
	_update_segs(_music_segs, GameState.music_volume, 0.0, 1.5)
	lcol.add_child(mu_row["node"])

	var s_row := _make_meter_row("Mouse Look", 0.0008, 0.006, 0.0002, GameState.mouse_sensitivity)
	_sens_slider = s_row["slider"]
	_sens_val = s_row["label"]
	_sens_segs = s_row["segs"]
	_sens_slider.value_changed.connect(func(v: float):
		GameState.mouse_sensitivity = v
		_sens_val.text = "%.1f" % (v * 1000.0)
		_update_segs(_sens_segs, v, 0.0008, 0.006)
		GameState.save_game()
	)
	_sens_val.text = "%.1f" % (GameState.mouse_sensitivity * 1000.0)
	_update_segs(_sens_segs, GameState.mouse_sensitivity, 0.0008, 0.006)
	lcol.add_child(s_row["node"])

	# Colorblind Mode segmented toggle
	var cb_row := HBoxContainer.new()
	cb_row.add_theme_constant_override("separation", 10)
	var cb_lbl := Label.new()
	cb_lbl.text = "Colorblind Mode"
	cb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb_lbl.add_theme_font_override("font", UIStyle.mono_font())
	cb_lbl.add_theme_font_size_override("font_size", 18)
	cb_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	cb_row.add_child(cb_lbl)
	var cb_grp := HBoxContainer.new()
	cb_grp.add_theme_constant_override("separation", 0)
	_cb_off_btn = Button.new(); _cb_off_btn.text = "OFF"; _cb_off_btn.custom_minimum_size = Vector2(78, 34)
	_cb_on_btn = Button.new(); _cb_on_btn.text = "ON"; _cb_on_btn.custom_minimum_size = Vector2(78, 34)
	_cb_off_btn.pressed.connect(func():
		GameState.colorblind_mode = false
		_sync_toggles()
		GameState.save_game(); GameState.emit_signal("settings_changed")
	)
	_cb_on_btn.pressed.connect(func():
		GameState.colorblind_mode = true
		_sync_toggles()
		GameState.save_game(); GameState.emit_signal("settings_changed")
	)
	cb_grp.add_child(_cb_off_btn); cb_grp.add_child(_cb_on_btn)
	cb_row.add_child(cb_grp)
	lcol.add_child(cb_row)

	# Display Mode segmented toggle
	var disp_row := HBoxContainer.new()
	disp_row.add_theme_constant_override("separation", 10)
	var d_vb := VBoxContainer.new()
	d_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_vb.add_theme_constant_override("separation", 0)
	var dl := Label.new(); dl.text = "Display"
	dl.add_theme_font_override("font", UIStyle.mono_font()); dl.add_theme_font_size_override("font_size", 18)
	dl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY); d_vb.add_child(dl)
	var ds := Label.new(); ds.text = "Alt+Enter"
	ds.add_theme_font_override("font", UIStyle.mono_font()); ds.add_theme_font_size_override("font_size", 13)
	ds.add_theme_color_override("font_color", UIStyle.TEXT_MUTED); d_vb.add_child(ds)
	disp_row.add_child(d_vb)

	var d_grp := HBoxContainer.new()
	d_grp.add_theme_constant_override("separation", 0)
	_disp_fs_btn = Button.new(); _disp_fs_btn.text = "FULLSCREEN"; _disp_fs_btn.custom_minimum_size = Vector2(92, 34)
	_disp_win_btn = Button.new(); _disp_win_btn.text = "WINDOWED"; _disp_win_btn.custom_minimum_size = Vector2(92, 34)
	_disp_fs_btn.pressed.connect(func():
		GameState.fullscreen_mode = true
		_sync_toggles()
		GameState.apply_display_settings(); GameState.save_game()
	)
	_disp_win_btn.pressed.connect(func():
		GameState.fullscreen_mode = false
		_sync_toggles()
		GameState.apply_display_settings(); GameState.save_game()
	)
	d_grp.add_child(_disp_fs_btn); d_grp.add_child(_disp_win_btn)
	disp_row.add_child(d_grp)
	lcol.add_child(disp_row)
	_sync_toggles()

	# RIGHT: CONTROLS PANEL
	var rpanel := PanelContainer.new()
	rpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.088, 0.085, 0.080, 1.0)
	rsb.border_color = Color(0.20, 0.19, 0.17, 0.85)
	rsb.set_border_width_all(1)
	rsb.set_content_margin_all(18)
	rpanel.add_theme_stylebox_override("panel", rsb)
	cols.add_child(rpanel)

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 10)
	rpanel.add_child(rcol)
	rcol.add_child(_make_section_head("CONTROLS"))

	for entry in GameState.REBIND_ACTIONS:
		var act: String = entry["action"]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = str(entry["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", UIStyle.mono_font())
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
		row.add_child(lbl)

		var btn := Button.new()
		btn.text = GameState.get_action_bind_label(act)
		UIStyle.style_bone_button(btn, 15, Vector2(96, 30))
		var act_copy: String = act
		btn.pressed.connect(func(): _start_listening(act_copy))
		row.add_child(btn)
		_bind_buttons[act] = btn
		rcol.add_child(row)

	# --- FOOTER BAR ---
	var foot_wrap := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.068, 0.064, 0.060, 1.0)
	fsb.border_color = Color(0.20, 0.19, 0.17, 1.0)
	fsb.border_width_top = 1
	fsb.content_margin_left = 26; fsb.content_margin_right = 26
	fsb.content_margin_top = 12; fsb.content_margin_bottom = 12
	foot_wrap.add_theme_stylebox_override("panel", fsb)
	outer.add_child(foot_wrap)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 12)
	foot_wrap.add_child(frow)
	frow.add_child(UIStyle.make_red_note_footer("If a control responds before you press it, report to your supervisor."))

	var btn_reset := Button.new()
	btn_reset.text = "RESET"
	UIStyle.style_button(btn_reset, false, 14, Vector2(96, 34))
	btn_reset.pressed.connect(func():
		_listening_action = ""
		GameState.reset_default_settings()
		_refresh_all()
	)
	frow.add_child(btn_reset)

	var btn_done := Button.new()
	btn_done.text = "CLOSE"
	UIStyle.style_button(btn_done, false, 14, Vector2(96, 34))
	btn_done.pressed.connect(func():
		_listening_action = ""
		visible = false
		emit_signal("closed")
	)
	frow.add_child(btn_done)


func _make_section_head(txt: String) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	var l := Label.new(); l.text = txt
	l.add_theme_font_override("font", UIStyle.slim_font())
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	vb.add_child(l)
	var bar := ColorRect.new(); bar.color = UIStyle.ACCENT_SORT; bar.custom_minimum_size = Vector2(0, 2)
	vb.add_child(bar)
	return vb


func _make_meter_row(label_txt: String, min_v: float, max_v: float, step_v: float, init_v: float) -> Dictionary:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	var top := HBoxContainer.new()
	var lbl := Label.new(); lbl.text = label_txt; lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", UIStyle.mono_font()); lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	top.add_child(lbl)
	var vl := Label.new(); vl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_override("font", UIStyle.mono_font()); vl.add_theme_font_size_override("font_size", 18)
	vl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	top.add_child(vl)
	vb.add_child(top)

	# Visual segmented meter behind invisible clickable HSlider!
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, 24)
	vb.add_child(wrap)

	var seg_row := HBoxContainer.new()
	seg_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	seg_row.add_theme_constant_override("separation", 4)
	seg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(seg_row)
	var segs: Array[ColorRect] = []
	for _i in range(20):
		var cr := ColorRect.new()
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cr.color = UIStyle.ACCENT_BONE
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg_row.add_child(cr)
		segs.append(cr)

	var sl := HSlider.new()
	sl.set_anchors_preset(Control.PRESET_FULL_RECT)
	sl.min_value = min_v; sl.max_value = max_v; sl.step = step_v; sl.value = init_v
	sl.modulate = Color(1, 1, 1, 0.01)
	sl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.add_child(sl)
	return {"node": vb, "slider": sl, "label": vl, "segs": segs}


func _update_segs(segs: Array[ColorRect], val: float, min_v: float, max_v: float) -> void:
	var frac := clampf((val - min_v) / maxf(0.0001, max_v - min_v), 0.0, 1.0)
	var lit := int(round(frac * float(segs.size())))
	for i in range(segs.size()):
		segs[i].color = UIStyle.ACCENT_BONE if i < lit else Color(0.16, 0.16, 0.17)


func _style_toggle(b: Button, active: bool) -> void:
	if active:
		UIStyle.style_bone_button(b, 13, b.custom_minimum_size)
	else:
		UIStyle.style_button(b, false, 13, b.custom_minimum_size)
		var off_sb := StyleBoxFlat.new()
		off_sb.bg_color = Color(0.11, 0.11, 0.12)
		off_sb.border_color = Color(0.24, 0.23, 0.21)
		off_sb.set_border_width_all(1)
		off_sb.set_corner_radius_all(0)
		b.add_theme_stylebox_override("normal", off_sb)
		b.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)


func _sync_toggles() -> void:
	_style_toggle(_cb_off_btn, not GameState.colorblind_mode)
	_style_toggle(_cb_on_btn, GameState.colorblind_mode)
	_style_toggle(_disp_fs_btn, GameState.fullscreen_mode)
	_style_toggle(_disp_win_btn, not GameState.fullscreen_mode)


func _start_listening(action: String) -> void:
	_listening_action = action
	for act in _bind_buttons.keys():
		var b: Button = _bind_buttons[act]
		b.text = "..." if act == action else GameState.get_action_bind_label(act)


func _input(event: InputEvent) -> void:
	if _listening_action == "" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_listening_action = ""
			_refresh_binds()
			get_viewport().set_input_as_handled()
			return
		GameState.set_action_bind(_listening_action, event)
		_listening_action = ""
		_refresh_binds()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		GameState.set_action_bind(_listening_action, event)
		_listening_action = ""
		_refresh_binds()
		get_viewport().set_input_as_handled()


func _refresh_binds() -> void:
	for act in _bind_buttons.keys():
		(_bind_buttons[act] as Button).text = GameState.get_action_bind_label(act)


func _refresh_all() -> void:
	_master_slider.value = GameState.master_volume
	_master_val.text = "%d%%" % int(round(GameState.master_volume * 100.0))
	_update_segs(_master_segs, GameState.master_volume, 0.0, 2.0)
	_music_slider.value = GameState.music_volume
	_music_val.text = "%d%%" % int(round(GameState.music_volume * 100.0))
	_update_segs(_music_segs, GameState.music_volume, 0.0, 1.5)
	_sens_slider.value = GameState.mouse_sensitivity
	_sens_val.text = "%.1f" % (GameState.mouse_sensitivity * 1000.0)
	_update_segs(_sens_segs, GameState.mouse_sensitivity, 0.0008, 0.006)
	_sync_toggles()
	_refresh_binds()
