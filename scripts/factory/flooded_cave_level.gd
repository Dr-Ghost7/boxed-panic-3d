extends Node3D
## Rare Alternate Dream Sequence (25% chance when Jeremy catches you!):
## A waterlogged abandoned school hallway (PaintedPlaster008 + PaintedPlaster014),
## sparingly scattered GraffitiSet001 decals, rusted hallway locker banks,
## REAL animated rippling GLSL water with expanding footstep rings as you wade,
## and Jeremy stalking behind you toward the glowing Exit door!

var player: PlayerController
var jeremy: JeremyMonster
var hud: GameHUD
var is_paused: bool = false
var _closing: bool = false
var _splash_timer: float = 0.0
var _dream_elapsed: float = 0.0
var _static_bugs: Array[StaticBug] = []
var _dream_bug_count: int = 3
var _bugs_aggroed: bool = false
var _step_pulse: float = 1.0
var _water_mat: ShaderMaterial
var _flicker_lights: Array[OmniLight3D] = []


func _ready() -> void:
	_setup_env()
	_build_school()
	_spawn_entities()
	AudioManager.play_music_buffered(AudioManager.BACKROOMS_CHASE_MUSIC, -1.5, 0.15, 0.55)
	AudioManager.play_ambience_buffered("res://assets/audio/bulb_hum.mp3", -13.0, 0.35, 0.65)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.045, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.24, 0.26)
	env.ambient_light_energy = 0.36
	env.fog_enabled = true
	env.fog_light_color = Color(0.038, 0.062, 0.072)
	env.fog_density = 0.058
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = false
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.35
	we.environment = env
	add_child(we)


func _make_pbr_plaster(prefix: String, tint: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var cp := "res://assets/textures/%s_color.png" % prefix
	if ResourceLoader.exists(cp):
		m.albedo_texture = load(cp)
		m.albedo_color = tint
		var np := "res://assets/textures/%s_normal.png" % prefix
		if ResourceLoader.exists(np):
			m.normal_enabled = true
			m.normal_texture = load(np)
		var rp := "res://assets/textures/%s_rough.png" % prefix
		if ResourceLoader.exists(rp):
			m.roughness_texture = load(rp)
			m.roughness = 1.0
		var ap := "res://assets/textures/%s_ao.png" % prefix
		if ResourceLoader.exists(ap):
			m.ao_enabled = true
			m.ao_texture = load(ap)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = uv_scale
	else:
		m.albedo_color = tint * Color(0.55, 0.56, 0.52)
		m.roughness = 0.90
	return m


func _make_block(pos: Vector3, size: Vector3, mat: Material) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	b.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	b.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	b.add_child(m)
	add_child(b)


func _place_graffiti(pos: Vector3, rot_y: float, rot_z: float, tex_path: String, size: Vector2, alpha: float = 0.80) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	g.mesh = q
	g.position = pos
	g.rotation = Vector3(0.0, rot_y, rot_z)
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load(tex_path)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.86, 0.84, 0.80, alpha)
	gm.roughness = 0.90
	g.material_override = gm
	add_child(g)


