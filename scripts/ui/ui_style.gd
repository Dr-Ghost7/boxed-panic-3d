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

const ACCENT_AMBER := Color(0.84, 0.67, 0.30)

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


static func panel_style(alpha: float = 0.93, pad: int = 24, border_alpha: float = 0.24) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(BG_PANEL.r, BG_PANEL.g, BG_PANEL.b, alpha)
	sb.border_color = Color(0.90, 0.88, 0.83, border_alpha)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(pad)
	sb.set_corner_radius_all(2)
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
	norm.bg_color = BG_BTN
	norm.border_color = BORDER_HAIRLINE
	norm.set_border_width_all(1)
	norm.content_margin_left = 18 if left_align else 14
	norm.content_margin_right = 14
	norm.content_margin_top = 8
	norm.content_margin_bottom = 8
	norm.set_corner_radius_all(2)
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
	fill_h.bg_color = ACCENT_AMBER
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_h)


static func hairline_divider(alpha: float = 0.14) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.90, 0.88, 0.83, alpha)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func build_shop_card(item: Dictionary, lvl: int, max_lvl: int, cost: int, can_afford: bool, on_buy: Callable) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(236, 138)
	var is_owned := (cost < 0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.068, 0.071, 0.078, 0.94) if is_owned else Color(0.088, 0.092, 0.100, 0.96)
	psb.border_color = Color(0.90, 0.88, 0.83, 0.08 if is_owned else (0.28 if can_afford else 0.13))
	psb.set_border_width_all(1)
	psb.set_content_margin_all(14)
	psb.set_corner_radius_all(2)
	pc.add_theme_stylebox_override("panel", psb)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 8)
	pc.add_child(ivb)

	# Header: Item title (left) + minimal square level pips (right)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	ivb.add_child(hdr)

	var nm := Label.new()
	nm.text = str(item["name"])
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_theme_font_override("font", slim_font())
	nm.add_theme_font_size_override("font_size", 15)
	nm.add_theme_color_override("font_color", TEXT_MUTED if is_owned else TEXT_PRIMARY)
	hdr.add_child(nm)

	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 4)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(pips)
	for i in range(max_lvl):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(7, 7)
		var pip_sb := StyleBoxFlat.new()
		if i < lvl:
			pip_sb.bg_color = Color(ACCENT_AMBER.r, ACCENT_AMBER.g, ACCENT_AMBER.b, 0.85 if not is_owned else 0.45)
			pip_sb.border_width_left = 0; pip_sb.border_width_right = 0; pip_sb.border_width_top = 0; pip_sb.border_width_bottom = 0
		else:
			pip_sb.bg_color = Color(0, 0, 0, 0)
			pip_sb.border_color = Color(0.90, 0.88, 0.83, 0.28)
			pip_sb.set_border_width_all(1)
		pip.add_theme_stylebox_override("panel", pip_sb)
		pips.add_child(pip)

	# Short description
	var ds := Label.new()
	ds.text = str(item["desc"])
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ds.add_theme_font_override("font", body_font())
	ds.add_theme_font_size_override("font_size", 12)
	ds.add_theme_color_override("font_color", Color(0.46, 0.46, 0.44) if is_owned else TEXT_MUTED)
	ivb.add_child(ds)

	# Subtle hairline rule above action button
	ivb.add_child(hairline_divider(0.08 if is_owned else 0.14))

	if is_owned:
		var owned_lbl := Label.new()
		owned_lbl.text = "OWNED"
		owned_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
		owned_lbl.custom_minimum_size = Vector2(0, 32)
		owned_lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
		owned_lbl.add_theme_font_override("font", slim_font())
		owned_lbl.add_theme_font_size_override("font_size", 13)
		owned_lbl.add_theme_color_override("font_color", Color(0.44, 0.44, 0.42))
		ivb.add_child(owned_lbl)
	else:
		var btn := Button.new()
		btn.text = "$%d" % cost
		btn.disabled = not can_afford
		style_button(btn, false, 14, Vector2(0, 32))
		if on_buy.is_valid():
			btn.pressed.connect(on_buy)
		ivb.add_child(btn)

	return pc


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
