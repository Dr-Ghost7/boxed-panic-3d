extends Node3D
class_name BeltMonster
## Detailed grotesque hunched dog-like creature on a conveyor belt.
## Matte scarred hide (zero plastic shine!), smooth tapered organic limbs/torso/skull,
## sunken eye sockets with thin glowing slits, exposed curved ribs, jagged dorsal spines,
## pinned-back torn ears, crooked bony tail, hinged jaw w/ fangs, reverse-joint clawed legs.

signal killed_player()
signal retreated()

var is_present: bool = false
var is_lunging: bool = false
var target_belt_id: String = ""
var target_wing: String = ""

var _body_root: Node3D
var _head: Node3D
var _jaw: Node3D
var _tail_pivot: Node3D
var _legs: Array[Node3D] = []
var _snarl_timer: float = 1.5
var _life_timer: float = 0.0
var _lunge_t: float = 0.0
var _lunge_start: Vector3 = Vector3.ZERO
var _lunge_end: Vector3 = Vector3.ZERO
var _eye_light: OmniLight3D


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_body_root = Node3D.new()
	# Rotate 180° so snout & eyes face -Z (Godot's look_at forward!)
	_body_root.rotation.y = PI
	add_child(_body_root)

	# Matte dusty scarred hide — NO shiny plastic look!
	var hide_mat := StandardMaterial3D.new()
	hide_mat.albedo_color = Color(0.11, 0.095, 0.10)
	hide_mat.roughness = 0.92
	hide_mat.metallic_specular = 0.14
	hide_mat.rim_enabled = true
	hide_mat.rim = 0.18

	var hide_dark_mat := StandardMaterial3D.new()
	hide_dark_mat.albedo_color = Color(0.065, 0.055, 0.060)
	hide_dark_mat.roughness = 0.95
	hide_dark_mat.metallic_specular = 0.10

	var raw_mat := StandardMaterial3D.new()
	raw_mat.albedo_color = Color(0.24, 0.075, 0.085)
	raw_mat.roughness = 0.72
	raw_mat.metallic_specular = 0.24

	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.64, 0.58, 0.48)
	bone_mat.roughness = 0.80
	bone_mat.metallic_specular = 0.18

	var eye_slit_mat := StandardMaterial3D.new()
	eye_slit_mat.albedo_color = Color(1.0, 0.86, 0.48)
	eye_slit_mat.emission_enabled = true
	eye_slit_mat.emission = Color(1.0, 0.66, 0.16)
	eye_slit_mat.emission_energy_multiplier = 4.2

	# Smooth organic hunched ribcage & tapered waist/pelvis
	var chest := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.23
	cm.height = 0.84
	cm.radial_segments = 16
	cm.rings = 6
	chest.mesh = cm
	chest.position = Vector3(0, 0.60, 0.20)
	chest.rotation.x = PI * 0.5 + 0.16
	chest.scale = Vector3(0.96, 1.0, 0.88)
	chest.material_override = hide_mat
	_body_root.add_child(chest)

	var hump := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.22
	hm.height = 0.36
	hm.radial_segments = 14
	hm.rings = 6
	hump.mesh = hm
	hump.position = Vector3(0, 0.72, 0.36)
	hump.scale = Vector3(1.08, 0.90, 1.10)
	hump.material_override = hide_dark_mat
	_body_root.add_child(hump)

	var pelvis := MeshInstance3D.new()
	var pm := CapsuleMesh.new()
	pm.radius = 0.16
	pm.height = 0.66
	pm.radial_segments = 14
	pm.rings = 6
	pelvis.mesh = pm
	pelvis.position = Vector3(0, 0.49, -0.32)
	pelvis.rotation.x = PI * 0.5 - 0.20
	pelvis.material_override = hide_mat
	_body_root.add_child(pelvis)

	# Smooth curved gaunt rib arches protruding from flanks
	for i in range(5):
		var rz := -0.08 + float(i) * 0.135
		var rad := 0.19 + (0.04 if i == 2 or i == 3 else 0.0)
		for sx in [-1.0, 1.0]:
			var rib := MeshInstance3D.new()
			var rbm := CapsuleMesh.new()
			rbm.radius = 0.020
			rbm.height = 0.28
			rbm.radial_segments = 8
			rib.mesh = rbm
			rib.position = Vector3(rad * sx, 0.56, rz)
			rib.rotation = Vector3(0.08, 0.0, -0.32 * sx)
			rib.material_override = bone_mat
			_body_root.add_child(rib)

	# Tapered raw spine ridge + sharp curved dorsal bone spines
	var scar := MeshInstance3D.new()
	var scm := CapsuleMesh.new()
	scm.radius = 0.055
	scm.height = 0.92
	scm.radial_segments = 10
	scar.mesh = scm
	scar.position = Vector3(0, 0.72, 0.02)
	scar.rotation.x = PI * 0.5 - 0.05
	scar.material_override = raw_mat
	_body_root.add_child(scar)

	for i in range(6):
		var sp := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.004
		sm.bottom_radius = 0.030
		sm.height = 0.17 + (0.06 if i == 2 or i == 3 else 0.0)
		sm.radial_segments = 8
		sp.mesh = sm
		sp.position = Vector3(0, 0.80 - absf(float(i) - 2.0) * 0.045, 0.44 - float(i) * 0.16)
		sp.rotation.x = -0.52
		sp.material_override = bone_mat
		_body_root.add_child(sp)

	# Crooked bony whipping tail
	_tail_pivot = Node3D.new()
	_tail_pivot.position = Vector3(0, 0.48, -0.60)
	_body_root.add_child(_tail_pivot)
	var t_seg1 := MeshInstance3D.new()
	var t1m := CylinderMesh.new()
	t1m.top_radius = 0.022
	t1m.bottom_radius = 0.042
	t1m.height = 0.36
	t1m.radial_segments = 8
	t_seg1.mesh = t1m
	t_seg1.position = Vector3(0, -0.05, -0.16)
	t_seg1.rotation.x = -1.25
	t_seg1.material_override = hide_dark_mat
	_tail_pivot.add_child(t_seg1)
	var t_seg2 := MeshInstance3D.new()
	var t2m := CylinderMesh.new()
	t2m.top_radius = 0.008
	t2m.bottom_radius = 0.022
	t2m.height = 0.28
	t2m.radial_segments = 8
	t_seg2.mesh = t2m
	t_seg2.position = Vector3(0.03, -0.16, -0.40)
	t_seg2.rotation = Vector3(-1.45, 0.0, 0.25)
	t_seg2.material_override = bone_mat
	_tail_pivot.add_child(t_seg2)

	# Muscular curved neck + smoothed skull + elongated snout
	_head = Node3D.new()
	_head.position = Vector3(0, 0.65, 0.56)
	_body_root.add_child(_head)

	var neck := MeshInstance3D.new()
	var nkm := CapsuleMesh.new()
	nkm.radius = 0.13
	nkm.height = 0.34
	nkm.radial_segments = 12
	neck.mesh = nkm
	neck.position = Vector3(0, -0.01, -0.02)
	neck.rotation.x = 1.20
	neck.material_override = hide_mat
	_head.add_child(neck)

	var cranium := MeshInstance3D.new()
	var crm := SphereMesh.new()
	crm.radius = 0.175
	crm.height = 0.26
	crm.radial_segments = 16
	crm.rings = 8
	cranium.mesh = crm
	cranium.position = Vector3(0, 0.06, 0.08)
	cranium.scale = Vector3(0.96, 0.90, 1.15)
	cranium.material_override = hide_mat
	_head.add_child(cranium)

	# Pinned-back torn hound ears
	for sx in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := CylinderMesh.new()
		em.top_radius = 0.012
		em.bottom_radius = 0.050
		em.height = 0.20
		em.radial_segments = 8
		ear.mesh = em
		ear.position = Vector3(0.135 * sx, 0.16, -0.03)
		ear.rotation = Vector3(-0.92, 0.22 * sx, -0.45 * sx)
		ear.material_override = hide_dark_mat
		_head.add_child(ear)

	var snout := MeshInstance3D.new()
	var snm := CylinderMesh.new()
	snm.top_radius = 0.068
	snm.bottom_radius = 0.115
	snm.height = 0.36
	snm.radial_segments = 14
	snout.mesh = snm
	snout.position = Vector3(0, 0.035, 0.31)
	snout.rotation.x = PI * 0.5 + 0.04
	snout.scale = Vector3(1.0, 1.0, 0.78)
	snout.material_override = hide_mat
	_head.add_child(snout)

	var nose := MeshInstance3D.new()
	var nsm := SphereMesh.new()
	nsm.radius = 0.052
	nsm.height = 0.104
	nsm.radial_segments = 12
	nose.mesh = nsm
	nose.position = Vector3(0, 0.055, 0.47)
	nose.scale = Vector3(1.15, 0.75, 0.85)
	nose.material_override = raw_mat
	_head.add_child(nose)

	# Deep-set sunken eye sockets + thin angry glowing slits
	for sx in [-0.088, 0.088]:
		var sock := MeshInstance3D.new()
		var skm := SphereMesh.new()
		skm.radius = 0.045
		skm.height = 0.090
		skm.radial_segments = 10
		sock.mesh = skm
		sock.position = Vector3(sx, 0.09, 0.22)
		sock.scale = Vector3(1.15, 0.65, 0.60)
		sock.material_override = hide_dark_mat
		_head.add_child(sock)

		var slit := MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(0.058, 0.014, 0.020)
		slit.mesh = slm
		slit.position = Vector3(sx, 0.09, 0.246)
		slit.rotation.z = -0.24 if sx < 0 else 0.24
		slit.material_override = eye_slit_mat
		_head.add_child(slit)

	# Hinged lower jaw with tapered conical fangs
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.04, 0.16)
	_jaw.rotation.x = 0.28
	_head.add_child(_jaw)

	var mandible := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.052
	mm.bottom_radius = 0.095
	mm.height = 0.30
	mm.radial_segments = 12
	mandible.mesh = mm
	mandible.position = Vector3(0, -0.018, 0.14)
	mandible.rotation.x = PI * 0.5
	mandible.scale = Vector3(1.0, 1.0, 0.62)
	mandible.material_override = raw_mat
	_jaw.add_child(mandible)

	for tx in [-0.058, -0.022, 0.022, 0.058]:
		var tm_u := CylinderMesh.new()
		tm_u.top_radius = 0.002
		tm_u.bottom_radius = 0.013
		tm_u.height = 0.070
		tm_u.radial_segments = 8
		var tooth_u := MeshInstance3D.new()
		tooth_u.mesh = tm_u
		tooth_u.position = Vector3(tx, -0.032, 0.42)
		tooth_u.rotation.x = PI
		tooth_u.material_override = bone_mat
		_head.add_child(tooth_u)

		var tooth_l := MeshInstance3D.new()
		tooth_l.mesh = tm_u
		tooth_l.position = Vector3(tx, 0.028, 0.25)
		tooth_l.material_override = bone_mat
		_jaw.add_child(tooth_l)

	# Smooth reverse-joint muscular legs with round joints & curved bone claws
	var leg_offsets := [
		Vector3(-0.25, 0.52, 0.36),
		Vector3(0.25, 0.52, 0.36),
		Vector3(-0.23, 0.48, -0.44),
		Vector3(0.23, 0.48, -0.44),
	]
	for lp in leg_offsets:
		var piv := Node3D.new()
		piv.position = lp

		var shoulder := MeshInstance3D.new()
		var shm0 := SphereMesh.new()
		shm0.radius = 0.080
		shm0.height = 0.160
		shm0.radial_segments = 12
		shoulder.mesh = shm0
		shoulder.material_override = hide_dark_mat
		piv.add_child(shoulder)

		var thigh := MeshInstance3D.new()
		var thm := CapsuleMesh.new()
		thm.radius = 0.056
		thm.height = 0.34
		thm.radial_segments = 12
		thigh.mesh = thm
		thigh.position = Vector3(0, -0.14, -0.05)
		thigh.rotation.x = 0.36
		thigh.material_override = hide_mat
		piv.add_child(thigh)

		var hock := MeshInstance3D.new()
		var hkm := SphereMesh.new()
		hkm.radius = 0.048
		hkm.height = 0.096
		hkm.radial_segments = 10
		hock.mesh = hkm
		hock.position = Vector3(0, -0.27, -0.09)
		hock.material_override = hide_dark_mat
		piv.add_child(hock)

		var shin := MeshInstance3D.new()
		var shm := CylinderMesh.new()
		shm.top_radius = 0.044
		shm.bottom_radius = 0.028
		shm.height = 0.34
		shm.radial_segments = 10
		shin.mesh = shm
		shin.position = Vector3(0, -0.37, 0.01)
		shin.rotation.x = -0.30
		shin.material_override = hide_mat
		piv.add_child(shin)

		for ci in [-0.026, 0.0, 0.026]:
			var claw := MeshInstance3D.new()
			var clm := CylinderMesh.new()
			clm.top_radius = 0.002
			clm.bottom_radius = 0.012
			clm.height = 0.095
			clm.radial_segments = 6
			claw.mesh = clm
			claw.position = Vector3(ci, -0.495, 0.115)
			claw.rotation.x = PI * 0.5 + 0.20
			claw.material_override = bone_mat
			piv.add_child(claw)

		_body_root.add_child(piv)
		_legs.append(piv)

	_eye_light = OmniLight3D.new()
	_eye_light.position = Vector3(0, 0.68, 0.92)
	_eye_light.light_color = Color(1.0, 0.65, 0.25)
	_eye_light.light_energy = 0.60
	_eye_light.omni_range = 4.2
	_body_root.add_child(_eye_light)


