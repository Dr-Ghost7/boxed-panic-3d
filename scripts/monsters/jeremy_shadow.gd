extends Node3D
class_name JeremyShadow
## Pure minimalist psychological sighting entity — a separate, flat, feathered
## pitch-black shadow figure with ONLY two tiny pinpoint white eyes.
## Never attacks, never screams: stands completely still in the dark until noticed,
## holds the gaze for a beat, then disappears when the nearest lamp blinks out.

var _body: MeshInstance3D
var _body_mat: StandardMaterial3D
var _eye_l: MeshInstance3D
var _eye_r: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _alpha: float = 0.0
var _target_alpha: float = 0.0


func _ready() -> void:
	visible = false
	_body = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.78, 4.78)
	_body.mesh = q
	_body.position = Vector3(0.0, 2.39, 0.0)
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_body_mat = StandardMaterial3D.new()
	_body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_body_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_body_mat.disable_receive_shadows = true
	_body_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	if ResourceLoader.exists("res://assets/textures/jeremy_shadow.png"):
		_body_mat.albedo_texture = load("res://assets/textures/jeremy_shadow.png")
	_body.material_override = _body_mat
	add_child(_body)

	# Two tiny, cold, pinpoint white eyes sitting cleanly in front of the tilted fedora head!
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_eye_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_eye_mat.render_priority = 10
	_eye_mat.disable_receive_shadows = true
	_eye_mat.albedo_color = Color(0.96, 0.98, 1.0, 0.0)

	_eye_l = _make_eye(Vector3(-0.315, 3.850, 0.14), 0.30)
	_eye_r = _make_eye(Vector3(-0.205, 3.888, 0.14), 0.30)
	add_child(_eye_l)
	add_child(_eye_r)


func _make_eye(pos: Vector3, rot_z: float) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	var em := QuadMesh.new()
	em.size = Vector2(0.068, 0.024)
	e.mesh = em
	e.position = pos
	e.rotation.z = rot_z
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.material_override = _eye_mat
	return e


func appear_at(world_pos: Vector3, look_pos: Vector3, instant: bool = false) -> void:
	global_position = world_pos
	face_target(look_pos)
	visible = true
	_target_alpha = 1.0
	if instant:
		_alpha = 1.0
		_apply_alpha()


func fade_out() -> void:
	_target_alpha = 0.0


func hide_instant() -> void:
	_target_alpha = 0.0
	_alpha = 0.0
	_apply_alpha()
	visible = false


func face_target(look_pos: Vector3) -> void:
	var flat_look := Vector3(look_pos.x, global_position.y, look_pos.z)
	if global_position.distance_to(flat_look) > 0.05:
		look_at(flat_look, Vector3.UP)
		# Quad mesh faces +Z; look_at aligns -Z toward target -> flip 180 deg!
		rotation.y += PI


func get_eye_center() -> Vector3:
	return global_position + Vector3(-0.26, 3.87, 0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	var spd := 1.4 if _target_alpha > _alpha else 1.8
	_alpha = move_toward(_alpha, _target_alpha, delta * spd)
	_apply_alpha()
	if _target_alpha <= 0.0 and _alpha <= 0.005:
		visible = false


func _apply_alpha() -> void:
	if _body_mat:
		_body_mat.albedo_color.a = _alpha
	if _eye_mat:
		_eye_mat.albedo_color.a = _alpha
