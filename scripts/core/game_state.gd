extends Node
## Persistent save state, shift progress, cash, and simple gear upgrades.
## Money earned during a shift is ONLY committed when the player interacts
## with the Exit Door after meeting quota. Quitting mid-shift restarts that night.

const SAVE_PATH := "user://boxed_panic_save.json"
const MAX_NIGHT := 7

signal settings_changed()

var current_night: int = 1
var money: int = 0
var total_earned: int = 0  # Lifetime earnings paid out (never reduced by shop/vending spending)
var has_save: bool = false
var campaign_completed: bool = false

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
	"extra_rack": 0,      # 0..2 extra buffer rack slots (base 2 -> 3 -> 4)
	"lead_gloves": 0,     # 0..1 Thick Gloves (Yellow hold 5.0s -> 8.5s)
	"heavy_straps": 0,    # 0..1 Support Straps (faster carry with Red boxes)
	"wide_beam": 0,       # 0..1 Brighter Flashlight (wider/stronger beam)
	"fast_wrench": 0,     # 0..2 Faster Wrench (belt jam repair speed)
	"heavy_boots": 0,     # 0..1 Heavy Boots (faster sprint recovery & steadier stride)
	"desk_mug": 0,        # 0..1 Old Coffee Mug on break shelf
	"desk_bobble": 0,     # 0..1 Stitched Plushie on break shelf (nameable!)
	"string_lights": 0,   # 0..1 String Lights above break shelf
	"desk_plant": 0,      # 0..2 Plant on break shelf
	"sticky_pad": 0,      # 0..1 buyable yellow sticky note pad (press N on walls)
}

var plushie_name: String = ""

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
		"id": "extra_rack",
		"name": "Extra Rack Slot",
		"desc": "+1 temp storage slot beside the chute.",
		"costs": [110, 210],
		"max_level": 2,
	},
	{
		"id": "lead_gloves",
		"name": "Thick Gloves",
		"desc": "Hold Yellow boxes 8.5s instead of 5s.",
		"costs": [95],
		"max_level": 1,
	},
	{
		"id": "heavy_straps",
		"name": "Support Straps",
		"desc": "Move faster carrying Red boxes.",
		"costs": [90],
		"max_level": 1,
	},
	{
		"id": "wide_beam",
		"name": "Brighter Flashlight",
		"desc": "Stronger, wider beam in blackouts.",
		"costs": [85],
		"max_level": 1,
	},
	{
		"id": "fast_wrench",
		"name": "Faster Wrench",
		"desc": "Fix jammed belts much quicker.",
		"costs": [80, 155],
		"max_level": 2,
	},
	{
		"id": "heavy_boots",
		"name": "Heavy Boots",
		"desc": "Faster sprint recovery & steadier stride.",
		"costs": [105],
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
		"desc": "A dusty shelf plant. Lv2 adds a fern.",
		"costs": [40, 75],
		"max_level": 2,
	},
]

# Legacy combined list helper
const SHOP_ITEMS: Array[Dictionary] = UTILITY_ITEMS

## Last completed shift summary (shown on the between-shift screen).
var last_shift_summary: Dictionary = {}

## Transient resume payload when returning from the Backrooms dream sequence.
var returning_from_dream: bool = false
var dream_return_elapsed: float = 0.0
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
	last_shift_summary = summary.duplicate(true)
	last_shift_won = true
	clear_dream_snapshot()

	if current_night >= MAX_NIGHT:
		campaign_completed = true
		end_reason_title = "CONTRACT COMPLETE"
		end_reason_body = "You survived all 7 nights at Sub-Level 04."
	else:
		current_night += 1
		end_reason_title = "SHIFT CLEARED"
		end_reason_body = "Payout deposited. Prepare for Night %d." % current_night
	has_save = true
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


func get_rack_slot_count() -> int:
	return 2 + int(upgrades.get("extra_rack", 0))


func get_radiation_hold_limit() -> float:
	return 8.5 if int(upgrades.get("lead_gloves", 0)) > 0 else 5.0


func get_heavy_speed_multiplier() -> float:
	return 0.78 if int(upgrades.get("heavy_straps", 0)) > 0 else 0.48


func get_repair_duration() -> float:
	match int(upgrades.get("fast_wrench", 0)):
		1: return 1.85
		2: return 1.05
		_: return 3.05


func has_heavy_boots() -> bool:
	return int(upgrades.get("heavy_boots", 0)) > 0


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
		"upgrades": upgrades,
		"plushie_name": plushie_name,
		"vending_stock": vending_stock,
		"candies_bought": candies_bought,
		"player_notes": player_notes,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"mouse_sensitivity": mouse_sensitivity,
		"colorblind_mode": colorblind_mode,
		"fullscreen_mode": fullscreen_mode,
		"keybinds": keybinds,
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
	has_save = true
