extends RigidBody3D
class_name BoxItem
## Physical 3D cargo box with distinct label textures, drop durability,
## glowing radiation fuse (yellow), heavy weight (red), horror variants (pink),
## and useless trash items with fun quirky side effects!

signal anomaly_broken(box: BoxItem)
signal box_damaged(box: BoxItem)

var box_type: String = "green"
var is_damaged: bool = false
var penalty_charged: bool = false  # Prevents double-charging player-damaged boxes on belt
var drop_count: int = 0
var is_held: bool = false
var is_trash_weird: bool = false
var trash_variant: int = 0   # 0=blank, 1=oil canister, 2=junk radio, 3=scrap crate
var pink_variant: int = 0    # 0=seal, 1=eyes, 2=blood/scratches

## Slot references
var chute_slot_index: int = -1
var rack_slot_index: int = -1
var on_belt: Node3D = null

## Runtime drop protection
var _pending_drop_check: bool = false
var _drop_check_timer: float = 0.0
var _just_dropped_safe: bool = false
var _has_settled_once: bool = false
var _fall_grace_timer: float = 0.35

## Visual & audio timers
var _mesh_root: Node3D
var _box_mesh: MeshInstance3D
var _damage_overlay: MeshInstance3D
var _rad_light: OmniLight3D
var _tap_timer: float = 1.8
var _junk_fx_timer: float = 1.6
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

const PINK_VARIANTS := [
	"res://assets/textures/label_pink.png",
	"res://assets/textures/label_pink_eyes.png",
	"res://assets/textures/label_pink_blood.png",
]

const DAMAGE_TEX_PATH := "res://assets/textures/label_damaged.png"


