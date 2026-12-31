extends Node3D
## Medium-sized Dark Backrooms Escape Maze.
## Airtight perimeter, 3 identical EXIT doors (2 locked decoys, 1 randomized real exit!),
## dark damp lighting where your flashlight [F] matters, and Jeremy stalking with his hat.

var player: PlayerController
var jeremy: JeremyMonster
var hud: GameHUD
var is_paused: bool = false
var _closing: bool = false
var _knock_timer: float = 4.5
var _dream_elapsed: float = 0.0
var _static_bugs: Array[StaticBug] = []
var _aggroed_clusters: Dictionary = {}
var _real_exit_idx: int = 0
var _flicker_lights: Array[OmniLight3D] = []
var _flicker_panels: Array[MeshInstance3D] = []


func _ready() -> void:
	_setup_env()
	_build_maze()
	_spawn_entities()
	AudioManager.play_music_buffered(AudioManager.BACKROOMS_CHASE_MUSIC, -1.5, 0.15, 0.55)
	AudioManager.play_ambience_buffered("res://assets/audio/bulb_hum.mp3", -9.0, 0.35, 0.65)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.05, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.22, 0.11)
	env.ambient_light_energy = 0.20
	env.fog_enabled = true
	env.fog_light_color = Color(0.085, 0.075, 0.032)
	env.fog_density = 0.076
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = false
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.07
	env.glow_hdr_threshold = 1.30
	we.environment = env
	add_child(we)


func _make_block(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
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
	return b


func _add_ceiling_lamp(pos: Vector3, energy: float = 0.45, flicker: bool = false) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3(0, -0.14, 0)
	lamp.light_color = Color(0.95, 0.88, 0.52)
	lamp.light_energy = energy
	lamp.omni_range = 8.2
	add_child(lamp)

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.2, 0.06, 0.55)
	panel.mesh = pm
	panel.position = pos
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.90, 0.86, 0.62)
	lmat.emission_enabled = true
	lmat.emission = Color(0.92, 0.84, 0.50)
	lmat.emission_energy_multiplier = 0.85 if energy > 0.2 else 0.12
	panel.material_override = lmat
	add_child(panel)

	if flicker:
		_flicker_lights.append(lamp)
		_flicker_panels.append(panel)


func _build_backrooms_door(pos: Vector3, rot_y: float, is_real: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.18, 0.17, 0.15)
	frame_mat.roughness = 0.75

	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.30, 0.28, 0.24)
	door_mat.roughness = 0.82

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.60, 0.62, 0.60)
	metal_mat.metallic = 0.7
	metal_mat.roughness = 0.35

	for fx in [-0.72, 0.72]:
		var jamb := MeshInstance3D.new()
		var jm := BoxMesh.new()
		jm.size = Vector3(0.14, 2.38, 0.18)
		jamb.mesh = jm
		jamb.position = Vector3(fx, 1.19, 0.08)
		jamb.material_override = frame_mat
		root.add_child(jamb)

	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.58, 0.16, 0.20)
	head.mesh = hm
	head.position = Vector3(0, 2.34, 0.08)
	head.material_override = frame_mat
	root.add_child(head)

	var leaf := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.30, 2.26, 0.08)
	leaf.mesh = lm
	leaf.position = Vector3(0, 1.13, 0.06)
	leaf.material_override = door_mat
	root.add_child(leaf)

	var push := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.95, 0.08, 0.06)
	push.mesh = pm
	push.position = Vector3(0, 1.05, 0.13)
	push.material_override = metal_mat
	root.add_child(push)

	var sign_box := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.92, 0.30, 0.06)
	sign_box.mesh = sbm
	sign_box.position = Vector3(0, 2.66, 0.06)
	sign_box.material_override = frame_mat
	root.add_child(sign_box)

	var lbl := Label3D.new()
	lbl.position = Vector3(0, 2.66, 0.10)
	lbl.text = "EXIT"
	lbl.font_size = 58
	lbl.outline_size = 0
	lbl.modulate = Color(0.88, 0.86, 0.78)
	lbl.pixel_size = 0.0044
	root.add_child(lbl)

	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.55, 0.65)
	glow.light_color = Color(0.88, 0.84, 0.68)
	glow.light_energy = 0.45
	glow.omni_range = 4.5
	root.add_child(glow)

	var inter := Interactable.new()
	inter.setup("backrooms_door", Vector3(1.6, 2.4, 0.75))
	inter.position = Vector3(0, 1.2, 0.25)
	inter.prompt_empty = "[E] Try Door"
	inter.used.connect(func(_i, _h): _try_door(is_real))
	root.add_child(inter)


