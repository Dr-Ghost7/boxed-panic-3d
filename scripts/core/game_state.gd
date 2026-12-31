extends Node
## Persistent save state, shift progress, cash, and simple gear upgrades.
## Money earned during a shift is ONLY committed when the player interacts
## with the Exit Door after meeting quota. Quitting mid-shift restarts that night.

const SAVE_PATH := "user://boxed_panic_save.json"
const MAX_NIGHT := 7

signal settings_changed()
signal achievement_unlocked(ach: Dictionary)

var current_night: int = 1
var money: int = 0
var total_earned: int = 0  # Lifetime earnings paid out (never reduced by shop/vending spending)
var has_save: bool = false
var campaign_completed: bool = false
var modes_unlocked: bool = false        # Permanently unlocked on Story clear (survives NEW SHIFT!)
var game_mode: String = "story"         # "story", "relax", or "rush"
var ending_choice: String = "sort"      # "sort", "burn", or "home"
var relax_best_sorted: int = 0
var rush_best_time: float = 0.0         # Best clear time in seconds (0.0 = none yet)

## Persistent Vending Machine candy economy (finite stock, never refills!).
const MAX_VENDING_STOCK := 24
var vending_stock: int = MAX_VENDING_STOCK
var candies_bought: Array = []  # Array of flavor indices (0..7) displayed in/around mug

const CANDY_FLAVORS: Array[Dictionary] = [
	{"name": "Sour Lime", "col": Color(0.56, 0.72, 0.36)},
	{"name": "Dusty Cherry", "col": Color(0.72, 0.30, 0.32)},
	{"name": "Salted Caramel", "col": Color(0.72, 0.54, 0.32)},
	{"name": "Mint Chalk", "col": Color(0.46, 0.72, 0.66)},
	{"name": "Faded Peach", "col": Color(0.78, 0.56, 0.44)},
	{"name": "Stale Grape", "col": Color(0.54, 0.40, 0.64)},
	{"name": "Iron Lemon", "col": Color(0.78, 0.72, 0.34)},
	{"name": "Licorice Tar", "col": Color(0.24, 0.22, 0.26)},
]

## Flat upgrades split into Utility (survival gear) and Decor (break shelf).
var upgrades: Dictionary = {
	"lead_gloves": 0,     # 0..1 Thick Gloves (Yellow hold 5.0s -> 8.5s)
	"heavy_straps": 0,    # 0..1 Support Straps (faster carry with Red boxes)
	"wide_beam": 0,       # 0..1 Brighter Flashlight (wider/stronger beam)
	"fast_wrench": 0,     # 0..2 Faster Wrench (belt jam repair speed)
	"heavy_boots": 0,     # 0..2 Heavy Boots (faster sprint recovery & steadier stride)
	"arc_swatter": 0,     # 0..1 Arc Swatter (press Q to zap Static Bugs from Backrooms)
	"desk_mug": 0,        # 0..1 Old Coffee Mug on break shelf
	"desk_bobble": 0,     # 0..1 Stitched Plushie on break shelf (nameable!)
	"string_lights": 0,   # 0..1 String Lights above break shelf
	"desk_plant": 0,      # 0..2 Plant on break shelf
	"desk_photo": 0,      # 0..1 Framed photo on break shelf
	"sticky_pad": 0,      # 0..1 buyable yellow sticky note pad (press N on walls)
}

var plushie_name: String = ""
var has_screwdriver: bool = false
var vent_a_unlocked: bool = false
var vent_b_unlocked: bool = false
var pinned_reports: Array = []  # Array of int report IDs (1..4) pinned to the South wall bulletin board

const STICKY_PAD_ITEM: Dictionary = {
	"id": "sticky_pad",
	"name": "Sticky Notes",
	"desc": "Press N near any wall to write and stick your own notes.",
	"costs": [15],
	"max_level": 1,
}

const MAX_PLAYER_NOTES := 24
var player_notes: Array = []  # Array of {pos:[x,y,z], normal:[x,y,z], rot_z:float, text:String}