func setup(type: String, pre_damaged: bool = false) -> void:
	box_type = type
	is_damaged = pre_damaged
	name = "Box_%s_%d" % [type, randi() % 9999]

	collision_layer = 2
	collision_mask = 1 | 2
	add_to_group("boxes")
	continuous_cd = true
	can_sleep = false  # Prevents stacked boxes from staying frozen mid-air when bottom box is pulled away!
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
		pink_variant = randi() % 3
	elif box_type == "trash":
		trash_variant = randi() % 4
		if trash_variant > 0:
			is_trash_weird = true
		if trash_variant == 2:
			size = Vector3(0.46, 0.34, 0.30)  # Buzzing junk radio
		elif trash_variant == 3:
			size = Vector3(0.66, 0.28, 0.52)  # Flat crooked scrap crate

	_col_shape = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	_col_shape.shape = shape
	add_child(_col_shape)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	_box_mesh = MeshInstance3D.new()
	if box_type == "trash" and trash_variant == 1:
		# Leaky oil canister
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.20
		cyl.bottom_radius = 0.23
		cyl.height = 0.52
		_box_mesh.mesh = cyl
		var weird_mat := StandardMaterial3D.new()
		weird_mat.albedo_color = Color(0.24, 0.26, 0.24)
		weird_mat.roughness = 0.42
		weird_mat.metallic = 0.45
		_box_mesh.material_override = weird_mat
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.224
		bm.bottom_radius = 0.228
		bm.height = 0.08
		band.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.62, 0.24, 0.16)
		bmat.roughness = 0.7
		band.material_override = bmat
		_box_mesh.add_child(band)
	elif box_type == "trash" and trash_variant == 2:
		# Dead-frequency buzzing junk radio with glowing amber dial
		var bmesh := BoxMesh.new()
		bmesh.size = size
		_box_mesh.mesh = bmesh
		var rmat := StandardMaterial3D.new()
		if ResourceLoader.exists("res://assets/textures/label_junk_radio.png"):
			rmat.albedo_texture = load("res://assets/textures/label_junk_radio.png")
		else:
			rmat.albedo_color = Color(0.22, 0.24, 0.22)
		rmat.roughness = 0.55
		rmat.metallic = 0.35
		_box_mesh.material_override = rmat

		# Soft 3D positional lo-fi AM-radio Für Elise Easter egg (stops automatically when burned!)
		var radio_stream := AudioManager.load_sound("res://assets/sfx/radio_fur_elise.wav")
		if radio_stream:
			var rp := AudioStreamPlayer3D.new()
			rp.stream = radio_stream
			rp.volume_db = -8.5
			rp.max_distance = 11.0
			rp.unit_size = 1.9
			rp.finished.connect(func():
				if is_instance_valid(rp):
					rp.play()
			)
			_mesh_root.add_child(rp)
			rp.play()
	else:
		var bmesh := BoxMesh.new()
		bmesh.size = size
		_box_mesh.mesh = bmesh
		var mat := StandardMaterial3D.new()
		var tex_path: String = LABEL_PATHS.get(box_type, LABEL_PATHS["trash"])
		if box_type == "pink":
			tex_path = PINK_VARIANTS[pink_variant]
		if ResourceLoader.exists(tex_path):
			mat.albedo_texture = load(tex_path)
		else:
			mat.albedo_color = NightConfigs.BOX_COLORS.get(box_type, Color.GRAY)
		mat.roughness = 0.80
		if box_type == "yellow":
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.82, 0.14)
			mat.emission_energy_multiplier = 0.55
		_box_mesh.material_override = mat

	_mesh_root.add_child(_box_mesh)

	# Pink slightly ajar cracked lid strip on blood/eyes variants!
	if box_type == "pink" and pink_variant > 0:
		var lid := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(size.x * 1.01, 0.04, size.z * 0.55)
		lid.mesh = lm
		lid.position = Vector3(0, size.y * 0.5 + 0.02, -size.z * 0.18)
		lid.rotation.x = 0.24
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color(0.62, 0.42, 0.52) if pink_variant == 1 else Color(0.45, 0.14, 0.18)
		lmat.roughness = 0.85
		lid.material_override = lmat
		_mesh_root.add_child(lid)

	# Yellow RAD-07 real subtle self-glow light!
	if box_type == "yellow":
		_rad_light = OmniLight3D.new()
		_rad_light.position = Vector3(0, 0.12, 0)
		_rad_light.light_color = Color(1.0, 0.88, 0.18)
		_rad_light.light_energy = 0.85
		_rad_light.omni_range = 3.2
		_mesh_root.add_child(_rad_light)

	# Damage crack overlay mesh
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

	# Pink anomalous box: NO glow in the dark — violent erratic rattling bursts + knocking!
	if box_type == "pink" and not _anomaly_triggered:
		var t_ms := Time.get_ticks_msec() * 0.001
		# Violent spasm wave alternating between tense stillness and furious rattling!
		var spasm := sin(t_ms * 2.1 + float(pink_variant) * 1.7) * 0.5 + 0.5
		var burst := 1.0 if spasm > 0.32 else 0.22
		var amp := (0.036 if is_held else 0.026) * burst
		var rot_amp := (0.11 if is_held else 0.075) * burst
		_mesh_root.position = _base_mesh_pos + Vector3(
			randf_range(-amp, amp),
			randf_range(-amp * 0.65, amp * 0.65),
			randf_range(-amp, amp)
		)
		_mesh_root.rotation = Vector3(
			randf_range(-rot_amp, rot_amp),
			randf_range(-rot_amp * 0.7, rot_amp * 0.7),
			randf_range(-rot_amp, rot_amp)
		)
		_tap_timer -= delta
		if _tap_timer <= 0.0:
			_tap_timer = randf_range(0.9, 2.0) if is_held else randf_range(2.2, 4.2)
			AudioManager.play_sfx_3d(
				"res://assets/sfx/pink_heartbeat_tap.wav",
				global_position, get_tree().current_scene, -5.0 if is_held else -10.5, 12.0,
				randf_range(0.90, 1.25)
			)
	elif box_type == "trash" and is_held:
		# Fun subtle side effects on useless trash items!
		if trash_variant == 1:
			# Leaky canister wobbles slightly + soft wet drip
			_mesh_root.position = _base_mesh_pos + Vector3(sin(Time.get_ticks_msec() * 0.008) * 0.018, 0, 0)
			_junk_fx_timer -= delta
			if _junk_fx_timer <= 0.0:
				_junk_fx_timer = randf_range(1.4, 2.4)
				AudioManager.play_sfx("res://assets/sfx/jeremy_step.wav", -18.0, randf_range(1.5, 1.9))
		elif trash_variant == 2:
			# Old radio plays tinny 3D Für Elise from its attached speaker (no geiger click spam!)
			_mesh_root.position = _base_mesh_pos
		elif trash_variant == 3:
			# Crooked scrap crate sways slightly
			_mesh_root.rotation.z = sin(Time.get_ticks_msec() * 0.006) * 0.08
	else:
		_mesh_root.position = _base_mesh_pos
		_mesh_root.rotation.z = 0.0

	# Yellow radiation self-glow + Geiger ticking
	if box_type == "yellow":
		var ratio := get_radiation_ratio()
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.005 + ratio * 0.018))
		if _rad_light:
			_rad_light.light_energy = lerpf(0.65, 2.2, ratio) * (0.8 + 0.35 * pulse)
		if is_held:
			_radiation_held_time += delta
			_geiger_timer -= delta
			if _geiger_timer <= 0.0:
				_geiger_timer = lerpf(0.55, 0.08, ratio)
				AudioManager.play_sfx("res://assets/sfx/geiger_tick.wav", lerpf(-14.0, -3.0, ratio), randf_range(0.9, 1.2))
		else:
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
	if box_type == "trash":
		match trash_variant:
			1: return "Pick up [Leaky Canister]"
			2: return "Pick up [Old Radio]"
			3: return "Pick up [Scrap Crate]"
			_: return "Pick up [%sBlank Box]" % ("DAMAGED " if is_damaged else "")
	var tag := "DAMAGED " if is_damaged else ""
	return "Pick up [%s%s Box]" % [tag, box_type.capitalize()]


func _on_body_entered(body: Node) -> void:
	if is_held or _fall_grace_timer > 0.0:
		return
	if not _has_settled_once:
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
		"penalty_charged": penalty_charged,
		"drop_count": drop_count,
		"pos": [global_position.x, global_position.y, global_position.z],
		"chute_slot": chute_slot_index,
		"rack_slot": rack_slot_index,
	}