func _build_maze() -> void:
	var wp_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/dream_wallpaper.png"):
		wp_mat.albedo_texture = load("res://assets/textures/dream_wallpaper.png")
		wp_mat.uv1_scale = Vector3(14.0, 2.0, 1.0)
	else:
		wp_mat.albedo_color = Color(0.78, 0.70, 0.38)
	wp_mat.roughness = 0.92

	var cp_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/dream_carpet.png"):
		cp_mat.albedo_texture = load("res://assets/textures/dream_carpet.png")
		cp_mat.uv1_scale = Vector3(18.0, 22.0, 1.0)
	else:
		cp_mat.albedo_color = Color(0.56, 0.48, 0.25)
	cp_mat.roughness = 0.98

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.68, 0.64, 0.46)
	ceil_mat.roughness = 0.95

	# Medium expanded airtight footprint: x: -24..24 (48m wide), z: -38..16 (54m long!)
	_make_block(Vector3(0, -0.25, -11.0), Vector3(50.0, 0.5, 56.0), cp_mat)
	_make_block(Vector3(0, 3.35, -11.0), Vector3(50.0, 0.5, 56.0), ceil_mat)

	# Solid outer perimeter walls extending past every corner (impossible to fall off!)
	_make_block(Vector3(0, 1.55, 16.5), Vector3(50.0, 3.8, 0.6), wp_mat)    # South
	_make_block(Vector3(0, 1.55, -38.5), Vector3(50.0, 3.8, 0.6), wp_mat)   # North
	_make_block(Vector3(-24.5, 1.55, -11.0), Vector3(0.6, 3.8, 56.0), wp_mat) # West
	_make_block(Vector3(24.5, 1.55, -11.0), Vector3(0.6, 3.8, 56.0), wp_mat)  # East

	# Start hallway walls (x: -4..4, z: -4..16.5) opening into the central pillared hall!
	_make_block(Vector3(-4.0, 1.55, 6.2), Vector3(0.45, 3.6, 20.6), wp_mat)
	_make_block(Vector3(4.0, 1.55, 6.2), Vector3(0.45, 3.6, 20.6), wp_mat)

	# Inner office divider walls creating an interconnecting loop with sightline breaks
	# (You can weave around Jeremy in multiple directions — never trapped!)
	_make_block(Vector3(-12.5, 1.55, -12.0), Vector3(0.45, 3.6, 16.0), wp_mat)
	_make_block(Vector3(12.5, 1.55, -12.0), Vector3(0.45, 3.6, 16.0), wp_mat)
	_make_block(Vector3(0.0, 1.55, -16.0), Vector3(13.0, 3.6, 0.45), wp_mat)
	_make_block(Vector3(-18.5, 1.55, -24.0), Vector3(10.0, 3.6, 0.45), wp_mat)
	_make_block(Vector3(18.5, 1.55, -24.0), Vector3(10.0, 3.6, 0.45), wp_mat)
	_make_block(Vector3(0.0, 1.55, -28.0), Vector3(0.45, 3.6, 10.0), wp_mat)

	# Repeating yellow office pillars
	for p in [
		Vector3(-7.8, 1.55, -7.5), Vector3(7.8, 1.55, -7.5),
		Vector3(-7.8, 1.55, -22.5), Vector3(7.8, 1.55, -22.5),
		Vector3(-18.5, 1.55, -9.5), Vector3(18.5, 1.55, -9.5),
		Vector3(0.0, 1.55, -9.0), Vector3(-16.0, 1.55, -31.5),
		Vector3(16.0, 1.55, -31.5),
	]:
		_make_block(p, Vector3(0.88, 3.2, 0.88), wp_mat)

	# THREE identical EXIT doors mounted flush onto outer walls — ONE random door is real each visit!
	_real_exit_idx = randi() % 3
	_build_backrooms_door(Vector3(-24.2, 0.0, -16.0), PI * 0.5, _real_exit_idx == 0)   # Far West wall
	_build_backrooms_door(Vector3(24.2, 0.0, -16.0), -PI * 0.5, _real_exit_idx == 1)   # Far East wall
	_build_backrooms_door(Vector3(0.0, 0.0, -38.2), 0.0, _real_exit_idx == 2)          # Far North wall

	# Sparse dim flickering fluorescent ceiling panels scattered across the floor
	var lamp_spots := [
		[Vector3(0, 3.09, 6.0), 0.35, false],
		[Vector3(0, 3.09, -2.5), 0.48, true],
		[Vector3(-8.5, 3.09, -14.0), 0.28, true],
		[Vector3(8.5, 3.09, -14.0), 0.32, false],
		[Vector3(-18.5, 3.09, -16.0), 0.40, true],
		[Vector3(18.5, 3.09, -16.0), 0.38, true],
		[Vector3(0, 3.09, -22.5), 0.24, true],
		[Vector3(-9.5, 3.09, -31.5), 0.30, false],
		[Vector3(9.5, 3.09, -31.5), 0.34, true],
	]
	for ls in lamp_spots:
		_add_ceiling_lamp(ls[0], ls[1], ls[2])


