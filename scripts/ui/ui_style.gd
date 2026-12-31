class_name UIStyle
extends RefCounted
## Unified monochrome industrial UI theme inspired by Control, Signalis & Alien: Isolation.
## Single-color flat buttons, hairline bone borders, crisp inverted hover, restrained typography.

const BG_PANEL := Color(0.052, 0.054, 0.060, 0.92)
const BG_BTN := Color(0.088, 0.092, 0.100, 0.90)
const BG_BTN_HOVER := Color(0.90, 0.88, 0.83, 0.96)
const BG_BTN_PRESS := Color(0.73, 0.71, 0.66, 0.96)
const BG_BTN_DISABLED := Color(0.065, 0.068, 0.074, 0.50)

const TEXT_PRIMARY := Color(0.92, 0.91, 0.87)
const TEXT_MUTED := Color(0.58, 0.58, 0.54)
const TEXT_DARK := Color(0.055, 0.058, 0.064)

const BORDER_HAIRLINE := Color(0.90, 0.88, 0.83, 0.18)
const BORDER_PANEL := Color(0.90, 0.88, 0.83, 0.24)
const BORDER_HOVER := Color(0.92, 0.91, 0.87, 0.92)

const ACCENT_SORT := Color(0.56, 0.067, 0.082)   # S.O.R.T. logo crimson (#8f1115)
const ACCENT_BONE := Color(0.867, 0.835, 0.753)  # S.O.R.T. logo parchment bone (#ddd5c0)
const SORT_SLATE := Color(0.149, 0.157, 0.169)   # S.O.R.T. muted slate (#26282b)
const SORT_RUST := Color(0.30, 0.086, 0.063)     # S.O.R.T. dark rust (#4d1610)
const SORT_INK := Color(0.067, 0.063, 0.055)     # Deep label ink (#11100e)
const SORT_PANEL := Color(0.063, 0.059, 0.055, 0.98)
const SORT_RED_NOTE := Color(0.86, 0.24, 0.22)

static var _cached_slim: Font
static var _cached_body: Font
static var _cached_mono: Font
static var _cached_hand: Font


static func slim_font() -> Font:
	if _cached_slim == null:
		if ResourceLoader.exists("res://assets/fonts/BarlowCondensed-SemiBold.ttf"):
			_cached_slim = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Bahnschrift", "Arial Narrow", "Consolas"])
			_cached_slim = sf
	return _cached_slim


static func body_font() -> Font:
	if _cached_body == null:
		if ResourceLoader.exists("res://assets/fonts/IBMPlexSans-Regular.ttf"):
			_cached_body = load("res://assets/fonts/IBMPlexSans-Regular.ttf")
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Segoe UI", "Calibri", "Arial"])
			_cached_body = sf
	return _cached_body


static func mono_font() -> Font:
	if _cached_mono == null:
		if ResourceLoader.exists("res://assets/fonts/VT323-Regular.ttf"):
			_cached_mono = load("res://assets/fonts/VT323-Regular.ttf")
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Consolas", "Courier New"])
			_cached_mono = sf
	return _cached_mono


static func hand_font() -> Font:
	if _cached_hand == null:
		if ResourceLoader.exists("res://assets/fonts/PatrickHand-Regular.ttf"):
			_cached_hand = load("res://assets/fonts/PatrickHand-Regular.ttf")
		else:
			_cached_hand = body_font()
	return _cached_hand


static func panel_style(alpha: float = 0.94, pad: int = 24, border_alpha: float = 0.24) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.056, 0.054, 0.050, alpha)
	sb.border_color = Color(0.86, 0.82, 0.74, border_alpha)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(pad)
	sb.set_corner_radius_all(4)
	return sb


static func style_button(b: Button, left_align: bool = false, font_size: int = 15, min_size: Vector2 = Vector2.ZERO) -> void:
	if min_size != Vector2.ZERO:
		b.custom_minimum_size = min_size
	b.alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT if left_align else HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", slim_font())
	b.add_theme_font_size_override("font_size", font_size)

	b.add_theme_color_override("font_color", TEXT_PRIMARY)
	b.add_theme_color_override("font_hover_color", TEXT_DARK)
	b.add_theme_color_override("font_pressed_color", TEXT_DARK)
	b.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	b.add_theme_color_override("font_disabled_color", TEXT_MUTED)

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.10, 0.10, 0.105, 0.94)
	norm.border_color = Color(0.86, 0.82, 0.74, 0.28)
	norm.set_border_width_all(1)
	norm.content_margin_left = 18 if left_align else 14
	norm.content_margin_right = 14
	norm.content_margin_top = 8
	norm.content_margin_bottom = 8
	norm.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", norm)

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = BG_BTN_HOVER
	hov.border_color = BORDER_HOVER
	b.add_theme_stylebox_override("hover", hov)

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = BG_BTN_PRESS
	prs.border_color = BORDER_HOVER
	b.add_theme_stylebox_override("pressed", prs)

	var dis := norm.duplicate() as StyleBoxFlat
	dis.bg_color = BG_BTN_DISABLED
	dis.border_color = Color(0.90, 0.88, 0.83, 0.08)
	b.add_theme_stylebox_override("disabled", dis)

	var foc := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("focus", foc)


