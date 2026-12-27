extends Node3D
class_name ChuteMonster
## The Chute Lurker:
## Stage 0 = Dormant
## Stage 1 = Red beacon + warning beep (grace timer scales with night, pauses during blackout)
## Stage 2 = Long pale articulated arm with splayed fingers peeks & rattles (ChutekLurker + growl)
## Stage 3 = Lunges out! Grabs player if standing right at chute, OR drags oldest box in (penalty) if player is away.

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
	# Bolted steel mounting bracket attached solidly to the top lip of the chute hood (no floating beacon!)
	var hood_mat := StandardMaterial3D.new()
	hood_mat.albedo_color = Color(0.16, 0.18, 0.20)
	hood_mat.metallic = 0.72
	hood_mat.roughness = 0.38

	var bracket := MeshInstance3D.new()
	var br_m := BoxMesh.new()
	br_m.size = Vector3(0.46, 0.08, 0.42)
	bracket.mesh = br_m
	bracket.position = Vector3(0, 2.98, -0.02)
	bracket.material_override = hood_mat
	add_child(bracket)

	var base_plate := MeshInstance3D.new()
	var bp_m := CylinderMesh.new()
	bp_m.top_radius = 0.17
	bp_m.bottom_radius = 0.19
	bp_m.height = 0.07
	base_plate.mesh = bp_m
	base_plate.position = Vector3(0, 3.04, 0.0)
	base_plate.material_override = hood_mat
	add_child(base_plate)

	# Red warning beacon mounted squarely onto the steel base plate
	_beacon_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.14
	cyl.height = 0.20
	_beacon_mesh.mesh = cyl
	_beacon_mesh.position = Vector3(0, 3.17, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.55, 0.08, 0.08)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.08, 0.06)
	bmat.emission_energy_multiplier = 0.2
	_beacon_mesh.material_override = bmat
	add_child(_beacon_mesh)

	_beacon_light = OmniLight3D.new()
	_beacon_light.position = Vector3(0, 3.18, 0.55)
	_beacon_light.light_color = Color(1.0, 0.12, 0.10)
	_beacon_light.light_energy = 0.0
	_beacon_light.omni_range = 10.0
	add_child(_beacon_light)

	# Pale elongated arm hidden inside chute pipe
	_arm_root = Node3D.new()
	_arm_root.position = Vector3(0, 1.48, -0.45)
	add_child(_arm_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.84, 0.80, 0.76)
	skin_mat.roughness = 0.48
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.4

	# Forearm segments (gaunt & knobby)
	var upper := MeshInstance3D.new()
	var um := CylinderMesh.new()
	um.top_radius = 0.085
	um.bottom_radius = 0.115
	um.height = 1.9
	upper.mesh = um
	upper.rotation.x = PI * 0.5
	upper.position = Vector3(0, 0, -0.95)
	upper.material_override = skin_mat
	_arm_root.add_child(upper)

	var elbow := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.11
	elbow.mesh = em
	elbow.position = Vector3(0, -0.02, -0.1)
	elbow.material_override = skin_mat
	_arm_root.add_child(elbow)

	_hand_root = Node3D.new()
	_hand_root.position = Vector3(0, 0, 0.05)
	_arm_root.add_child(_hand_root)

	# Palm
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.24, 0.08, 0.24)
	palm.mesh = pm
	palm.material_override = skin_mat
	_hand_root.add_child(palm)

	# Five unnaturally long splayed fingers
	for i in range(5):
		var pivot := Node3D.new()
		var x_off := -0.095 + float(i) * 0.048
		pivot.position = Vector3(x_off, 0.0, 0.11)
		pivot.rotation.y = (-0.28 + float(i) * 0.14)
		var f_mesh := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.012
		fm.bottom_radius = 0.024
		fm.height = 0.34 + (0.06 if i == 2 else 0.0)
		f_mesh.mesh = fm
		f_mesh.rotation.x = PI * 0.5
		f_mesh.position = Vector3(0, 0, fm.height * 0.5)
		f_mesh.material_override = skin_mat
		pivot.add_child(f_mesh)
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
		var lunge_z := lerpf(0.85, 2.75, minf(1.0, _lunge_timer * 6.5))
		_arm_root.visible = true
		_arm_root.position.z = lunge_z
		_hand_root.rotation.z = sin(_lunge_timer * 28.0) * 0.25
		if _lunge_timer >= 0.26:
			# Check if player is right in front of the chute apron
			var dist := player_pos.distance_to(global_position + Vector3(0, 1.0, 1.6))
			_is_lunging = false
			if dist < 2.35:
				emit_signal("grabbed_player")
			elif oldest_occupied_slot >= 0:
				emit_signal("ate_box", oldest_occupied_slot)
			stage = 0
			pressure = 0.0
			_cooldown = 2.5
			_arm_root.visible = false
		return

	if paused_by_blackout:
		# Fair design: don't build instant-kill chute pressure during power outage
		_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 0.35, delta * 3.0)
		return

	if chute_full and _cooldown <= 0.0:
		pressure = minf(grace_duration, pressure + delta)
		var ratio := pressure / maxf(1.0, grace_duration)

		# Beacon pulse
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.008 + ratio * 0.014))
		_beacon_light.light_energy = lerpf(0.8, 3.8, pulse)
		var bmat := _beacon_mesh.material_override as StandardMaterial3D
		if bmat:
			bmat.emission_energy_multiplier = lerpf(0.6, 4.0, pulse)

		# Warning beep
		_beep_timer -= delta
		if _beep_timer <= 0.0:
			_beep_timer = lerpf(1.45, 0.38, ratio)
			AudioManager.play_sfx_3d("res://assets/sfx/chute_beep.wav", global_position + Vector3(0, 2.2, 0.8), get_tree().current_scene, -7.0, 22.0, lerpf(0.95, 1.25, ratio))

		if ratio >= 0.45:
			if stage < 2:
				stage = 2
				AudioManager.play_sfx_3d(AudioManager.CHUTE_LURKER_SFX, global_position + Vector3(0, 1.4, 0.5), get_tree().current_scene, -4.0, 20.0)
			_arm_root.visible = true
			var peek_t := (ratio - 0.45) / 0.55
			_arm_root.position.z = lerpf(-0.15, 0.92, peek_t) + sin(Time.get_ticks_msec() * 0.02) * 0.04
			_arm_root.position.x = sin(Time.get_ticks_msec() * 0.011) * 0.14
			for i in range(_fingers.size()):
				_fingers[i].rotation.x = 0.25 + sin(Time.get_ticks_msec() * 0.015 + float(i) * 1.1) * 0.38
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
		# Drain pressure when slots clear
		pressure = maxf(0.0, pressure - delta * 2.4)
		if pressure <= 0.05:
			stage = 0
			_arm_root.visible = false
			_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 0.0, delta * 5.0)
			var bmat2 := _beacon_mesh.material_override as StandardMaterial3D
			if bmat2:
				bmat2.emission_energy_multiplier = 0.15
		else:
			_arm_root.position.z = lerpf(_arm_root.position.z, -0.45, delta * 4.0)
