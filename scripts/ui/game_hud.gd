extends CanvasLayer
class_name GameHUD
## Clean, airy industrial HUD + flashy Glitch/Error Death Overlay.

signal briefing_finished()
signal resume_requested()
signal restart_night_requested()
signal return_menu_requested()
signal note_submitted(note_text: String)
signal note_cancelled()
signal report_closed()

var _crosshair: ColorRect
var _prompt_label: Label
var _repair_bar_bg: ColorRect
var _repair_bar_fill: ColorRect
var _clock_label: Label
var _quota_label: Label
var _cash_label: Label
var _wrong_label: Label
var _night_label: Label
var _toast_label: Label
var _status_banner: Label
var _status_banner_timer: float = 0.0
var _money_popups: Array[Dictionary] = []
var _rad_overlay: ColorRect
var _danger_overlay: ColorRect
var _bw_overlay: ColorRect
var _bw_timer: float = 0.0
var _static_overlay: ColorRect
var _black_cut_overlay: ColorRect
var _black_cut_timer: float = 0.0
var _locker_overlay: Control

var _glitch_root: Control
var _glitch_bg: ColorRect
var _glitch_bars: Array[ColorRect] = []
var _glitch_title: Label
var _glitch_code: Label
var _glitch_timer: float = 0.0
var _glitch_active: bool = false

var _briefing_panel: PanelContainer
var _briefing_speaker: Label
var _briefing_text: Label
var _briefing_lines: Array = []
var _briefing_idx: int = 0
var _briefing_active: bool = false
var _type_full_text: String = ""
var _type_shown: float = 0.0
var _type_last_char: int = 0
var _voice_cooldown: float = 0.0
var _slim_font: Font
var _dialogue_font: Font

