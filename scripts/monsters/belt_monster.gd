extends Node3D
class_name BeltMonster
## Detailed grotesque hunched dog-like creature on a conveyor belt.
## No cartoonish round eyes — deep-set angled sockets with thin glowing slits,
## jagged spine blades, exposed curved ribs, crooked jaw, sharp teeth, reverse-joint clawed legs.

signal killed_player()
signal retreated()

var is_present: bool = false
var target_belt_id: String = ""
var target_wing: String = ""

var _body_root: Node3D
var _head: Node3D
var _jaw: Node3D
var _legs: Array[Node3D] = []
var _snarl_timer: float = 1.5
var _life_timer: float = 0.0
var _eye_light: OmniLight3D


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_body_root = Node3D.new()
	# Rotate 180° so snout & eyes face -Z (Godot's look_at forward!)
	_body_root.rotation.y = PI
	add_child(_body_root)

	var hide_mat := StandardMaterial3D.new()
	hide_mat.albedo_color = Color(0.11, 0.09, 0.10)
	hide_mat.roughness = 0.38
	hide_mat.rim_enabled = true
	hide_mat.rim = 0.35

	var raw_mat := StandardMaterial3D.new()
	raw_mat.albedo_color = Color(0.26, 0.08, 0.09)
	raw_mat.roughness = 0.32

	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.68, 0.62, 0.52)
	bone_mat.roughness = 0.55

	var eye_slit_mat := StandardMaterial3D.new()
	eye_slit_mat.albedo_color = Color(1.0, 0.85, 0.45)
	eye_slit_mat.emission_enabled = true
	eye_slit_mat.emission = Color(1.0, 0.68, 0.18)
	eye_slit_mat.emission_energy_multiplier = 4.0

	# Gaunt hunched chest & narrower abdomen (angular, malnourished dog silhouette)
	var chest := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.48, 0.38, 0.64)
	chest.mesh = cm
	chest.position = Vector3(0, 0.58, 0.18)
	chest.rotation.x = 0.14
	chest.material_override = hide_mat
	_body_root.add_child(chest)

	var pelvis := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.32, 0.28, 0.54)
	pelvis.mesh = pm
	pelvis.position = Vector3(0, 0.46, -0.34)
	pelvis.rotation.x = -0.18
	pelvis.material_override = hide_mat
	_body_root.add_child(pelvis)

	# Exposed gaunt rib slats along both sides
	for i in range(4):
		var rz := -0.04 + float(i) * 0.15
		for sx in [-1.0, 1.0]:
			var rib := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(0.05, 0.26, 0.04)
			rib.mesh = rbm
			rib.position = Vector3(0.24 * sx, 0.56, rz)
			rib.rotation.z = -0.25 * sx
			rib.material_override = bone_mat
			_body_root.add_child(rib)

	# Jagged dorsal spine blades down its back
	for i in range(6):
		var sp := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.04, 0.14 + (0.06 if i == 2 or i == 3 else 0.0), 0.08)
		sp.mesh = sm
		sp.position = Vector3(0, 0.78 - abs(float(i) - 2.0) * 0.04, 0.42 - float(i) * 0.16)
		sp.rotation.x = -0.45
		sp.material_override = bone_mat
		_body_root.add_child(sp)

	# Raw dark scar strip down spine
	var scar := MeshInstance3D.new()
	var scm := BoxMesh.new()
	scm.size = Vector3(0.14, 0.06, 0.88)
	scar.mesh = scm
	scar.position = Vector3(0, 0.72, 0.0)
	scar.material_override = raw_mat
	_body_root.add_child(scar)

	# Elongated twisted snout / skull + separate lower jaw
	_head = Node3D.new()
	_head.position = Vector3(0, 0.62, 0.56)
	_body_root.add_child(_head)

	var cranium := MeshInstance3D.new()
	var crm := BoxMesh.new()
	crm.size = Vector3(0.32, 0.20, 0.34)
	cranium.mesh = crm
	cranium.position = Vector3(0, 0.06, 0.06)
	cranium.material_override = hide_mat
	_head.add_child(cranium)

	var snout := MeshInstance3D.new()
	var snm := BoxMesh.new()
	snm.size = Vector3(0.20, 0.12, 0.32)
	snout.mesh = snm
	snout.position = Vector3(0, 0.03, 0.32)
	snout.material_override = hide_mat
	_head.add_child(snout)

	# Thin recessed angry eye slits (NOT spheres!)
	for sx in [-0.088, 0.088]:
		var slit := MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(0.056, 0.014, 0.02)
		slit.mesh = slm
		slit.position = Vector3(sx, 0.085, 0.235)
		slit.rotation.z = -0.22 if sx < 0 else 0.22
		slit.material_override = eye_slit_mat
		_head.add_child(slit)

	# Hinged lower jaw with jagged bone teeth
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.04, 0.16)
	_jaw.rotation.x = 0.28
	_head.add_child(_jaw)

	var mandible := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.18, 0.07, 0.28)
	mandible.mesh = mm
	mandible.position = Vector3(0, -0.02, 0.14)
	mandible.material_override = raw_mat
	_jaw.add_child(mandible)

	for tx in [-0.07, -0.025, 0.025, 0.07]:
		var tooth_u := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.018, 0.065, 0.018)
		tooth_u.mesh = tm
		tooth_u.position = Vector3(tx, -0.03, 0.42)
		tooth_u.material_override = bone_mat
		_head.add_child(tooth_u)

		var tooth_l := MeshInstance3D.new()
		tooth_l.mesh = tm
		tooth_l.position = Vector3(tx, 0.03, 0.25)
		tooth_l.material_override = bone_mat
		_jaw.add_child(tooth_l)

	# Reverse-joint jagged legs with splayed claws
	var leg_offsets := [
		Vector3(-0.28, 0.50, 0.36),
		Vector3(0.28, 0.50, 0.36),
		Vector3(-0.26, 0.46, -0.44),
		Vector3(0.26, 0.46, -0.44),
	]
	for lp in leg_offsets:
		var piv := Node3D.new()
		piv.position = lp

		var thigh := MeshInstance3D.new()
		var thm := BoxMesh.new()
		thm.size = Vector3(0.10, 0.32, 0.12)
		thigh.mesh = thm
		thigh.position = Vector3(0, -0.14, -0.05)
		thigh.rotation.x = 0.35
		thigh.material_override = hide_mat
		piv.add_child(thigh)

		var shin := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(0.065, 0.34, 0.07)
		shin.mesh = shm
		shin.position = Vector3(0, -0.34, 0.03)
		shin.rotation.x = -0.28
		shin.material_override = hide_mat
		piv.add_child(shin)

		for ci in [-0.025, 0.0, 0.025]:
			var claw := MeshInstance3D.new()
			var clm := BoxMesh.new()
			clm.size = Vector3(0.015, 0.025, 0.09)
			claw.mesh = clm
			claw.position = Vector3(ci, -0.48, 0.12)
			claw.material_override = bone_mat
			piv.add_child(claw)

		_body_root.add_child(piv)
		_legs.append(piv)

	_eye_light = OmniLight3D.new()
	_eye_light.position = Vector3(0, 0.68, 0.92)
	_eye_light.light_color = Color(1.0, 0.65, 0.25)
	_eye_light.light_energy = 0.65
	_eye_light.omni_range = 4.2
	_body_root.add_child(_eye_light)