const UTILITY_ITEMS: Array[Dictionary] = [
	{
		"id": "wide_beam",
		"name": "Brighter Flashlight",
		"desc": "Stronger, wider beam in blackouts.",
		"costs": [95],
		"max_level": 1,
	},
	{
		"id": "fast_wrench",
		"name": "Faster Wrench",
		"desc": "Fix jammed belts much quicker.",
		"costs": [105, 195],
		"max_level": 2,
	},
	{
		"id": "heavy_straps",
		"name": "Support Straps",
		"desc": "Move faster carrying Red boxes.",
		"costs": [115],
		"max_level": 1,
	},
	{
		"id": "lead_gloves",
		"name": "Thick Gloves",
		"desc": "Hold Yellow boxes 8.5s instead of 5s.",
		"costs": [125],
		"max_level": 1,
	},
	{
		"id": "heavy_boots",
		"name": "Heavy Boots",
		"desc": "Faster sprint recovery & steadier stride.",
		"costs": [135, 225],
		"max_level": 2,
	},
	{
		"id": "arc_swatter",
		"name": "Arc Swatter",
		"desc": "Press Q to zap Static Bugs blue.",
		"costs": [155],
		"max_level": 1,
	},
]

const DECOR_ITEMS: Array[Dictionary] = [
	{
		"id": "desk_mug",
		"name": "Old Coffee Mug",
		"desc": "For your shelf by the exit.",
		"costs": [45],
		"max_level": 1,
	},
	{
		"id": "desk_bobble",
		"name": "Stitched Plushie",
		"desc": "Sits on your shelf. Give it a name.",
		"costs": [65],
		"max_level": 1,
	},
	{
		"id": "string_lights",
		"name": "String Lights",
		"desc": "Warm amber bulbs above your shelf.",
		"costs": [55],
		"max_level": 1,
	},
	{
		"id": "desk_plant",
		"name": "Plant",
		"desc": "Lush floor fern. Lv2 adds a table sprout.",
		"costs": [40, 75],
		"max_level": 2,
	},
	{
		"id": "desk_photo",
		"name": "Photo Frame",
		"desc": "A framed photo for your shelf.",
		"costs": [35],
		"max_level": 1,
	},
	{
		"id": "sticky_pad",
		"name": "Sticky Notes",
		"desc": "Press N near any wall to leave notes.",
		"costs": [15],
		"max_level": 1,
	},
]

# Legacy combined list helper
const SHOP_ITEMS: Array[Dictionary] = UTILITY_ITEMS

## Last completed shift summary (shown on the between-shift screen).
var last_shift_summary: Dictionary = {}

## Transient resume payload when returning from the Backrooms dream sequence.
var returning_from_dream: bool = false
var dream_return_elapsed: float = 0.0
var dream_return_bugs: int = 0
var dream_return_sorted: int = 0
var dream_return_cash: int = 0
var dream_return_penalties: int = 0
var dream_return_boxes_state: Array = []
var dream_return_quota_spawned: int = 0
var dream_return_rack_state: Array = []
var dream_return_wrong_count: int = 0
var dream_return_damaged_count: int = 0
var dream_return_trash_count: int = 0
var dream_return_dream_count: int = 0
var dream_return_events_done: Array = []
var dream_return_wing_a_power: bool = true
var dream_return_wing_b_power: bool = true
var dream_return_vending_spent: int = 0
var dream_return_candies: Array = []
var dream_return_got_screwdriver: bool = false
var dream_return_vent_a: bool = false
var dream_return_vent_b: bool = false
var dream_return_auto_breach_used: bool = false
var dream_return_peek_used: bool = false
var dream_return_sightings_used: int = 0

## Game over / ending reason displayed on the status screen.
var end_reason_title: String = ""
var end_reason_body: String = ""
var last_shift_won: bool = false

## Runtime settings (saved persistently).
var mouse_sensitivity: float = 0.0024
var master_volume: float = 1.15  # 0.0 .. 2.0 (loud & clear out of the box)
var music_volume: float = 1.0   # 0.0 .. 1.5
var colorblind_mode: bool = false
var fullscreen_mode: bool = true
var keybinds: Dictionary = {}

## Persistent Steam-style Achievements (NEVER reset by NEW SHIFT!)
var achievements: Dictionary = {}
var cakes_seen: Array = []
var plush_hugs: int = 0
var notes_placed_total: int = 0
var shifts_cleared_total: int = 0
var clean_shifts_cleared_total: int = 0