var _pause_panel: PanelContainer
var _settings_panel: SettingsPanel
var _note_panel: PanelContainer
var _note_edit: TextEdit
var _note_count_lbl: Label
var _note_active: bool = false
var _report_panel: PanelContainer
var _report_title_lbl: Label
var _report_logo: TextureRect
var _report_body_lbl: Label
var _report_active: bool = false
var _toast_timer: float = 0.0
var _shift_card: PanelContainer
var _gear_strip: VBoxContainer
var _static_timer: float = 0.0
var _flash_alpha: float = 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_slim_font = UIStyle.slim_font()
	_dialogue_font = UIStyle.body_font()

	_rad_overlay = _make_overlay(Color(0.88, 0.78, 0.12, 0.0))
	_danger_overlay = _make_overlay(Color(1.0, 1.0, 1.0, 1.0))
	if ResourceLoader.exists("res://assets/shaders/proximity_noise.gdshader"):
		var nmat := ShaderMaterial.new()
		nmat.shader = load("res://assets/shaders/proximity_noise.gdshader")
		nmat.set_shader_parameter("intensity", 0.0)
		_danger_overlay.material = nmat
	else:
		_danger_overlay.color = Color(0.75, 0.75, 0.75, 0.0)
	_static_overlay = _make_overlay(Color(0.95, 0.95, 0.98, 0.0))
	_black_cut_overlay = _make_overlay(Color(0.0, 0.0, 0.0, 0.0))
	_bw_overlay = _make_overlay(Color(1.0, 1.0, 1.0, 1.0))
	if ResourceLoader.exists("res://assets/shaders/bw_glitch.gdshader"):
		var bwm := ShaderMaterial.new()
		bwm.shader = load("res://assets/shaders/bw_glitch.gdshader")
		bwm.set_shader_parameter("intensity", 0.0)
		_bw_overlay.material = bwm
	else:
		_bw_overlay.color = Color(0.5, 0.5, 0.5, 0.0)

	# Minimal crosshair dot
	_crosshair = ColorRect.new()
	_crosshair.size = Vector2(4, 4)
	_crosshair.color = Color(0.96, 0.96, 0.92, 0.82)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -2
	_crosshair.offset_top = -2
	_crosshair.offset_right = 2
	_crosshair.offset_bottom = 2
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)

	# Clean contextual prompt anchored bottom-middle (pulled slightly higher for comfort)
	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_label.offset_left = 120
	_prompt_label.offset_right = -120
	_prompt_label.offset_top = -84
	_prompt_label.offset_bottom = -54
	_prompt_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_override("font", _slim_font)
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_prompt_label.add_theme_constant_override("outline_size", 3)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_label)

	# Clean timed repair/unscrew progress bar positioned directly above the bottom-middle prompt
	_repair_bar_bg = ColorRect.new()
	_repair_bar_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_repair_bar_bg.offset_left = -84
	_repair_bar_bg.offset_right = 84
	_repair_bar_bg.offset_top = -102
	_repair_bar_bg.offset_bottom = -92
	_repair_bar_bg.color = Color(0.08, 0.09, 0.10, 0.85)
	_repair_bar_bg.visible = false
	_repair_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_repair_bar_bg)

	_repair_bar_fill = ColorRect.new()
	_repair_bar_fill.color = UIStyle.ACCENT_SORT
	_repair_bar_fill.size = Vector2(0, 8)
	_repair_bar_fill.position = Vector2(1, 1)
	_repair_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_repair_bar_bg.add_child(_repair_bar_fill)

	# Minimal top-left shift card
	_shift_card = PanelContainer.new()
	_shift_card.position = Vector2(22, 20)
	_shift_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := UIStyle.panel_style(0.58, 12, 0.14)
	_shift_card.add_theme_stylebox_override("panel", csb)
	add_child(_shift_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_card.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_row)

	_clock_label = _make_hud_label("22:00", 30, UIStyle.TEXT_PRIMARY)
	_clock_label.add_theme_font_override("font", UIStyle.mono_font())
	_night_label = _make_hud_label("NIGHT 1", 13, UIStyle.TEXT_MUTED)
	_night_label.add_theme_font_override("font", _slim_font)
	_night_label.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(_clock_label)
	top_row.add_child(_night_label)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 14)
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot_row)

	_quota_label = _make_hud_label("0 / 11", 15, UIStyle.TEXT_PRIMARY)
	_quota_label.add_theme_font_override("font", _slim_font)
	_cash_label = _make_hud_label("$0", 15, UIStyle.ACCENT_BONE)
	_cash_label.add_theme_font_override("font", _slim_font)
	_wrong_label = _make_hud_label("", 15, Color(1.0, 0.25, 0.25))
	_wrong_label.add_theme_font_override("font", _slim_font)
	_wrong_label.visible = false
	bot_row.add_child(_quota_label)
	bot_row.add_child(_cash_label)
	bot_row.add_child(_wrong_label)

	# Sleek right-side equipped gear strip (icon + readable uppercase label!)
	_gear_strip = VBoxContainer.new()
	_gear_strip.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_gear_strip.offset_left = -168
	_gear_strip.offset_right = -18
	_gear_strip.offset_top = -150
	_gear_strip.offset_bottom = 150
	_gear_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_gear_strip.add_theme_constant_override("separation", 6)
	_gear_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gear_strip)
	refresh_gear_hud()

	# Clear center-top notification toast (unified bone-white color, larger readable size)
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_label.offset_top = 26
	_toast_label.offset_bottom = 66
	_toast_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", _slim_font)
	_toast_label.add_theme_font_size_override("font_size", 22)
	_toast_label.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_toast_label.add_theme_constant_override("outline_size", 4)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_label)

	# Upper-middle status banner for events like "Belt Online"
	_status_banner = Label.new()
	_status_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_status_banner.offset_top = 152
	_status_banner.offset_bottom = 198
	_status_banner.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_status_banner.add_theme_font_override("font", _slim_font)
	_status_banner.add_theme_font_size_override("font_size", 26)
	_status_banner.add_theme_color_override("font_color", Color(0.28, 0.88, 0.92))
	_status_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_status_banner.add_theme_constant_override("outline_size", 4)
	_status_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_banner.modulate.a = 0.0
	add_child(_status_banner)

	_build_briefing_panel()
	_build_locker_overlay()
	_build_note_editor()
	_build_pause_panel()
	_build_glitch_overlay()


func _build_locker_overlay() -> void:
	_locker_overlay = Control.new()
	_locker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_locker_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_locker_overlay.visible = false
	add_child(_locker_overlay)
	# Heavy dark locker walls on left/right edges + horizontal vent louver slats
	var lwall := ColorRect.new()
	lwall.color = Color(0.01, 0.012, 0.014, 0.94)
	lwall.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	lwall.offset_right = 210
	lwall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_locker_overlay.add_child(lwall)
	var rwall := ColorRect.new()
	rwall.color = Color(0.01, 0.012, 0.014, 0.94)
	rwall.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	rwall.offset_left = -210
	rwall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_locker_overlay.add_child(rwall)
	for sy in [0.0, 0.16, 0.34, 0.52, 0.70, 0.86]:
		var slat := ColorRect.new()
		slat.color = Color(0.01, 0.012, 0.014, 0.92 if sy == 0.0 or sy >= 0.86 else 0.78)
		slat.anchor_left = 0.0; slat.anchor_right = 1.0
		slat.anchor_top = sy; slat.anchor_bottom = sy + (0.14 if sy == 0.0 or sy >= 0.86 else 0.075)
		slat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_locker_overlay.add_child(slat)


func set_locker_view(in_locker: bool) -> void:
	if is_instance_valid(_locker_overlay):
		_locker_overlay.visible = in_locker


func set_minimal_mode(enabled: bool) -> void:
	# Hide factory shift card & gear strip for Backrooms / Poolrooms while keeping
	# the Pause Menu, Settings, Crosshair, Prompt, and Glitchy Death Overlay!
	if is_instance_valid(_shift_card):
		_shift_card.visible = not enabled
	if is_instance_valid(_gear_strip):
		_gear_strip.visible = not enabled
	if is_instance_valid(_briefing_panel) and enabled:
		_briefing_panel.visible = false


