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
var trash_variant: int = 0   # 0=blank, 1=oil canister, 2=junk radio, 3=rubber duck, 4=birthday cake
var cake_flavor: int = 0     # 0=strawberry, 1=chocolate, 2=mint matcha, 3=red velvet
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


func setup(type: String, pre_damaged: bool = false, forced_trash_variant: int = -1, forced_cake_flavor: int = -1, forced_pink_variant: int = -1) -> void:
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
		pink_variant = forced_pink_variant if forced_pink_variant >= 0 else (randi() % 3)
	elif box_type == "trash":
		trash_variant = forced_trash_variant if forced_trash_variant >= 0 else (randi() % 5)
		if trash_variant > 0:
			is_trash_weird = true
		if trash_variant == 2:
			size = Vector3(0.46, 0.34, 0.30)  # Buzzing junk radio
		elif trash_variant == 3:
			size = Vector3(0.28, 0.28, 0.34)  # Slightly smaller cute rubber duck
		elif trash_variant == 4:
			cake_flavor = forced_cake_flavor if forced_cake_flavor >= 0 else (randi() % 4)
			size = Vector3(0.46, 0.36, 0.46)  # Birthday cake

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
	elif box_type == "trash" and trash_variant == 3:
		# Cute yellow Rubber Duck facing +Z so it looks straight AT you when held!
		_box_mesh.mesh = null
		var duck_root := Node3D.new()
		duck_root.scale = Vector3.ONE * 0.76
		duck_root.rotation.y = PI  # Flips beak & eyes toward +Z (toward player when held!)
		_mesh_root.add_child(duck_root)

		var duck_mat := StandardMaterial3D.new()
		duck_mat.albedo_color = Color(0.95, 0.80, 0.14)
		duck_mat.roughness = 0.38
		var beak_mat := StandardMaterial3D.new()
		beak_mat.albedo_color = Color(0.92, 0.42, 0.08)
		beak_mat.roughness = 0.42
		var eye_mat := StandardMaterial3D.new()
		eye_mat.albedo_color = Color(0.06, 0.06, 0.07)
		eye_mat.roughness = 0.15

		var body_m := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = 0.15; bs.height = 0.30; bs.radial_segments = 14; bs.rings = 8
		body_m.mesh = bs
		body_m.position = Vector3(0, -0.05, 0.02)
		body_m.scale = Vector3(0.96, 0.78, 1.24)
		body_m.material_override = duck_mat
		duck_root.add_child(body_m)

		var tail_m := MeshInstance3D.new()
		var ts := SphereMesh.new()
		ts.radius = 0.07; ts.height = 0.14; ts.radial_segments = 10
		tail_m.mesh = ts
		tail_m.position = Vector3(0, 0.02, 0.18)
		tail_m.scale = Vector3(0.75, 0.85, 1.15)
		tail_m.material_override = duck_mat
		duck_root.add_child(tail_m)

		var head_m := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.105; hs.height = 0.21; hs.radial_segments = 14; hs.rings = 8
		head_m.mesh = hs
		head_m.position = Vector3(0, 0.11, -0.09)
		head_m.material_override = duck_mat
		duck_root.add_child(head_m)

		var beak_m := MeshInstance3D.new()
		var bkm := BoxMesh.new()
		bkm.size = Vector3(0.095, 0.036, 0.095)
		beak_m.mesh = bkm
		beak_m.position = Vector3(0, 0.095, -0.20)
		beak_m.material_override = beak_mat
		duck_root.add_child(beak_m)

		for ex in [-0.048, 0.048]:
			var em := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.017; es.height = 0.034; es.radial_segments = 8
			em.mesh = es
			em.position = Vector3(ex, 0.14, -0.175)
			em.material_override = eye_mat
			duck_root.add_child(em)

		for wx in [-0.135, 0.135]:
			var wm := MeshInstance3D.new()
			var ws := SphereMesh.new()
			ws.radius = 0.068; ws.height = 0.136; ws.radial_segments = 10
			wm.mesh = ws
			wm.position = Vector3(wx, -0.03, 0.02)
			wm.scale = Vector3(0.35, 0.65, 1.35)
			wm.material_override = duck_mat
			duck_root.add_child(wm)
	elif box_type == "trash" and trash_variant == 4:
		# Cute crooked two-tier Birthday Cake: Sponge001 PBR tinted per flavor on cake tiers ONLY,
		# smooth untextured frosting/icing bands on top!
		_box_mesh.mesh = null
		var flavor_palettes := [
			[Color(0.95, 0.86, 0.68), Color(0.86, 0.56, 0.64), Color(0.54, 0.72, 0.88)],  # Strawberry Cream (vanilla sponge + pink icing)
			[Color(0.32, 0.19, 0.12), Color(0.22, 0.12, 0.08), Color(0.92, 0.76, 0.30)],  # Chocolate Fudge
			[Color(0.58, 0.76, 0.56), Color(0.92, 0.90, 0.84), Color(0.88, 0.46, 0.52)],  # Mint Matcha
			[Color(0.56, 0.16, 0.18), Color(0.92, 0.88, 0.82), Color(0.92, 0.76, 0.34)],  # Red Velvet
		]
		var pal: Array = flavor_palettes[clampi(cake_flavor, 0, 3)]
		var plate_mat := StandardMaterial3D.new()
		plate_mat.albedo_color = Color(0.88, 0.86, 0.82)
		plate_mat.roughness = 0.65

		# Textured spongy cake body ONLY (grayscale Sponge001 tinted cleanly by flavor!)
		var sponge_mat := StandardMaterial3D.new()
		sponge_mat.albedo_color = pal[0]
		if ResourceLoader.exists("res://assets/textures/sponge001_color.png"):
			sponge_mat.albedo_texture = load("res://assets/textures/sponge001_color.png")
			if ResourceLoader.exists("res://assets/textures/sponge001_normal.png"):
				sponge_mat.normal_enabled = true
				sponge_mat.normal_texture = load("res://assets/textures/sponge001_normal.png")
			if ResourceLoader.exists("res://assets/textures/sponge001_rough.png"):
				sponge_mat.roughness_texture = load("res://assets/textures/sponge001_rough.png")
				sponge_mat.roughness = 1.0
			sponge_mat.uv1_scale = Vector3(2.4, 1.4, 2.4)
		else:
			sponge_mat.roughness = 0.92

		# Smooth untextured frosting/icing trim
		var trim_icing := StandardMaterial3D.new()
		trim_icing.albedo_color = pal[1]
		trim_icing.roughness = 0.66

		var plate := MeshInstance3D.new()
		var plm := CylinderMesh.new()
		plm.top_radius = 0.24; plm.bottom_radius = 0.21; plm.height = 0.025
		plate.mesh = plm
		plate.position = Vector3(0, -0.155, 0)
		plate.material_override = plate_mat
		_mesh_root.add_child(plate)

		var tier1 := MeshInstance3D.new()
		var t1m := CylinderMesh.new()
		t1m.top_radius = 0.19; t1m.bottom_radius = 0.19; t1m.height = 0.14
		tier1.mesh = t1m
		tier1.position = Vector3(0, -0.075, 0)
		tier1.material_override = sponge_mat
		_mesh_root.add_child(tier1)

		var band1 := MeshInstance3D.new()
		var b1m := CylinderMesh.new()
		b1m.top_radius = 0.196; b1m.bottom_radius = 0.196; b1m.height = 0.042
		band1.mesh = b1m
		band1.position = Vector3(0, -0.012, 0)
		band1.material_override = trim_icing
		_mesh_root.add_child(band1)

		var tier2 := MeshInstance3D.new()
		var t2m := CylinderMesh.new()
		t2m.top_radius = 0.13; t2m.bottom_radius = 0.13; t2m.height = 0.11
		tier2.mesh = t2m
		tier2.position = Vector3(0.01, 0.055, -0.01)
		tier2.material_override = sponge_mat
		_mesh_root.add_child(tier2)

		var band2 := MeshInstance3D.new()
		var b2m := CylinderMesh.new()
		b2m.top_radius = 0.136; b2m.bottom_radius = 0.136; b2m.height = 0.036
		band2.mesh = b2m
		band2.position = Vector3(0.01, 0.104, -0.01)
		band2.material_override = trim_icing
		_mesh_root.add_child(band2)

		# Little birthday candle + subtle unshaded flame speck (no OmniLight3D!)
		var candle := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.014; cm.bottom_radius = 0.014; cm.height = 0.095
		candle.mesh = cm
		candle.position = Vector3(0.01, 0.155, -0.01)
		candle.rotation.z = 0.08
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = pal[2]
		cmat.roughness = 0.55
		candle.material_override = cmat
		_mesh_root.add_child(candle)

		var flame := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.016; fm.height = 0.044; fm.radial_segments = 8
		flame.mesh = fm
		flame.position = Vector3(0.005, 0.215, -0.01)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.82, 0.28)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.68, 0.18)
		fmat.emission_energy_multiplier = 3.2
		flame.material_override = fmat
		_mesh_root.add_child(flame)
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
			# Rubber duck gently bobs while held and quacks!
			_mesh_root.rotation.z = sin(Time.get_ticks_msec() * 0.007) * 0.07
			_junk_fx_timer -= delta
			if _junk_fx_timer <= 0.0:
				_junk_fx_timer = randf_range(3.2, 5.5)
				AudioManager.play_sfx("res://assets/sfx/duck_quack.wav", -10.5, randf_range(0.92, 1.12))
		elif trash_variant == 4:
			# Birthday cake stays gently steady
			_mesh_root.position = _base_mesh_pos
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
		if box_type == "trash" and trash_variant == 3:
			AudioManager.play_sfx("res://assets/sfx/duck_quack.wav", -5.5, randf_range(0.92, 1.12))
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


func eject_safely_from_belt(launch_vel: Vector3) -> void:
	# Belt reverse spit-back: NEVER counts as a drop or damages/breaks (even Pink!)
	on_belt = null
	is_held = false
	_just_dropped_safe = true
	_pending_drop_check = false
	_has_settled_once = true
	_fall_grace_timer = 1.2
	freeze = false
	_col_shape.set_deferred("disabled", false)
	linear_velocity = launch_vel
	angular_velocity = Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4))


func get_prompt_label() -> String:
	if box_type == "trash":
		match trash_variant:
			1: return "Pick up [Leaky Canister]"
			2: return "Pick up [Old Radio]"
			3: return "Pick up [Rubber Duck]"
			4:
				var fnames := ["Strawberry Cake", "Chocolate Cake", "Matcha Cake", "Red Velvet Cake"]
				return "Pick up [%s]" % fnames[clampi(cake_flavor, 0, 3)]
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
		"trash_variant": trash_variant,
		"cake_flavor": cake_flavor,
		"pink_variant": pink_variant,
		"pos": [global_position.x, global_position.y, global_position.z],
		"chute_slot": chute_slot_index,
		"rack_slot": rack_slot_index,
	}