func spawn_on_belt(belt_id: String, wing: String, world_pos: Vector3, face_dir: Vector3) -> void:
	is_present = true
	is_lunging = false
	target_belt_id = belt_id
	target_wing = wing
	global_position = world_pos
	look_at(world_pos + face_dir, Vector3.UP)
	_body_root.rotation = Vector3(0.0, PI, 0.0)
	_body_root.position = Vector3.ZERO
	visible = true
	_life_timer = 0.0
	_lunge_t = 0.0
	_snarl_timer = 0.6
	AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -3.0, 22.0)


func show_face_closeup(cam_pos: Vector3, player_fwd: Vector3) -> Vector3:
	# Stage the hound right in front of the player's camera, jaw wide open & warm-lit so its face reads clearly!
	is_present = true
	is_lunging = false
	visible = true
	var f := player_fwd
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
	var spot := cam_pos + f * 1.18 + Vector3(0.0, -0.68, 0.0)
	global_position = spot
	look_at(Vector3(cam_pos.x, spot.y, cam_pos.z), Vector3.UP)
	_body_root.rotation = Vector3(0.0, PI, 0.0)
	_body_root.position = Vector3.ZERO
	_head.rotation = Vector3(-0.08, 0.0, 0.0)
	_jaw.rotation.x = 0.72
	if _eye_light:
		_eye_light.light_energy = 2.6
		_eye_light.omni_range = 6.0
	return _head.global_position + Vector3(0.0, 0.04, 0.0)


