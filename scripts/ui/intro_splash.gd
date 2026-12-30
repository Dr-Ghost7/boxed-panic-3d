extends Control
## Atmospheric industrial-horror boot-up intro:
##   Beat 1 (0.3..4.3s): Shutter-decoded "BOXED PANIC" with chromatic ghost split,
##                       expanding amber hairline rule, subtle CRT scanlines & glitch flicker.
##   Beat 2 (4.5..7.9s): Calm "MADE BY / Miss_StaticMoth" with gentle breathing moth avatar.
## Skippable at any moment after 0.25s with any click or keypress.

const FULL_TITLE := "BOXED PANIC"
const SCRAMBLE_CHARS := "#%$&*0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var _t: float = 0.0
var _skipping: bool = false
var _hum_started: bool = false
var _lock_sfx_played: bool = false
var _glitch_sfx_played: bool = false

var _title_box: VBoxContainer
var _title_wrap: Control
var _title_main: Label
var _title_ghost_r: Label
var _title_ghost_c: Label
var _rule: ColorRect
var _logo_tex: TextureRect
var _sub_lbl: Label

var _creator_box: VBoxContainer
var _pfp_wrap: CenterContainer
var _scanlines: Array[ColorRect] = []
var _glitch_bar: ColorRect
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_music()
	AudioManager.stop_ambience()

	var bg := ColorRect.new()
	bg.color = Color(0.016, 0.017, 0.020)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Beat 1: BOXED PANIC shutter-decode + chromatic ghost split
	_title_box = VBoxContainer.new()
	_title_box.set_anchors_preset(Control.PRESET_CENTER)
	_title_box.offset_left = -380
	_title_box.offset_right = 380
	_title_box.offset_top = -125
	_title_box.offset_bottom = 125
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 14)
	_title_box.modulate.a = 0.0
	add_child(_title_box)

	if ResourceLoader.exists("res://assets/textures/sort_logo.png"):
		var logo_wrap := CenterContainer.new()
		_logo_tex = TextureRect.new()
		_logo_tex.texture = load("res://assets/textures/sort_logo.png")
		_logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_logo_tex.custom_minimum_size = Vector2(78, 78)
		logo_wrap.add_child(_logo_tex)
		_title_box.add_child(logo_wrap)

	_title_wrap = Control.new()
	_title_wrap.custom_minimum_size = Vector2(700, 74)
	_title_box.add_child(_title_wrap)

	_title_ghost_r = _make_title_label(Color(0.95, 0.16, 0.20, 0.0))
	_title_ghost_c = _make_title_label(Color(0.16, 0.88, 0.96, 0.0))
	_title_main = _make_title_label(UIStyle.TEXT_PRIMARY)
	_title_wrap.add_child(_title_ghost_r)
	_title_wrap.add_child(_title_ghost_c)
	_title_wrap.add_child(_title_main)

	_rule = ColorRect.new()
	_rule.color = Color(UIStyle.ACCENT_SORT.r, UIStyle.ACCENT_SORT.g, UIStyle.ACCENT_SORT.b, 0.86)
	_rule.custom_minimum_size = Vector2(0, 1)
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_box.add_child(_rule)

	_sub_lbl = Label.new()
	_sub_lbl.text = "S.O.R.T."
	_sub_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	_sub_lbl.modulate.a = 0.0
	_title_box.add_child(_sub_lbl)

	# Beat 2: Creator card (calm contrast after the industrial title reveal)
	_creator_box = VBoxContainer.new()
	_creator_box.set_anchors_preset(Control.PRESET_CENTER)
	_creator_box.offset_left = -220
	_creator_box.offset_right = 220
	_creator_box.offset_top = -110
	_creator_box.offset_bottom = 110
	_creator_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_creator_box.add_theme_constant_override("separation", 14)
	_creator_box.modulate.a = 0.0
	add_child(_creator_box)

	if ResourceLoader.exists("res://assets/textures/creator_pfp.png"):
		_pfp_wrap = CenterContainer.new()
		var frame := PanelContainer.new()
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.08, 0.08, 0.09)
		fsb.border_color = Color(0.90, 0.88, 0.83, 0.34)
		fsb.set_border_width_all(1)
		fsb.set_content_margin_all(4)
		fsb.set_corner_radius_all(2)
		frame.add_theme_stylebox_override("panel", fsb)

		var pfp := TextureRect.new()
		pfp.texture = load("res://assets/textures/creator_pfp.png")
		pfp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pfp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pfp.custom_minimum_size = Vector2(94, 94)
		frame.add_child(pfp)
		_pfp_wrap.add_child(frame)
		_creator_box.add_child(_pfp_wrap)

	var made_lbl := Label.new()
	made_lbl.text = "MADE BY"
	made_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	made_lbl.add_theme_font_override("font", UIStyle.slim_font())
	made_lbl.add_theme_font_size_override("font_size", 13)
	made_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	_creator_box.add_child(made_lbl)

	var name_lbl := Label.new()
	name_lbl.text = "Miss_StaticMoth"
	name_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", UIStyle.slim_font())
	name_lbl.add_theme_font_size_override("font_size", 30)
	name_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_creator_box.add_child(name_lbl)

	# Very subtle analog scanline bars & single transient glitch tear strip
	for i in range(4):
		var sl := ColorRect.new()
		sl.color = Color(1.0, 1.0, 1.0, 0.022)
		sl.set_anchors_preset(Control.PRESET_TOP_WIDE)
		sl.offset_top = float(i * 180)
		sl.offset_bottom = float(i * 180 + 2)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sl)
		_scanlines.append(sl)

	_glitch_bar = ColorRect.new()
	_glitch_bar.color = Color(0.92, 0.90, 0.85, 0.0)
	_glitch_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_glitch_bar.offset_top = 340
	_glitch_bar.offset_bottom = 346
	_glitch_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glitch_bar)