static func style_slider(sl: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.20, 0.21, 0.23, 0.90)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	track.set_corner_radius_all(1)
	sl.add_theme_stylebox_override("slider", track)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.88, 0.86, 0.80, 0.92)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	fill.set_corner_radius_all(1)
	sl.add_theme_stylebox_override("grabber_area", fill)

	var fill_h := fill.duplicate() as StyleBoxFlat
	fill_h.bg_color = ACCENT_SORT
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_h)


static func hairline_divider(alpha: float = 0.14) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.90, 0.88, 0.83, alpha)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


class SmoothTileCard extends Control:
	var bg_color: Color = Color.WHITE
	var card_size: Vector2 = Vector2(40, 40)
	var rot_deg: float = 0.0
	var redact_pos: Vector2 = Vector2.ZERO
	var redact_size: Vector2 = Vector2.ZERO

	func _rotate_rect_pts(cx: Vector2, half: Vector2, rad: float) -> PackedVector2Array:
		var c := cos(rad)
		var s := sin(rad)
		var local := [
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y),
		]
		var out := PackedVector2Array()
		for p in local:
			out.append(cx + Vector2(p.x * c - p.y * s, p.x * s + p.y * c))
		return out

	func _draw_aa_poly(pts: PackedVector2Array, col: Color, aa_w: float = 1.6) -> void:
		draw_colored_polygon(pts, col)
		var closed := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		draw_polyline(closed, col, aa_w, true)

	func _draw() -> void:
		var rad := deg_to_rad(rot_deg)
		var center := size * 0.5
		var half := card_size * 0.5
		_draw_aa_poly(_rotate_rect_pts(center, half, rad), bg_color, 1.5)
		if redact_size.x > 0.0 and redact_size.y > 0.0:
			var c := cos(rad)
			var s := sin(rad)
			var r_local := (redact_pos + redact_size * 0.5) - half
			var r_center := center + Vector2(r_local.x * c - r_local.y * s, r_local.x * s + r_local.y * c)
			_draw_aa_poly(_rotate_rect_pts(r_center, redact_size * 0.5, rad), Color(0.03, 0.03, 0.03), 1.2)


static func create_sort_logo_tiles(tile_sz: float = 42.0, straight: bool = false) -> Control:
	# 4 S-O-R-T shipping-label tiles with black redaction bars and anti-aliased rotated edges.
	var step := tile_sz * (1.14 if straight else 1.07)
	var pad := ceilf(tile_sz * 0.14) + 2.0
	var total_w := tile_sz + step * 3.0 + pad * 2.0
	var total_h := tile_sz + pad * 2.0
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(total_w, total_h)
	wrap.size = Vector2(total_w, total_h)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var defs := [
		["S", ACCENT_SORT, Color.WHITE, 0.0 if straight else -3.5, 0.0],
		["O", ACCENT_BONE, SORT_INK, 0.0 if straight else 4.5, 1.0],
		["R", SORT_SLATE, Color.WHITE, 0.0 if straight else -2.0, 2.0],
		["T", SORT_RUST, Color.WHITE, 0.0 if straight else 5.5, 3.0],
	]
	for d in defs:
		var ang := float(d[3])
		var tile := SmoothTileCard.new()
		tile.bg_color = d[1]
		tile.card_size = Vector2(tile_sz, tile_sz)
		tile.rot_deg = ang
		tile.redact_pos = Vector2(tile_sz * 0.12, tile_sz * 0.12)
		tile.redact_size = Vector2(tile_sz * 0.36, maxf(2.0, tile_sz * 0.09))
		tile.size = Vector2(tile_sz + pad * 2.0, tile_sz + pad * 2.0)
		tile.position = Vector2(float(d[4]) * step, 0.0)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var lbl := Label.new()
		lbl.text = d[0]
		lbl.size = Vector2(tile_sz, tile_sz)
		lbl.position = Vector2(pad, pad + tile_sz * 0.05)
		lbl.pivot_offset = Vector2(tile_sz * 0.5, tile_sz * 0.5 - tile_sz * 0.05)
		lbl.rotation_degrees = ang
		lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_override("font", slim_font())
		lbl.add_theme_font_size_override("font_size", int(tile_sz * 0.68))
		lbl.add_theme_color_override("font_color", d[2])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(lbl)
		wrap.add_child(tile)
	return wrap


