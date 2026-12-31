extends CharacterBody3D
class_name PlayerController
## First-person industrial warehouse worker controller.
## Handles smooth movement, carrying inertia, dropping near feet,
## raycast interaction, flashlight with blackout flicker, and camera shake.

signal interaction_changed(prompt_text: String)
signal radiation_killed()
signal heat_killed()
signal box_dropped_on_floor(box: BoxItem)
signal interacted_target(target: Node, held_box: BoxItem)

@export var walk_speed: float = 3.15
@export var sprint_speed: float = 4.65
@export var gravity: float = 18.0

var camera: Camera3D
var head: Node3D
var interact_ray: RayCast3D
var carry_anchor: Node3D
var flashlight: SpotLight3D

var held_box: BoxItem = null
var controls_locked: bool = false
var flashlight_on: bool = false
var blackout_active: bool = false
var inside_vent: bool = false
var is_crouching: bool = false
var in_locker: bool = false
var _death_cam_active: bool = false
var _death_cam_target: Vector3 = Vector3.ZERO
var _death_cam_fov: float = 75.0
var _death_cam_move: bool = false
var _death_cam_pos: Vector3 = Vector3.ZERO
var _death_cam_speed: float = 9.0
var monster_proximity: float = 0.0  # 0..1 for flashlight flicker & dread

var _col_shape: CollisionShape3D
var _cap_shape: CapsuleShape3D
var _eye_y: float = 1.56

var _bob_time: float = 0.0
var _step_timer: float = 0.0
var _shake_amount: float = 0.0
var _current_target: Node = null
var _stamina: float = 1.0

# Red-box shoulder-harness Support Straps (visible ONLY when holding a Red box with the upgrade!)
var _straps_root: Node3D
var _strap_l: Node3D
var _strap_r: Node3D