var _ach_layer: CanvasLayer
var _ach_panel: PanelContainer
var _ach_title_lbl: Label
var _ach_queue: Array[Dictionary] = []
var _ach_showing: bool = false

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "great_employee", "title": "Great Employee", "desc": "Meet quota on 10 shifts.", "hidden": false},
	{"id": "dedicated_employee", "title": "Dedicated Employee", "desc": "Meet quota on 10 shifts with zero penalties.", "hidden": false},
	{"id": "employee_of_month", "title": "Employee of the Month", "desc": "Meet quota on 20 shifts.", "hidden": false},
	{"id": "finished_contract", "title": "Finished Contract", "desc": "Survive all 7 nights.", "hidden": false},
	{"id": "prepared", "title": "Prepared", "desc": "Buy every Utility item.", "hidden": false},
	{"id": "interior_decorator", "title": "Interior Decorator", "desc": "Buy every Decor item.", "hidden": false},
	{"id": "millionaire", "title": "Millionaire", "desc": "Empty both stores completely.", "hidden": true},
	{"id": "afraid_dark", "title": "Afraid of the Dark?", "desc": "Buy the Brighter Flashlight.", "hidden": true},
	{"id": "sure_about_that", "title": "Are you sure about that?", "desc": "Buy the Stitched Plushie.", "hidden": true},
	{"id": "dentist_love", "title": "Dentist's Love", "desc": "Buy every candy from the vending machine.", "hidden": true},
	{"id": "sticky", "title": "Sticky", "desc": "Place more than 5 sticky notes.", "hidden": true},
	{"id": "smooth_brain", "title": "Smooth Brain", "desc": "Place more than 10 sticky notes.", "hidden": true},
	{"id": "late", "title": "Late", "desc": "Miss a quota at 04:00.", "hidden": true},
	{"id": "no_stamina", "title": "No Stamina?", "desc": "Get caught by Jeremy in the Backrooms or Poolrooms.", "hidden": true},
	{"id": "forgetful_fella", "title": "Forgetful Fella", "desc": "Got caught in the vent with the other side still locked.", "hidden": true},
	{"id": "pet_hound", "title": "Were you trying to pet it?", "desc": "Get mauled by the Belt Hound.", "hidden": true},
	{"id": "chosen_one", "title": "Chosen One.", "desc": "Get grabbed by the Chute Lurker.", "hidden": true},
	{"id": "not_today", "title": "Not Today", "desc": "Slam the shutter to stop the Chute Lurker.", "hidden": true},
	{"id": "pest_control", "title": "Pest Control", "desc": "Banish a Belt Hound with decontamination.", "hidden": true},
	{"id": "butterfingers", "title": "Butterfingers", "desc": "Drop a Pink box and breach containment.", "hidden": true},
	{"id": "spicy_cargo", "title": "Spicy Cargo", "desc": "Die from Yellow box radiation.", "hidden": true},
	{"id": "return_to_sender", "title": "Return to Sender", "desc": "Watch a belt reverse and spit a box back.", "hidden": true},
	{"id": "explorer", "title": "Explorer", "desc": "Escape the Backrooms.", "hidden": true},
	{"id": "wet_explorer", "title": "Wet Explorer", "desc": "Escape the Poolrooms.", "hidden": true},
	{"id": "duck_murder", "title": "How could you??", "desc": "Catch and incinerate a Balloon.", "hidden": true},
	{"id": "cake_lover", "title": "Cake Lover", "desc": "Find all 4 birthday cake flavors.", "hidden": true},
	{"id": "squeak", "title": "Squeak!", "desc": "Hug your stitched plushie 5 times.", "hidden": true},
	{"id": "ending_sort", "title": "SORTED", "desc": "Shipped the final box. Ending 1.", "hidden": true},
	{"id": "ending_burn", "title": "Ashes", "desc": "Burned the final box. Ending 2.", "hidden": true},
	{"id": "ending_home", "title": "New Pet", "desc": "Found out what was inside. Ending 3.", "hidden": true},
	{"id": "anomaly_survivor", "title": "True Survivor", "desc": "Survived the anomaly.", "hidden": true},
	{"id": "anomaly_killed", "title": "Cleansed", "desc": "Killed the anomaly.", "hidden": true},
	{"id": "anomaly_death", "title": "No Where To Run", "desc": "Death by the anomaly.", "hidden": true},
	{"id": "zen_sorter", "title": "Sorting Master", "desc": "Sort 25 boxes in a single Relax Mode shift.", "hidden": true},
	{"id": "rush_clear", "title": "Rush Out", "desc": "Beat Rush Mode (20 boxes, 3:30, zero mistakes).", "hidden": true},
	{"id": "rush_speed", "title": "Rush King", "desc": "Beat Rush Mode in under 2:45.", "hidden": true},
	{"id": "completionist", "title": "100% Employee", "desc": "Unlock every other achievement.", "hidden": true},
]