static func style_bone_button(b: Button, font_size: int = 16, min_size: Vector2 = Vector2.ZERO) -> void:
	style_button(b, false, font_size, min_size)
	var norm := StyleBoxFlat.new()
	norm.bg_color = ACCENT_BONE
	norm.border_color = ACCENT_BONE
	norm.set_border_width_all(1)
	norm.content_margin_left = 14; norm.content_margin_right = 14
	norm.content_margin_top = 8; norm.content_margin_bottom = 8
	norm.set_corner_radius_all(0)
	b.add_theme_stylebox_override("normal", norm)
	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.95, 0.92, 0.85)
	b.add_theme_stylebox_override("hover", hov)
	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(0.76, 0.72, 0.63)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_color_override("font_color", SORT_INK)
	b.add_theme_color_override("font_hover_color", SORT_INK)
	b.add_theme_color_override("font_pressed_color", SORT_INK)
	b.add_theme_color_override("font_focus_color", SORT_INK)


static func style_crimson_button(b: Button, font_size: int = 16, min_size: Vector2 = Vector2.ZERO) -> void:
	style_button(b, false, font_size, min_size)
	var norm := StyleBoxFlat.new()
	norm.bg_color = ACCENT_SORT
	norm.border_color = Color(0.72, 0.14, 0.16)
	norm.set_border_width_all(1)
	norm.content_margin_left = 14; norm.content_margin_right = 14
	norm.content_margin_top = 8; norm.content_margin_bottom = 8
	norm.set_corner_radius_all(0)
	b.add_theme_stylebox_override("normal", norm)
	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.68, 0.10, 0.12)
	b.add_theme_stylebox_override("hover", hov)
	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(0.42, 0.05, 0.06)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)


static func make_red_note_footer(note_text: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sq := ColorRect.new()
	sq.color = ACCENT_SORT
	sq.custom_minimum_size = Vector2(9, 9)
	sq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sq)
	var lbl := Label.new()
	lbl.text = note_text
	lbl.add_theme_font_override("font", mono_font())
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", SORT_RED_NOTE)
	hb.add_child(lbl)
	return hb


static func build_shop_tabs(active_tab: String, on_select: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 2)
	for pair in [["utility", "UTILITY"], ["decor", "DECOR"]]:
		var key: String = pair[0]
		var label_txt: String = pair[1]
		var is_active := (key == active_tab)
		var b := Button.new()
		b.text = label_txt
		style_button(b, false, 15, Vector2(146, 36))
		if is_active:
			var act := StyleBoxFlat.new()
			act.bg_color = ACCENT_BONE
			act.set_border_width_all(0)
			act.content_margin_left = 14; act.content_margin_right = 14
			act.content_margin_top = 6; act.content_margin_bottom = 6
			act.set_corner_radius_all(0)
			b.add_theme_stylebox_override("normal", act)
			b.add_theme_stylebox_override("hover", act)
			b.add_theme_color_override("font_color", SORT_INK)
			b.add_theme_color_override("font_hover_color", SORT_INK)
			b.add_theme_color_override("font_focus_color", SORT_INK)
		else:
			var inact := StyleBoxFlat.new()
			inact.bg_color = SORT_SLATE
			inact.set_border_width_all(0)
			inact.content_margin_left = 14; inact.content_margin_right = 14
			inact.content_margin_top = 6; inact.content_margin_bottom = 6
			inact.set_corner_radius_all(0)
			b.add_theme_stylebox_override("normal", inact)
			b.add_theme_color_override("font_color", Color(0.62, 0.61, 0.58))
		var k_copy := key
		b.pressed.connect(func():
			if on_select.is_valid():
				on_select.call(k_copy)
		)
		row.add_child(b)
	return row


