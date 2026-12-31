class_name PlushieBuilder
extends RefCounted
## Single source of truth for the S.O.R.T. Stitched Plushie (ANM-04) model,
## used identically on the Hub locker shelf and in both Night 7 ending scenes.


static func build(tag_mode: String = "none") -> Dictionary:
	## tag_mode: "none" | "stub" (torn corner w/ grommet) | "intact" (full ANM-04 tag)
	## Returns { "root": Node3D, "tag_pivot": Node3D (nullable), "tag_mesh": MeshInstance3D (nullable) }
	var r := Node3D.new()

	var cloth_mat := StandardMaterial3D.new()
	cloth_mat.albedo_color = Color(0.76, 0.56, 0.58)  # Dusty muted rose knitted fabric
	if ResourceLoader.exists("res://assets/textures/fabric085_color.jpg"):
		cloth_mat.albedo_texture = load("res://assets/textures/fabric085_color.jpg")
		if ResourceLoader.exists("res://assets/textures/fabric085_normal.jpg"):
			cloth_mat.normal_enabled = true
			cloth_mat.normal_scale = 0.85
			cloth_mat.normal_texture = load("res://assets/textures/fabric085_normal.jpg")
		if ResourceLoader.exists("res://assets/textures/fabric085_rough.jpg"):
			cloth_mat.roughness_texture = load("res://assets/textures/fabric085_rough.jpg")
			cloth_mat.roughness = 1.0
		cloth_mat.uv1_triplanar = true
		cloth_mat.uv1_world_triplanar = false
		cloth_mat.uv1_scale = Vector3(2.1, 2.1, 2.1)
	else:
		cloth_mat.roughness = 0.96

	var dark_stitch := StandardMaterial3D.new()
	dark_stitch.albedo_color = Color(0.14, 0.12, 0.12)
	dark_stitch.roughness = 0.55

	var collar_mat := StandardMaterial3D.new()
	collar_mat.albedo_color = Color(0.82, 0.24, 0.58)  # Distinct pink fabric collar
	collar_mat.roughness = 0.72

	var twine_mat := StandardMaterial3D.new()
	twine_mat.albedo_color = Color(0.14, 0.11, 0.10)
	twine_mat.roughness = 0.95

	# Plump torso (bottom sits cleanly at y = 0.0)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.17, 0.12)
	body.mesh = bm
	body.position = Vector3(0, 0.085, 0)
	body.material_override = cloth_mat
	r.add_child(body)

	# Snug pink fabric collar around the neck seam
	var collar := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.174, 0.030, 0.136)
	collar.mesh = cm
	collar.position = Vector3(0, 0.168, 0.005)
	collar.material_override = collar_mat
	r.add_child(collar)

	# Big stitched head
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.18, 0.16, 0.15)
	head.mesh = hm
	head.position = Vector3(0, 0.24, 0.01)
	head.rotation.z = -0.08
	head.material_override = cloth_mat
	r.add_child(head)

	# Floppy stubby ears
	for ex in [-0.075, 0.075]:
		var ear := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.055, 0.10, 0.04)
		ear.mesh = em
		ear.position = Vector3(ex, 0.34, 0.0)
		ear.rotation.z = -ex * 3.2
		ear.material_override = cloth_mat
		r.add_child(ear)

	# Tiny button eyes
	for ex in [-0.042, 0.042]:
		var eye := MeshInstance3D.new()
		var ebm := BoxMesh.new()
		ebm.size = Vector3(0.024, 0.024, 0.018)
		eye.mesh = ebm
		eye.position = Vector3(ex, 0.25, 0.088)
		eye.material_override = dark_stitch
		r.add_child(eye)

	# Stubby arms
	for sx in [-0.10, 0.10]:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.06, 0.09, 0.06)
		arm.mesh = am
		arm.position = Vector3(sx, 0.11, 0.02)
		arm.rotation.z = sx * 3.5
		arm.material_override = cloth_mat
		r.add_child(arm)

	var tag_pivot: Node3D = null
	var tag_mesh: MeshInstance3D = null

	if tag_mode == "stub":
		# Complementary jagged torn stub with metal grommet tied to the pink collar
		tag_pivot = Node3D.new()
		tag_pivot.position = Vector3(0.058, 0.166, 0.072)
		r.add_child(tag_pivot)

		var cord := MeshInstance3D.new()
		var cord_m := CylinderMesh.new()
		cord_m.top_radius = 0.0032
		cord_m.bottom_radius = 0.0032
		cord_m.height = 0.024
		cord.mesh = cord_m
		cord.position = Vector3(0.0, -0.010, 0.008)
		cord.rotation.x = 0.42
		cord.material_override = twine_mat
		tag_pivot.add_child(cord)

		tag_mesh = MeshInstance3D.new()
		var stm := QuadMesh.new()
		stm.size = Vector2(0.038, 0.079)  # Exact 67:140 aspect ratio of ending_tag_stub.png
		tag_mesh.mesh = stm
		tag_mesh.position = Vector3(-0.006, -0.044, 0.014)
		tag_mesh.rotation = Vector3(-0.08, 0.16, 0.14)
		var st_mat := StandardMaterial3D.new()
		st_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if ResourceLoader.exists("res://assets/textures/ending_tag_stub.png"):
			st_mat.albedo_texture = load("res://assets/textures/ending_tag_stub.png")
		else:
			st_mat.albedo_color = Color(0.90, 0.86, 0.76)
		st_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st_mat.roughness = 0.76
		tag_mesh.material_override = st_mat
		tag_pivot.add_child(tag_mesh)

	elif tag_mode == "intact":
		# Full intact ANM-04 tag tied to the EXACT same right-front collar point as "stub"
		tag_pivot = Node3D.new()
		tag_pivot.position = Vector3(0.058, 0.166, 0.072)
		r.add_child(tag_pivot)

		var cord := MeshInstance3D.new()
		var cord_m := CylinderMesh.new()
		cord_m.top_radius = 0.0032
		cord_m.bottom_radius = 0.0032
		cord_m.height = 0.024
		cord.mesh = cord_m
		cord.position = Vector3(0.0, -0.010, 0.008)
		cord.rotation.x = 0.42
		cord.material_override = twine_mat
		tag_pivot.add_child(cord)

		tag_mesh = MeshInstance3D.new()
		var tm := QuadMesh.new()
		tm.size = Vector2(0.168, 0.092)  # Exact 256:140 aspect ratio
		tag_mesh.mesh = tm
		# Right-side grommet aligns straight under the cord at the exact same collar spot as "stub"
		tag_mesh.position = Vector3(-0.062, -0.052, 0.018)
		tag_mesh.rotation = Vector3(-0.06, 0.08, 0.10)
		var tmat := StandardMaterial3D.new()
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if ResourceLoader.exists("res://assets/textures/ending_tag_intact.png"):
			tmat.albedo_texture = load("res://assets/textures/ending_tag_intact.png")
		else:
			tmat.albedo_color = Color(0.90, 0.86, 0.76)
		tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tmat.roughness = 0.72
		tag_mesh.material_override = tmat
		tag_pivot.add_child(tag_mesh)

	return {
		"root": r,
		"tag_pivot": tag_pivot,
		"tag_mesh": tag_mesh,
	}
