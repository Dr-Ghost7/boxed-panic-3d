extends Control
## Between-shift screen: shows victory/failure summary and a dead-simple
## 1-row gear shop (only 4 practical upgrades + 2 small locker trinkets).

var _cash_label: Label
var _shop_grid: GridContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_ambience()
	AudioManager.play_music(AudioManager.MENU_MUSIC, -10.0)

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.065)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.10, 0.96)
	sb.border_color = Color(0.32, 0.88, 0.44) if GameState.last_shift_won else Color(0.88, 0.25, 0.22)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(30)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = GameState.end_reason_title
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56) if GameState.last_shift_won else Color(0.96, 0.36, 0.32))
	vb.add_child(title)

	var body := Label.new()
	body.text = GameState.end_reason_body
	body.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(0.88, 0.88, 0.84))
	vb.add_child(body)

	if not GameState.last_shift_won:
		var err_tag := Label.new()
		err_tag.text = "SYSTEM STATUS: ERR_0x04  //  SHIFT RESET TO 22:00"
		err_tag.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		err_tag.add_theme_font_size_override("font_size", 14)
		err_tag.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
		vb.add_child(err_tag)

	if GameState.last_shift_won and not GameState.last_shift_summary.is_empty():
		var s := GameState.last_shift_summary
		var stats := Label.new()
		stats.text = "Sorted: %d / %d   ·   Gross: $%d   ·   Penalties: -$%d   ·   Net Pay: $%d   ·   Incinerated: %d" % [
			int(s.get("sorted", 0)), int(s.get("quota", 0)), int(s.get("gross_pay", 0)),
			int(s.get("penalties", 0)), int(s.get("net_pay", 0)), int(s.get("trash_count", 0))
		]
		stats.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		stats.add_theme_font_size_override("font_size", 16)
		stats.add_theme_color_override("font_color", Color(0.76, 0.90, 0.78))
		vb.add_child(stats)

	_cash_label = Label.new()
	_cash_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_cash_label.add_theme_font_size_override("font_size", 22)
	_cash_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.32))
	vb.add_child(_cash_label)

	if GameState.last_shift_won and not GameState.campaign_completed:
		var shop_hdr := Label.new()
		shop_hdr.text = "BREAK-ROOM LOCKER  //  SIMPLE UPGRADES (OPTIONAL)"
		shop_hdr.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		shop_hdr.add_theme_font_size_override("font_size", 14)
		shop_hdr.add_theme_color_override("font_color", Color(0.75, 0.75, 0.70))
		vb.add_child(shop_hdr)

		_shop_grid = GridContainer.new()
		_shop_grid.columns = 3
		_shop_grid.add_theme_constant_override("h_separation", 12)
		_shop_grid.add_theme_constant_override("v_separation", 12)
		vb.add_child(_shop_grid)
		_rebuild_shop()

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)

	if GameState.campaign_completed and GameState.last_shift_won:
		var btn_replay := Button.new()
		btn_replay.text = "Play Again (Night 1)"
		btn_replay.custom_minimum_size = Vector2(220, 44)
		btn_replay.pressed.connect(func():
			GameState.reset_new_run()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		row.add_child(btn_replay)
	else:
		var btn_next := Button.new()
		btn_next.text = ("Start Night %d" % GameState.current_night) if GameState.last_shift_won else ("Retry Night %d" % GameState.current_night)
		btn_next.custom_minimum_size = Vector2(220, 44)
		btn_next.pressed.connect(func():
			GameState.clear_dream_snapshot()
			get_tree().change_scene_to_file("res://scenes/game_level.tscn")
		)
		row.add_child(btn_next)

	var btn_menu := Button.new()
	btn_menu.text = "Main Menu"
	btn_menu.custom_minimum_size = Vector2(160, 44)
	btn_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	row.add_child(btn_menu)

	_update_cash_label()


func _update_cash_label() -> void:
	_cash_label.text = "BANKED CASH: $%d" % GameState.money


func _rebuild_shop() -> void:
	for c in _shop_grid.get_children():
		c.queue_free()

	for item in GameState.SHOP_ITEMS:
		var id: String = item["id"]
		var lvl: int = int(GameState.upgrades.get(id, 0))
		var max_lvl: int = int(item["max_level"])
		var cost: int = GameState.get_upgrade_cost(id)

		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(220, 120)
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.11, 0.12, 0.14)
		psb.border_color = Color(0.35, 0.38, 0.42)
		psb.set_border_width_all(1)
		psb.set_content_margin_all(10)
		pc.add_theme_stylebox_override("panel", psb)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 6)
		pc.add_child(ivb)

		var nm := Label.new()
		nm.text = "%s (%d/%d)" % [item["name"], lvl, max_lvl]
		nm.add_theme_font_size_override("font_size", 15)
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
			btn.pressed.connect(func():
				if GameState.try_buy_upgrade(id):
					AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0)
					_update_cash_label()
					_rebuild_shop()
			)
		ivb.add_child(btn)
		_shop_grid.add_child(pc)