func _ready() -> void:
	collision_layer = 4  # Player layer
	collision_mask = 1   # World walls & floor

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0, 0.86, 0)
	_col_shape = col
	_cap_shape = cap
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0, 1.56, 0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 74.0
	camera.near = 0.08
	head.add_child(camera)

	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0, 0, -3.2)
	interact_ray.collision_mask = 1 | 2 | 8  # World, Boxes, Interactables
	interact_ray.collide_with_areas = true
	interact_ray.collide_with_bodies = true
	interact_ray.hit_from_inside = true
	camera.add_child(interact_ray)

	carry_anchor = Node3D.new()
	carry_anchor.position = Vector3(0.0, -0.32, -1.05)
	camera.add_child(carry_anchor)

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.18, -0.1, -0.05)
	var has_wide := GameState.has_wide_beam()
	flashlight.light_color = Color(1.0, 0.96, 0.86)
	flashlight.light_energy = 3.4 if has_wide else 1.65
	flashlight.spot_range = 22.0 if has_wide else 10.5
	flashlight.spot_angle = 46.0 if has_wide else 28.0
	flashlight.shadow_enabled = true
	flashlight.visible = flashlight_on
	camera.add_child(flashlight)

	_build_support_straps()


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func add_shake(amount: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if in_locker:
			rotation.y = clampf(rotation.y - event.relative.x * GameState.mouse_sensitivity, _locker_base_yaw - 0.42, _locker_base_yaw + 0.42)
			head.rotation.x = clampf(head.rotation.x - event.relative.y * GameState.mouse_sensitivity, -0.35, 0.35)
		else:
			rotate_y(-event.relative.x * GameState.mouse_sensitivity)
			head.rotate_x(-event.relative.y * GameState.mouse_sensitivity)
			head.rotation.x = clampf(head.rotation.x, -1.25, 1.25)

	if event.is_action_pressed("flashlight"):
		flashlight_on = not flashlight_on
		flashlight.visible = flashlight_on
		AudioManager.play_sfx("res://assets/sfx/flashlight_click.wav", -6.0)

	if event.is_action_pressed("interact"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			capture_mouse()
			return
		_try_interact(event is InputEventMouseButton)

	if event.is_action_pressed("drop"):
		if held_box != null and not in_locker:
			# Block dropping directly onto a conveyor belt so boxes never get stuck inside belt colliders!
			if _current_target is Interactable and (_current_target as Interactable).kind == "belt":
				AudioManager.play_sfx(AudioManager.REJECT_SFX, -12.0)
				return
			drop_held_box_to_floor()


var _locker_base_yaw: float = 0.0


func enter_locker(view_pos: Vector3, face_yaw: float) -> void:
	in_locker = true
	_locker_base_yaw = face_yaw
	global_position = view_pos
	rotation.y = face_yaw
	head.rotation.x = 0.0
	velocity = Vector3.ZERO
	AudioManager.play_sfx("res://assets/sfx/locker_creak.wav", -4.0, 0.95)


func exit_locker(out_pos: Vector3) -> void:
	in_locker = false
	global_position = out_pos
	AudioManager.play_sfx("res://assets/sfx/locker_creak.wav", -4.0, 1.12)


func start_death_cam(look_at_pos: Vector3, fov_target: float = 40.0, move_to: Vector3 = Vector3.ZERO, do_move: bool = false, cam_speed: float = 9.0) -> void:
	_death_cam_active = true
	_death_cam_target = look_at_pos
	_death_cam_fov = fov_target
	_death_cam_move = do_move
	_death_cam_pos = move_to
	_death_cam_speed = cam_speed
	controls_locked = true


func update_death_cam_target(look_at_pos: Vector3) -> void:
	_death_cam_target = look_at_pos


func _physics_process(delta: float) -> void:
	if _death_cam_active:
		velocity = Vector3.ZERO
		if _death_cam_move:
			global_position = global_position.lerp(_death_cam_pos, minf(1.0, delta * _death_cam_speed * 0.45))
		camera.fov = lerpf(camera.fov, _death_cam_fov, minf(1.0, delta * _death_cam_speed))
		var target_xf := camera.global_transform.looking_at(_death_cam_target, Vector3.UP)
		camera.global_transform.basis = camera.global_transform.basis.slerp(target_xf.basis, minf(1.0, delta * _death_cam_speed))
		if _shake_amount > 0.001:
			_shake_amount = maxf(0.0, _shake_amount - delta * 1.4)
			camera.position = Vector3(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount), 0.0)
		return
	if controls_locked or in_locker:
		velocity = Vector3.ZERO
		if not in_locker:
			move_and_slide()
		if in_locker:
			_update_interaction_ray()
		return

	# Movement input + crouch / crawl inside vents!
	var want_crouch := inside_vent or Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	is_crouching = want_crouch
	var target_h := 0.88 if is_crouching else 1.72
	var target_eye := 0.66 if is_crouching else 1.56
	_cap_shape.height = lerpf(_cap_shape.height, target_h, delta * 14.0)
	_col_shape.position.y = _cap_shape.height * 0.5
	_eye_y = lerpf(_eye_y, target_eye, delta * 14.0)

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()

	var boots_lvl := GameState.get_heavy_boots_level()
	var has_boots := boots_lvl > 0
	var is_sprinting := (not is_crouching) and Input.is_action_pressed("sprint") and dir.length() > 0.1 and _stamina > 0.08
	var rush_bonus := GameState.get_rush_speed_bonus()
	var cur_walk := walk_speed + rush_bonus
	var cur_sprint := sprint_speed + rush_bonus + (0.48 if boots_lvl >= 2 else (0.28 if boots_lvl == 1 else 0.0))
	var speed := (2.05 if inside_vent else 2.10) if is_crouching else (cur_sprint if is_sprinting else cur_walk)
	if is_sprinting:
		var drain := 0.15 if boots_lvl >= 2 else (0.20 if boots_lvl == 1 else 0.30)
		_stamina = maxf(0.0, _stamina - delta * drain)
	else:
		var regen := 0.56 if boots_lvl >= 2 else (0.42 if boots_lvl == 1 else 0.20)
		_stamina = minf(1.0, _stamina + delta * regen)

	var heavy := held_box != null and held_box.box_type == "red"
	if heavy:
		speed *= GameState.get_heavy_speed_multiplier()
		if is_sprinting:
			speed *= 0.92

	if dir.length() > 0.01:
		velocity.x = lerpf(velocity.x, dir.x * speed, delta * 12.0)
		velocity.z = lerpf(velocity.z, dir.z * speed, delta * 12.0)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Head bob + softer, calmer footsteps
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 0.55 and is_on_floor():
		_bob_time += delta * flat_speed * (2.0 if heavy else 2.3)
		var bob_y := sin(_bob_time) * (0.036 if heavy else (0.014 if is_crouching else 0.022))
		head.position.y = lerpf(head.position.y, _eye_y + bob_y, delta * 12.0)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = (0.72 if heavy else (0.50 if is_crouching else 0.58)) * (0.78 if is_sprinting else 1.0)
			var step_sfx := "res://assets/sfx/footstep_heavy.wav" if heavy else "res://assets/sfx/footstep_concrete.wav"
			var step_db := (-21.0 if not heavy else -16.5) - (5.5 if boots_lvl >= 2 else (3.0 if has_boots else 0.0)) - (4.0 if is_crouching else 0.0)
			AudioManager.play_sfx(step_sfx, step_db, randf_range(0.88, 1.04))
	else:
		head.position.y = lerpf(head.position.y, _eye_y, delta * 10.0)

	# Subtle strafe camera roll + heavy dip
	var target_roll := -input_vec.x * 0.025
	if heavy:
		target_roll += sin(_bob_time * 0.5) * 0.018
	camera.rotation.z = lerpf(camera.rotation.z, target_roll, delta * 8.0)

	# Camera shake decay
	if _shake_amount > 0.001:
		camera.h_offset = randf_range(-_shake_amount, _shake_amount)
		camera.v_offset = randf_range(-_shake_amount, _shake_amount)
		_shake_amount = maxf(0.0, _shake_amount - delta * 0.35)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	# Carried box smooth follow
	if is_instance_valid(held_box):
		var anchor_pos := carry_anchor.global_position
		if heavy:
			anchor_pos.y -= 0.14
		held_box.global_position = held_box.global_position.lerp(anchor_pos, delta * 18.0)
		held_box.global_rotation = held_box.global_rotation.lerp(Vector3(0.0, camera.global_rotation.y, 0.0), delta * 14.0)
		if held_box.is_radiation_lethal():
			emit_signal("radiation_killed")
		elif held_box.is_heat_lethal():
			emit_signal("heat_killed")
	else:
		held_box = null

	# Flashlight flicker during blackout or near monsters
	if flashlight_on:
		var has_wide := GameState.has_wide_beam()
		var base_energy := 3.4 if has_wide else 1.65
		var flicker_chance := 0.015 if blackout_active else 0.0
		flicker_chance += monster_proximity * 0.12
		if randf() < flicker_chance:
			flashlight.light_energy = base_energy * randf_range(0.05, 0.45)
		else:
			flashlight.light_energy = lerpf(flashlight.light_energy, base_energy, delta * 14.0)

	_update_support_straps(heavy, flat_speed)
	_update_interaction_ray()


func _update_interaction_ray() -> void:
	_current_target = null
	var prompt := ""
	var col: Object = null
	if interact_ray.is_colliding():
		col = interact_ray.get_collider()

	# Close-range fallback for panicked players pressed flush against exits, doors, or vents!
	# Checks layer 8 (Interactables) directly when the main ray misses or hits a wall first.
	var valid_hit := (col is BoxItem and held_box == null) or (col != null and col.has_method("get_interact_prompt"))
	if not valid_hit:
		var space := get_world_3d().direct_space_state
		if space:
			var cam_pos := camera.global_position
			var fwd := -camera.global_transform.basis.z
			var q := PhysicsPointQueryParameters3D.new()
			q.position = cam_pos + fwd * 0.25
			q.collision_mask = 8
			q.collide_with_bodies = true
			q.collide_with_areas = true
			var pts := space.intersect_point(q, 4)
			if pts.is_empty():
				q.position = cam_pos
				pts = space.intersect_point(q, 4)
			for hit in pts:
				var c = hit.get("collider", null)
				if c != null and c.has_method("get_interact_prompt"):
					col = c
					break

	if col is BoxItem and held_box == null:
		_current_target = col
		prompt = col.get_prompt_label()
	elif col != null and col.has_method("get_interact_prompt"):
		var p: String = col.get_interact_prompt(held_box)
		if p != "":
			_current_target = col
			prompt = p
	elif held_box != null:
		prompt = "[G / RMB] Drop"

	emit_signal("interaction_changed", prompt)


func _try_interact(is_mouse_click: bool = false) -> void:
	if is_instance_valid(_current_target):
		if _current_target is BoxItem and held_box == null:
			emit_signal("interacted_target", _current_target, null)
			return
		# Only keyboard [E] can place on a belt or store in a rack — LMB stays for pick ups & other interactions!
		if is_mouse_click and held_box != null and _current_target is Interactable:
			var k: String = (_current_target as Interactable).kind
			if k == "belt" or k == "rack_slot":
				return
		emit_signal("interacted_target", _current_target, held_box)


func grab_box(box: BoxItem) -> void:
	if held_box != null or not is_instance_valid(box):
		return
	held_box = box
	box.set_held_state(true)
	# Wake any nearby sleeping boxes so stacked cargo falls immediately
	for node in get_tree().get_nodes_in_group("boxes"):
		if node is RigidBody3D and node != box and not node.freeze:
			node.sleeping = false
	if box.box_type == "red":
		add_shake(0.025)


func release_box_silently() -> BoxItem:
	var b := held_box
	held_box = null
	return b


func drop_held_box_to_floor() -> void:
	if not is_instance_valid(held_box):
		held_box = null
		return
	var b := held_box
	held_box = null

	# Drop normally near player's feet with a slight forward distance.
	var fwd := -transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var drop_pos := global_position + fwd * 1.05 + Vector3(0, 0.72, 0)
	b.global_position = drop_pos
	b.global_rotation = Vector3(0.0, rotation.y, 0.0)
	b.linear_velocity = fwd * 0.9 + Vector3(0, -1.2, 0)
	b.angular_velocity = Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.4), randf_range(-0.6, 0.6))
	b.set_held_state(false)
	emit_signal("box_dropped_on_floor", b)


