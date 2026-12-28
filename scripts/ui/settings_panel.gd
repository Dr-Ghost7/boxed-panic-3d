extends PanelContainer
class_name SettingsPanel
## Reusable monochrome Settings panel (Audio, Mouse Look, Keybinds).

signal closed()

var _master_slider: HSlider
var _master_val: Label
var _music_slider: HSlider
var _music_val: Label
var _sens_slider: HSlider
var _sens_val: Label
var _cb_btn: Button
var _disp_btn: Button
var _bind_buttons: Dictionary = {}
var _listening_action: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -280
	offset_right = 280
	offset_top = -288
	offset_bottom = 288

	add_theme_stylebox_override("panel", UIStyle.panel_style(0.96, 26, 0.26))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UIStyle.slim_font())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(title)

	var m_row := _make_slider_row("Master Volume", 0.0, 2.0, 0.05, GameState.master_volume)
	_master_slider = m_row["slider"]
	_master_val = m_row["label"]
	_master_slider.value_changed.connect(func(v: float):
		GameState.master_volume = v
		_master_val.text = "%d%%" % int(round(v * 100.0))
		GameState.apply_audio_settings()
		GameState.save_game()
	)
	_master_val.text = "%d%%" % int(round(GameState.master_volume * 100.0))
	vb.add_child(m_row["node"])

	var mu_row := _make_slider_row("Music Volume", 0.0, 1.5, 0.05, GameState.music_volume)
	_music_slider = mu_row["slider"]
	_music_val = mu_row["label"]
	_music_slider.value_changed.connect(func(v: float):
		GameState.music_volume = v
		_music_val.text = "%d%%" % int(round(v * 100.0))
		GameState.apply_audio_settings()
		GameState.save_game()
	)
	_music_val.text = "%d%%" % int(round(GameState.music_volume * 100.0))
	vb.add_child(mu_row["node"])

	var s_row := _make_slider_row("Mouse Look", 0.0008, 0.006, 0.0002, GameState.mouse_sensitivity)
	_sens_slider = s_row["slider"]
	_sens_val = s_row["label"]
	_sens_slider.value_changed.connect(func(v: float):
		GameState.mouse_sensitivity = v
		_sens_val.text = "%.1f" % (v * 1000.0)
		GameState.save_game()
	)
	_sens_val.text = "%.1f" % (GameState.mouse_sensitivity * 1000.0)
	vb.add_child(s_row["node"])

	# Colorblind Mode toggle (floating belt names + shape symbols on Belt Rules board)
	var cb_row := HBoxContainer.new()
	cb_row.add_theme_constant_override("separation", 10)
	var cb_lbl := Label.new()
	cb_lbl.text = "Colorblind Mode"
	cb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb_lbl.add_theme_font_override("font", UIStyle.body_font())
	cb_lbl.add_theme_font_size_override("font_size", 14)
	cb_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	cb_row.add_child(cb_lbl)
	_cb_btn = Button.new()
	_cb_btn.text = "ON" if GameState.colorblind_mode else "OFF"
	UIStyle.style_button(_cb_btn, false, 13, Vector2(120, 30))
	_cb_btn.pressed.connect(func():
		GameState.colorblind_mode = not GameState.colorblind_mode
		_cb_btn.text = "ON" if GameState.colorblind_mode else "OFF"
		GameState.save_game()
		GameState.emit_signal("settings_changed")
	)
	cb_row.add_child(_cb_btn)
	vb.add_child(cb_row)

	# Display Mode toggle (Fullscreen / Windowed)
	var disp_row := HBoxContainer.new()
	disp_row.add_theme_constant_override("separation", 10)
	var disp_lbl := Label.new()
	disp_lbl.text = "Display (Alt+Enter)"
	disp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disp_lbl.add_theme_font_override("font", UIStyle.body_font())
	disp_lbl.add_theme_font_size_override("font_size", 14)
	disp_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	disp_row.add_child(disp_lbl)
	_disp_btn = Button.new()
	_disp_btn.text = "FULLSCREEN" if GameState.fullscreen_mode else "WINDOWED"
	UIStyle.style_button(_disp_btn, false, 13, Vector2(120, 30))
	_disp_btn.pressed.connect(func():
		GameState.fullscreen_mode = not GameState.fullscreen_mode
		_disp_btn.text = "FULLSCREEN" if GameState.fullscreen_mode else "WINDOWED"
		GameState.apply_display_settings()
		GameState.save_game()
	)
	disp_row.add_child(_disp_btn)
	vb.add_child(disp_row)

	var sep := HSeparator.new()
	vb.add_child(sep)

	var kh := Label.new()
	kh.text = "CONTROLS"
	kh.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	kh.add_theme_font_override("font", UIStyle.slim_font())
	kh.add_theme_font_size_override("font_size", 13)
	kh.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	vb.add_child(kh)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)

	for entry in GameState.REBIND_ACTIONS:
		var act: String = entry["action"]
		var lbl := Label.new()
		lbl.text = str(entry["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", UIStyle.body_font())
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
		grid.add_child(lbl)

		var btn := Button.new()
		btn.text = GameState.get_action_bind_label(act)
		UIStyle.style_button(btn, false, 13, Vector2(180, 28))
		var act_copy: String = act
		btn.pressed.connect(func(): _start_listening(act_copy))
		grid.add_child(btn)
		_bind_buttons[act] = btn

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 4)
	vb.add_child(sp)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 14)
	vb.add_child(bottom)

	var btn_reset := Button.new()
	btn_reset.text = "RESET"
	UIStyle.style_button(btn_reset, false, 14, Vector2(150, 38))
	btn_reset.pressed.connect(func():
		_listening_action = ""
		GameState.reset_default_settings()
		_refresh_all()
	)
	bottom.add_child(btn_reset)

	var btn_done := Button.new()
	btn_done.text = "CLOSE"
	UIStyle.style_button(btn_done, false, 14, Vector2(150, 38))
	btn_done.pressed.connect(func():
		_listening_action = ""
		visible = false
		emit_signal("closed")
	)
	bottom.add_child(btn_done)


func _make_slider_row(label_txt: String, min_v: float, max_v: float, step_v: float, init_v: float) -> Dictionary:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(130, 0)
	lbl.add_theme_font_override("font", UIStyle.body_font())
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	hb.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_slider(sl)
	hb.add_child(sl)

	var vl := Label.new()
	vl.custom_minimum_size = Vector2(52, 0)
	vl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_override("font", UIStyle.slim_font())
	vl.add_theme_font_size_override("font_size", 14)
	vl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	hb.add_child(vl)
	return {"node": hb, "slider": sl, "label": vl}


func _start_listening(action: String) -> void:
	_listening_action = action
	for act in _bind_buttons.keys():
		var b: Button = _bind_buttons[act]
		b.text = "PRESS KEY" if act == action else GameState.get_action_bind_label(act)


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
	_music_slider.value = GameState.music_volume
	_music_val.text = "%d%%" % int(round(GameState.music_volume * 100.0))
	_sens_slider.value = GameState.mouse_sensitivity
	_sens_val.text = "%.1f" % (GameState.mouse_sensitivity * 1000.0)
	if _cb_btn != null:
		_cb_btn.text = "ON" if GameState.colorblind_mode else "OFF"
	if _disp_btn != null:
		_disp_btn.text = "FULLSCREEN" if GameState.fullscreen_mode else "WINDOWED"
	_refresh_binds()
