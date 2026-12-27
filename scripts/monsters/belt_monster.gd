extends Node3D
class_name BeltMonster
## Ugly dog-like hunched creature that appears on an active conveyor belt.
## Getting too close or interacting with its belt kills you.
## Leave that wing for ~5.5 seconds and it slinks away.

signal killed_player()
signal retreated()

var is_present: bool = false
var target_belt_id: String = ""
var target_wing: String = ""  # "A" or "B"

var _body_root: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _snarl_timer: float = 1.5
var _leave_room_timer: float = 0.0
var _life_timer: float = 0.0
var _eye_light: OmniLight3D


func _ready() -> void:
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	var flesh_mat := StandardMaterial3D.new()
	flesh_mat.albedo_color = Color(0.16, 0.12, 0.13)
	flesh_mat.roughness = 0.42

	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.72, 0.68, 0.60)
	bone_mat.roughness = 0.6

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.90, 0.65)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.78, 0.25)
	eye_mat.emission_energy_multiplier = 4.5

	# Hunched torso
	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.28
	tm.height = 1.05
	torso.mesh = tm
	torso.rotation.x = PI * 0.5
	torso.position = Vector3(0, 0.52, 0)
	torso.material_override = flesh_mat
	_body_root.add_child(torso)

	# Exposed spine ribs
	for i in range(4):
		var rib := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.18
		rm.outer_radius = 0.24
		rib.mesh = rm
		rib.position = Vector3(0, 0.58, -0.3 + float(i) * 0.2)
		rib.scale = Vector3(1.1, 0.85, 0.4)
		rib.material_override = bone_mat
		_body_root.add_child(rib)

	# Head with sunken glowing eyes & crooked jaw
	_head = Node3D.new()
	_head.position = Vector3(0, 0.58, 0.62)
	_body_root.add_child(_head)

	var skull := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.36, 0.28, 0.42)
	skull.mesh = sm
	skull.material_override = flesh_mat
	_head.add_child(skull)

	for sx in [-0.09, 0.09]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.036
		eye.mesh = em
		eye.position = Vector3(sx, 0.05, 0.21)
		eye.material_override = eye_mat
		_head.add_child(eye)

	# Teeth
	for tx in [-0.08, -0.025, 0.025, 0.08]:
		var tooth := MeshInstance3D.new()
		var tcm := BoxMesh.new()
		tcm.size = Vector3(0.024, 0.06, 0.024)
		tooth.mesh = tcm
		tooth.position = Vector3(tx, -0.10, 0.19)
		tooth.material_override = bone_mat
		_head.add_child(tooth)

	# Four spindly crouched legs
	for lp in [Vector3(-0.30, 0.44, 0.34), Vector3(0.30, 0.44, 0.34), Vector3(-0.32, 0.44, -0.34), Vector3(0.32, 0.44, -0.34)]:
		var piv := Node3D.new()
		piv.position = lp
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.06
		lm.bottom_radius = 0.03
		lm.height = 0.52
		leg.mesh = lm
		leg.position = Vector3(0, -0.22, 0)
		leg.material_override = flesh_mat
		piv.add_child(leg)
		_body_root.add_child(piv)
		_legs.append(piv)

	_eye_light = OmniLight3D.new()
	_eye_light.position = Vector3(0, 0.72, 0.85)
	_eye_light.light_color = Color(1.0, 0.75, 0.35)
	_eye_light.light_energy = 0.75
	_eye_light.omni_range = 4.0
	_body_root.add_child(_eye_light)


func spawn_on_belt(belt_id: String, wing: String, world_pos: Vector3, face_dir: Vector3) -> void:
	is_present = true
	target_belt_id = belt_id
	target_wing = wing
	global_position = world_pos
	look_at(world_pos + face_dir, Vector3.UP)
	visible = true
	_leave_room_timer = 0.0
	_life_timer = 0.0
	_snarl_timer = 0.6
	AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -1.0, 22.0)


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
	# Creepy hunched breathing & head twitch
	_body_root.position.y = sin(_life_timer * 5.2) * 0.035
	_head.rotation.z = sin(_life_timer * 2.7) * 0.14
	if randf() < 0.04:
		_head.rotation.y = randf_range(-0.35, 0.35)
	else:
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, delta * 8.0)

	# Keep eyes vaguely tracking player
	var to_player := player_pos - global_position
	to_player.y = 0
	var dist := to_player.length()

	_snarl_timer -= delta
	if _snarl_timer <= 0.0:
		_snarl_timer = randf_range(2.8, 4.8)
		AudioManager.play_sfx_3d("res://assets/sfx/belt_monster_snarl.wav", global_position, get_tree().current_scene, -5.0, 18.0, randf_range(0.85, 1.15))

	# Kill if player walks right up to the belt hound
	if dist < 2.25:
		AudioManager.play_sfx("res://assets/sfx/chute_monster_grab.wav", 2.0, 1.25)
		emit_signal("killed_player")
		return
