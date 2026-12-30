extends Node3D
class_name ChuteMonster
## The Chute Lurker:
## Stage 0 = Dormant
## Stage 1 = Red hood strobe + warning beep
## Stage 2 = Smooth gaunt pale hand with articulated rounded fingers emerges
## Stage 3 = Lunges out! Grabs player if standing right in front, else drags oldest box inside.
## Fixed: completely hides and retracts when lights go out (never freezes mid-air!).

signal grabbed_player()
signal ate_box(slot_idx: int)

var stage: int = 0
var grace_duration: float = 12.0
var pressure: float = 0.0
var active: bool = true
var paused_by_blackout: bool = false

var _arm_root: Node3D
var _hand_root: Node3D
var _fingers: Array[Node3D] = []
var _beacon_light: OmniLight3D
var _beacon_mesh: MeshInstance3D
var _beep_timer: float = 0.0
var _growl_timer: float = 0.0
var _lunge_timer: float = 0.0
var _is_lunging: bool = false
var _cooldown: float = 0.0
var _face_grabbing: bool = false
var _face_grab_t: float = 0.0
var _grab_cam: Camera3D = null


func _ready() -> void:
	_build_visuals()


func _build_visuals() -> void:
	# Solid bolted steel housing + recessed rectangular red strobe beacon
	var hood_mat := StandardMaterial3D.new()
	hood_mat.albedo_color = Color(0.15, 0.17, 0.19)
	hood_mat.metallic = 0.72
	hood_mat.roughness = 0.42

	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.72, 0.24, 0.36)
	housing.mesh = hm
	housing.position = Vector3(0, 3.12, -0.02)
	housing.material_override = hood_mat
	add_child(housing)

	_beacon_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.54, 0.14, 0.14)
	_beacon_mesh.mesh = bm
	_beacon_mesh.position = Vector3(0, 3.12, 0.16)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.16, 0.04, 0.04)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.06, 0.04)
	bmat.emission_energy_multiplier = 0.0
	bmat.roughness = 0.25
	_beacon_mesh.material_override = bmat
	add_child(_beacon_mesh)

	_beacon_light = OmniLight3D.new()
	_beacon_light.position = Vector3(0, 3.10, 0.55)
	_beacon_light.light_color = Color(1.0, 0.12, 0.10)
	_beacon_light.light_energy = 0.0
	_beacon_light.omni_range = 10.5
	add_child(_beacon_light)

	# Smooth organic pale gaunt forearm & hand (blunt rounded fingertips, matte skin)
	_arm_root = Node3D.new()
	_arm_root.position = Vector3(0, 1.56, -0.45)
	add_child(_arm_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.74, 0.70, 0.65)
	skin_mat.roughness = 0.80
	skin_mat.metallic_specular = 0.20
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.30

	var forearm := MeshInstance3D.new()
	var fm_a := CylinderMesh.new()
	fm_a.top_radius = 0.115
	fm_a.bottom_radius = 0.145
	fm_a.height = 2.25
	fm_a.radial_segments = 16
	forearm.mesh = fm_a
	forearm.position = Vector3(0, 0, -1.10)
	forearm.rotation.x = PI * 0.5
	forearm.scale = Vector3(1.08, 1.0, 0.84)
	forearm.material_override = skin_mat
	_arm_root.add_child(forearm)

	var wrist := MeshInstance3D.new()
	var wrm := SphereMesh.new()
	wrm.radius = 0.125
	wrm.height = 0.250
	wrm.radial_segments = 14
	wrist.mesh = wrm
	wrist.position = Vector3(0, 0, -0.04)
	wrist.scale = Vector3(1.12, 0.68, 0.90)
	wrist.material_override = skin_mat
	_arm_root.add_child(wrist)

	_hand_root = Node3D.new()
	_hand_root.position = Vector3(0, 0, 0.06)
	_arm_root.add_child(_hand_root)

	# Smooth sculpted palm
	var palm := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.23
	pm.height = 0.44
	pm.radial_segments = 16
	pm.rings = 8
	palm.mesh = pm
	palm.position = Vector3(0, 0, 0.06)
	palm.scale = Vector3(1.05, 0.32, 0.96)
	palm.material_override = skin_mat
	_hand_root.add_child(palm)

	# Five smooth gaunt pale articulated fingers with rounded joints & blunt tips
	for i in range(5):
		var pivot := Node3D.new()
		var x_off := -0.175 + float(i) * 0.088
		pivot.position = Vector3(x_off, 0.0, 0.20 - absf(float(i) - 2.0) * 0.025)
		pivot.rotation.y = (-0.34 + float(i) * 0.17)

		var knuckle := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.036
		km.height = 0.072
		km.radial_segments = 10
		knuckle.mesh = km
		knuckle.material_override = skin_mat
		pivot.add_child(knuckle)

		var seg1_len := 0.27 + (0.06 if i == 2 else (0.02 if i == 1 or i == 3 else -0.06))
		var seg1 := MeshInstance3D.new()
		var s1m := CapsuleMesh.new()
		s1m.radius = 0.029
		s1m.height = seg1_len
		s1m.radial_segments = 12
		seg1.mesh = s1m
		seg1.position = Vector3(0, 0, seg1_len * 0.5)
		seg1.rotation.x = PI * 0.5
		seg1.material_override = skin_mat
		pivot.add_child(seg1)

		var mid_joint := MeshInstance3D.new()
		var mjm := SphereMesh.new()
		mjm.radius = 0.026
		mjm.height = 0.052
		mjm.radial_segments = 10
		mid_joint.mesh = mjm
		mid_joint.position = Vector3(0, 0, seg1_len)
		mid_joint.material_override = skin_mat
		pivot.add_child(mid_joint)

		var seg2 := MeshInstance3D.new()
		var s2m := CapsuleMesh.new()
		s2m.radius = 0.023
		s2m.height = 0.24
		s2m.radial_segments = 12
		seg2.mesh = s2m
		seg2.position = Vector3(0, -0.045, seg1_len + 0.095)
		seg2.rotation.x = PI * 0.5 + 0.42
		seg2.material_override = skin_mat
		pivot.add_child(seg2)

		_hand_root.add_child(pivot)
		_fingers.append(pivot)

	_arm_root.visible = false