static func build_shop_card(item: Dictionary, lvl: int, max_lvl: int, cost: int, can_afford: bool, on_buy: Callable, extra_action_text: String = "", on_extra: Callable = Callable(), code_label: String = "", card_size: Vector2 = Vector2(252, 168)) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = card_size
	var is_owned := (cost < 0)
	var is_compact := card_size.y < 150.0
	var psb := StyleBoxFlat.new()
	if is_owned:
		psb.bg_color = Color(0.082, 0.079, 0.075, 0.96)
		psb.border_color = Color(0.32, 0.31, 0.28, 0.65)
		psb.set_border_width_all(1)
	else:
		psb.bg_color = ACCENT_BONE
		psb.border_color = Color(0.68, 0.64, 0.56, 0.45)
		psb.set_border_width_all(1)
	psb.content_margin_left = 12 if is_compact else 16
	psb.content_margin_right = 12 if is_compact else 16
	psb.content_margin_top = 10 if is_compact else 14
	psb.content_margin_bottom = 10 if is_compact else 14
	psb.set_corner_radius_all(0)
	pc.add_theme_stylebox_override("panel", psb)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 4 if is_compact else 6)
	pc.add_child(ivb)

	# Top row: black redaction bar (left) + monospace item code U-01 / LVL (right)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	ivb.add_child(top_bar)

	var redact := ColorRect.new()
	redact.color = Color(0.05, 0.05, 0.05) if not is_owned else Color(0.03, 0.03, 0.03)
	redact.custom_minimum_size = Vector2(54, 11)
	redact.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(redact)

	var sp_top := Control.new()
	sp_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp_top)

	var meta_txt := code_label
	if max_lvl > 1:
		meta_txt = ("%s  LVL %d / %d" % [code_label, lvl, max_lvl]) if code_label != "" else ("LVL %d / %d" % [lvl, max_lvl])
	if meta_txt != "":
		var code_lbl := Label.new()
		code_lbl.text = meta_txt
		code_lbl.add_theme_font_override("font", mono_font())
		code_lbl.add_theme_font_size_override("font_size", 15)
		code_lbl.add_theme_color_override("font_color", Color(0.55, 0.53, 0.49) if is_owned else Color(0.28, 0.25, 0.22))
		top_bar.add_child(code_lbl)

	# Bold item name
	var nm := Label.new()
	nm.text = str(item["name"]).to_upper()
	nm.add_theme_font_override("font", slim_font())
	nm.add_theme_font_size_override("font_size", 21)
	nm.add_theme_color_override("font_color", Color(0.56, 0.54, 0.50) if is_owned else SORT_INK)
	ivb.add_child(nm)

	# Monospace description
	var ds := Label.new()
	ds.text = str(item["desc"])
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ds.add_theme_font_override("font", mono_font())
	ds.add_theme_font_size_override("font_size", 16)
	ds.add_theme_color_override("font_color", Color(0.42, 0.41, 0.38) if is_owned else Color(0.22, 0.20, 0.17))
	ivb.add_child(ds)

	if is_owned:
		var bot := HBoxContainer.new()
		bot.alignment = BoxContainer.ALIGNMENT_END
		bot.add_theme_constant_override("separation", 10)
		ivb.add_child(bot)
		if extra_action_text != "" and on_extra.is_valid():
			var ebtn := Button.new()
			ebtn.text = extra_action_text
			ebtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			style_button(ebtn, false, 13, Vector2(0, 30))
			ebtn.pressed.connect(on_extra)
			bot.add_child(ebtn)
		var stamp_wrap := Control.new()
		stamp_wrap.custom_minimum_size = Vector2(96, 34)
		var stamp := PanelContainer.new()
		stamp.position = Vector2(4, 0)
		stamp.rotation_degrees = -6.0
		stamp.pivot_offset = Vector2(44, 15)
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0, 0, 0, 0)
		ssb.border_color = Color(0.84, 0.32, 0.30, 0.86)
		ssb.set_border_width_all(2)
		ssb.content_margin_left = 10; ssb.content_margin_right = 10
		ssb.content_margin_top = 2; ssb.content_margin_bottom = 2
		stamp.add_theme_stylebox_override("panel", ssb)
		var st_lbl := Label.new()
		st_lbl.text = "ISSUED"
		st_lbl.add_theme_font_override("font", slim_font())
		st_lbl.add_theme_font_size_override("font_size", 18)
		st_lbl.add_theme_color_override("font_color", Color(0.84, 0.32, 0.30, 0.90))
		stamp.add_child(st_lbl)
		stamp_wrap.add_child(stamp)
		bot.add_child(stamp_wrap)
	else:
		var btn := Button.new()
		btn.disabled = not can_afford
		btn.custom_minimum_size = Vector2(0, 38)
		style_crimson_button(btn, 16, Vector2(0, 38))
		if not can_afford:
			var dsb := StyleBoxFlat.new()
			dsb.bg_color = Color(0.28, 0.26, 0.23, 0.55)
			dsb.set_corner_radius_all(0)
			btn.add_theme_stylebox_override("disabled", dsb)
			btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48))
		var brow := HBoxContainer.new()
		brow.set_anchors_preset(Control.PRESET_FULL_RECT)
		brow.offset_left = 14; brow.offset_right = -14
		brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(brow)
		var bl := Label.new()
		bl.text = "BUY"
		bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		bl.add_theme_font_override("font", slim_font())
		bl.add_theme_font_size_override("font_size", 17)
		bl.add_theme_color_override("font_color", Color.WHITE if can_afford else Color(0.55, 0.52, 0.48))
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brow.add_child(bl)
		var pr := Label.new()
		pr.text = "$%d" % cost
		pr.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		pr.add_theme_font_override("font", mono_font())
		pr.add_theme_font_size_override("font_size", 22)
		pr.add_theme_color_override("font_color", Color.WHITE if can_afford else Color(0.55, 0.52, 0.48))
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brow.add_child(pr)
		if on_buy.is_valid():
			btn.pressed.connect(on_buy)
		ivb.add_child(btn)

	return pc


