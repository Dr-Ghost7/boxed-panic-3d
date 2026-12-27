extends Node3D
class_name JeremyMonster
## Jeremy (The Darkness): Towering, unnaturally thin shadow entity in a tattered suit.
## No cartoonish round eyes — deep dark eye sockets with tiny razor-thin cold white glints,
## crooked head tilt, elongated clawed arms, tattered coattails, and erratic twitching!

signal touched_player()

var is_active: bool = false
var move_speed: float = 1.62
var grace_pause: float = 0.0

var _visual: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _drone_player: AudioStreamPlayer3D
var _step_timer: float = 0.0
var _hover_t: float = 0.0
var _twitch_timer: float = 1.2


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_visual = Node3D.new()
	# Rotate model 180° so face, collar, tie, and glowing white eyes face -Z (Godot's look_at forward!)
	_visual.rotation.y = PI
	add_child(_visual)

	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.015, 0.015, 0.022)
	suit_mat.roughness = 0.94

	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color(0.028, 0.026, 0.036)
	coat_mat.roughness = 0.88
	coat_mat.rim_enabled = true
	coat_mat.rim = 0.55

	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color(0.50, 0.50, 0.55)
	shirt_mat.emission_enabled = true
	shirt_mat.emission = Color(0.24, 0.26, 0.30)
	shirt_mat.emission_energy_multiplier = 0.38

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.06, 0.055, 0.065)
	skin_mat.roughness = 0.65
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.72

	var glint_mat := StandardMaterial3D.new()
	glint_mat.albedo_color = Color(0.95, 0.97, 1.0)
	glint_mat.emission_enabled = true
	glint_mat.emission = Color(0.88, 0.94, 1.0)
	glint_mat.emission_energy_multiplier = 4.2

	# Subtle dark shadow pool on floor beneath him
	var aura := MeshInstance3D.new()
	var am_q := QuadMesh.new()
	am_q.size = Vector2(1.65, 1.65)
	aura.mesh = am_q
	aura.rotation.x = -PI * 0.5
	aura.position = Vector3(0, 0.02, 0)
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.0, 0.0, 0.0, 0.65)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura.material_override = amat
	_visual.add_child(aura)

	# Long gaunt rectangular trouser legs (sharper silhouette than cylinders)
	for lx in [-0.14, 0.14]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.13, 1.42, 0.14)
		leg.mesh = lm
		leg.position = Vector3(lx, 0.71, 0)
		leg.material_override = suit_mat
		_visual.add_child(leg)

	# Narrow hunched torso + jagged tattered coattails
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.52, 1.02, 0.26)
	torso.mesh = tm
	torso.position = Vector3(0, 1.84, 0.02)
	torso.rotation.x = 0.09
	torso.material_override = coat_mat
	_visual.add_child(torso)

	# Tattered coat flaps hanging asymmetrically
	for fx in [-0.20, 0.0, 0.18]:
		var flap := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.16, 0.62 if fx != 0.0 else 0.48, 0.04)
		flap.mesh = fm
		flap.position = Vector3(fx, 1.12, -0.13)
		flap.rotation.z = fx * 0.28
		flap.material_override = coat_mat
		_visual.add_child(flap)

	# Sloping sharp shoulder pads
	for sx in [-0.28, 0.28]:
		var sh := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.22, 0.16, 0.26)
		sh.mesh = sm
		sh.position = Vector3(sx, 2.26, 0.04)
		sh.rotation.z = -sx * 0.48
		sh.material_override = coat_mat
		_visual.add_child(sh)

	# Faint dirty collar & crooked tie
	var collar := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.14, 0.24, 0.03)
	collar.mesh = cm
	collar.position = Vector3(0, 2.20, 0.16)
	collar.material_override = shirt_mat
	_visual.add_child(collar)

	var tie := MeshInstance3D.new()
	var tim := BoxMesh.new()
	tim.size = Vector3(0.035, 0.44, 0.038)
	tie.mesh = tim
	tie.position = Vector3(0.01, 1.98, 0.17)
	tie.rotation.z = 0.08
	tie.material_override = suit_mat
	_visual.add_child(tie)

	# Impossibly long hanging arms with sharp clawed finger tips
	_left_arm = _build_arm(-0.34, coat_mat, skin_mat)
	_right_arm = _build_arm(0.34, coat_mat, skin_mat)
	_visual.add_child(_left_arm)
	_visual.add_child(_right_arm)

	# Crooked long neck + angular skull-like head with SLIT eye glints
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 2.38, 0.06)
	_head_pivot.rotation.z = 0.18  # Eerie permanent tilt
	_visual.add_child(_head_pivot)

	var neck := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.11, 0.22, 0.11)
	neck.mesh = nm
	neck.position = Vector3(0, 0.08, 0)
	neck.material_override = skin_mat
	_head_pivot.add_child(neck)

	var skull := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.24, 0.34, 0.24)
	skull.mesh = hbm
	skull.position = Vector3(0, 0.32, 0.02)
	skull.material_override = skin_mat
	_head_pivot.add_child(skull)

	# Two crisp cold glowing white eyes deep in the shadow face (unmistakable in the dark!)
	var eye_glint_mat := StandardMaterial3D.new()
	eye_glint_mat.albedo_color = Color(1.0, 1.0, 1.0)
	eye_glint_mat.emission_enabled = true
	eye_glint_mat.emission = Color(0.95, 0.98, 1.0)
	eye_glint_mat.emission_energy_multiplier = 7.5
	for ex in [-0.068, 0.068]:
		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.058, 0.022, 0.018)
		eye.mesh = em
		eye.position = Vector3(ex, 0.35, 0.148)
		eye.rotation.z = 0.08 if ex < 0 else -0.08
		eye.material_override = eye_glint_mat
		_head_pivot.add_child(eye)

	var face_glow := OmniLight3D.new()
	face_glow.position = Vector3(0, 0.35, 0.24)
	face_glow.light_color = Color(0.85, 0.92, 1.0)
	face_glow.light_energy = 0.42
	face_glow.omni_range = 2.6
	_head_pivot.add_child(face_glow)

	# Ambient spatial drone
	_drone_player = AudioStreamPlayer3D.new()
	_drone_player.max_distance = 26.0
	_drone_player.unit_size = 4.5
	_drone_player.volume_db = -3.0
	var s := AudioManager.load_sound("res://assets/sfx/jeremy_drone.wav")
	if s:
		_drone_player.stream = s
	add_child(_drone_player)
	_drone_player.finished.connect(func():
		if is_active and _drone_player.stream:
			_drone_player.play()
	)


