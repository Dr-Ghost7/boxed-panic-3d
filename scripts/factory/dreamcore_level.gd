extends Node3D
## Spiced-up Surreal Backrooms / Dreamcore escape maze!
## Twisting L-bends, side dead-end alcoves with decoy red doors, flickering fluorescent
## ceiling panels, distant knocking cues, and Jeremy stalking with glowing white eyes.

var player: PlayerController
var jeremy: JeremyMonster
var _closing: bool = false
var _elapsed: float = 0.0
var _knock_timer: float = 4.5
var _flicker_lights: Array[OmniLight3D] = []
var _flicker_panels: Array[MeshInstance3D] = []
var _exit_pos: Vector3 = Vector3(12.0, 0.0, -34.0)


func _ready() -> void:
	_setup_env()
	_build_maze()
	_spawn_entities()
	AudioManager.stop_music()
	AudioManager.play_ambience("res://assets/sfx/dream_hum.wav", -9.0)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.56, 0.28)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.78, 0.44)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.58, 0.52, 0.25)
	env.fog_density = 0.088
	we.environment = env
	add_child(we)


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


func _add_ceiling_lamp(pos: Vector3, flicker: bool = false) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3(0, -0.14, 0)
	lamp.light_color = Color(1.0, 0.94, 0.66)
	lamp.light_energy = 1.9
	lamp.omni_range = 10.5
	add_child(lamp)

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.2, 0.06, 0.55)
	panel.mesh = pm
	panel.position = pos
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.98, 0.85)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.95, 0.72)
	lmat.emission_energy_multiplier = 2.4
	panel.material_override = lmat
	add_child(panel)

	if flicker:
		_flicker_lights.append(lamp)
		_flicker_panels.append(panel)


func _build_maze() -> void:
	var wp_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/dream_wallpaper.png"):
		wp_mat.albedo_texture = load("res://assets/textures/dream_wallpaper.png")
		wp_mat.uv1_scale = Vector3(12.0, 2.0, 1.0)
	else:
		wp_mat.albedo_color = Color(0.78, 0.70, 0.38)
	wp_mat.roughness = 0.92

	var cp_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/dream_carpet.png"):
		cp_mat.albedo_texture = load("res://assets/textures/dream_carpet.png")
		cp_mat.uv1_scale = Vector3(14.0, 22.0, 1.0)
	else:
		cp_mat.albedo_color = Color(0.56, 0.48, 0.25)
	cp_mat.roughness = 0.98

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.80, 0.76, 0.56)
	ceil_mat.roughness = 0.95

	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.16, 0.19, 0.16)

	# Huge floor & ceiling slab covering the whole twisting layout (x: -16..18, z: -40..16)
	_make_block(Vector3(1.0, -0.25, -12.0), Vector3(36.0, 0.5, 58.0), cp_mat)
	_make_block(Vector3(1.0, 3.35, -12.0), Vector3(36.0, 0.5, 58.0), ceil_mat)

	# Outer boundary walls
	_make_block(Vector3(1.0, 1.55, 16.0), Vector3(36.0, 3.6, 0.4), wp_mat)
	_make_block(Vector3(1.0, 1.55, -39.5), Vector3(36.0, 3.6, 0.4), wp_mat)
	_make_block(Vector3(-16.5, 1.55, -12.0), Vector3(0.4, 3.6, 56.0), wp_mat)
	_make_block(Vector3(18.5, 1.55, -12.0), Vector3(0.4, 3.6, 56.0), wp_mat)

	# Liminal hallway partitions creating a tense S-curve route with dead-end decoy wings:
	# Segment 1 (spawn at x=0, z=0 -> run North toward z=-14, forcing a LEFT jog around divider!)
	_make_block(Vector3(-3.6, 1.55, 3.0), Vector3(0.45, 3.6, 26.0), wp_mat)
	_make_block(Vector3(3.6, 1.55, 3.0), Vector3(0.45, 3.6, 26.0), wp_mat)
	# Wall straight ahead at z=-14 forces player to turn West OR East!
	_make_block(Vector3(0.0, 1.55, -15.5), Vector3(9.0, 3.6, 0.45), wp_mat)

	# WEST fake dead-end alcove (looks tempting with a flickering red 'NO EXIT' decoy door!)
	_make_block(Vector3(-11.5, 1.55, -10.5), Vector3(10.0, 3.6, 0.45), wp_mat)
	_make_block(Vector3(-12.2, 1.55, -16.0), Vector3(0.45, 3.6, 11.0), wp_mat)
	_make_block(Vector3(-11.9, 1.2, -13.0), Vector3(0.18, 2.4, 1.5), door_mat)
	var fake_sign := Label3D.new()
	fake_sign.position = Vector3(-11.6, 2.68, -13.0)
	fake_sign.rotation.y = PI * 0.5
	fake_sign.text = "EXIT?"
	fake_sign.font_size = 64
	fake_sign.modulate = Color(1.0, 0.22, 0.18)
	fake_sign.pixel_size = 0.006
	add_child(fake_sign)
	var fake_light := OmniLight3D.new()
	fake_light.position = Vector3(-10.8, 2.3, -13.0)
	fake_light.light_color = Color(1.0, 0.2, 0.16)
	fake_light.light_energy = 1.6
	fake_light.omni_range = 7.0
	add_child(fake_light)

	# EAST true hallway (z=-15.5 -> run East to x=12, then turn North to z=-34!)
	_make_block(Vector3(10.5, 1.55, -10.5), Vector3(12.0, 3.6, 0.45), wp_mat)
	_make_block(Vector3(7.0, 1.55, -24.5), Vector3(0.45, 3.6, 18.0), wp_mat)
	_make_block(Vector3(16.5, 1.55, -24.5), Vector3(0.45, 3.6, 18.0), wp_mat)

	# Pillars along corridors for spooky sightline breaks & weaving
	for p in [
		Vector3(-1.4, 1.55, -4.5),
		Vector3(1.4, 1.55, -9.5),
		Vector3(9.5, 1.55, -13.0),
		Vector3(13.8, 1.55, -21.0),
		Vector3(10.0, 1.55, -28.0),
	]:
		_make_block(p, Vector3(0.82, 3.2, 0.82), wp_mat)

	# Overhead fluorescent lights (mix of steady & eerie flickering!)
	_add_ceiling_lamp(Vector3(0, 3.09, 6.0), false)
	_add_ceiling_lamp(Vector3(0, 3.09, -1.5), true)
	_add_ceiling_lamp(Vector3(0, 3.09, -9.5), true)
	_add_ceiling_lamp(Vector3(-7.0, 3.09, -13.0), true)
	_add_ceiling_lamp(Vector3(7.5, 3.09, -13.0), false)
	_add_ceiling_lamp(Vector3(12.0, 3.09, -20.0), true)
	_add_ceiling_lamp(Vector3(12.0, 3.09, -27.5), false)

	# REAL glowing green EXIT door at the end of the East-North turn!
	_make_block(Vector3(12.0, 1.2, -36.5), Vector3(1.8, 2.4, 0.2), door_mat)
	_exit_pos = Vector3(12.0, 0.0, -35.2)

	var exit_sign := Label3D.new()
	exit_sign.position = Vector3(12.0, 2.72, -36.3)
	exit_sign.text = "EXIT"
	exit_sign.font_size = 84
	exit_sign.modulate = Color(0.26, 1.0, 0.44)
	exit_sign.pixel_size = 0.0068
	add_child(exit_sign)

	var elight := OmniLight3D.new()
	elight.position = Vector3(12.0, 2.3, -34.2)
	elight.light_color = Color(0.25, 1.0, 0.45)
	elight.light_energy = 4.2
	elight.omni_range = 14.0
	add_child(elight)