func refresh_gear_hud(shift_screwdriver: bool = false) -> void:
	if not is_instance_valid(_gear_strip):
		return
	for c in _gear_strip.get_children():
		c.queue_free()
	var items: Array = []
	# Rush Mode uses standardized built-in kit only (never reads Story buys, never shows Straps!)
	if GameState.is_rush_mode():
		items.append(["swatter", Color(0.42, 0.80, 1.0), "ZAPPER"])
	else:
		if int(GameState.upgrades.get("lead_gloves", 0)) > 0:
			items.append(["gloves", UIStyle.TEXT_PRIMARY, "GLOVES"])
		if int(GameState.upgrades.get("heavy_straps", 0)) > 0:
			items.append(["straps", UIStyle.TEXT_PRIMARY, "STRAPS"])
		if int(GameState.upgrades.get("wide_beam", 0)) > 0:
			items.append(["light", UIStyle.TEXT_PRIMARY, "LIGHT"])
		var wl := int(GameState.upgrades.get("fast_wrench", 0))
		if wl > 0:
			items.append(["wrench", UIStyle.TEXT_PRIMARY, "WRENCH II" if wl >= 2 else "WRENCH I"])
		var bl := int(GameState.upgrades.get("heavy_boots", 0))
		if bl > 0:
			items.append(["boots", UIStyle.TEXT_PRIMARY, "BOOTS II" if bl >= 2 else "BOOTS"])
		if int(GameState.upgrades.get("arc_swatter", 0)) > 0:
			items.append(["swatter", Color(0.42, 0.80, 1.0), "ZAPPER"])
		if GameState.has_screwdriver or shift_screwdriver:
			items.append(["screwdriver", UIStyle.ACCENT_SORT, "DRIVER"])

	for it in items:
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_SHRINK_END
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.042, 0.044, 0.62)
		sb.set_border_width_all(1)
		sb.border_color = Color(it[1].r, it[1].g, it[1].b, 0.42)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 8
		sb.content_margin_right = 10
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		slot.add_theme_stylebox_override("panel", sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(row)

		var ic := UIStyle.create_gear_icon(str(it[0]), 22.0, it[1])
		ic.custom_minimum_size = Vector2(22, 22)
		row.add_child(ic)

		var tl := Label.new()
		tl.text = str(it[2])
		tl.add_theme_font_override("font", _slim_font)
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", it[1])
		tl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tl)

		_gear_strip.add_child(slot)


func _build_note_editor() -> void:
	_note_panel = PanelContainer.new()
	_note_panel.set_anchors_preset(Control.PRESET_CENTER)
	_note_panel.offset_left = -170
	_note_panel.offset_right = 170
	_note_panel.offset_top = -180
	_note_panel.offset_bottom = 175
	_note_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.96, 20, 0.24))
	_note_panel.visible = false
	add_child(_note_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_note_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "STICKY NOTE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", _slim_font)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	hdr.add_child(title)

	_note_count_lbl = Label.new()
	_note_count_lbl.text = "0 / 90"
	_note_count_lbl.add_theme_font_override("font", _slim_font)
	_note_count_lbl.add_theme_font_size_override("font_size", 12)
	_note_count_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	hdr.add_child(_note_count_lbl)

	# Warm yellow sticky-note writing surface
	_note_edit = TextEdit.new()
	_note_edit.custom_minimum_size = Vector2(280, 210)
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note_edit.placeholder_text = "Write a note..."
	_note_edit.add_theme_font_override("font", UIStyle.hand_font())
	_note_edit.add_theme_font_size_override("font_size", 24)
	_note_edit.add_theme_color_override("font_color", Color(0.11, 0.10, 0.09))
	_note_edit.add_theme_color_override("font_placeholder_color", Color(0.40, 0.36, 0.22, 0.72))
	_note_edit.add_theme_color_override("caret_color", Color(0.12, 0.10, 0.08))
	var ns := StyleBoxFlat.new()
	ns.bg_color = Color(0.87, 0.79, 0.44)
	ns.border_color = Color(0.73, 0.65, 0.30)
	ns.border_width_top = 24
	ns.border_width_left = 1
	ns.border_width_right = 1
	ns.border_width_bottom = 1
	ns.content_margin_left = 14
	ns.content_margin_right = 14
	ns.content_margin_top = 10
	ns.content_margin_bottom = 10
	ns.set_corner_radius_all(1)
	_note_edit.add_theme_stylebox_override("normal", ns)
	_note_edit.add_theme_stylebox_override("focus", ns)
	_note_edit.text_changed.connect(func():
		if _note_edit.text.length() > 90:
			var cl := _note_edit.get_caret_line()
			var cc := _note_edit.get_caret_column()
			_note_edit.text = _note_edit.text.substr(0, 90)
			_note_edit.set_caret_line(mini(cl, _note_edit.get_line_count() - 1))
			_note_edit.set_caret_column(mini(cc, _note_edit.get_line(_note_edit.get_caret_line()).length()))
		_note_count_lbl.text = "%d / 90" % _note_edit.text.length()
	)
	vb.add_child(_note_edit)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var btn_cancel := Button.new()
	btn_cancel.text = "CANCEL"
	UIStyle.style_button(btn_cancel, false, 14, Vector2(128, 36))
	btn_cancel.pressed.connect(func():
		close_note_editor()
		emit_signal("note_cancelled")
	)
	btn_row.add_child(btn_cancel)

	var btn_stick := Button.new()
	btn_stick.text = "STICK"
	UIStyle.style_button(btn_stick, false, 14, Vector2(128, 36))
	btn_stick.pressed.connect(func():
		var txt := _note_edit.text.strip_edges()
		close_note_editor()
		if txt == "":
			emit_signal("note_cancelled")
		else:
			emit_signal("note_submitted", txt)
	)
	btn_row.add_child(btn_stick)