func _build_arm(x_off: float, coat_mat: Material, skin_mat: Material) -> Node3D:
	var piv := Node3D.new()
	piv.position = Vector3(x_off, 2.22, 0.04)

	var sleeve := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.095, 1.08, 0.10)
	sleeve.mesh = sm
	sleeve.position = Vector3(0, -0.54, 0)
	sleeve.material_override = coat_mat
	piv.add_child(sleeve)

	# Long gaunt wrist + sharp fingers
	var hand := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.08, 0.18, 0.05)
	hand.mesh = hm
	hand.position = Vector3(0, -1.14, 0.02)
	hand.material_override = skin_mat
	piv.add_child(hand)

	for fi in range(4):
		var cl := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.014, 0.16 + (0.04 if fi == 1 else 0.0), 0.014)
		cl.mesh = cm
		cl.position = Vector3(-0.028 + float(fi) * 0.018, -1.28, 0.02)
		cl.rotation.x = 0.22
		cl.material_override = skin_mat
		piv.add_child(cl)

	return piv


func summon(spawn_pos: Vector3, speed: float = 1.62, initial_grace: float = 0.0) -> void:
	is_active = true
	move_speed = speed
	grace_pause = initial_grace
	global_position = spawn_pos
	visible = true
	if _drone_player and _drone_player.stream and not _drone_player.playing:
		_drone_player.play()


func dismiss() -> void:
	is_active = false
	visible = false
	if _drone_player:
		_drone_player.stop()


func tick_jeremy(delta: float, player_pos: Vector3) -> float:
	if not is_active:
		return 0.0

	_hover_t += delta
	_visual.position.y = sin(_hover_t * 2.0) * 0.03

	# Unsettling sudden head-snap twitch
	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(0.65, 2.2)
		_head_pivot.rotation.z = randf_range(-0.42, 0.42)
		_head_pivot.rotation.y = randf_range(-0.22, 0.22)
	else:
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.18, delta * 3.0)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, delta * 3.5)

	# Creepy slow arm sway
	_left_arm.rotation.x = sin(_hover_t * 1.6) * 0.10
	_right_arm.rotation.x = -sin(_hover_t * 1.6) * 0.10

	var target := Vector3(player_pos.x, global_position.y, player_pos.z)
	var diff := target - global_position
	var dist := diff.length()
	if dist > 0.05:
		look_at(target, Vector3.UP)

	if grace_pause > 0.0:
		grace_pause -= delta
		return clampf(1.0 - (dist / 16.0), 0.0, 0.6)

	if dist > 0.05:
		# Subtle stuttering glide movement
		var stutter := 1.0 + (0.35 if sin(_hover_t * 9.0) > 0.85 else -0.08)
		global_position += diff.normalized() * move_speed * stutter * delta

	_step_timer -= delta
	if _step_timer <= 0.0 and dist > 1.2:
		_step_timer = 0.92
		AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -7.0, 20.0)

	if dist < 1.22:
		dismiss()
		emit_signal("touched_player")
		return 1.0

	return clampf(1.0 - (dist / 14.0), 0.0, 1.0)