func start_face_grab(cam: Camera3D) -> void:
	_is_lunging = false
	_face_grabbing = true
	_face_grab_t = 0.0
	_grab_cam = cam
	_arm_root.visible = true
	_arm_root.top_level = true
	_beacon_light.light_energy = 5.5
	for i in range(_fingers.size()):
		_fingers[i].rotation.x = 0.10
	_position_hand_on_cam(0.0)


func _position_hand_on_cam(gt: float) -> void:
	if _grab_cam == null or not is_instance_valid(_grab_cam):
		return
	var cam_xf := _grab_cam.global_transform
	var fwd := -cam_xf.basis.z
	var up := cam_xf.basis.y
	var right := cam_xf.basis.x
	# Hand slams straight in front of the camera lens (0.56m -> 0.24m), palm facing YOUR eyes!
	var dist := lerpf(0.56, 0.22, minf(1.0, gt * 2.8))
	var jitter := right * (sin(gt * 38.0) * 0.018) + up * (cos(gt * 32.0) * 0.015)
	_arm_root.global_position = cam_xf.origin + fwd * dist - up * 0.08 + jitter
	# Orient so +Z of _arm_root points toward the camera (palm & fingers wrap directly over the lens!)
	_arm_root.look_at(_arm_root.global_position - fwd, up)
	_hand_root.rotation = Vector3(PI * 0.46, 0.0, sin(gt * 16.0) * 0.12)
	for i in range(_fingers.size()):
		_fingers[i].rotation.x = lerpf(0.08, 1.18, clampf(gt * 2.4, 0.0, 1.0))


func _hide_and_clear_beacon() -> void:
	stage = 0
	pressure = 0.0
	_is_lunging = false
	_face_grabbing = false
	_grab_cam = null
	_arm_root.top_level = false
	_arm_root.visible = false
	_arm_root.position = Vector3(0, 1.56, -0.45)
	_arm_root.rotation = Vector3.ZERO
	_hand_root.rotation = Vector3.ZERO
	_beacon_light.light_energy = 0.0
	var bmat := _beacon_mesh.material_override as StandardMaterial3D
	if bmat:
		bmat.albedo_color = Color(0.16, 0.04, 0.04)
		bmat.emission_energy_multiplier = 0.0


func slam_shutter_reset() -> void:
	if stage == 0 and pressure <= 0.1:
		return
	AudioManager.play_sfx_3d("res://assets/sfx/shutter_slam.wav", global_position, get_tree().current_scene, 0.0, 18.0)
	_hide_and_clear_beacon()
	_cooldown = 3.5


