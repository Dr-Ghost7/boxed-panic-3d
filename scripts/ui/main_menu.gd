extends Control
## Atmospheric title screen playing the user's original handmade main menu track.

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_ambience()
	AudioManager.play_music(AudioManager.MENU_MUSIC, -3.0)

	# Dark concrete industrial backdrop
	var bg := ColorRect.new()
	bg.color = Color(0.055, 0.06, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Subtle hazard stripe bar at top & bottom
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.76, 0.58, 0.14, 0.85)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 8
	add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.76, 0.58, 0.14, 0.85)
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -8
	add_child(bot_bar)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.10, 0.94)
	sb.border_color = Color(0.84, 0.66, 0.20, 0.85)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(42)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	var sub := Label.new()
	sub.text = "SUB-LEVEL 04  //  GRAVEYARD SHIFT"
	sub.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.88, 0.72, 0.28))
	vb.add_child(sub)

	var title := Label.new()
	title.text = "BOXED PANIC 3D"
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
	vb.add_child(title)

	var status := Label.new()
	if GameState.has_save:
		status.text = "Saved Progress: Night %d / %d   ·   Cash: $%d" % [GameState.current_night, GameState.MAX_NIGHT, GameState.money]
	else:
		status.text = "7 Nights. 4 Belts. Don't look at the chute."
	status.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	status.add_theme_color_override("font_color", Color(0.72, 0.76, 0.72))
	vb.add_child(status)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vb.add_child(spacer)

	if GameState.has_save:
		var btn_cont := _make_btn("CONTINUE  —  NIGHT %d" % GameState.current_night, Color(0.20, 0.44, 0.26))
		btn_cont.pressed.connect(func():
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		vb.add_child(btn_cont)

	var btn_new := _make_btn("NEW CONTRACT (NIGHT 1)", Color(0.26, 0.26, 0.30))
	btn_new.pressed.connect(func():
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	vb.add_child(btn_new)

	var settings := SettingsPanel.new()
	settings.visible = false
	add_child(settings)

	var btn_settings := _make_btn("SETTINGS", Color(0.24, 0.28, 0.34))
	btn_settings.pressed.connect(func():
		settings.visible = true
	)
	vb.add_child(btn_settings)

	var btn_quit := _make_btn("QUIT", Color(0.32, 0.14, 0.14))
	btn_quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(btn_quit)

	var foot := Label.new()
	foot.text = "WASD Move · SHIFT Sprint · E / LMB Grab & Place · G / RMB Drop · F Flashlight"
	foot.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 13)
	foot.add_theme_color_override("font_color", Color(0.58, 0.62, 0.60))
	vb.add_child(foot)


func _make_btn(label: String, bg: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(380, 48)
	b.add_theme_font_size_override("font_size", 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.84, 0.72, 0.36, 0.65)
	sb.set_border_width_all(1)
	b.add_theme_stylebox_override("normal", sb)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = bg.lightened(0.18)
	b.add_theme_stylebox_override("hover", sh)
	return b