func open_note_editor() -> void:
	_note_active = true
	_note_edit.text = ""
	_note_count_lbl.text = "0 / 90"
	_note_panel.visible = true
	_crosshair.visible = false
	_note_edit.grab_focus()


func close_note_editor() -> void:
	_note_active = false
	_note_panel.visible = false
	_crosshair.visible = true


func is_note_editor_active() -> bool:
	return _note_active


func _make_overlay(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _make_hud_label(txt: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_briefing_panel() -> void:
	_briefing_panel = PanelContainer.new()
	_briefing_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_briefing_panel.offset_left = 180
	_briefing_panel.offset_right = -180
	_briefing_panel.offset_top = -188
	_briefing_panel.offset_bottom = -42
	_briefing_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.90, 22, 0.24))
	_briefing_panel.visible = false

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_briefing_panel.add_child(vb)

	_briefing_speaker = Label.new()
	_briefing_speaker.text = "MANAGER"
	_briefing_speaker.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_briefing_speaker.add_theme_font_override("font", _slim_font)
	_briefing_speaker.add_theme_font_size_override("font_size", 22)
	_briefing_speaker.add_theme_color_override("font_color", UIStyle.ACCENT_SORT)
	vb.add_child(_briefing_speaker)

	_briefing_text = Label.new()
	_briefing_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_text.add_theme_font_override("font", _dialogue_font)
	_briefing_text.add_theme_font_size_override("font_size", 18)
	_briefing_text.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	vb.add_child(_briefing_text)

	var foot := Label.new()
	foot.text = "[E] Next"
	foot.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_theme_font_override("font", _slim_font)
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	vb.add_child(foot)

	add_child(_briefing_panel)


func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -228
	_pause_panel.offset_right = 228
	_pause_panel.offset_top = -224
	_pause_panel.offset_bottom = 224
	var psb := StyleBoxFlat.new()
	psb.bg_color = UIStyle.SORT_PANEL
	psb.border_color = Color(0.24, 0.23, 0.21, 0.95)
	psb.set_border_width_all(1)
	psb.set_content_margin_all(0)
	psb.set_corner_radius_all(0)
	_pause_panel.add_theme_stylebox_override("panel", psb)
	_pause_panel.visible = false

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	_pause_panel.add_child(outer)

	# Header band with 4 tilted S-O-R-T tiles + PAUSED
	var hdr := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.095, 0.091, 0.085, 1.0)
	hsb.border_color = Color(0.20, 0.19, 0.17, 1.0)
	hsb.border_width_bottom = 1
	hsb.set_content_margin_all(22)
	hdr.add_theme_stylebox_override("panel", hsb)
	outer.add_child(hdr)

	var hvb := VBoxContainer.new()
	hvb.alignment = BoxContainer.ALIGNMENT_CENTER
	hvb.add_theme_constant_override("separation", 10)
	hdr.add_child(hvb)

	var logo_cc := CenterContainer.new()
	logo_cc.add_child(UIStyle.create_sort_logo_tiles(38.0))
	hvb.add_child(logo_cc)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _slim_font)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color.WHITE)
	hvb.add_child(title)

	# Button stack matching exact mockup hierarchy
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_theme_constant_override("margin_top", 22)
	pad.add_theme_constant_override("margin_bottom", 22)
	outer.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pad.add_child(vb)

	var btn_resume := Button.new(); btn_resume.text = "RESUME"
	UIStyle.style_bone_button(btn_resume, 16, Vector2(0, 44))
	btn_resume.pressed.connect(func(): emit_signal("resume_requested"))
	vb.add_child(btn_resume)

	var btn_settings := _make_pause_btn("SETTINGS")
	btn_settings.custom_minimum_size = Vector2(0, 42)
	btn_settings.pressed.connect(func():
		_pause_panel.visible = false
		_settings_panel.visible = true
	)
	vb.add_child(btn_settings)

	var btn_restart := Button.new(); btn_restart.text = "RESTART"
	UIStyle.style_crimson_button(btn_restart, 16, Vector2(0, 42))
	btn_restart.pressed.connect(func(): emit_signal("restart_night_requested"))
	vb.add_child(btn_restart)

	var btn_menu := _make_pause_btn("MAIN MENU")
	btn_menu.custom_minimum_size = Vector2(0, 42)
	btn_menu.pressed.connect(func(): emit_signal("return_menu_requested"))
	vb.add_child(btn_menu)

	# Subtle red footer note
	var foot := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.068, 0.064, 0.060, 1.0)
	fsb.border_color = Color(0.20, 0.19, 0.17, 1.0)
	fsb.border_width_top = 1
	fsb.content_margin_left = 22; fsb.content_margin_right = 22
	fsb.content_margin_top = 12; fsb.content_margin_bottom = 12
	foot.add_theme_stylebox_override("panel", fsb)
	foot.add_child(UIStyle.make_red_note_footer("Restarting resets this shift."))
	outer.add_child(foot)

	add_child(_pause_panel)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.closed.connect(func():
		if get_tree().paused:
			_pause_panel.visible = true
	)
	add_child(_settings_panel)


