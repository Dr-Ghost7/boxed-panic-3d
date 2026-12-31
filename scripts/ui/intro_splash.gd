extends Control
## Atmospheric industrial-horror boot-up intro:
##   Beat 1 (0.25..4.35s): Tactile S.O.R.T. tile stamp-in followed by tilted BOXED / PANIC
##                         shipping labels slapping into frame with micro-shake and redaction bars.
##   Beat 2 (4.55..7.95s): Calm "MADE BY / Miss_StaticMoth" with gentle breathing moth avatar.
## Skippable at any moment after 0.25s with any click or keypress.

var _t: float = 0.0
var _skipping: bool = false
var _stinger_started: bool = false
var _tile_sfx_done: Array[bool] = [false, false, false, false]
var _boxed_sfx_done: bool = false
var _panic_sfx_done: bool = false
var _twitch_sfx_done: bool = false

var _stage: Control
var _tile_nodes: Array[Control] = []
var _boxed_card: Control
var _panic_card: Control
var _rule: ColorRect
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

	# Beat 1: Centered S.O.R.T. tiles + tilted BOXED / PANIC shipping labels
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -260
	_stage.offset_right = 260
	_stage.offset_top = -195
	_stage.offset_bottom = 195
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	# 4 tilted S-O-R-T tiles (centered horizontally across the 520px stage)
	var tile_sz := 58.0
	var tile_step := tile_sz * 1.12
	var tiles_w := tile_sz + tile_step * 3.0
	var start_x := (520.0 - tiles_w) * 0.5
	var defs := [
		["S", UIStyle.ACCENT_SORT, Color.WHITE, -3.5],
		["O", UIStyle.ACCENT_BONE, UIStyle.SORT_INK, 4.2],
		["R", UIStyle.SORT_SLATE, Color.WHITE, -2.2],
		["T", UIStyle.SORT_RUST, Color.WHITE, 5.0],
	]
	_tile_nodes.clear()
	for i in range(defs.size()):
		var d: Array = defs[i]
		var pad := 10.0
		var ang := float(d[3])
		var tile := UIStyle.SmoothTileCard.new()
		tile.bg_color = d[1]
		tile.card_size = Vector2(tile_sz, tile_sz)
		tile.rot_deg = ang
		tile.redact_pos = Vector2(7.0, 7.0)
		tile.redact_size = Vector2(22.0, 5.0)
		tile.size = Vector2(tile_sz + pad * 2.0, tile_sz + pad * 2.0)
		tile.position = Vector2(start_x + float(i) * tile_step - pad, 16.0 - pad)
		tile.pivot_offset = tile.size * 0.5
		tile.scale = Vector2(1.45, 1.45)
		tile.modulate.a = 0.0
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var lbl := Label.new()
		lbl.text = d[0]
		lbl.size = Vector2(tile_sz, tile_sz)
		lbl.position = Vector2(pad, pad + 3.0)
		lbl.pivot_offset = Vector2(tile_sz * 0.5, tile_sz * 0.5 - 3.0)
		lbl.rotation_degrees = ang
		lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_override("font", UIStyle.slim_font())
		lbl.add_theme_font_size_override("font_size", 40)
		lbl.add_theme_color_override("font_color", d[2])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(lbl)

		_stage.add_child(tile)
		_tile_nodes.append(tile)

	# Tilted bone BOXED shipping label with black redaction bar
	_boxed_card = _make_label_card("BOXED", UIStyle.ACCENT_BONE, UIStyle.SORT_INK, -2.6, Vector2(96, 102), Vector2(328, 104))
	_boxed_card.modulate.a = 0.0
	_stage.add_child(_boxed_card)

	# Tilted crimson PANIC shipping label with black redaction bar
	_panic_card = _make_label_card("PANIC", UIStyle.ACCENT_SORT, Color.WHITE, 2.0, Vector2(108, 214), Vector2(304, 104))
	_panic_card.modulate.a = 0.0
	_stage.add_child(_panic_card)

	# Crisp thin rule + S.O.R.T. full name beneath
	_rule = ColorRect.new()
	_rule.color = Color(UIStyle.ACCENT_SORT.r, UIStyle.ACCENT_SORT.g, UIStyle.ACCENT_SORT.b, 0.90)
	_rule.position = Vector2(260, 344)
	_rule.size = Vector2(0, 2)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_rule)

	_sub_lbl = Label.new()
	_sub_lbl.text = "SECURE OPERATIONS & RETRIEVAL TRANSIT"
	_sub_lbl.position = Vector2(0, 356)
	_sub_lbl.size = Vector2(520, 26)
	_sub_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", UIStyle.mono_font())
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", UIStyle.ACCENT_BONE)
	_sub_lbl.modulate.a = 0.0
	_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_sub_lbl)

	# Beat 2: Creator card (untouched calm contrast after the industrial title reveal)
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


func _make_label_card(word: String, bg_col: Color, fg_col: Color, rot_deg: float, pos: Vector2, sz: Vector2) -> Control:
	var pad := 18.0
	var card := UIStyle.SmoothTileCard.new()
	card.bg_color = bg_col
	card.card_size = sz
	card.rot_deg = rot_deg
	card.redact_pos = Vector2(18.0, 12.0)
	card.redact_size = Vector2(82.0, 10.0)
	card.position = pos - Vector2(pad, pad)
	card.size = sz + Vector2(pad * 2.0, pad * 2.0)
	card.pivot_offset = card.size * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl := Label.new()
	lbl.text = word
	lbl.size = sz
	lbl.position = Vector2(pad, pad + 6.0)
	lbl.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.5 - 6.0)
	lbl.rotation_degrees = rot_deg
	lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lbl.add_theme_font_override("font", UIStyle.slim_font())
	lbl.add_theme_font_size_override("font_size", 80)
	lbl.add_theme_color_override("font_color", fg_col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lbl)
	return card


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