static func open_plushie_name_modal(parent: Node, on_done: Callable = Callable()) -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.01, 0.014, 0.80)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = -108
	panel.offset_bottom = 108
	panel.add_theme_stylebox_override("panel", panel_style(0.98, 24, 0.28))
	parent.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "NAME YOUR PLUSHIE"
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", slim_font())
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", TEXT_PRIMARY)
	vb.add_child(title)

	var inp := LineEdit.new()
	inp.placeholder_text = "e.g. Biscuit"
	inp.max_length = 16
	inp.text = GameState.plushie_name
	inp.alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	inp.add_theme_font_override("font", body_font())
	inp.add_theme_font_size_override("font_size", 16)
	inp.custom_minimum_size = Vector2(0, 38)
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.09, 0.094, 0.104, 0.98)
	isb.border_color = BORDER_PANEL
	isb.set_border_width_all(1)
	isb.content_margin_left = 12
	isb.content_margin_right = 12
	isb.set_corner_radius_all(2)
	inp.add_theme_stylebox_override("normal", isb)
	inp.add_theme_stylebox_override("focus", isb)
	vb.add_child(inp)

	var close_fn := func():
		panel.queue_free()
		backdrop.queue_free()
		if on_done.is_valid():
			on_done.call()

	var save_fn := func():
		GameState.set_plushie_name(inp.text)
		close_fn.call()

	inp.text_submitted.connect(func(_t): save_fn.call())

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var btn_skip := Button.new()
	btn_skip.text = "CANCEL"
	style_button(btn_skip, false, 14, Vector2(140, 36))
	btn_skip.pressed.connect(close_fn)
	row.add_child(btn_skip)

	var btn_save := Button.new()
	btn_save.text = "SAVE"
	style_button(btn_save, false, 14, Vector2(140, 36))
	btn_save.pressed.connect(save_fn)
	row.add_child(btn_save)

	inp.grab_focus()


class TrophyIcon extends Control:
	var icon_color: Color = Color(0.78, 0.22, 0.20)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := icon_color
		# Minimal crisp vector champion trophy cup!
		# Cup bowl
		var bowl := PackedVector2Array([
			Vector2(w * 0.24, h * 0.14),
			Vector2(w * 0.76, h * 0.14),
			Vector2(w * 0.68, h * 0.50),
			Vector2(w * 0.56, h * 0.60),
			Vector2(w * 0.44, h * 0.60),
			Vector2(w * 0.32, h * 0.50),
		])
		draw_colored_polygon(bowl, c)
		# Left & right handles
		draw_arc(Vector2(w * 0.24, h * 0.30), w * 0.12, PI * 0.5, PI * 1.5, 10, c, maxf(1.8, w * 0.08))
		draw_arc(Vector2(w * 0.76, h * 0.30), w * 0.12, -PI * 0.5, PI * 0.5, 10, c, maxf(1.8, w * 0.08))
		# Stem
		draw_rect(Rect2(w * 0.44, h * 0.58, w * 0.12, h * 0.18), c)
		# Base pedestal
		draw_rect(Rect2(w * 0.28, h * 0.76, w * 0.44, h * 0.12), c)


static func create_trophy_icon(sz: float, col: Color = ACCENT_SORT) -> Control:
	var t := TrophyIcon.new()
	t.custom_minimum_size = Vector2(sz, sz)
	t.size = Vector2(sz, sz)
	t.icon_color = col
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