func _body_font_or_default() -> Font:
	return _dialogue_font if _dialogue_font != null else UIStyle.body_font()


func _make_pause_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	UIStyle.style_button(b, false, 15, Vector2(0, 40))
	return b


func _build_glitch_overlay() -> void:
	_glitch_root = Control.new()
	_glitch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_root.visible = false
	add_child(_glitch_root)

	# 100% opaque deep red/dark base covering the entire game world behind the glitch!
	_glitch_bg = ColorRect.new()
	_glitch_bg.color = Color(0.26, 0.01, 0.02, 1.0)
	_glitch_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_root.add_child(_glitch_bg)

	# Horizontal glitch tear bars
	for i in range(18):
		var bar := ColorRect.new()
		bar.color = Color(1.0, 0.12, 0.15, 0.65)
		bar.size = Vector2(1280, 18)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glitch_root.add_child(bar)
		_glitch_bars.append(bar)

	# Big flashing glitch death title (Rubik Glitch OFL font bundled in assets/fonts)
	_glitch_title = Label.new()
	_glitch_title.set_anchors_preset(Control.PRESET_CENTER)
	_glitch_title.offset_left = -460
	_glitch_title.offset_right = 460
	_glitch_title.offset_top = -64
	_glitch_title.offset_bottom = 26
	_glitch_title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_glitch_title.text = "TERMINATED"
	if ResourceLoader.exists("res://assets/fonts/RubikGlitch-Regular.ttf"):
		_glitch_title.add_theme_font_override("font", load("res://assets/fonts/RubikGlitch-Regular.ttf"))
	_glitch_title.add_theme_font_size_override("font_size", 78)
	_glitch_title.add_theme_color_override("font_color", Color(1.0, 0.96, 0.96))
	_glitch_title.add_theme_color_override("font_outline_color", Color(0.88, 0.04, 0.06))
	_glitch_title.add_theme_constant_override("outline_size", 6)
	_glitch_root.add_child(_glitch_title)

	_glitch_code = Label.new()
	_glitch_code.set_anchors_preset(Control.PRESET_CENTER)
	_glitch_code.offset_left = -380
	_glitch_code.offset_right = 380
	_glitch_code.offset_top = 34
	_glitch_code.offset_bottom = 78
	_glitch_code.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_glitch_code.text = "SIGNAL LOST"
	if ResourceLoader.exists("res://assets/fonts/VT323-Regular.ttf"):
		_glitch_code.add_theme_font_override("font", load("res://assets/fonts/VT323-Regular.ttf"))
	else:
		_glitch_code.add_theme_font_override("font", _slim_font)
	_glitch_code.add_theme_font_size_override("font_size", 32)
	_glitch_code.add_theme_color_override("font_color", Color(1.0, 0.30, 0.28))
	_glitch_root.add_child(_glitch_code)


func start_briefing(lines: Array, speaker_name: String = "MANAGER") -> void:
	if lines.is_empty():
		emit_signal("briefing_finished")
		return
	_briefing_speaker.text = speaker_name
	_briefing_lines = lines.duplicate()
	_briefing_idx = 0
	_briefing_active = true
	_briefing_panel.visible = true
	AudioManager.play_sfx("res://assets/sfx/intercom_chime.wav", -6.0)
	_begin_typewriter(str(_briefing_lines[0]))


func _begin_typewriter(line: String) -> void:
	_type_full_text = line
	_type_shown = 0.0
	_type_last_char = 0
	_voice_cooldown = 0.0
	_briefing_text.text = ""


func is_briefing_active() -> bool:
	return _briefing_active