func _build_school() -> void:
	var wall_main := _make_pbr_plaster("plaster008", Color(0.76, 0.78, 0.74), Vector3(0.35, 0.35, 0.35))
	var wall_accent := _make_pbr_plaster("plaster014", Color(0.68, 0.70, 0.66), Vector3(0.38, 0.38, 0.38))

	var floor_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles133d_color.png"):
		floor_mat.albedo_texture = load("res://assets/textures/tiles133d_color.png")
		floor_mat.albedo_color = Color(0.66, 0.68, 0.70)
		if ResourceLoader.exists("res://assets/textures/tiles133d_normal.png"):
			floor_mat.normal_enabled = true
			floor_mat.normal_texture = load("res://assets/textures/tiles133d_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles133d_rough.png"):
			floor_mat.roughness_texture = load("res://assets/textures/tiles133d_rough.png")
			floor_mat.roughness = 1.0
		if ResourceLoader.exists("res://assets/textures/tiles133d_ao.png"):
			floor_mat.ao_enabled = true
			floor_mat.ao_texture = load("res://assets/textures/tiles133d_ao.png")
		floor_mat.uv1_triplanar = true
		floor_mat.uv1_world_triplanar = true
		floor_mat.uv1_scale = Vector3(0.14, 0.14, 0.14)
	else:
		floor_mat.albedo_color = Color(0.32, 0.33, 0.34)
		floor_mat.roughness = 0.96
	floor_mat.metallic = 0.0

	var locker_mat := StandardMaterial3D.new()
	locker_mat.albedo_color = Color(0.24, 0.30, 0.28)
	locker_mat.metallic = 0.45
	locker_mat.roughness = 0.62

	var ceil_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles140_color.png"):
		ceil_mat.albedo_texture = load("res://assets/textures/tiles140_color.png")
		ceil_mat.albedo_color = Color(0.54, 0.56, 0.54)
		ceil_mat.uv1_triplanar = true
		ceil_mat.uv1_world_triplanar = true
		ceil_mat.uv1_scale = Vector3(0.38, 0.38, 0.38)
	else:
		ceil_mat.albedo_color = Color(0.26, 0.28, 0.26)
	ceil_mat.roughness = 0.96

	# Airtight flooded school hallway (x: -8..8, z: -38..16, ceiling y=3.8)
	_make_block(Vector3(0, -0.25, -11.0), Vector3(18.0, 0.5, 56.0), floor_mat)
	_make_block(Vector3(0, 4.05, -11.0), Vector3(18.0, 0.5, 56.0), ceil_mat)

	# Outer PaintedPlaster008 walls + PaintedPlaster014 lower wainscot dado band!
	_make_block(Vector3(0, 1.9, 16.2), Vector3(18.0, 4.4, 0.6), wall_main)
	_make_block(Vector3(0, 1.9, -38.2), Vector3(18.0, 4.4, 0.6), wall_main)
	_make_block(Vector3(-8.2, 1.9, -11.0), Vector3(0.6, 4.4, 56.0), wall_main)
	_make_block(Vector3(8.2, 1.9, -11.0), Vector3(0.6, 4.4, 56.0), wall_main)

	_make_block(Vector3(-7.84, 0.65, -11.0), Vector3(0.14, 1.3, 55.0), wall_accent)
	_make_block(Vector3(7.84, 0.65, -11.0), Vector3(0.14, 1.3, 55.0), wall_accent)

	# School hallway concrete structural columns (PaintedPlaster014) + staggered locker banks
	for pz in [4.0, -6.0, -16.0, -26.0]:
		_make_block(Vector3(-7.5, 1.9, pz), Vector3(0.85, 3.8, 0.85), wall_accent)
		_make_block(Vector3(7.5, 1.9, pz), Vector3(0.85, 3.8, 0.85), wall_accent)

	# Scattered classroom wing dividers creating gentle weaving turns
	_make_block(Vector3(-3.6, 1.9, -8.5), Vector3(4.8, 3.8, 0.45), wall_accent)
	_make_block(Vector3(3.6, 1.9, -18.5), Vector3(4.8, 3.8, 0.45), wall_accent)
	_make_block(Vector3(-3.4, 1.9, -28.0), Vector3(4.4, 3.8, 0.45), wall_accent)

	# Detailed school locker banks centered cleanly in the open bays BETWEEN columns (zero clipping!)
	# Columns sit at z = 4, -6, -16, -26 -> open bay centers are -1, -11, -21, -31!
	for lz in [-1.0, -11.0, -21.0]:
		_build_school_locker_bank(Vector3(-7.52, 0.20, lz), PI * 0.5, locker_mat)
		_build_school_locker_bank(Vector3(7.52, 0.20, lz), -PI * 0.5, locker_mat)

	# Chaotically scattered, stretched & tilted individual graffiti tags (no clean 2x2 grids!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9012
	var placements := [
		[Vector3(-7.84, 2.15, 7.2), PI * 0.5],
		[Vector3(-7.84, 1.55, 2.8), PI * 0.5],
		[Vector3(-7.84, 2.55, -4.4), PI * 0.5],
		[Vector3(-7.84, 1.85, -14.8), PI * 0.5],
		[Vector3(-7.84, 2.35, -24.0), PI * 0.5],
		[Vector3(-7.84, 1.68, -32.2), PI * 0.5],
		[Vector3(7.84, 2.32, 6.4), -PI * 0.5],
		[Vector3(7.84, 1.62, -3.8), -PI * 0.5],
		[Vector3(7.84, 2.48, -14.2), -PI * 0.5],
		[Vector3(7.84, 1.92, -29.8), -PI * 0.5],
		[Vector3(-3.8, 1.98, -8.24), 0.0],
		[Vector3(-2.4, 2.42, -8.24), 0.0],
		[Vector3(3.1, 1.72, -18.24), 0.0],
		[Vector3(-3.2, 2.18, -27.74), 0.0],
	]
	for idx in range(placements.size()):
		var p: Array = placements[idx]
		var tag_i := (idx + rng.randi_range(0, 15)) % 16
		var tpath := "res://assets/textures/graffiti_tag_%d.png" % tag_i
		var sx := rng.randf_range(0.95, 2.35)
		var sy := rng.randf_range(0.65, 1.48)
		var rz := rng.randf_range(-0.34, 0.34)
		var y_jit := rng.randf_range(-0.22, 0.28)
		var pos_v: Vector3 = p[0] + Vector3(0.0, y_jit, 0.0)
		_place_graffiti(pos_v, float(p[1]), rz, tpath, Vector2(sx, sy), rng.randf_range(0.58, 0.88))

	# REAL animated rippling GLSL water plane (subdivided mesh for vertex waves + footstep rings!)
	var water := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(16.6, 54.6)
	wp.subdivide_width = 48
	wp.subdivide_depth = 96
	water.mesh = wp
	water.position = Vector3(0, 0.20, -11.0)
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://scripts/factory/water_shader.gdshader")
	water.material_override = _water_mat
	add_child(water)

	# Sparse cold flickering hallway ceiling fluorescents
	for lz in [3.5, -5.5, -14.5, -24.0, -32.0]:
		var cl := OmniLight3D.new()
		cl.position = Vector3(0.0, 3.4, lz)
		cl.light_color = Color(0.72, 0.88, 0.86)
		cl.light_energy = 1.25
		cl.omni_range = 10.5
		add_child(cl)
		_flicker_lights.append(cl)

		var tube := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(1.5, 0.06, 0.28)
		tube.mesh = tm
		tube.position = Vector3(0.0, 3.74, lz)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.84, 0.94, 0.92)
		tmat.emission_enabled = true
		tmat.emission = Color(0.70, 0.88, 0.86)
		tmat.emission_energy_multiplier = 1.35
		tube.material_override = tmat
		add_child(tube)

	# Framed interactable school EXIT double-door flush against the North wall (press [E] to exit!)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.16, 0.18, 0.19)
	frame_mat.roughness = 0.72
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.28, 0.30, 0.32)
	door_mat.roughness = 0.68
	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = Color(0.62, 0.64, 0.65)
	bar_mat.metallic = 0.75
	bar_mat.roughness = 0.32

	var droot := Node3D.new()
	droot.position = Vector3(0.0, 0.20, -37.86)
	add_child(droot)
	for fx in [-0.88, 0.88]:
		var jamb := MeshInstance3D.new()
		var jm := BoxMesh.new()
		jm.size = Vector3(0.16, 2.48, 0.20)
		jamb.mesh = jm
		jamb.position = Vector3(fx, 1.24, 0.08)
		jamb.material_override = frame_mat
		droot.add_child(jamb)
	var dhead := MeshInstance3D.new()
	var dhm := BoxMesh.new()
	dhm.size = Vector3(1.92, 0.18, 0.22)
	dhead.mesh = dhm
	dhead.position = Vector3(0, 2.44, 0.08)
	dhead.material_override = frame_mat
	droot.add_child(dhead)
	for lx in [-0.40, 0.40]:
		var leaf := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.76, 2.34, 0.09)
		leaf.mesh = lm
		leaf.position = Vector3(lx, 1.17, 0.06)
		leaf.material_override = door_mat
		droot.add_child(leaf)
		var pbar := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.56, 0.07, 0.06)
		pbar.mesh = pbm
		pbar.position = Vector3(lx, 1.02, 0.13)
		pbar.material_override = bar_mat
		droot.add_child(pbar)
	# Solid collider behind the exit door
	_make_block(Vector3(0.0, 1.4, -37.84), Vector3(1.85, 2.5, 0.16), door_mat)

	var exit_lbl := Label3D.new()
	exit_lbl.position = Vector3(0.0, 2.86, -37.68)
	exit_lbl.text = "EXIT"
	exit_lbl.font_size = 64
	exit_lbl.outline_size = 0
	exit_lbl.modulate = Color(0.86, 0.94, 0.98)
	exit_lbl.pixel_size = 0.0052
	add_child(exit_lbl)

	var exit_light := OmniLight3D.new()
	exit_light.position = Vector3(0.0, 2.4, -36.5)
	exit_light.light_color = Color(0.78, 0.94, 1.0)
	exit_light.light_energy = 3.2
	exit_light.omni_range = 12.0
	add_child(exit_light)

	var exit_inter := Interactable.new()
	exit_inter.setup("pool_exit", Vector3(1.9, 2.5, 0.85))
	exit_inter.position = Vector3(0.0, 1.35, -37.55)
	exit_inter.prompt_empty = "[E] Open Exit Door"
	exit_inter.used.connect(func(_i, _h): _exit_school())
	add_child(exit_inter)