class GearIcon extends Control:
	var gear_kind: String = "gloves"
	var tier_label: String = ""
	var icon_color: Color = Color(0.88, 0.85, 0.78, 0.90)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := icon_color
		match gear_kind:
			"gloves":
				# Minimal gauntlet/mitten silhouette
				draw_rect(Rect2(w*0.28, h*0.42, w*0.44, h*0.42), c, false, 2.0)
				draw_line(Vector2(w*0.30, h*0.42), Vector2(w*0.30, h*0.20), c, 2.0)
				draw_line(Vector2(w*0.43, h*0.42), Vector2(w*0.43, h*0.16), c, 2.0)
				draw_line(Vector2(w*0.56, h*0.42), Vector2(w*0.56, h*0.18), c, 2.0)
				draw_line(Vector2(w*0.69, h*0.42), Vector2(w*0.69, h*0.24), c, 2.0)
				draw_line(Vector2(w*0.28, h*0.62), Vector2(w*0.16, h*0.48), c, 2.2)
			"straps":
				# Shoulder-harness X straps icon
				draw_line(Vector2(w*0.20, h*0.16), Vector2(w*0.80, h*0.84), c, 2.6)
				draw_line(Vector2(w*0.80, h*0.16), Vector2(w*0.20, h*0.84), c, 2.6)
				draw_rect(Rect2(w*0.38, h*0.38, w*0.24, h*0.24), c, false, 2.0)
			"light":
				# Flashlight + beam cone icon
				draw_rect(Rect2(w*0.14, h*0.38, w*0.34, h*0.24), c, false, 2.0)
				draw_line(Vector2(w*0.48, h*0.36), Vector2(w*0.86, h*0.20), c, 1.8)
				draw_line(Vector2(w*0.48, h*0.64), Vector2(w*0.86, h*0.80), c, 1.8)
				draw_line(Vector2(w*0.56, h*0.50), Vector2(w*0.84, h*0.50), c, 1.5)
			"wrench":
				# Wrench shaft + angled head
				draw_line(Vector2(w*0.22, h*0.78), Vector2(w*0.64, h*0.36), c, 3.0)
				draw_arc(Vector2(w*0.70, h*0.30), w*0.16, 0.35, 5.2, 12, c, 2.2)
			"boots":
				# Heavy boot silhouette
				var pts := PackedVector2Array([
					Vector2(w*0.26, h*0.20),
					Vector2(w*0.52, h*0.20),
					Vector2(w*0.52, h*0.58),
					Vector2(w*0.82, h*0.64),
					Vector2(w*0.82, h*0.80),
					Vector2(w*0.24, h*0.80),
					Vector2(w*0.26, h*0.20),
				])
				draw_polyline(pts, c, 2.2)
			"swatter":
				# Electric bug zapper tennis-racket silhouette
				draw_line(Vector2(w*0.22, h*0.84), Vector2(w*0.46, h*0.60), c, 3.2)
				draw_arc(Vector2(w*0.64, h*0.38), w*0.24, 0.0, TAU, 16, c, 2.0)
				draw_line(Vector2(w*0.48, h*0.38), Vector2(w*0.80, h*0.38), c, 1.0)
				draw_line(Vector2(w*0.64, h*0.20), Vector2(w*0.64, h*0.56), c, 1.0)
			"fuse":
				# Cartridge fuse body + end caps + glowing filament zigzag
				draw_rect(Rect2(w*0.18, h*0.32, w*0.16, h*0.36), c, true)
				draw_rect(Rect2(w*0.66, h*0.32, w*0.16, h*0.36), c, true)
				draw_rect(Rect2(w*0.34, h*0.36, w*0.32, h*0.28), c, false, 1.8)
				var fpts := PackedVector2Array([
					Vector2(w*0.34, h*0.50),
					Vector2(w*0.44, h*0.41),
					Vector2(w*0.54, h*0.59),
					Vector2(w*0.66, h*0.50),
				])
				draw_polyline(fpts, c, 1.8)
			"screwdriver":
				# Diagonal Phillips screwdriver silhouette
				draw_line(Vector2(w*0.18, h*0.82), Vector2(w*0.46, h*0.54), c, 5.0)
				draw_line(Vector2(w*0.46, h*0.54), Vector2(w*0.82, h*0.18), c, 2.0)
				draw_line(Vector2(w*0.76, h*0.16), Vector2(w*0.84, h*0.24), c, 2.0)


static func create_gear_icon(kind: String, sz: float, col: Color) -> Control:
	var g := GearIcon.new()
	g.gear_kind = kind
	g.custom_minimum_size = Vector2(sz, sz)
	g.size = Vector2(sz, sz)
	g.icon_color = col
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