const REBIND_ACTIONS: Array[Dictionary] = [
	{"action": "move_forward", "label": "Move Forward"},
	{"action": "move_back", "label": "Move Back"},
	{"action": "move_left", "label": "Move Left"},
	{"action": "move_right", "label": "Move Right"},
	{"action": "sprint", "label": "Sprint"},
	{"action": "interact", "label": "Interact / Grab"},
	{"action": "drop", "label": "Drop Box"},
	{"action": "flashlight", "label": "Flashlight"},
]

var _default_events: Dictionary = {}


func _ready() -> void:
	for entry in REBIND_ACTIONS:
		var act: String = entry["action"]
		_default_events[act] = InputMap.action_get_events(act).duplicate()
	load_game()
	apply_display_settings()
	apply_audio_settings()
	apply_keybinds()
	_build_ach_toast_ui()


func _build_ach_toast_ui() -> void:
	_ach_layer = CanvasLayer.new()
	_ach_layer.layer = 20
	_ach_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ach_layer)

	_ach_panel = PanelContainer.new()
	_ach_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ach_panel.offset_left = -332
	_ach_panel.offset_right = -20
	_ach_panel.offset_top = -84
	_ach_panel.offset_bottom = -18
	_ach_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_panel.visible = false
	var sb := UIStyle.panel_style(0.96, 12, 0.36)
	sb.border_color = UIStyle.ACCENT_SORT
	_ach_panel.add_theme_stylebox_override("panel", sb)
	_ach_layer.add_child(_ach_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_panel.add_child(hb)

	var cup := UIStyle.create_trophy_icon(26.0, UIStyle.ACCENT_SORT)
	cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var tag := Label.new()
	tag.text = "ACHIEVEMENT UNLOCKED"
	tag.add_theme_font_override("font", UIStyle.slim_font())
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", UIStyle.ACCENT_SORT)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tag)

	_ach_title_lbl = Label.new()
	_ach_title_lbl.add_theme_font_override("font", UIStyle.slim_font())
	_ach_title_lbl.add_theme_font_size_override("font_size", 17)
	_ach_title_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_ach_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_ach_title_lbl)


func get_unlocked_achievement_count() -> int:
	var c := 0
	for a in ACHIEVEMENTS:
		if bool(achievements.get(str(a["id"]), false)):
			c += 1
	return c


func is_achievement_unlocked(ach_id: String) -> bool:
	return bool(achievements.get(ach_id, false))


func reset_all_achievements() -> void:
	# Clears all unlocked achievements AND every achievement progress counter (cakes seen, hugs, notes, shift streaks).
	achievements.clear()
	cakes_seen.clear()
	plush_hugs = 0
	notes_placed_total = 0
	shifts_cleared_total = 0
	clean_shifts_cleared_total = 0
	save_game()


func unlock_achievement(ach_id: String) -> bool:
	# Prevent cheating achievements across modes:
	# Relax unlocks only "zen_sorter"; Rush unlocks only "rush_clear"/"rush_speed";
	# all other achievements unlock strictly in Story Mode!
	if ach_id != "completionist":
		if game_mode == "relax" and ach_id != "zen_sorter":
			return false
		if game_mode == "rush" and ach_id != "rush_clear" and ach_id != "rush_speed":
			return false
		if game_mode == "story" and (ach_id == "zen_sorter" or ach_id == "rush_clear" or ach_id == "rush_speed"):
			return false
	if bool(achievements.get(ach_id, false)):
		return false
	var found: Dictionary = {}
	for a in ACHIEVEMENTS:
		if str(a["id"]) == ach_id:
			found = a
			break
	if found.is_empty():
		return false
	achievements[ach_id] = true
	save_game()
	emit_signal("achievement_unlocked", found)
	_ach_queue.append(found)
	if not _ach_showing:
		_show_next_ach_toast()

	# Check 100% Completionist automatically!
	if ach_id != "completionist":
		var all_done := true
		for a in ACHIEVEMENTS:
			var aid := str(a["id"])
			if aid != "completionist" and not bool(achievements.get(aid, false)):
				all_done = false
				break
		if all_done:
			unlock_achievement("completionist")
	return true