func _build_school_locker_bank(pos: Vector3, rot_y: float, locker_mat: Material) -> void:
	# 3-door recessed school locker unit sitting cleanly in open bays between columns!
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)

	var dark_trim := StandardMaterial3D.new()
	dark_trim.albedo_color = Color(0.11, 0.14, 0.13)
	dark_trim.roughness = 0.78
	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.58, 0.60, 0.58)
	handle_mat.metallic = 0.75
	handle_mat.roughness = 0.35

	# Single solid collider matching exact outer cabinet
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(2.22, 1.98, 0.46)
	col.shape = cs
	sb.position = Vector3(0, 0.99, 0)
	sb.add_child(col)
	root.add_child(sb)

	# Outer steel shell + dark toe-kick plinth + top cap trim
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.20, 1.92, 0.44)
	body.mesh = bm
	body.position = Vector3(0, 0.98, 0)
	body.material_override = dark_trim
	root.add_child(body)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.26, 0.08, 0.48)
	cap.mesh = cm
	cap.position = Vector3(0, 1.96, 0.01)
	cap.material_override = locker_mat
	root.add_child(cap)

	# 3 distinct vertical locker doors with air-vent louvers, number plate & handle!
	for i in range(3):
		var lx := -0.70 + float(i) * 0.70
		var door := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.64, 1.72, 0.04)
		door.mesh = dm
		door.position = Vector3(lx, 0.98, 0.22)
		door.material_override = locker_mat
		root.add_child(door)

		# 3 dark horizontal louver vent slits at top of each door
		for vi in range(3):
			var slit := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.38, 0.032, 0.02)
			slit.mesh = sm
			slit.position = Vector3(lx, 1.62 - float(vi) * 0.07, 0.242)
			slit.material_override = dark_trim
			root.add_child(slit)

		# Small recessed metallic handle on right edge of each door
		var h := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.05, 0.16, 0.03)
		h.mesh = hm
		h.position = Vector3(lx + 0.22, 1.02, 0.245)
		h.material_override = handle_mat
		root.add_child(h)

		# Tiny number tag plate near top
		var tag := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.11, 0.055, 0.015)
		tag.mesh = tm
		tag.position = Vector3(lx, 1.36, 0.245)
		tag.material_override = handle_mat
		root.add_child(tag)