func trigger_lunge_kill(target_world_pos: Vector3) -> void:
	if not is_present or is_lunging:
		return
	is_lunging = true
	_lunge_t = 0.0
	_lunge_start = global_position
	_lunge_end = target_world_pos + Vector3(0, 0.86, 0)
	AudioManager.play_sfx("res://assets/sfx/belt_monster_snarl.wav", 3.0, 1.18)
	AudioManager.play_sfx("res://assets/sfx/chute_monster_grab.wav", 2.0, 1.25)


func banish() -> void:
	if not is_present:
		return
	is_present = false
	is_lunging = false
	target_belt_id = ""
	target_wing = ""
	visible = false
	emit_signal("retreated")


func tick_monster(delta: float, player_pos: Vector3, _player_in_wing: bool) -> void:
	if not is_present:
		return

	_life_timer += delta

	# Violent leaping maul straight from the tunnel onto the player!
	if is_lunging:
		_lunge_t += delta / 0.34
		var t := clampf(_lunge_t, 0.0, 1.0)
		var arc_y := sin(t * PI) * 0.95
		global_position = _lunge_start.lerp(_lunge_end, t * t) + Vector3(0, arc_y, 0)
		look_at(_lunge_end, Vector3.UP)
		_jaw.rotation.x = 0.78 + sin(_life_timer * 48.0) * 0.16
		_body_root.rotation.z = sin(_life_timer * 42.0) * 0.22
		for li in range(_legs.size()):
			_legs[li].rotation.x = sin(_life_timer * 38.0 + float(li) * 1.6) * 0.72
		if t >= 1.0:
			is_lunging = false
			emit_signal("killed_player")
		return

	# Emerging from dark intake tunnel: heavy breathing, jittery front claws, neck craned out!
	_body_root.position.y = sin(_life_timer * 5.2) * 0.032
	_body_root.position.z = sin(_life_timer * 2.2) * 0.045
	_jaw.rotation.x = 0.26 + absf(sin(_life_timer * 4.2)) * 0.24
	if _tail_pivot != null:
		_tail_pivot.rotation.y = sin(_life_timer * 2.8) * 0.24
	# Subtle tense claw-scraping shift on front legs
	for li in range(mini(2, _legs.size())):
		_legs[li].rotation.x = sin(_life_timer * 3.4 + float(li) * PI) * 0.14

	var to_player := player_pos - global_position
	to_player.y = 0
	var dist := to_player.length()

	# Crane neck smoothly toward the player (clamped to +/-90° = 180° total arc)
	if dist > 0.1:
		var world_dir := to_player.normalized()
		var local_dir := (_body_root.global_transform.basis.inverse() * world_dir)
		var target_yaw := atan2(local_dir.x, local_dir.z)
		target_yaw = clampf(target_yaw, -PI * 0.5, PI * 0.5)
		_head.rotation.y = lerpf(_head.rotation.y, target_yaw, delta * 6.0)
	else:
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, delta * 4.0)

	_snarl_timer -= delta
	if _snarl_timer <= 0.0:
		_snarl_timer = randf_range(1.8, 3.0)
		AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -1.0, 26.0, randf_range(0.80, 1.12))

	# If player steps down the belt lane close to the tunnel mouth, lunge violently!
	if dist < 4.25:
		trigger_lunge_kill(player_pos)
		return