func _show_next_ach_toast() -> void:
	if _ach_queue.is_empty() or not is_instance_valid(_ach_panel):
		_ach_showing = false
		return
	_ach_showing = true
	var ach: Dictionary = _ach_queue.pop_front()
	_ach_title_lbl.text = str(ach["title"])
	_ach_panel.visible = true
	_ach_panel.modulate.a = 0.0
	AudioManager.play_sfx("res://assets/sfx/intercom_chime.wav", -7.0, 1.24)
	var tw := create_tween()
	tw.tween_property(_ach_panel, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.2)
	tw.tween_property(_ach_panel, "modulate:a", 0.0, 0.35)
	tw.finished.connect(func():
		_ach_panel.visible = false
		_show_next_ach_toast()
	)


func check_shop_achievements() -> void:
	if int(upgrades.get("wide_beam", 0)) >= 1:
		unlock_achievement("afraid_dark")
	if int(upgrades.get("desk_bobble", 0)) >= 1:
		unlock_achievement("sure_about_that")
	var all_util := true
	for item in UTILITY_ITEMS:
		if int(upgrades.get(str(item["id"]), 0)) < int(item["max_level"]):
			all_util = false
			break
	if all_util:
		unlock_achievement("prepared")
	var all_decor := true
	for item in DECOR_ITEMS:
		if int(upgrades.get(str(item["id"]), 0)) < int(item["max_level"]):
			all_decor = false
			break
	if all_decor:
		unlock_achievement("interior_decorator")
	if all_util and all_decor:
		unlock_achievement("millionaire")


func record_cake_flavor(flavor: int) -> void:
	var f := clampi(int(flavor), 0, 3)
	var normalized: Array = []
	for c in cakes_seen:
		var ci := int(c)
		if ci >= 0 and ci <= 3 and not normalized.has(ci):
			normalized.append(ci)
	cakes_seen = normalized
	if not cakes_seen.has(f):
		cakes_seen.append(f)
		save_game()
	if cakes_seen.size() >= 4:
		unlock_achievement("cake_lover")


func record_plush_hug() -> void:
	plush_hugs += 1
	save_game()
	if plush_hugs >= 5:
		unlock_achievement("squeak")


func _unhandled_input(event: InputEvent) -> void:
	# Standard Alt+Enter fullscreen toggle anywhere in the game
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			fullscreen_mode = not fullscreen_mode
			apply_display_settings()
			save_game()
			emit_signal("settings_changed")
			get_viewport().set_input_as_handled()


func apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_mode else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target:
		DisplayServer.window_set_mode(target)
		if not fullscreen_mode:
			DisplayServer.window_set_size(Vector2i(1280, 720))


func reset_new_run() -> void:
	current_night = 1
	money = 0
	total_earned = 0
	campaign_completed = false
	vending_stock = MAX_VENDING_STOCK
	candies_bought.clear()
	player_notes.clear()
	plushie_name = ""
	has_screwdriver = false
	vent_a_unlocked = false
	vent_b_unlocked = false
	pinned_reports.clear()
	for k in upgrades.keys():
		upgrades[k] = 0
	clear_dream_snapshot()
	last_shift_summary = {}
	has_save = true
	save_game()


func commit_shift_victory(summary: Dictionary) -> void:
	var net_pay: int = int(summary.get("net_pay", 0))
	var v_spent: int = int(summary.get("vending_spent", 0))
	var new_candies: Array = summary.get("new_candies", [])
	money = max(0, money - v_spent + net_pay)
	total_earned += max(0, net_pay)
	vending_stock = clampi(vending_stock - new_candies.size(), 0, MAX_VENDING_STOCK)
	for c in new_candies:
		candies_bought.append(c)
	# Commit shift-found screwdriver & unlocked vents ONLY when clearing the shift!
	if bool(summary.get("got_screwdriver", false)):
		has_screwdriver = true
	if bool(summary.get("vent_a_unlocked", false)):
		vent_a_unlocked = true
	if bool(summary.get("vent_b_unlocked", false)):
		vent_b_unlocked = true
	last_shift_summary = summary.duplicate(true)
	last_shift_won = true
	clear_dream_snapshot()

	if current_night >= MAX_NIGHT:
		campaign_completed = true
		modes_unlocked = true
		end_reason_title = "CONTRACT COMPLETE"
		end_reason_body = "You survived all 7 nights at Sub-Level 04. Relax & Rush Modes unlocked!"
		unlock_achievement("finished_contract")
	else:
		current_night += 1
		end_reason_title = "SHIFT CLEARED"
		end_reason_body = "Payout deposited. Prepare for Night %d." % current_night

	var pen: int = int(summary.get("penalties", 0))
	shifts_cleared_total += 1
	if pen <= 0:
		clean_shifts_cleared_total += 1
	if shifts_cleared_total >= 10:
		unlock_achievement("great_employee")
	if clean_shifts_cleared_total >= 10:
		unlock_achievement("dedicated_employee")
	if shifts_cleared_total >= 20:
		unlock_achievement("employee_of_month")
	has_save = true
	save_game()