func _build_support_straps() -> void:
	# Woven nylon shoulder-harness Support Straps using AmbientCG Fabric029!
	_straps_root = Node3D.new()
	_straps_root.visible = false
	camera.add_child(_straps_root)

	var strap_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/fabric029_color.png"):
		strap_mat.albedo_texture = load("res://assets/textures/fabric029_color.png")
		strap_mat.albedo_color = Color(0.28, 0.28, 0.30)  # Dark charcoal woven nylon
		if ResourceLoader.exists("res://assets/textures/fabric029_normal.png"):
			strap_mat.normal_enabled = true
			strap_mat.normal_texture = load("res://assets/textures/fabric029_normal.png")
		if ResourceLoader.exists("res://assets/textures/fabric029_rough.png"):
			strap_mat.roughness_texture = load("res://assets/textures/fabric029_rough.png")
			strap_mat.roughness = 1.0
		strap_mat.uv1_scale = Vector3(1.0, 5.5, 1.0)
	else:
		strap_mat.albedo_color = Color(0.06, 0.06, 0.07)
		strap_mat.roughness = 0.84

	var buckle_mat := StandardMaterial3D.new()
	buckle_mat.albedo_color = Color(0.56, 0.58, 0.60)
	buckle_mat.metallic = 0.82
	buckle_mat.roughness = 0.34

	_strap_l = _build_single_strap(strap_mat, buckle_mat)
	_strap_r = _build_single_strap(strap_mat, buckle_mat)
	_straps_root.add_child(_strap_l)
	_straps_root.add_child(_strap_r)