func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 2.0)
	player.rotation.y = PI  # Face Jeremy down the start corridor on entry!
	player.flashlight_on = false
	add_child(player)
	player.flashlight.visible = false
	player.capture_mouse()

	jeremy = JeremyMonster.new()
	add_child(jeremy)
	jeremy.allow_shadow_blink = true
	jeremy.summon(Vector3(0, 0, 9.8), 2.52, 1.35)
	jeremy.touched_player.connect(_on_caught_in_dream)

	hud = GameHUD.new()
	add_child(hud)
	hud.set_minimal_mode(true)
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

	# Spawn 2 guaranteed drifting wasp-like clusters (+70% chance for a 3rd in a decoy wing):
	# 1) Hub transition choke just past the start hallway (always visible if you flee Jeremy!)
	# 2) Guarding the real EXIT approach lane so you actually risk encountering them!
	# 3) Optional 3rd cluster patrolling one of the decoy corridors.
	_aggroed_clusters.clear()
	var side_sign := -1.0 if randf() < 0.5 else 1.0
	var cluster_defs: Array = [
		[Vector3(side_sign * 1.8, 1.95, -5.8), 3.8, Vector3.RIGHT, 1.4],
	]
	var route_spots := {
		0: [Vector3(-18.2, 1.95, -16.0), 5.4, Vector3.FORWARD, 2.2],
		1: [Vector3(18.2, 1.95, -16.0), 5.4, Vector3.FORWARD, 2.2],
		2: [Vector3(-6.2 if randf() < 0.5 else 6.2, 1.95, -28.5), 5.4, Vector3.RIGHT, 2.4],
	}
	cluster_defs.append(route_spots[_real_exit_idx])
	if randf() < 0.70:
		var decoys: Array = []
		for ri in [0, 1, 2]:
			if ri != _real_exit_idx:
				decoys.append(ri)
		cluster_defs.append(route_spots[decoys[randi() % decoys.size()]])

	for ci in range(cluster_defs.size()):
		var cdef: Array = cluster_defs[ci]
		var count := 3 if randf() < 0.65 else (4 if randf() < 0.60 else 5)
		var nest_pos: Vector3 = cdef[0]
		var agg_r: float = float(cdef[1])
		var p_axis: Vector3 = cdef[2]
		var p_span: float = float(cdef[3])
		for bi in range(count):
			var bug := StaticBug.new()
			bug.endless_in_dream = true
			bug.aggroed = false
			bug.cluster_id = ci
			bug.home_pos = nest_pos + Vector3(randf_range(-0.35, 0.35), randf_range(-0.22, 0.28), randf_range(-0.35, 0.35))
			bug.aggro_radius = agg_r
			bug.patrol_axis = p_axis
			bug.patrol_span = p_span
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
	if bool(_aggroed_clusters.get(cid, false)):
		return
	_aggroed_clusters[cid] = true
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -15.0, 1.55)
	for b in _static_bugs:
		if is_instance_valid(b) and b.cluster_id == cid and not b.aggroed:
			b.trigger_aggro()


func _try_door(is_real: bool) -> void:
	if _closing:
		return
	if is_real:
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
		GameState.unlock_achievement("explorer")
		await get_tree().create_timer(0.45).timeout
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	else:
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0, 0.85)
		player.add_shake(0.05)
		hud.show_toast("Locked.", 2.0)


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

	for i in range(_flicker_lights.size()):
		if randf() < 0.06:
			var on := randf() > 0.45
			_flicker_lights[i].light_energy = 0.50 if on else 0.04
			var pm := _flicker_panels[i].material_override as StandardMaterial3D
			if pm:
				pm.emission_energy_multiplier = 0.85 if on else 0.05

	_knock_timer -= delta
	if _knock_timer <= 0.0:
		_knock_timer = randf_range(4.0, 7.5)
		AudioManager.play_sfx_3d(
			"res://assets/sfx/pink_heartbeat_tap.wav",
			player.global_position + Vector3(randf_range(-10, 10), 1.4, randf_range(-10, 10)),
			self, -10.0, 24.0, randf_range(0.7, 1.05)
		)


func _on_caught_in_dream() -> void:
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
	hud.trigger_death_glitch("LOST", 1.25)
	GameState.unlock_achievement("no_stamina")
	GameState.record_shift_failure("LOST", "He kept the hallway.")
	await get_tree().create_timer(1.28).timeout
	get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