func commit_relax_finish(sorted: int, wrong: int = 0) -> void:
	# Separate Relax Mode record — never modifies Story wallet, night, or upgrades!
	if sorted > relax_best_sorted:
		relax_best_sorted = sorted
	last_shift_summary = {"mode": "relax", "sorted": sorted, "wrong": wrong, "best_sorted": relax_best_sorted}
	last_shift_won = true
	end_reason_title = "SHIFT PAUSED"
	end_reason_body = "Relax Mode shift logged. Story progress untouched."
	clear_dream_snapshot()
	save_game()


func commit_rush_victory(time_sec: float, sorted: int, wrong: int = 0) -> void:
	# Separate Rush Mode record — never modifies Story wallet, night, or upgrades!
	if rush_best_time <= 0.0 or time_sec < rush_best_time:
		rush_best_time = time_sec
	unlock_achievement("rush_clear")
	if time_sec <= 165.0:
		unlock_achievement("rush_speed")
	last_shift_summary = {"mode": "rush", "sorted": sorted, "wrong": wrong, "time_sec": time_sec, "best_time": rush_best_time}
	last_shift_won = true
	end_reason_title = "RUSH CLEARED"
	end_reason_body = "Flawless run. Zero mistakes, beat the clock."
	clear_dream_snapshot()
	save_game()


func record_shift_failure(title: String, body: String) -> void:
	clear_dream_snapshot()
	last_shift_won = false
	end_reason_title = title
	end_reason_body = body
	## Leave current_night and money untouched so retrying restarts the night.


func clear_dream_snapshot() -> void:
	returning_from_dream = false
	dream_return_boxes_state.clear()
	dream_return_rack_state.clear()
	dream_return_events_done.clear()
	dream_return_vending_spent = 0
	dream_return_candies.clear()
	dream_return_got_screwdriver = false
	dream_return_vent_a = false
	dream_return_vent_b = false
	dream_return_auto_breach_used = false
	dream_return_peek_used = false
	dream_return_sightings_used = 0


func get_rack_slot_count() -> int:
	return 2


func is_rush_mode() -> bool:
	return game_mode == "rush"


func can_show_decor() -> bool:
	return game_mode != "rush"


func get_rush_speed_bonus() -> float:
	return 0.85 if game_mode == "rush" else 0.0


func has_wide_beam() -> bool:
	if game_mode == "rush":
		return false
	return int(upgrades.get("wide_beam", 0)) > 0


func get_radiation_hold_limit() -> float:
	if game_mode == "rush":
		return 5.0
	return 8.5 if int(upgrades.get("lead_gloves", 0)) > 0 else 5.0


func get_heavy_speed_multiplier() -> float:
	if game_mode == "rush":
		return 0.72  # Standardized easier Red box carry in Rush (no straps visual!)
	return 0.78 if int(upgrades.get("heavy_straps", 0)) > 0 else 0.48


func get_repair_duration() -> float:
	if game_mode == "rush":
		return 3.05
	match int(upgrades.get("fast_wrench", 0)):
		1: return 1.85
		2: return 1.05
		_: return 3.05


func has_heavy_boots() -> bool:
	return get_heavy_boots_level() >= 1


func get_heavy_boots_level() -> int:
	if game_mode == "rush":
		return 0
	return int(upgrades.get("heavy_boots", 0))


func has_arc_swatter() -> bool:
	if game_mode == "rush":
		return true  # Built-in standard for every player in Rush Mode!
	return int(upgrades.get("arc_swatter", 0)) >= 1


func set_plushie_name(raw_name: String) -> void:
	plushie_name = raw_name.strip_edges().left(16)
	save_game()


func get_plushie_display_name() -> String:
	var n := plushie_name.strip_edges()
	return n if n != "" else ""


