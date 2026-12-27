extends RigidBody3D
class_name BoxItem
## Physical 3D cargo box with distinct label textures, drop durability,
## radiation fuse (yellow), heavy weight (red), anomaly break (pink),
## and corrupted/non-box trash variants.

signal anomaly_broken(box: BoxItem)
signal box_damaged(box: BoxItem)

var box_type: String = "green"
var is_damaged: bool = false
var drop_count: int = 0
var is_held: bool = false
var is_trash_weird: bool = false

## Slot references (null/empty when resting freely on floor or held)
var chute_slot_index: int = -1
var rack_slot_index: int = -1
var on_belt: Node3D = null

## Runtime drop protection: dropping onto belt/rack/chute/trash cancels damage.
var _pending_drop_check: bool = false
var _drop_check_timer: float = 0.0
var _just_dropped_safe: bool = false
var _has_settled_once: bool = false
var _fall_grace_timer: float = 0.35

## Visual & audio timers
var _mesh_root: Node3D
var _box_mesh: MeshInstance3D
var _damage_overlay: MeshInstance3D
var _tap_timer: float = 1.8
var _base_mesh_pos: Vector3 = Vector3.ZERO
var _radiation_held_time: float = 0.0
var _geiger_timer: float = 0.35
var _anomaly_triggered: bool = false
var _col_shape: CollisionShape3D

const LABEL_PATHS := {
	"green": "res://assets/textures/label_green.png",
	"yellow": "res://assets/textures/label_yellow.png",
	"red": "res://assets/textures/label_red.png",
	"pink": "res://assets/textures/label_pink.png",
	"trash": "res://assets/textures/label_trash.png",
}

const DAMAGE_TEX_PATH := "res://assets/textures/label_damaged.png"


func setup(type: String, pre_damaged: bool = false) -> void:
	box_type = type
	is_damaged = pre_damaged
	name = "Box_%s_%d" % [type, randi() % 9999]

	collision_layer = 2  # Boxes layer
	collision_mask = 1 | 2  # Collide with world & other boxes
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp = 1.2
	angular_damp = 2.0

	var size := Vector3(0.56, 0.46, 0.56)
	mass = 2.0
	if box_type == "red":
		size = Vector3(0.68, 0.54, 0.68)
		mass = 5.5
	elif box_type == "pink":
		size = Vector3(0.52, 0.50, 0.52)
		mass = 1.6
	elif box_type == "trash" and randf() < 0.45:
		is_trash_weird = true

	_col_shape = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	_col_shape.shape = shape
	add_child(_col_shape)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	_box_mesh = MeshInstance3D.new()
	if is_trash_weird:
		# Occasionally "not even a box" — weird cylindrical canister / lumpy parcel!
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.21
		cyl.bottom_radius = 0.25
		cyl.height = 0.54
		_box_mesh.mesh = cyl
		var weird_mat := StandardMaterial3D.new()
		weird_mat.albedo_color = Color(0.32, 0.31, 0.27)
		weird_mat.roughness = 0.85
		weird_mat.metallic = 0.2
		_box_mesh.material_override = weird_mat
		# Little warning band
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.238
		bm.bottom_radius = 0.242
		bm.height = 0.08
		band.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.55, 0.45, 0.35)
		bmat.roughness = 0.9
		band.material_override = bmat
		_box_mesh.add_child(band)
	else:
		var bmesh := BoxMesh.new()
		bmesh.size = size
		_box_mesh.mesh = bmesh
		var mat := StandardMaterial3D.new()
		var tex_path: String = LABEL_PATHS.get(box_type, LABEL_PATHS["trash"])
		if ResourceLoader.exists(tex_path):
			mat.albedo_texture = load(tex_path)
		else:
			mat.albedo_color = NightConfigs.BOX_COLORS.get(box_type, Color.GRAY)
		mat.roughness = 0.78
		if box_type == "pink":
			mat.emission_enabled = true
			mat.emission = Color(0.45, 0.08, 0.32)
			mat.emission_energy_multiplier = 0.22
		elif box_type == "yellow":
			mat.emission_enabled = true
			mat.emission = Color(0.55, 0.46, 0.06)
			mat.emission_energy_multiplier = 0.14
		_box_mesh.material_override = mat

	_mesh_root.add_child(_box_mesh)

	# Damage crack overlay mesh (slightly oversized)
	_damage_overlay = MeshInstance3D.new()
	var om := BoxMesh.new()
	om.size = size * 1.02
	_damage_overlay.mesh = om
	var omat := StandardMaterial3D.new()
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ResourceLoader.exists(DAMAGE_TEX_PATH):
		omat.albedo_texture = load(DAMAGE_TEX_PATH)
	else:
		omat.albedo_color = Color(0.1, 0.05, 0.05, 0.7)
	omat.roughness = 0.95
	_damage_overlay.material_override = omat
	_damage_overlay.visible = is_damaged
	_mesh_root.add_child(_damage_overlay)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _fall_grace_timer > 0.0:
		_fall_grace_timer -= delta

	if _pending_drop_check:
		_drop_check_timer -= delta
		if _drop_check_timer <= 0.0:
			_pending_drop_check = false
			if not _just_dropped_safe and not is_held and on_belt == null and rack_slot_index == -1:
				_apply_floor_drop_damage()

	# Pink anomalous twitch + muffled knocking sound
	if box_type == "pink" and not _anomaly_triggered:
		var intensity := 0.012 if is_held else 0.005
		_mesh_root.position = _base_mesh_pos + Vector3(
			randf_range(-intensity, intensity),
			randf_range(-intensity * 0.5, intensity * 0.5),
			randf_range(-intensity, intensity)
		)
		_tap_timer -= delta
		if _tap_timer <= 0.0:
			_tap_timer = randf_range(1.6, 3.2) if is_held else randf_range(3.5, 6.5)
			AudioManager.play_sfx_3d(
				"res://assets/sfx/pink_heartbeat_tap.wav",
				global_position, get_tree().current_scene, -7.0 if is_held else -12.0, 10.0
			)
	else:
		_mesh_root.position = _base_mesh_pos

	# Yellow radiation Geiger ticking while held
	if box_type == "yellow" and is_held:
		_radiation_held_time += delta
		var limit := GameState.get_radiation_hold_limit()
		var ratio := clampf(_radiation_held_time / limit, 0.0, 1.0)
		_geiger_timer -= delta
		if _geiger_timer <= 0.0:
			_geiger_timer = lerpf(0.55, 0.08, ratio)
			AudioManager.play_sfx("res://assets/sfx/geiger_tick.wav", lerpf(-14.0, -3.0, ratio), randf_range(0.9, 1.2))
	elif box_type == "yellow" and not is_held:
		# Cool down slowly when placed down
		_radiation_held_time = max(0.0, _radiation_held_time - delta * 1.4)


