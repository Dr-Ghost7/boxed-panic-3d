extends Node
## Persistent save state, shift progress, cash, and simple gear upgrades.
## Money earned during a shift is ONLY committed when the player interacts
## with the Exit Door after meeting quota. Quitting mid-shift restarts that night.

const SAVE_PATH := "user://boxed_panic_save.json"
const MAX_NIGHT := 7

var current_night: int = 1
var money: int = 0
var has_save: bool = false
var campaign_completed: bool = false

## Simple, flat upgrades — no complicated trees.
var upgrades: Dictionary = {
	"extra_rack": 0,      # 0..2 extra buffer rack slots (base 2 -> 3 -> 4)
	"lead_gloves": 0,     # 0..2 extra radiation hold time (+4s per level)
	"heavy_straps": 0,    # 0..2 faster walk speed with heavy red boxes
	"wide_beam": 0,       # 0..1 brighter/wider flashlight beam
	"desk_mug": 0,        # 0..1 cosmetic coffee mug on break shelf
	"desk_bobble": 0,     # 0..1 cosmetic bobblehead on break shelf
}

const SHOP_ITEMS: Array[Dictionary] = [
	{
		"id": "extra_rack",
		"name": "Extra Rack Slot",
		"desc": "+1 temporary storage slot beside the chute.",
		"costs": [90, 160],
		"max_level": 2,
	},
	{
		"id": "lead_gloves",
		"name": "Lead-Lined Gloves",
		"desc": "Hold Yellow radiation boxes +4s longer.",
		"costs": [80, 150],
		"max_level": 2,
	},
	{
		"id": "heavy_straps",
		"name": "Lift Straps",
		"desc": "Carry Heavy Red boxes noticeably faster.",
		"costs": [75, 140],
		"max_level": 2,
	},
	{
		"id": "wide_beam",
		"name": "Halogen Headlamp",
		"desc": "Brighter, wider flashlight during blackouts.",
		"costs": [65],
		"max_level": 1,
	},
	{
		"id": "desk_mug",
		"name": "Employee Mug",
		"desc": "A warm little mug for your break corner.",
		"costs": [30],
		"max_level": 1,
	},
	{
		"id": "desk_bobble",
		"name": "Safety Bobble",
		"desc": "Watches you sort from the exit shelf.",
		"costs": [45],
		"max_level": 1,
	},
]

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

## Game over / ending reason displayed on the status screen.
var end_reason_title: String = ""
var end_reason_body: String = ""
var last_shift_won: bool = false

## Runtime mouse sensitivity.
var mouse_sensitivity: float = 0.0024


func _ready() -> void:
	load_game()


func reset_new_run() -> void:
	current_night = 1
	money = 0
	campaign_completed = false
	for k in upgrades.keys():
		upgrades[k] = 0
	clear_dream_snapshot()
	last_shift_summary = {}
	has_save = true
	save_game()


func commit_shift_victory(summary: Dictionary) -> void:
	var net_pay: int = int(summary.get("net_pay", 0))
	money = max(0, money + net_pay)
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


func get_rack_slot_count() -> int:
	return 2 + int(upgrades.get("extra_rack", 0))


func get_radiation_hold_limit() -> float:
	return 10.0 + float(upgrades.get("lead_gloves", 0)) * 4.0


func get_heavy_speed_multiplier() -> float:
	var lvl: int = int(upgrades.get("heavy_straps", 0))
	return 0.56 + float(lvl) * 0.13


func get_upgrade_cost(item_id: String) -> int:
	for item in SHOP_ITEMS:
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


func save_game() -> void:
	var payload := {
		"current_night": current_night,
		"money": money,
		"campaign_completed": campaign_completed,
		"upgrades": upgrades,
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
	campaign_completed = bool(parsed.get("campaign_completed", false))
	var saved_upgrades = parsed.get("upgrades", {})
	if typeof(saved_upgrades) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			if saved_upgrades.has(k):
				upgrades[k] = int(saved_upgrades[k])
	has_save = true