static func open_achievements_modal(parent: Node, on_changed: Callable = Callable()) -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.01, 0.014, 0.80)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -360
	panel.offset_right = 360
	panel.offset_top = -290
	panel.offset_bottom = 290
	panel.add_theme_stylebox_override("panel", panel_style(0.98, 24, 0.26))
	parent.add_child(panel)

	var close_fn := func():
		panel.queue_free()
		backdrop.queue_free()

	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			close_fn.call()
	)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hdr_row)
	hdr_row.add_child(create_trophy_icon(24.0, ACCENT_SORT))

	var title := Label.new()
	title.text = "ACHIEVEMENTS"
	title.add_theme_font_override("font", slim_font())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", TEXT_PRIMARY)
	hdr_row.add_child(title)

	var unlocked_n := GameState.get_unlocked_achievement_count()
	var total_n := GameState.ACHIEVEMENTS.size()
	var count_lbl := Label.new()
	count_lbl.text = "%d / %d  UNLOCKED" % [unlocked_n, total_n]
	count_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	count_lbl.add_theme_font_override("font", slim_font())
	count_lbl.add_theme_font_size_override("font_size", 14)
	count_lbl.add_theme_color_override("font_color", ACCENT_BONE)
	vb.add_child(count_lbl)

	# Steam-style progress bar
	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(0, 6)
	bar_bg.color = Color(0.16, 0.17, 0.19)
	vb.add_child(bar_bg)
	var bar_fill := ColorRect.new()
	bar_fill.color = ACCENT_SORT
	bar_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	bar_fill.anchor_right = float(unlocked_n) / maxf(1.0, float(total_n))
	bar_bg.add_child(bar_fill)

	vb.add_child(hairline_divider(0.14))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(list_vb)

	# Sort unlocked first (just like Steam), then visible locked, then hidden locked!
	var ordered: Array[Dictionary] = []
	for a in GameState.ACHIEVEMENTS:
		if GameState.is_achievement_unlocked(str(a["id"])):
			ordered.append(a)
	for a in GameState.ACHIEVEMENTS:
		if not GameState.is_achievement_unlocked(str(a["id"])) and not bool(a.get("hidden", false)):
			ordered.append(a)
	for a in GameState.ACHIEVEMENTS:
		if not GameState.is_achievement_unlocked(str(a["id"])) and bool(a.get("hidden", false)):
			ordered.append(a)

	for a in ordered:
		var aid := str(a["id"])
		var unlocked := GameState.is_achievement_unlocked(aid)
		var is_hidden := bool(a.get("hidden", false)) and not unlocked

		var row_pc := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.095, 0.098, 0.106, 0.96) if unlocked else Color(0.062, 0.064, 0.070, 0.88)
		rsb.border_color = Color(ACCENT_SORT.r, ACCENT_SORT.g, ACCENT_SORT.b, 0.55) if unlocked else Color(0.90, 0.88, 0.83, 0.10)
		rsb.set_border_width_all(1)
		rsb.content_margin_left = 14
		rsb.content_margin_right = 14
		rsb.content_margin_top = 10
		rsb.content_margin_bottom = 10
		rsb.set_corner_radius_all(2)
		row_pc.add_theme_stylebox_override("panel", rsb)
		list_vb.add_child(row_pc)

		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 14)
		row_pc.add_child(rhb)

		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(40, 40)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.16, 0.13, 0.07, 0.95) if unlocked else Color(0.08, 0.085, 0.092, 0.95)
		bsb.border_color = ACCENT_SORT if unlocked else Color(0.30, 0.30, 0.32, 0.55)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(2)
		badge.add_theme_stylebox_override("panel", bsb)
		rhb.add_child(badge)

		var bcenter := CenterContainer.new()
		badge.add_child(bcenter)
		bcenter.add_child(create_trophy_icon(22.0, ACCENT_SORT if unlocked else Color(0.34, 0.34, 0.36)))

		var tvb := VBoxContainer.new()
		tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 2)
		rhb.add_child(tvb)

		var t_lbl := Label.new()
		t_lbl.text = "???" if is_hidden else str(a["title"])
		t_lbl.add_theme_font_override("font", slim_font())
		t_lbl.add_theme_font_size_override("font_size", 16)
		t_lbl.add_theme_color_override("font_color", TEXT_PRIMARY if unlocked else Color(0.56, 0.56, 0.54))
		tvb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = "Hidden achievement." if is_hidden else str(a["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_override("font", body_font())
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", TEXT_MUTED if unlocked else Color(0.40, 0.40, 0.38))
		tvb.add_child(d_lbl)

		var st := Label.new()
		st.text = "UNLOCKED" if unlocked else "LOCKED"
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		st.add_theme_font_override("font", slim_font())
		st.add_theme_font_size_override("font_size", 12)
		st.add_theme_color_override("font_color", ACCENT_BONE if unlocked else Color(0.36, 0.36, 0.36))
		rhb.add_child(st)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var reset_btn := Button.new()
	reset_btn.text = "RESET ALL"
	style_crimson_button(reset_btn, 14, Vector2(150, 38))
	reset_btn.pressed.connect(func():
		var c_back := ColorRect.new()
		c_back.color = Color(0.0, 0.0, 0.0, 0.72)
		c_back.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(c_back)

		var c_panel := PanelContainer.new()
		c_panel.custom_minimum_size = Vector2(410, 195)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.068, 0.066, 0.064, 0.99)
		csb.border_color = Color(0.68, 0.16, 0.16, 0.85)
		csb.set_border_width_all(1)
		csb.content_margin_left = 26
		csb.content_margin_right = 26
		csb.content_margin_top = 24
		csb.content_margin_bottom = 22
		c_panel.add_theme_stylebox_override("panel", csb)
		c_panel.anchor_left = 0.5; c_panel.anchor_right = 0.5
		c_panel.anchor_top = 0.5; c_panel.anchor_bottom = 0.5
		c_panel.offset_left = -205; c_panel.offset_right = 205
		c_panel.offset_top = -98; c_panel.offset_bottom = 98
		parent.add_child(c_panel)

		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 12)
		c_panel.add_child(cvb)

		var ct := Label.new()
		ct.text = "RESET ALL ACHIEVEMENTS?"
		ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ct.add_theme_font_override("font", slim_font())
		ct.add_theme_font_size_override("font_size", 22)
		ct.add_theme_color_override("font_color", ACCENT_BONE)
		cvb.add_child(ct)

		var cd := Label.new()
		cd.text = "This clears every unlocked achievement and\nresets all progress counters to zero."
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd.add_theme_font_override("font", slim_font())
		cd.add_theme_font_size_override("font_size", 13)
		cd.add_theme_color_override("font_color", TEXT_MUTED)
		cvb.add_child(cd)

		var cr := HBoxContainer.new()
		cr.alignment = BoxContainer.ALIGNMENT_CENTER
		cr.add_theme_constant_override("separation", 12)
		cvb.add_child(cr)

		var confirm_btn := Button.new()
		confirm_btn.text = "CONFIRM RESET"
		style_crimson_button(confirm_btn, 13, Vector2(158, 38))
		confirm_btn.pressed.connect(func():
			GameState.reset_all_achievements()
			if on_changed.is_valid():
				on_changed.call()
			c_panel.queue_free()
			c_back.queue_free()
			panel.queue_free()
			backdrop.queue_free()
			open_achievements_modal(parent, on_changed)
		)
		cr.add_child(confirm_btn)

		var cancel_btn := Button.new()
		cancel_btn.text = "CANCEL"
		style_button(cancel_btn, false, 13, Vector2(138, 38))
		cancel_btn.pressed.connect(func():
			c_panel.queue_free()
			c_back.queue_free()
		)
		cr.add_child(cancel_btn)
	)
	btn_row.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	style_button(close_btn, false, 15, Vector2(150, 38))
	close_btn.pressed.connect(close_fn)
	btn_row.add_child(close_btn)