func _stamp_ease(p: float) -> float:
	var c := clampf(p, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _process(delta: float) -> void:
	if _skipping:
		return
	_t += delta

	# Drift subtle scanlines slowly downward
	var vp_h := maxf(1.0, get_viewport_rect().size.y)
	for sl in _scanlines:
		sl.offset_top = fmod(sl.offset_top + delta * 34.0, vp_h)
		sl.offset_bottom = sl.offset_top + 2.0

	if not _stinger_started and _t >= 0.22:
		_stinger_started = true
		AudioManager.play_sfx("res://assets/sfx/startup_stinger.wav", -6.0, 1.0)

	# --- Beat 1 (0.25..4.35s): S.O.R.T. tiles stamp in -> BOXED slap -> PANIC slap ---
	var fade_out := 1.0 - clampf((_t - 3.65) / 0.70, 0.0, 1.0)
	_stage.modulate.a = fade_out if _t <= 4.35 else 0.0

	var shake_x := 0.0
	var shake_y := 0.0

	# Staggered S-O-R-T tile stamps (0.30, 0.44, 0.58, 0.72)
	for i in range(_tile_nodes.size()):
		var t_start := 0.30 + float(i) * 0.14
		var tile := _tile_nodes[i]
		if _t >= t_start:
			if not _tile_sfx_done[i]:
				_tile_sfx_done[i] = true
				AudioManager.play_sfx("res://assets/sfx/chute_clunk.wav", -14.5, 0.92 + float(i) * 0.06)
			var ep := _stamp_ease((_t - t_start) / 0.14)
			var sc := lerpf(1.48, 1.0, ep)
			tile.scale = Vector2(sc, sc)
			tile.modulate.a = clampf((_t - t_start) / 0.06, 0.0, 1.0)
			if _t < t_start + 0.06:
				shake_y += 2.5

	# BOXED bone shipping label slap (1.02s)
	if _t >= 1.02:
		if not _boxed_sfx_done:
			_boxed_sfx_done = true
			AudioManager.play_sfx("res://assets/sfx/box_drop.wav", -9.5, 0.88)
		var bp := _stamp_ease((_t - 1.02) / 0.14)
		var bsc := lerpf(1.36, 1.0, bp)
		_boxed_card.scale = Vector2(bsc, bsc)
		_boxed_card.rotation_degrees = lerpf(-3.9, 0.0, bp)
		_boxed_card.modulate.a = clampf((_t - 1.02) / 0.05, 0.0, 1.0)
		if _t < 1.12:
			var decay := 1.0 - (_t - 1.02) / 0.10
			shake_x += _rng.randf_range(-5.0, 5.0) * decay
			shake_y += _rng.randf_range(-4.0, 4.0) * decay

	# PANIC crimson shipping label heavier slap (1.36s)
	if _t >= 1.36:
		if not _panic_sfx_done:
			_panic_sfx_done = true
			AudioManager.play_sfx("res://assets/sfx/box_heavy_thud.wav", -7.5, 0.94)
		var pp := _stamp_ease((_t - 1.36) / 0.15)
		var psc := lerpf(1.42, 1.0, pp)
		_panic_card.scale = Vector2(psc, psc)
		_panic_card.rotation_degrees = lerpf(5.5, 0.0, pp)
		_panic_card.modulate.a = clampf((_t - 1.36) / 0.05, 0.0, 1.0)
		if _t < 1.50:
			var decay := 1.0 - (_t - 1.36) / 0.14
			shake_x += _rng.randf_range(-7.5, 7.5) * decay
			shake_y += _rng.randf_range(-6.0, 6.0) * decay

	# Expanding red rule & monospace S.O.R.T. full name
	var rt := _stamp_ease((_t - 1.62) / 0.55)
	var rw := lerpf(0.0, 320.0, rt)
	_rule.position.x = 260.0 - rw * 0.5
	_rule.size.x = rw
	_sub_lbl.modulate.a = clampf((_t - 1.78) / 0.45, 0.0, 1.0)

	# Single restrained mid-hold analog twitch (~2.72..2.88s)
	if _t > 2.72 and _t < 2.88:
		if not _twitch_sfx_done:
			_twitch_sfx_done = true
			AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -23.0, 1.30)
		shake_x += _rng.randf_range(-6.0, 6.0)
		_panic_card.position.x = 90.0 + _rng.randf_range(-8.0, 8.0)
		_glitch_bar.color.a = _rng.randf_range(0.08, 0.20)
		var gy := _rng.randf_range(240.0, 460.0)
		_glitch_bar.offset_top = gy
		_glitch_bar.offset_bottom = gy + _rng.randf_range(3.0, 8.0)
	else:
		_panic_card.position.x = 90.0
		_glitch_bar.color.a = 0.0

	_stage.offset_left = -260.0 + shake_x
	_stage.offset_right = 260.0 + shake_x
	_stage.offset_top = -195.0 + shake_y
	_stage.offset_bottom = 195.0 + shake_y

	# --- Beat 2 (4.55..7.95s): Calm breathing "MADE BY / Miss_StaticMoth" ---
	_creator_box.modulate.a = _envelope(_t, 4.55, 5.45, 7.05, 7.95)
	if _t >= 4.55:
		var bob := sin((_t - 4.55) * 2.0) * 4.0
		_creator_box.offset_top = -110.0 + bob
		_creator_box.offset_bottom = 110.0 + bob

	if _t >= 8.10:
		_go_to_menu()