func _make_title_label(col: Color) -> Label:
	var l := Label.new()
	l.text = ""
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UIStyle.slim_font())
	l.add_theme_font_size_override("font_size", 62)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _unhandled_input(event: InputEvent) -> void:
	if _skipping or _t < 0.25:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		_go_to_menu()


func _go_to_menu() -> void:
	if _skipping:
		return
	_skipping = true
	AudioManager.stop_ambience()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _envelope(t: float, start: float, peak_in: float, hold_end: float, end: float) -> float:
	if t < start or t > end:
		return 0.0
	if t < peak_in:
		return clampf((t - start) / maxf(0.01, peak_in - start), 0.0, 1.0)
	if t <= hold_end:
		return 1.0
	return clampf((end - t) / maxf(0.01, end - hold_end), 0.0, 1.0)


func _process(delta: float) -> void:
	if _skipping:
		return
	_t += delta

	# Drift subtle scanlines slowly downward (scales to any window height)
	var vp_h := maxf(1.0, get_viewport_rect().size.y)
	for sl in _scanlines:
		sl.offset_top = fmod(sl.offset_top + delta * 34.0, vp_h)
		sl.offset_bottom = sl.offset_top + 2.0

	if not _hum_started and _t >= 0.30:
		_hum_started = true
		AudioManager.play_sfx("res://assets/sfx/startup_stinger.wav", -5.5, 1.0)

	# --- Beat 1 (0.3..4.35s): Industrial scramble/shutter reveal + chromatic snap ---
	var title_a := _envelope(_t, 0.3, 0.55, 3.45, 4.35)
	_title_box.modulate.a = title_a
	if _t >= 0.3 and _t <= 4.35:
		var decode_t := clampf((_t - 0.35) / 1.05, 0.0, 1.0)
		var locked_count := int(floor(decode_t * float(FULL_TITLE.length())))
		var shown := ""
		for i in range(FULL_TITLE.length()):
			var ch := FULL_TITLE[i]
			if ch == " " or i < locked_count:
				shown += ch
			else:
				shown += SCRAMBLE_CHARS[_rng.randi() % SCRAMBLE_CHARS.length()]
		_title_main.text = shown
		_title_ghost_r.text = shown
		_title_ghost_c.text = shown

		# Chromatic split pulls sharply together as title locks in, with rare tiny twitch
		var split_amt := (1.0 - decode_t) * 14.0
		var ghost_a := (1.0 - decode_t) * 0.58
		if decode_t >= 1.0:
			if not _lock_sfx_played:
				_lock_sfx_played = true
				AudioManager.play_sfx("res://assets/sfx/flashlight_click.wav", -14.0, 0.65)
			# Brief subtle single glitch hiccup mid-hold (~2.55s)
			if _t > 2.48 and _t < 2.66:
				if not _glitch_sfx_played:
					_glitch_sfx_played = true
					AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -22.0, 1.35)
				split_amt = _rng.randf_range(5.0, 11.0)
				ghost_a = 0.55
				_glitch_bar.color.a = _rng.randf_range(0.10, 0.24)
				var gy := _rng.randf_range(260.0, 440.0)
				_glitch_bar.offset_top = gy
				_glitch_bar.offset_bottom = gy + _rng.randf_range(3.0, 9.0)
			else:
				_glitch_bar.color.a = 0.0
				split_amt = 0.0
				ghost_a = 0.0
		else:
			_glitch_bar.color.a = 0.08 if _rng.randf() < 0.22 else 0.0
			var gy := _rng.randf_range(270.0, 430.0)
			_glitch_bar.offset_top = gy
			_glitch_bar.offset_bottom = gy + 3.0

		_title_ghost_r.position.x = split_amt
		_title_ghost_c.position.x = -split_amt
		_title_ghost_r.add_theme_color_override("font_color", Color(0.95, 0.16, 0.20, ghost_a))
		_title_ghost_c.add_theme_color_override("font_color", Color(0.16, 0.88, 0.96, ghost_a))

		# Expanding amber rule & S.O.R.T. subtitle ease in right after lock
		var rt := clampf((_t - 1.15) / 0.95, 0.0, 1.0)
		_rule.custom_minimum_size.x = lerpf(0.0, 260.0, 1.0 - pow(1.0 - rt, 3.0))
		_sub_lbl.modulate.a = clampf((_t - 1.45) / 0.65, 0.0, 1.0)
		if _logo_tex != null:
			_logo_tex.modulate.a = clampf((_t - 0.85) / 0.70, 0.0, 1.0)
	else:
		_glitch_bar.color.a = 0.0

	# --- Beat 2 (4.55..7.95s): Calm breathing "MADE BY / Miss_StaticMoth" ---
	_creator_box.modulate.a = _envelope(_t, 4.55, 5.45, 7.05, 7.95)
	if _t >= 4.55:
		var bob := sin((_t - 4.55) * 2.0) * 4.0
		_creator_box.offset_top = -110.0 + bob
		_creator_box.offset_bottom = 110.0 + bob

	if _t >= 8.10:
		_go_to_menu()
