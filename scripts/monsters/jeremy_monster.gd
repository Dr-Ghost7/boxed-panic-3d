extends Node3D
class_name JeremyMonster
## Jeremy (The Darkness): Tall, unnaturally thin shadow man in a suit.
## Arrives during Lights Out and relentlessly stalks the player slowly.
## Touching him triggers the Backrooms / Dreamcore sequence!

signal touched_player()

var is_active: bool = false
var move_speed: float = 1.68

var _visual: Node3D
var _drone_player: AudioStreamPlayer3D
var _step_timer: float = 0.0
var _hover_t: float = 0.0


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.02, 0.02, 0.03)
	suit_mat.roughness = 0.92

	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color(0.62, 0.62, 0.66)
	shirt_mat.emission_enabled = true
	shirt_mat.emission = Color(0.28, 0.30, 0.34)
	shirt_mat.emission_energy_multiplier = 0.45

	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_color = Color(0.04, 0.04, 0.05)
	face_mat.rim_enabled = true
	face_mat.rim = 0.65

	# Tall spindly legs
	for lx in [-0.13, 0.13]:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.08
		lm.bottom_radius = 0.06
		lm.height = 1.25
		leg.mesh = lm
		leg.position = Vector3(lx, 0.62, 0)
		leg.material_override = suit_mat
		_visual.add_child(leg)

	# Narrow suit torso
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.46, 0.95, 0.24)
	torso.mesh = tm
	torso.position = Vector3(0, 1.65, 0)
	torso.material_override = suit_mat
	_visual.add_child(torso)

	# Faint collar V & skinny tie so his silhouette pops slightly in flashlight beam
	var collar := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.14, 0.22, 0.03)
	collar.mesh = cm
	collar.position = Vector3(0, 2.02, 0.12)
	collar.material_override = shirt_mat
	_visual.add_child(collar)

	var tie := MeshInstance3D.new()
	var tim := BoxMesh.new()
	tim.size = Vector3(0.04, 0.36, 0.04)
	tie.mesh = tim
	tie.position = Vector3(0, 1.84, 0.13)
	tie.material_override = suit_mat
	_visual.add_child(tie)

	# Long hanging arms
	for ax in [-0.28, 0.28]:
		var arm := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.055
		am.bottom_radius = 0.04
		am.height = 1.15
		arm.mesh = am
		arm.position = Vector3(ax, 1.50, 0)
		arm.material_override = suit_mat
		_visual.add_child(arm)

	# Tall featureless shadow head
	var head := MeshInstance3D.new()
	var hm := CapsuleMesh.new()
	hm.radius = 0.14
	hm.height = 0.34
	head.mesh = hm
	head.position = Vector3(0, 2.34, 0)
	head.material_override = face_mat
	_visual.add_child(head)

	# Tiny cold pinprick eyes
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.96, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.85, 0.92, 1.0)
	eye_mat.emission_energy_multiplier = 3.5
	for ex in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.015
		eye.mesh = em
		eye.position = Vector3(ex, 2.36, 0.135)
		eye.material_override = eye_mat
		_visual.add_child(eye)

	# Ambient spatial drone
	_drone_player = AudioStreamPlayer3D.new()
	_drone_player.max_distance = 22.0
	_drone_player.unit_size = 4.0
	_drone_player.volume_db = -4.0
	var s := AudioManager.load_sound("res://assets/sfx/jeremy_drone.wav")
	if s:
		_drone_player.stream = s
	add_child(_drone_player)
	_drone_player.finished.connect(func():
		if is_active and _drone_player.stream:
			_drone_player.play()
	)


func summon(spawn_pos: Vector3, speed: float = 1.68) -> void:
	is_active = true
	move_speed = speed
	global_position = spawn_pos
	visible = true
	if _drone_player.stream and not _drone_player.playing:
		_drone_player.play()


func dismiss() -> void:
	is_active = false
	visible = false
	_drone_player.stop()


func tick_jeremy(delta: float, player_pos: Vector3) -> float:
	if not is_active:
		return 0.0

	_hover_t += delta
	_visual.position.y = sin(_hover_t * 2.2) * 0.04

	var target := Vector3(player_pos.x, global_position.y, player_pos.z)
	var diff := target - global_position
	var dist := diff.length()
	if dist > 0.05:
		var step := diff.normalized() * move_speed * delta
		global_position += step
		look_at(target, Vector3.UP)

	_step_timer -= delta
	if _step_timer <= 0.0 and dist > 1.2:
		_step_timer = 0.85
		AudioManager.play_sfx_3d("res://assets/sfx/jeremy_step.wav", global_position, get_tree().current_scene, -6.0, 18.0)

	if dist < 1.28:
		dismiss()
		emit_signal("touched_player")
		return 1.0

	return clampf(1.0 - (dist / 12.0), 0.0, 1.0)
