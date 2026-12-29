extends Control
## Between-shift screen with crisp monochrome receipt layout and unified button style.

var _cash_label: Label
var _shop_tabs_slot: HBoxContainer
var _shop_grid: GridContainer
var _shop_pad_slot: VBoxContainer
var _shop_tab: String = "utility"


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_ambience()
	AudioManager.play_music(AudioManager.MENU_MUSIC, -10.0)

	var bg := ColorRect.new()
	bg.color = Color(0.032, 0.034, 0.038)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", UIStyle.panel_style(0.96, 20, 0.26))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	card.add_child(vb)

	var title := Label.new()
	title.text = GameState.end_reason_title
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	if not GameState.last_shift_won and ResourceLoader.exists("res://assets/fonts/RubikGlitch-Regular.ttf"):
		title.add_theme_font_override("font", load("res://assets/fonts/RubikGlitch-Regular.ttf"))
		title.add_theme_font_size_override("font_size", 56)
		title.add_theme_color_override("font_color", Color(0.92, 0.14, 0.16))
	else:
		title.add_theme_font_override("font", UIStyle.slim_font())
		title.add_theme_font_size_override("font_size", 30)
		title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(title)

	var body := Label.new()
	body.text = GameState.end_reason_body
	body.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not GameState.last_shift_won and ResourceLoader.exists("res://assets/fonts/VT323-Regular.ttf"):
		body.add_theme_font_override("font", load("res://assets/fonts/VT323-Regular.ttf"))
		body.add_theme_font_size_override("font_size", 26)
		body.add_theme_color_override("font_color", Color(0.88, 0.84, 0.80))
	else:
		body.add_theme_font_override("font", UIStyle.body_font())
		body.add_theme_font_size_override("font_size", 16)
		body.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	vb.add_child(body)

	var is_mode_run := (GameState.game_mode == "relax" or GameState.game_mode == "rush")
	if not GameState.last_shift_won and not is_mode_run:
		var err_tag := Label.new()
		err_tag.text = "Shift reset to 22:00."
		err_tag.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		if ResourceLoader.exists("res://assets/fonts/VT323-Regular.ttf"):
			err_tag.add_theme_font_override("font", load("res://assets/fonts/VT323-Regular.ttf"))
			err_tag.add_theme_font_size_override("font_size", 20)
		else:
			err_tag.add_theme_font_override("font", UIStyle.slim_font())
			err_tag.add_theme_font_size_override("font_size", 13)
		err_tag.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
		vb.add_child(err_tag)

	if GameState.last_shift_won and not GameState.last_shift_summary.is_empty():
		var s := GameState.last_shift_summary
		vb.add_child(UIStyle.hairline_divider(0.18))
		var pairs: Array = []
		if GameState.game_mode == "relax":
			pairs = [
				["SORTED", "%d" % int(s.get("sorted", 0))],
				["BEST", "%d" % int(s.get("best_sorted", 0))],
			]
		elif GameState.game_mode == "rush":
			var ts := float(s.get("time_sec", 0.0))
			var bt := float(s.get("best_time", 0.0))
			pairs = [
				["TIME", "%d:%02d" % [int(ts) / 60, int(ts) % 60]],
				["BEST TIME", "%d:%02d" % [int(bt) / 60, int(bt) % 60]],
			]
		else:
			pairs = [
				["SORTED", "%d / %d" % [int(s.get("sorted", 0)), int(s.get("quota", 0))]],
				["GROSS PAY", "$%d" % int(s.get("gross_pay", 0))],
				["PENALTIES", "-$%d" % int(s.get("penalties", 0))],
				["NET PAY", "$%d" % int(s.get("net_pay", 0))],
			]
		var sg := GridContainer.new()
		sg.columns = pairs.size()
		sg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sg.add_theme_constant_override("h_separation", 24)
		sg.add_theme_constant_override("v_separation", 2)
		vb.add_child(sg)
		for p in pairs:
			var k := Label.new()
			k.text = p[0]
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			k.add_theme_font_override("font", UIStyle.slim_font())
			k.add_theme_font_size_override("font_size", 12)
			k.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
			k.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
			sg.add_child(k)
		for p in pairs:
			var v := Label.new()
			v.text = p[1]
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_font_override("font", UIStyle.mono_font())
			v.add_theme_font_size_override("font_size", 28)
			v.add_theme_color_override("font_color", UIStyle.ACCENT_BONE if (p[0] == "NET PAY" or p[0] == "BEST" or p[0] == "BEST TIME") else UIStyle.TEXT_PRIMARY)
			v.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
			sg.add_child(v)
		vb.add_child(UIStyle.hairline_divider(0.18))

	_cash_label = Label.new()
	_cash_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_cash_label.add_theme_font_override("font", UIStyle.slim_font())
	_cash_label.add_theme_font_size_override("font_size", 19)
	_cash_label.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	_cash_label.visible = not is_mode_run
	vb.add_child(_cash_label)

	if GameState.last_shift_won and not GameState.campaign_completed and not is_mode_run:
		var shop_hdr := Label.new()
		shop_hdr.text = "SHOP"
		shop_hdr.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		shop_hdr.add_theme_font_override("font", UIStyle.slim_font())
		shop_hdr.add_theme_font_size_override("font_size", 13)
		shop_hdr.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
		vb.add_child(shop_hdr)

		_shop_tabs_slot = HBoxContainer.new()
		_shop_tabs_slot.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(_shop_tabs_slot)

		_shop_grid = GridContainer.new()
		_shop_grid.columns = 3
		_shop_grid.add_theme_constant_override("h_separation", 10)
		_shop_grid.add_theme_constant_override("v_separation", 8)
		vb.add_child(_shop_grid)

		_shop_pad_slot = VBoxContainer.new()
		vb.add_child(_shop_pad_slot)
		_rebuild_shop()

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	if is_mode_run:
		var btn_again := Button.new()
		btn_again.text = "PLAY AGAIN" if GameState.last_shift_won else "RETRY"
		UIStyle.style_button(btn_again, false, 15, Vector2(190, 42))
		btn_again.pressed.connect(func():
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		row.add_child(btn_again)
	elif GameState.campaign_completed and GameState.last_shift_won:
		var btn_replay := Button.new()
		btn_replay.text = "NEW SHIFT"
		UIStyle.style_button(btn_replay, false, 15, Vector2(190, 42))
		btn_replay.pressed.connect(func():
			GameState.reset_new_run()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		row.add_child(btn_replay)
	else:
		var btn_next := Button.new()
		btn_next.text = ("NIGHT %d" % GameState.current_night) if GameState.last_shift_won else "RETRY"
		UIStyle.style_button(btn_next, false, 15, Vector2(190, 42))
		btn_next.pressed.connect(func():
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		row.add_child(btn_next)

	var btn_menu := Button.new()
	btn_menu.text = "MAIN MENU"
	UIStyle.style_button(btn_menu, false, 15, Vector2(170, 42))
	btn_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	row.add_child(btn_menu)

	_update_cash_label()


func _update_cash_label() -> void:
	_cash_label.text = "BALANCE  $%d" % GameState.money


func _rebuild_shop() -> void:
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
				_update_cash_label()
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
				_update_cash_label()
				_rebuild_shop()
		)
		_shop_pad_slot.add_child(pad_bar)