func trigger_death_glitch(err_title: String, duration: float = 1.15) -> void:
	_glitch_active = true
	_glitch_timer = duration
	_glitch_title.text = err_title
	_glitch_root.visible = true
	_crosshair.visible = false
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", 1.0)


func is_report_viewer_active() -> bool:
	return _report_active


func open_report_viewer(header_text: String, body_text: String, handwritten: bool = false) -> void:
	if _report_panel == null:
		# Portrait A4 sheet (210:297 ratio -> 460x650) with AmbientCG Paper 005 texture!
		_report_panel = PanelContainer.new()
		_report_panel.set_anchors_preset(Control.PRESET_CENTER)
		_report_panel.offset_left = -230
		_report_panel.offset_right = 230
		_report_panel.offset_top = -325
		_report_panel.offset_bottom = 325
		if ResourceLoader.exists("res://assets/textures/paper005_color.png"):
			var tsb := StyleBoxTexture.new()
			tsb.texture = load("res://assets/textures/paper005_color.png")
			tsb.modulate_color = Color(1.0, 1.0, 1.0)
			tsb.content_margin_left = 34
			tsb.content_margin_right = 34
			tsb.content_margin_top = 38
			tsb.content_margin_bottom = 30
			_report_panel.add_theme_stylebox_override("panel", tsb)
		else:
			var psb := StyleBoxFlat.new()
			psb.bg_color = Color(0.84, 0.80, 0.71, 0.98)
			psb.border_color = Color(0.22, 0.19, 0.16, 0.85)
			psb.set_border_width_all(2)
			psb.content_margin_left = 34
			psb.content_margin_right = 34
			psb.content_margin_top = 38
			psb.content_margin_bottom = 30
			_report_panel.add_theme_stylebox_override("panel", psb)
		add_child(_report_panel)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 18)
		_report_panel.add_child(vb)

		var hdr_row := HBoxContainer.new()
		hdr_row.add_theme_constant_override("separation", 12)
		vb.add_child(hdr_row)

		_report_title_lbl = Label.new()
		_report_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_report_title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_report_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_title_lbl.add_theme_font_size_override("font_size", 20)
		_report_title_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.09))
		hdr_row.add_child(_report_title_lbl)

		if ResourceLoader.exists("res://assets/textures/sort_logo.png"):
			_report_logo = TextureRect.new()
			_report_logo.texture = load("res://assets/textures/sort_logo.png")
			_report_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_report_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_report_logo.custom_minimum_size = Vector2(54, 54)
			_report_logo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			_report_logo.modulate = Color(1.0, 1.0, 1.0, 0.90)
			hdr_row.add_child(_report_logo)

		var div := ColorRect.new()
		div.color = Color(0.18, 0.15, 0.12, 0.42)
		div.custom_minimum_size = Vector2(0, 2)
		vb.add_child(div)

		_report_body_lbl = Label.new()
		_report_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_report_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_body_lbl.add_theme_font_size_override("font_size", 21)
		_report_body_lbl.add_theme_constant_override("line_spacing", 6)
		_report_body_lbl.add_theme_color_override("font_color", Color(0.11, 0.10, 0.09))
		vb.add_child(_report_body_lbl)

		var foot := Label.new()
		foot.text = "[E / ESC] Put away"
		foot.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
		foot.add_theme_font_override("font", UIStyle.mono_font())
		foot.add_theme_font_size_override("font_size", 15)
		foot.add_theme_color_override("font_color", Color(0.22, 0.19, 0.15, 0.90))
		vb.add_child(foot)

	var use_font := UIStyle.hand_font() if handwritten else UIStyle.mono_font()
	_report_title_lbl.add_theme_font_override("font", use_font)
	_report_body_lbl.add_theme_font_override("font", use_font)
	_report_title_lbl.add_theme_font_size_override("font_size", 23 if handwritten else 19)
	_report_body_lbl.add_theme_font_size_override("font_size", 23 if handwritten else 20)
	_report_title_lbl.text = header_text
	if _report_logo != null:
		var up_hdr := header_text.to_upper()
		_report_logo.visible = up_hdr.contains("S.O.R.T.") or up_hdr.contains("SORT")
	_report_body_lbl.text = body_text
	_report_panel.visible = true
	_report_active = true
	_crosshair.visible = false
	AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -8.0, 1.55)


func close_report_viewer() -> void:
	if not _report_active:
		return
	_report_active = false
	if _report_panel:
		_report_panel.visible = false
	_crosshair.visible = true
	emit_signal("report_closed")