func get_upgrade_cost(item_id: String) -> int:
	if item_id == "sticky_pad":
		var slvl: int = int(upgrades.get("sticky_pad", 0))
		return -1 if slvl >= 1 else int(STICKY_PAD_ITEM["costs"][0])
	for list_arr in [UTILITY_ITEMS, DECOR_ITEMS]:
		for item in list_arr:
			if item["id"] == item_id:
				var lvl: int = int(upgrades.get(item_id, 0))
				if lvl >= int(item["max_level"]):
					return -1
				return int(item["costs"][lvl])
	return -1


func try_buy_upgrade(item_id: String) -> bool:
	var cost: int = get_upgrade_cost(item_id)
	if cost < 0 or money < cost:
		return false
	money -= cost
	upgrades[item_id] = int(upgrades.get(item_id, 0)) + 1
	save_game()
	check_shop_achievements()
	return true


func apply_audio_settings() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		if master_volume <= 0.005:
			AudioServer.set_bus_mute(bus_idx, true)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume) + 3.0)
	if AudioManager:
		AudioManager.apply_music_gain(music_volume)


func apply_keybinds() -> void:
	for entry in REBIND_ACTIONS:
		var act: String = entry["action"]
		if not keybinds.has(act):
			continue
		var data = keybinds[act]
		if typeof(data) != TYPE_DICTIONARY:
			continue
		var kind: String = str(data.get("kind", ""))
		var code: int = int(data.get("code", 0))
		if kind == "key" and code > 0:
			InputMap.action_erase_events(act)
			var ev := InputEventKey.new()
			ev.physical_keycode = code as Key
			InputMap.action_add_event(act, ev)
		elif kind == "mouse" and code > 0:
			InputMap.action_erase_events(act)
			var evm := InputEventMouseButton.new()
			evm.button_index = code as MouseButton
			InputMap.action_add_event(act, evm)


func set_action_bind(action: String, event: InputEvent) -> void:
	if event is InputEventKey:
		var ek := event as InputEventKey
		var code: int = ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
		if code == 0:
			return
		keybinds[action] = {"kind": "key", "code": code}
	elif event is InputEventMouseButton:
		var em := event as InputEventMouseButton
		keybinds[action] = {"kind": "mouse", "code": int(em.button_index)}
	else:
		return
	apply_keybinds()
	save_game()


func reset_default_settings() -> void:
	master_volume = 1.15
	music_volume = 1.0
	mouse_sensitivity = 0.0024
	colorblind_mode = false
	keybinds.clear()
	for entry in REBIND_ACTIONS:
		var act: String = entry["action"]
		InputMap.action_erase_events(act)
		if _default_events.has(act):
			for ev in _default_events[act]:
				InputMap.action_add_event(act, ev)
	apply_audio_settings()
	save_game()
	emit_signal("settings_changed")


func get_action_bind_label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Unbound"
	var ev := events[0]
	if ev is InputEventKey:
		var ek := ev as InputEventKey
		var code: int = ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
		return OS.get_keycode_string(code as Key)
	if ev is InputEventMouseButton:
		var em := ev as InputEventMouseButton
		match em.button_index:
			MOUSE_BUTTON_LEFT: return "LMB"
			MOUSE_BUTTON_RIGHT: return "RMB"
			MOUSE_BUTTON_MIDDLE: return "MMB"
			_: return "Mouse %d" % int(em.button_index)
	return ev.as_text()


func add_player_note(pos: Vector3, normal: Vector3, rot_z: float, text: String) -> int:
	if player_notes.size() >= MAX_PLAYER_NOTES:
		return -1
	var entry := {
		"pos": [pos.x, pos.y, pos.z],
		"normal": [normal.x, normal.y, normal.z],
		"rot_z": rot_z,
		"text": text,
	}
	player_notes.append(entry)
	notes_placed_total += 1
	if player_notes.size() > 5 or notes_placed_total > 5:
		unlock_achievement("sticky")
	if player_notes.size() > 10 or notes_placed_total > 10:
		unlock_achievement("smooth_brain")
	save_game()
	return player_notes.size() - 1


func remove_player_note(idx: int) -> void:
	if idx < 0 or idx >= player_notes.size():
		return
	player_notes.remove_at(idx)
	save_game()