func spawn_on_belt(belt_id: String, wing: String, world_pos: Vector3, face_dir: Vector3) -> void:
	is_present = true
	target_belt_id = belt_id
	target_wing = wing
	global_position = world_pos
	look_at(world_pos + face_dir, Vector3.UP)
	visible = true
	_life_timer = 0.0
	_snarl_timer = 0.6
	AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -3.0, 22.0)


func banish() -> void:
	if not is_present:
		return
	is_present = false
	target_belt_id = ""
	target_wing = ""
	visible = false
	emit_signal("retreated")


func tick_monster(delta: float, player_pos: Vector3, _player_in_wing: bool) -> void:
	if not is_present:
		return

	_life_timer += delta
	_body_root.position.y = sin(_life_timer * 5.0) * 0.032
	_jaw.rotation.x = 0.24 + abs(sin(_life_timer * 3.8)) * 0.20
	var to_player := player_pos - global_position
	to_player.y = 0
	var dist := to_player.length()

	# Crane neck smoothly toward the player (clamped to +/-90° = 180° total arc!)
	if dist > 0.1:
		var world_dir := to_player.normalized()
		var local_dir := (_body_root.global_transform.basis.inverse() * world_dir)
		var target_yaw := atan2(local_dir.x, local_dir.z)
		target_yaw = clampf(target_yaw, -PI * 0.5, PI * 0.5)
		_head.rotation.y = lerpf(_head.rotation.y, target_yaw, delta * 5.0)
	else:
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, delta * 4.0)

	_snarl_timer -= delta
	if _snarl_timer <= 0.0:
		_snarl_timer = randf_range(2.0, 3.3)
		AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -1.0, 26.0, randf_range(0.80, 1.12))

	if dist < 2.25:
		AudioManager.play_sfx("res://assets/sfx/chute_monster_grab.wav", 2.0, 1.25)
		emit_signal("killed_player")
		return