static func build_sticky_pad_bar(lvl: int, cost: int, can_afford: bool, on_buy: Callable) -> PanelContainer:
	var pc := PanelContainer.new()
	var is_owned := (cost < 0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.068, 0.071, 0.078, 0.94) if is_owned else Color(0.088, 0.092, 0.100, 0.96)
	psb.border_color = Color(0.90, 0.88, 0.83, 0.08 if is_owned else (0.28 if can_afford else 0.13))
	psb.set_border_width_all(1)
	psb.content_margin_left = 14
	psb.content_margin_right = 14
	psb.content_margin_top = 10
	psb.content_margin_bottom = 10
	psb.set_corner_radius_all(2)
	pc.add_theme_stylebox_override("panel", psb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	pc.add_child(hb)

	# Mini yellow sticky note icon swatch
	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(26, 26)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sw_sb := StyleBoxFlat.new()
	sw_sb.bg_color = Color(0.84, 0.76, 0.36) if not is_owned else Color(0.50, 0.46, 0.28)
	sw_sb.border_width_top = 6
	sw_sb.border_color = Color(0.70, 0.62, 0.26) if not is_owned else Color(0.40, 0.37, 0.22)
	sw_sb.set_corner_radius_all(1)
	swatch.add_theme_stylebox_override("panel", sw_sb)
	hb.add_child(swatch)

	var txt_col := VBoxContainer.new()
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_col.add_theme_constant_override("separation", 2)
	hb.add_child(txt_col)

	var nm := Label.new()
	nm.text = "Sticky Notes"
	nm.add_theme_font_override("font", slim_font())
	nm.add_theme_font_size_override("font_size", 15)
	nm.add_theme_color_override("font_color", TEXT_MUTED if is_owned else TEXT_PRIMARY)
	txt_col.add_child(nm)

	var ds := Label.new()
	ds.text = "Press N near any wall to write and stick your own notes."
	ds.add_theme_font_override("font", body_font())
	ds.add_theme_font_size_override("font_size", 12)
	ds.add_theme_color_override("font_color", Color(0.46, 0.46, 0.44) if is_owned else TEXT_MUTED)
	txt_col.add_child(ds)

	if is_owned:
		var owned_lbl := Label.new()
		owned_lbl.text = "OWNED"
		owned_lbl.custom_minimum_size = Vector2(110, 32)
		owned_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		owned_lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		owned_lbl.add_theme_font_override("font", slim_font())
		owned_lbl.add_theme_font_size_override("font_size", 13)
		owned_lbl.add_theme_color_override("font_color", Color(0.44, 0.44, 0.42))
		hb.add_child(owned_lbl)
	else:
		var btn := Button.new()
		btn.text = "$%d" % cost
		btn.disabled = not can_afford
		style_button(btn, false, 14, Vector2(110, 32))
		if on_buy.is_valid():
			btn.pressed.connect(on_buy)
		hb.add_child(btn)

	return pc