func save_game() -> void:
	var payload := {
		"current_night": current_night,
		"money": money,
		"total_earned": total_earned,
		"campaign_completed": campaign_completed,
		"modes_unlocked": modes_unlocked,
		"relax_best_sorted": relax_best_sorted,
		"rush_best_time": rush_best_time,
		"upgrades": upgrades,
		"plushie_name": plushie_name,
		"has_screwdriver": has_screwdriver,
		"vent_a_unlocked": vent_a_unlocked,
		"vent_b_unlocked": vent_b_unlocked,
		"pinned_reports": pinned_reports,
		"vending_stock": vending_stock,
		"candies_bought": candies_bought,
		"player_notes": player_notes,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"mouse_sensitivity": mouse_sensitivity,
		"colorblind_mode": colorblind_mode,
		"fullscreen_mode": fullscreen_mode,
		"keybinds": keybinds,
		"achievements": achievements,
		"cakes_seen": cakes_seen,
		"plush_hugs": plush_hugs,
		"notes_placed_total": notes_placed_total,
		"shifts_cleared_total": shifts_cleared_total,
		"clean_shifts_cleared_total": clean_shifts_cleared_total,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
	has_save = true


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		has_save = false
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		has_save = false
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		has_save = false
		return
	current_night = clampi(int(parsed.get("current_night", 1)), 1, MAX_NIGHT)
	money = max(0, int(parsed.get("money", 0)))
	total_earned = max(0, int(parsed.get("total_earned", 0)))
	campaign_completed = bool(parsed.get("campaign_completed", false))
	modes_unlocked = bool(parsed.get("modes_unlocked", false)) or campaign_completed
	relax_best_sorted = int(parsed.get("relax_best_sorted", 0))
	rush_best_time = float(parsed.get("rush_best_time", 0.0))
	vending_stock = clampi(int(parsed.get("vending_stock", MAX_VENDING_STOCK)), 0, MAX_VENDING_STOCK)
	var saved_candies = parsed.get("candies_bought", [])
	if typeof(saved_candies) == TYPE_ARRAY:
		candies_bought = saved_candies.duplicate()
	var saved_notes = parsed.get("player_notes", [])
	if typeof(saved_notes) == TYPE_ARRAY:
		player_notes = saved_notes.duplicate(true)
	master_volume = clampf(float(parsed.get("master_volume", 1.15)), 0.0, 2.0)
	music_volume = clampf(float(parsed.get("music_volume", 1.0)), 0.0, 1.5)
	mouse_sensitivity = clampf(float(parsed.get("mouse_sensitivity", 0.0024)), 0.0006, 0.008)
	colorblind_mode = bool(parsed.get("colorblind_mode", false))
	fullscreen_mode = bool(parsed.get("fullscreen_mode", true))
	var saved_keys = parsed.get("keybinds", {})
	if typeof(saved_keys) == TYPE_DICTIONARY:
		keybinds = saved_keys.duplicate(true)
	var saved_upgrades = parsed.get("upgrades", {})
	if typeof(saved_upgrades) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			if saved_upgrades.has(k):
				upgrades[k] = int(saved_upgrades[k])
				if k == "lead_gloves" or k == "heavy_straps":
					upgrades[k] = clampi(int(upgrades[k]), 0, 1)
	plushie_name = str(parsed.get("plushie_name", "")).strip_edges().left(16)
	has_screwdriver = bool(parsed.get("has_screwdriver", false))
	vent_a_unlocked = bool(parsed.get("vent_a_unlocked", false))
	vent_b_unlocked = bool(parsed.get("vent_b_unlocked", false))
	var saved_pins = parsed.get("pinned_reports", [])
	pinned_reports.clear()
	if typeof(saved_pins) == TYPE_ARRAY:
		for pid in saved_pins:
			var pi := int(pid)
			if pi >= 1 and pi <= 4 and not pinned_reports.has(pi):
				pinned_reports.append(pi)
	var saved_ach = parsed.get("achievements", {})
	if typeof(saved_ach) == TYPE_DICTIONARY:
		achievements = saved_ach.duplicate(true)
	var saved_cakes = parsed.get("cakes_seen", [])
	cakes_seen.clear()
	if typeof(saved_cakes) == TYPE_ARRAY:
		for c in saved_cakes:
			var ci := int(c)
			if ci >= 0 and ci <= 3 and not cakes_seen.has(ci):
				cakes_seen.append(ci)
	plush_hugs = int(parsed.get("plush_hugs", 0))
	notes_placed_total = int(parsed.get("notes_placed_total", 0))
	shifts_cleared_total = int(parsed.get("shifts_cleared_total", 0))
	clean_shifts_cleared_total = int(parsed.get("clean_shifts_cleared_total", 0))
	has_save = true
