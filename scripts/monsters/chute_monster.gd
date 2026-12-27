extends Node3D
class_name ChuteMonster
## The Chute Lurker:
## Stage 0 = Dormant
## Stage 1 = Red hood beacon + warning beep
## Stage 2 = HUGE pale gaunt angular hand with crooked clawed fingers emerges
## Stage 3 = Lunges out! Grabs player if standing right in front, else drags oldest box inside.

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


func _ready() -> void:
	_build_visuals()


func _build_visuals() -> void:
	# Solid bolted steel housing + recessed rectangular red strobe beacon (no floating round ball!)
	var hood_mat := StandardMaterial3D.new()
	hood_mat.albedo_color = Color(0.15, 0.17, 0.19)
	hood_mat.metallic = 0.72
	hood_mat.roughness = 0.38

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
	# DARK smoked glass lens when dormant — only lights up brightly when warning!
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

	# LARGER, angular, gaunt pale arm & clawed hand (no sausage cylinders or ball elbows!)
	_arm_root = Node3D.new()
	_arm_root.position = Vector3(0, 1.56, -0.45)
	add_child(_arm_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.76, 0.72, 0.67)
	skin_mat.roughness = 0.52
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.48

	var claw_mat := StandardMaterial3D.new()
	claw_mat.albedo_color = Color(0.20, 0.15, 0.14)
	claw_mat.roughness = 0.4

	# Gaunt boxy angular forearm with tendon ridge
	var forearm := MeshInstance3D.new()
	var fm_a := BoxMesh.new()
	fm_a.size = Vector3(0.24, 0.20, 2.2)
	forearm.mesh = fm_a
	forearm.position = Vector3(0, 0, -1.10)
	forearm.material_override = skin_mat
	_arm_root.add_child(forearm)

	var ridge := MeshInstance3D.new()
	var rg_m := BoxMesh.new()
	rg_m.size = Vector3(0.08, 0.24, 1.9)
	ridge.mesh = rg_m
	ridge.position = Vector3(0, 0.02, -0.95)
	ridge.material_override = skin_mat
	_arm_root.add_child(ridge)

	_hand_root = Node3D.new()
	_hand_root.position = Vector3(0, 0, 0.08)
	_arm_root.add_child(_hand_root)

	# Big gaunt angular palm (scaled up noticeably!)
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.46, 0.13, 0.44)
	palm.mesh = pm
	palm.material_override = skin_mat
	_hand_root.add_child(palm)

	# Five oversized jointed crooked fingers ending in dark sharp claws
	for i in range(5):
		var pivot := Node3D.new()
		var x_off := -0.18 + float(i) * 0.09
		pivot.position = Vector3(x_off, 0.0, 0.20)
		pivot.rotation.y = (-0.34 + float(i) * 0.17)

		var seg1 := MeshInstance3D.new()
		var s1m := BoxMesh.new()
		s1m.size = Vector3(0.052, 0.048, 0.28 + (0.06 if i == 2 else 0.0))
		seg1.mesh = s1m
		seg1.position = Vector3(0, 0, s1m.size.z * 0.5)
		seg1.material_override = skin_mat
		pivot.add_child(seg1)

		var seg2 := MeshInstance3D.new()
		var s2m := BoxMesh.new()
		s2m.size = Vector3(0.038, 0.038, 0.22)
		seg2.mesh = s2m
		seg2.position = Vector3(0, -0.05, s1m.size.z + 0.08)
		seg2.rotation.x = 0.42
		seg2.material_override = skin_mat
		pivot.add_child(seg2)

		var claw := MeshInstance3D.new()
		var clm := BoxMesh.new()
		clm.size = Vector3(0.024, 0.026, 0.14)
		claw.mesh = clm
		claw.position = Vector3(0, -0.14, s1m.size.z + 0.20)
		claw.rotation.x = 0.72
		claw.material_override = claw_mat
		pivot.add_child(claw)

		_hand_root.add_child(pivot)
		_fingers.append(pivot)

	_arm_root.visible = false


func slam_shutter_reset() -> void:
	if stage == 0 and pressure <= 0.1:
		return
	AudioManager.play_sfx_3d("res://assets/sfx/shutter_slam.wav", global_position, get_tree().current_scene, 0.0, 18.0)
	stage = 0
	pressure = 0.0
	_is_lunging = false
	_cooldown = 3.5
	_arm_root.visible = false
	_arm_root.position.z = -0.45
	_beacon_light.light_energy = 0.0


func tick_monster(delta: float, chute_full: bool, oldest_occupied_slot: int, player_pos: Vector3) -> void:
	if not active:
		return

	if _cooldown > 0.0:
		_cooldown -= delta

	if _is_lunging:
		_lunge_timer += delta
		var lunge_z := lerpf(0.95, 2.95, minf(1.0, _lunge_timer * 6.5))
		_arm_root.visible = true
		_arm_root.position.z = lunge_z
		_hand_root.rotation.z = sin(_lunge_timer * 28.0) * 0.28
		if _lunge_timer >= 0.28:
			var dist := player_pos.distance_to(global_position + Vector3(0, 1.0, 1.7))
			_is_lunging = false
			if dist < 2.45:
				emit_signal("grabbed_player")
			elif oldest_occupied_slot >= 0:
				emit_signal("ate_box", oldest_occupied_slot)
			stage = 0
			pressure = 0.0
			_cooldown = 2.5
			_arm_root.visible = false
		return

	if paused_by_blackout:
		_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 0.35, delta * 3.0)
		return

	if chute_full and _cooldown <= 0.0:
		pressure = minf(grace_duration, pressure + delta)
		var ratio := pressure / maxf(1.0, grace_duration)

		# Sharp strobe ON/OFF pulse matching the warning beep!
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
		pressure = maxf(0.0, pressure - delta * 2.4)
		if pressure <= 0.05:
			stage = 0
			_arm_root.visible = false
			_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 0.0, delta * 8.0)
			var bmat2 := _beacon_mesh.material_override as StandardMaterial3D
			if bmat2:
				bmat2.albedo_color = Color(0.16, 0.04, 0.04)
				bmat2.emission_energy_multiplier = 0.0
		else:
			_arm_root.position.z = lerpf(_arm_root.position.z, -0.45, delta * 4.0)