func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 0.0)
	player.rotation.y = 0.0
	player.flashlight_on = false
	add_child(player)
	player.flashlight.visible = false
	player.capture_mouse()

	# Spawn Jeremy far behind with a fair 2.5s headstart!
	jeremy = JeremyMonster.new()
	add_child(jeremy)
	jeremy.summon(Vector3(0, 0, 14.2), 2.75, 2.5)
	jeremy.touched_player.connect(_on_caught_in_dream)

	var cl := CanvasLayer.new()
	add_child(cl)

	var top := Label.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 48
	top.offset_bottom = 94
	top.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	top.text = "FIND THE REAL EXIT"
	top.add_theme_font_size_override("font_size", 28)
	top.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
	top.add_theme_color_override("font_outline_color", Color(0.18, 0.14, 0.04, 0.9))
	top.add_theme_constant_override("outline_size", 5)
	cl.add_child(top)


func _process(delta: float) -> void:
	if _closing:
		return
	_elapsed += delta
	var prox := jeremy.tick_jeremy(delta, player.global_position)
	player.add_shake(prox * 0.015)

	# Erratic flickering ceiling fluorescents
	for i in range(_flicker_lights.size()):
		if randf() < 0.06:
			var on := randf() > 0.45
			_flicker_lights[i].light_energy = 1.9 if on else 0.18
			var pm := _flicker_panels[i].material_override as StandardMaterial3D
			if pm:
				pm.emission_energy_multiplier = 2.4 if on else 0.1

	# Occasional unsettling distant knock
	_knock_timer -= delta
	if _knock_timer <= 0.0:
		_knock_timer = randf_range(4.0, 7.5)
		AudioManager.play_sfx_3d(
			"res://assets/sfx/pink_heartbeat_tap.wav",
			player.global_position + Vector3(randf_range(-8, 8), 1.4, randf_range(-8, 8)),
			self, -10.0, 22.0, randf_range(0.7, 1.05)
		)

	if player.global_position.distance_to(_exit_pos) < 2.2:
		_closing = true
		player.controls_locked = true
		AudioManager.stop_ambience()
		AudioManager.play_sfx("res://assets/sfx/door_unlock.wav", -2.0)
		await get_tree().create_timer(0.45).timeout
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")


func _on_caught_in_dream() -> void:
	if _closing:
		return
	_closing = true
	player.controls_locked = true
	player.release_mouse()
	AudioManager.stop_ambience()
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", 1.0)
	GameState.record_shift_failure("LOST IN THE DREAM", "Jeremy caught you between floors. Nobody woke you up.")
	await get_tree().create_timer(0.75).timeout
	get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