func tick_monster(delta: float, chute_full: bool, oldest_occupied_slot: int, player_pos: Vector3) -> void:
	if _face_grabbing:
		_face_grab_t += delta
		_arm_root.visible = true
		_position_hand_on_cam(_face_grab_t)
		return
	if not active:
		return

	if _cooldown > 0.0:
		_cooldown -= delta

	# Disappear completely when the lights go out (just like the Belt Hounds!)
	if paused_by_blackout:
		if stage != 0 or _arm_root.visible or _is_lunging or pressure > 0.0:
			_hide_and_clear_beacon()
		return

	if _is_lunging:
		_lunge_timer += delta
		var lunge_z := lerpf(0.95, 2.95, minf(1.0, _lunge_timer * 6.5))
		_arm_root.visible = true
		_arm_root.position.z = lunge_z
		_hand_root.rotation.z = sin(_lunge_timer * 28.0) * 0.28
		if _lunge_timer >= 0.28:
			var dist := player_pos.distance_to(global_position + Vector3(0, 1.0, 1.7))
			_hide_and_clear_beacon()
			_cooldown = 2.5
			if dist < 2.45:
				emit_signal("grabbed_player")
			elif oldest_occupied_slot >= 0:
				emit_signal("ate_box", oldest_occupied_slot)
		return

	if chute_full and _cooldown <= 0.0:
		pressure = minf(grace_duration, pressure + delta)
		var ratio := pressure / maxf(1.0, grace_duration)

		# Sharp strobe ON/OFF pulse matching the warning beep
		var flash_on := sin(Time.get_ticks_msec() * (0.010 + ratio * 0.018)) > 0.12
		_beacon_light.light_energy = 4.6 if flash_on else 0.0
		var bmat := _beacon_mesh.material_override as StandardMaterial3D
		if bmat:
			bmat.albedo_color = Color(1.0, 0.14, 0.10) if flash_on else Color(0.16, 0.04, 0.04)
			bmat.emission_energy_multiplier = 6.5 if flash_on else 0.0

		_beep_timer -= delta
		if _beep_timer <= 0.0:
			_beep_timer = lerpf(1.45, 0.38, ratio)
			AudioManager.play_sfx_3d("res://assets/sfx/chute_beep.wav", global_position + Vector3(0, 3.0, 0.5), get_tree().current_scene, -7.0, 22.0, lerpf(0.95, 1.25, ratio))

		if ratio >= 0.45:
			if stage < 2:
				stage = 2
				AudioManager.play_sfx_3d(AudioManager.CHUTE_LURKER_SFX, global_position + Vector3(0, 1.5, 0.5), get_tree().current_scene, -4.0, 20.0)
			_arm_root.visible = true
			var peek_t := (ratio - 0.45) / 0.55
			_arm_root.position.z = lerpf(-0.15, 1.05, peek_t) + sin(Time.get_ticks_msec() * 0.02) * 0.04
			_arm_root.position.x = sin(Time.get_ticks_msec() * 0.011) * 0.16
			for i in range(_fingers.size()):
				_fingers[i].rotation.x = 0.22 + sin(Time.get_ticks_msec() * 0.015 + float(i) * 1.1) * 0.40
			_growl_timer -= delta
			if _growl_timer <= 0.0:
				_growl_timer = randf_range(2.2, 3.4)
				AudioManager.play_sfx_3d("res://assets/sfx/chute_monster_growl.wav", global_position + Vector3(0, 1.4, 0.5), get_tree().current_scene, -5.0, 18.0)
		else:
			stage = 1
			_arm_root.visible = false

		if pressure >= grace_duration:
			stage = 3
			_is_lunging = true
			_lunge_timer = 0.0
			AudioManager.play_sfx_3d("res://assets/sfx/chute_monster_grab.wav", global_position + Vector3(0, 1.4, 1.0), get_tree().current_scene, 2.0, 22.0)
	else:
		# Snap-retract quickly once the chute is cleared so the hand never lingers!
		pressure = maxf(0.0, pressure - delta * 14.0)
		if _arm_root.visible:
			_arm_root.position.z = lerpf(_arm_root.position.z, -0.45, delta * 14.0)
			if _arm_root.position.z <= 0.02:
				_arm_root.visible = false
		if pressure <= 0.05 and not _arm_root.visible:
			_hide_and_clear_beacon()
		else:
			_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 0.0, delta * 14.0)
			var bmat2 := _beacon_mesh.material_override as StandardMaterial3D
			if bmat2:
				bmat2.albedo_color = Color(0.16, 0.04, 0.04)
				bmat2.emission_energy_multiplier = 0.0