func get_radiation_ratio() -> float:
	if box_type != "yellow":
		return 0.0
	return clampf(_radiation_held_time / GameState.get_radiation_hold_limit(), 0.0, 1.0)


func is_radiation_lethal() -> bool:
	return box_type == "yellow" and _radiation_held_time >= GameState.get_radiation_hold_limit()


func set_held_state(held: bool) -> void:
	is_held = held
	_just_dropped_safe = false
	_pending_drop_check = false
	if held:
		freeze = true
		_col_shape.set_deferred("disabled", true)
		_radiation_held_time = max(0.0, _radiation_held_time)
		AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -6.0, 0.78 if box_type == "red" else 1.0)
	else:
		freeze = false
		_col_shape.set_deferred("disabled", false)
		_has_settled_once = true
		_pending_drop_check = true
		_drop_check_timer = 0.22


func place_safely() -> void:
	_just_dropped_safe = true
	_pending_drop_check = false
	is_held = false
	freeze = true
	_col_shape.set_deferred("disabled", true)


func put_on_belt(belt: Node3D) -> void:
	_just_dropped_safe = true
	_pending_drop_check = false
	is_held = false
	on_belt = belt
	freeze = true
	_col_shape.set_deferred("disabled", true)


func get_prompt_label() -> String:
	if is_trash_weird:
		return "Pick up [Unidentified Item]"
	var tag := "DAMAGED " if is_damaged else ""
	if box_type == "trash":
		return "Pick up [%sBlank Box]" % tag
	return "Pick up [%s%s Box]" % [tag, box_type.capitalize()]


func _on_body_entered(body: Node) -> void:
	if is_held or _fall_grace_timer > 0.0:
		return
	if not _has_settled_once:
		# First landing inside chute slot is safe.
		_has_settled_once = true
		AudioManager.play_sfx_3d("res://assets/sfx/box_drop.wav", global_position, get_tree().current_scene, -11.0, 12.0)
		return
	if body.is_in_group("floor") or body.is_in_group("walls"):
		if _pending_drop_check and not _just_dropped_safe:
			_pending_drop_check = false
			_apply_floor_drop_damage()


func _apply_floor_drop_damage() -> void:
	if _just_dropped_safe or _anomaly_triggered:
		return
	drop_count += 1
	var sfx := "res://assets/sfx/box_heavy_thud.wav" if box_type == "red" else "res://assets/sfx/box_drop.wav"
	AudioManager.play_sfx_3d(sfx, global_position, get_tree().current_scene, -4.0, 14.0)

	if box_type == "pink":
		_anomaly_triggered = true
		# Shatter open with eerie magenta glow + screech
		AudioManager.play_sfx("res://assets/sfx/pink_break_screech.wav", 2.0)
		var mat := _box_mesh.material_override as StandardMaterial3D
		if mat:
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.15, 0.72)
			mat.emission_energy_multiplier = 4.0
		_damage_overlay.visible = true
		emit_signal("anomaly_broken", self)
		return

	if drop_count >= 4 and not is_damaged:
		is_damaged = true
		if _damage_overlay and not is_trash_weird:
			_damage_overlay.visible = true
		AudioManager.play_sfx_3d("res://assets/sfx/box_crack.wav", global_position, get_tree().current_scene, -2.0, 14.0)
		emit_signal("box_damaged", self)


func serialize_state() -> Dictionary:
	return {
		"type": box_type,
		"damaged": is_damaged,
		"drop_count": drop_count,
		"pos": [global_position.x, global_position.y, global_position.z],
		"chute_slot": chute_slot_index,
		"rack_slot": rack_slot_index,
	}