func _unhandled_input(event: InputEvent) -> void:
	if _report_active:
		if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
			close_report_viewer()
			get_viewport().set_input_as_handled()
		return
	if _note_active:
		if event.is_action_pressed("pause"):
			close_note_editor()
			emit_signal("note_cancelled")
			get_viewport().set_input_as_handled()
		return
	if _briefing_active:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
			# If still typing, finish line immediately first (classic Undertale feel!)
			if int(_type_shown) < _type_full_text.length():
				_type_shown = float(_type_full_text.length())
				_briefing_text.text = _type_full_text
				return
			_briefing_idx += 1
			if _briefing_idx >= _briefing_lines.size():
				_briefing_active = false
				_briefing_panel.visible = false
				emit_signal("briefing_finished")
			else:
				_begin_typewriter(str(_briefing_lines[_briefing_idx]))
		return
	if _pause_panel.visible and event.is_action_pressed("pause") and not (_settings_panel and _settings_panel.visible):
		emit_signal("resume_requested")
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Undertale-style typewriter dialogue + gravelly radio voice blips!
	if _briefing_active and int(_type_shown) < _type_full_text.length():
		_type_shown = minf(float(_type_full_text.length()), _type_shown + delta * 36.0)
		var count := int(_type_shown)
		if count > _type_last_char:
			_type_last_char = count
			_briefing_text.text = _type_full_text.substr(0, count)
			var ch := _type_full_text[count - 1]
			_voice_cooldown -= delta
			if ch != " " and ch != "." and ch != "," and ch != "!" and ch != "?" and (count % 2 == 1):
				AudioManager.play_sfx("res://assets/sfx/boss_voice_blip.wav", -9.5, randf_range(0.88, 1.14))

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""

	if _status_banner_timer > 0.0:
		_status_banner_timer -= delta
		_status_banner.modulate.a = clampf(_status_banner_timer / 0.45, 0.0, 1.0)
		if _status_banner_timer <= 0.0:
			_status_banner.text = ""

	# Animate floating +$X / -$X popups right beside the total cash readout
	var i := _money_popups.size() - 1
	while i >= 0:
		var p: Dictionary = _money_popups[i]
		var lbl: Label = p["label"]
		var age: float = float(p["age"]) + delta
		var life: float = float(p["life"])
		p["age"] = age
		if age >= life or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			_money_popups.remove_at(i)
		else:
			var t := age / life
			var fade_in := clampf(t / 0.18, 0.0, 1.0)
			var fade_out := clampf((1.0 - t) / 0.35, 0.0, 1.0)
			lbl.position.y = float(p["start_y"]) - t * 34.0
			lbl.modulate.a = fade_in * fade_out
		i -= 1

	if _glitch_active:
		_glitch_timer -= delta
		# Pulse opaque crimson / near-black backdrop so the game world never bleeds through
		_glitch_bg.color = Color(0.32, 0.01, 0.02, 1.0) if randf() > 0.35 else Color(0.04, 0.0, 0.01, 1.0)
		var vp_size := get_viewport().get_visible_rect().size
		for bar in _glitch_bars:
			var col_choice: int = randi() % 4
			if col_choice == 0:
				bar.color = Color(1.0, 0.08, 0.14, randf_range(0.35, 0.90))
			elif col_choice == 1:
				bar.color = Color(0.96, 0.98, 1.0, randf_range(0.35, 0.85))
			elif col_choice == 2:
				bar.color = Color(0.08, 0.92, 1.0, randf_range(0.25, 0.72))
			else:
				bar.color = Color(0.02, 0.02, 0.02, randf_range(0.55, 0.92))
			bar.position = Vector2(randf_range(-120, 120), randf_range(0, vp_size.y))
			bar.size = Vector2(vp_size.x + randf_range(60, 220), randf_range(4, 38))
		_glitch_title.position.x = (vp_size.x - _glitch_title.size.x) * 0.5 + randf_range(-24, 24)
		_glitch_title.position.y = vp_size.y * 0.5 - 54 + randf_range(-12, 12)
		_glitch_title.visible = randf() > 0.14
		var codes := [
			"SIGNAL LOST",
			"FEED OFFLINE",
			"NO RESPONSE",
			"END OF RECORD",
		]
		if randf() < 0.35:
			_glitch_code.text = codes[randi() % codes.size()]
		if _glitch_timer <= 0.0:
			_glitch_active = false

	if _bw_timer > 0.0:
		_bw_timer = maxf(0.0, _bw_timer - delta)
		if _bw_overlay and _bw_overlay.material is ShaderMaterial:
			(_bw_overlay.material as ShaderMaterial).set_shader_parameter("intensity", clampf(_bw_timer / 0.28, 0.0, 1.0))
	elif _bw_overlay and _bw_overlay.material is ShaderMaterial:
		(_bw_overlay.material as ShaderMaterial).set_shader_parameter("intensity", 0.0)

	if _black_cut_timer > 0.0:
		_black_cut_timer = maxf(0.0, _black_cut_timer - delta)
		_black_cut_overlay.color.a = 1.0
	else:
		_black_cut_overlay.color.a = 0.0

	if _static_timer > 0.0:
		_static_timer -= delta
		_static_overlay.color = Color(randf_range(0.7, 1.0), randf_range(0.7, 1.0), randf_range(0.75, 1.0), clampf(_static_timer * 1.4, 0.0, 0.85))
	elif _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.8)
		_static_overlay.color.a = _flash_alpha
	else:
		_static_overlay.color.a = 0.0