func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 2.0)
	player.rotation.y = PI  # Face Jeremy down the flooded hallway on entry!
	player.flashlight_on = true
	add_child(player)
	player.flashlight.visible = true
	player.capture_mouse()

	jeremy = JeremyMonster.new()
	add_child(jeremy)
	jeremy.allow_shadow_blink = true
	jeremy.summon(Vector3(0, 0, 9.8), 2.55, 1.35)
	jeremy.touched_player.connect(_on_caught_in_school)

	hud = GameHUD.new()
	add_child(hud)
	hud.set_minimal_mode(true)
	hud.show_toast("GET OUT", 3.5)
	hud.resume_requested.connect(_toggle_pause)
	hud.restart_night_requested.connect(func():
		get_tree().paused = false
		GameState.clear_dream_snapshot()
		AudioManager.stop_ambience()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	hud.return_menu_requested.connect(func():
		get_tree().paused = false
		GameState.clear_dream_snapshot()
		AudioManager.stop_ambience()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)

	player.interaction_changed.connect(func(txt: String): hud.set_prompt(txt))
	player.interacted_target.connect(func(target: Node, hb: BoxItem):
		if target is Interactable:
			(target as Interactable).trigger(hb)
	)

	# Spawn 1 guaranteed drifting wasp-like cluster (+55% chance for a 2nd further down the hall).
	# Only aggroed clusters follow you back to the factory!
	_bugs_aggroed = false
	_dream_bug_count = 0
	var cave_nests: Array = [Vector3(randf_range(-1.6, 1.6), 1.95, randf_range(-15.5, -11.5))]
	if randf() < 0.55:
		cave_nests.append(Vector3(randf_range(-1.8, 1.8), 1.95, randf_range(-31.0, -25.0)))
	for ci in range(cave_nests.size()):
		var count := 3 if randf() < 0.62 else (4 if randf() < 0.60 else 5)
		var nest_pos: Vector3 = cave_nests[ci]
		for bi in range(count):
			var bug := StaticBug.new()
			bug.endless_in_dream = true
			bug.aggroed = false
			bug.cluster_id = ci
			bug.home_pos = nest_pos + Vector3(randf_range(-0.35, 0.35), randf_range(-0.22, 0.28), randf_range(-0.35, 0.35))
			bug.aggro_radius = 5.2
			bug.patrol_axis = Vector3.RIGHT
			bug.patrol_span = 2.0
			add_child(bug)
			bug.global_position = bug.home_pos
			bug.disturbed.connect(_on_dream_bugs_disturbed)
			bug.touched_player.connect(func(_b):
				if not _closing:
					hud.trigger_bw_glitch(0.36)
					player.add_shake(0.06)
					AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -16.0, randf_range(1.4, 1.8))
			)
			_static_bugs.append(bug)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _closing and not is_paused:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	is_paused = not is_paused
	get_tree().paused = is_paused
	hud.set_paused(is_paused)
	if is_paused:
		player.release_mouse()
	else:
		player.capture_mouse()