func _build_single_strap(strap_mat: Material, buckle_mat: Material) -> Node3D:
	var root := Node3D.new()
	var belt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.052, 0.012, 1.0)
	belt.mesh = bm
	belt.material_override = strap_mat
	belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(belt)

	# Small metal tension buckle framing the outer lower corner
	var buckle := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.064, 0.022, 0.048)
	buckle.mesh = bkm
	buckle.position = Vector3(0.0, 0.004, -0.10)
	buckle.material_override = buckle_mat
	buckle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(buckle)
	return root


func _update_support_straps(heavy: bool, flat_speed: float) -> void:
	if not is_instance_valid(_straps_root):
		return
	var show_straps := heavy and not GameState.is_rush_mode() and int(GameState.upgrades.get("heavy_straps", 0)) > 0
	_straps_root.visible = show_straps
	if not show_straps:
		return
	var bob := sin(_bob_time * 0.5) * 0.012 if flat_speed > 0.5 else 0.0
	var box_y := -0.44 + bob * 0.5
	# Gently frame outer edges of screen from shoulder level down to Red box corners
	_orient_strap(_strap_l, Vector3(-0.42, 0.16, -0.20), Vector3(-0.35, box_y + 0.04, -0.94))
	_orient_strap(_strap_r, Vector3(0.42, 0.16, -0.20), Vector3(0.35, box_y + 0.04, -0.94))


func _orient_strap(strap: Node3D, start_pt: Vector3, end_pt: Vector3) -> void:
	var mid := (start_pt + end_pt) * 0.5
	var dir := end_pt - start_pt
	var dist := dir.length()
	if dist < 0.01:
		return
	var b := Basis.looking_at(dir / dist, Vector3.UP)
	strap.basis = b.scaled_local(Vector3(1.0, 1.0, dist))
	strap.position = mid