func set_prompt(txt: String) -> void:
	_prompt_label.text = txt


func set_repair_progress(ratio: float) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	_repair_bar_bg.visible = (r > 0.005)
	_repair_bar_fill.size.x = 166.0 * r


func show_money_delta(amount: int) -> void:
	if amount == 0:
		return
	var lbl := Label.new()
	lbl.text = ("+$%d" % amount) if amount > 0 else ("-$%d" % abs(amount))
	lbl.add_theme_font_override("font", _slim_font)
	lbl.add_theme_font_size_override("font_size", 14)
	# True green for payouts, true red for deductions
	lbl.add_theme_color_override("font_color", Color(0.0, 1.0, 0.0) if amount > 0 else Color(1.0, 0.0, 0.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Anchor cleanly right next to the HUD $total readout in the top-left card
	var start_pos := Vector2(154, 62)
	if is_instance_valid(_cash_label):
		start_pos = _cash_label.global_position + Vector2(_cash_label.size.x + 12.0, 0.0)
	lbl.position = start_pos
	lbl.modulate.a = 0.0
	add_child(lbl)
	_money_popups.append({
		"label": lbl,
		"start_y": start_pos.y,
		"age": 0.0,
		"life": 1.35,
	})


func show_sort_delta(is_right: bool) -> void:
	var lbl := Label.new()
	lbl.text = "+1 RIGHT" if is_right else "+1 WRONG"
	lbl.add_theme_font_override("font", _slim_font)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.0, 1.0, 0.0) if is_right else Color(1.0, 0.0, 0.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anchor_lbl := _cash_label if is_right else _wrong_label
	var start_pos := Vector2(154, 62)
	if is_instance_valid(anchor_lbl):
		start_pos = anchor_lbl.global_position + Vector2(anchor_lbl.size.x + 12.0, 0.0)
	lbl.position = start_pos
	lbl.modulate.a = 0.0
	add_child(lbl)
	_money_popups.append({
		"label": lbl,
		"start_y": start_pos.y,
		"age": 0.0,
		"life": 1.35,
	})


func update_stats(night_title: String, clock_str: String, sorted: int, quota: int, cash: int, quota_met: bool, exit_open: bool, score_only: bool = false, wrong: int = 0) -> void:
	_night_label.text = night_title
	_clock_label.text = clock_str
	if exit_open:
		_quota_label.text = "EXIT OPEN"
		_quota_label.add_theme_color_override("font_color", UIStyle.ACCENT_SORT)
	elif quota_met:
		_quota_label.text = "DONE"
		_quota_label.add_theme_color_override("font_color", UIStyle.ACCENT_SORT)
	else:
		_quota_label.text = "%d / %d" % [sorted, quota]
		_quota_label.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	if score_only:
		_cash_label.text = "RIGHT: %d" % sorted
		_cash_label.add_theme_color_override("font_color", Color(0.25, 0.95, 0.35))
		_wrong_label.text = "WRONG: %d" % wrong
		_wrong_label.visible = true
	else:
		_cash_label.text = "$%d" % cash
		_cash_label.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
		_wrong_label.visible = false


func show_toast(msg: String, duration: float = 3.0, _col: Color = UIStyle.TEXT_PRIMARY) -> void:
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_toast_timer = duration


func show_status_banner(msg: String, duration: float = 2.2, col: Color = Color(0.28, 0.88, 0.92)) -> void:
	_status_banner.text = msg
	_status_banner.add_theme_color_override("font_color", col)
	_status_banner.modulate.a = 1.0
	_status_banner_timer = duration


func set_radiation_level(ratio: float) -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
	_rad_overlay.color.a = clampf(ratio * (0.28 + 0.14 * pulse), 0.0, 0.48)


func set_danger_level(ratio: float) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	if _danger_overlay.material is ShaderMaterial:
		(_danger_overlay.material as ShaderMaterial).set_shader_parameter("intensity", r)
	else:
		_danger_overlay.color.a = r * 0.35


func trigger_bw_glitch(duration: float = 0.42) -> void:
	_bw_timer = maxf(_bw_timer, duration)


func trigger_static(duration: float = 0.55) -> void:
	_static_timer = duration


func trigger_flash(alpha: float = 0.8) -> void:
	_flash_alpha = alpha


func trigger_blackout_cut(duration: float = 0.08) -> void:
	_black_cut_timer = maxf(_black_cut_timer, duration)
	if _black_cut_overlay:
		_black_cut_overlay.color.a = 1.0


func set_paused(paused: bool) -> void:
	_pause_panel.visible = paused
	AudioManager.set_pause_duck(paused)
	if not paused and _settings_panel:
		_settings_panel.visible = false
	_crosshair.visible = not paused