func _on_dream_bugs_disturbed(bug: StaticBug) -> void:
	var cid := bug.cluster_id
	var already := false
	for b in _static_bugs:
		if is_instance_valid(b) and b.cluster_id == cid and b != bug and b.aggroed:
			already = true
			break
	if already:
		return
	_bugs_aggroed = true
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -15.0, 1.55)
	for b in _static_bugs:
		if is_instance_valid(b) and b.cluster_id == cid and not b.aggroed:
			b.trigger_aggro()


func _exit_school() -> void:
	if _closing:
		return
	_closing = true
	player.controls_locked = true
	AudioManager.stop_ambience()
	AudioManager.play_sfx("res://assets/sfx/door_unlock.wav", -2.0)
	GameState.dream_return_elapsed += _dream_elapsed
	var following_bugs := 0
	for b in _static_bugs:
		if is_instance_valid(b) and not b.is_dead and b.aggroed:
			following_bugs += 1
	GameState.dream_return_bugs = mini(following_bugs, 5)
	GameState.unlock_achievement("wet_explorer")
	await get_tree().create_timer(0.45).timeout
	get_tree().change_scene_to_file("res://scenes/game_level.tscn")


func _process(delta: float) -> void:
	if _closing or is_paused:
		return
	_dream_elapsed += delta
	var prox := jeremy.tick_jeremy(delta, player.global_position)
	hud.set_danger_level(prox)
	player.add_shake(prox * 0.015)

	for b in _static_bugs:
		if is_instance_valid(b) and not b.is_dead:
			b.tick_bug(delta, player.camera, player.flashlight_on)

	# Drive real expanding footstep ripples on the water shader!
	if _step_pulse < 1.0:
		_step_pulse = minf(1.0, _step_pulse + delta * 1.15)
	_water_mat.set_shader_parameter("player_pos", player.global_position)
	_water_mat.set_shader_parameter("step_pulse", _step_pulse)

	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
	if moving:
		_splash_timer -= delta
		if _splash_timer <= 0.0:
			_splash_timer = 0.56
			_step_pulse = 0.0
			AudioManager.play_sfx("res://assets/sfx/jeremy_step.wav", -15.5, randf_range(1.22, 1.52))

	# Subtle ceiling flicker
	for fl in _flicker_lights:
		if randf() < 0.03:
			fl.light_energy = 0.25 if randf() > 0.5 else 1.25


func _on_caught_in_school() -> void:
	if _closing:
		return
	_closing = true
	jeremy.visible = true
	var pf := -player.transform.basis.z
	pf.y = 0.0; pf = pf.normalized() if pf.length() > 0.01 else Vector3.FORWARD
	jeremy.global_position = player.global_position + pf * 1.55
	jeremy.global_position.y = 0.0
	jeremy.look_at(Vector3(player.global_position.x, 0.0, player.global_position.z), Vector3.UP)
	# Frame full upper body (fedora, glowing eyes, hunched shoulders & reaching arms!)
	player.start_death_cam(jeremy.global_position + Vector3(0.0, 2.24, 0.0), 52.0, Vector3.ZERO, false, 24.0)
	player.add_shake(0.20)
	AudioManager.play_sfx("res://assets/sfx/jeremy_drone.wav", 2.5, 0.72)
	await get_tree().create_timer(0.65).timeout
	player.release_mouse()
	AudioManager.stop_ambience()
	hud.trigger_death_glitch("DROWNED", 1.25)
	GameState.unlock_achievement("no_stamina")
	GameState.record_shift_failure("DROWNED", "The water didn't stop rising.")
	await get_tree().create_timer(1.28).timeout
	get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
