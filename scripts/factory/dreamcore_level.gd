extends Node3D
## Surreal Backrooms / Dreamcore sequence triggered when Jeremy touches you.
## Endless damp-yellow wallpaper hallway, humming fluorescent lights, misty void,
## and Jeremy slowly closing in behind you. Reach the glowing EXIT sign to wake up!

var player: PlayerController
var jeremy: JeremyMonster
var _prompt_label: Label
var _sub_label: Label
var _closing: bool = false
var _elapsed: float = 0.0
const CORRIDOR_LEN := 42.0


func _ready() -> void:
	_setup_env()
	_build_corridor()
	_spawn_entities()
	AudioManager.stop_music()
	AudioManager.play_ambience("res://assets/sfx/dream_hum.wav", -10.0)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.68, 0.62, 0.34)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.80, 0.46)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.58, 0.30)
	env.fog_density = 0.085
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


func _build_corridor() -> void:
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
		cp_mat.uv1_scale = Vector3(3.0, 18.0, 1.0)
	else:
		cp_mat.albedo_color = Color(0.56, 0.48, 0.25)
	cp_mat.roughness = 0.98

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.80, 0.76, 0.56)
	ceil_mat.roughness = 0.95

	var z_mid := -CORRIDOR_LEN * 0.5
	# Floor, ceiling, side walls, end caps
	_make_block(Vector3(0, -0.25, z_mid), Vector3(6.2, 0.5, CORRIDOR_LEN + 8.0), cp_mat)
	_make_block(Vector3(0, 3.35, z_mid), Vector3(6.2, 0.5, CORRIDOR_LEN + 8.0), ceil_mat)
	_make_block(Vector3(-3.0, 1.55, z_mid), Vector3(0.4, 3.6, CORRIDOR_LEN + 8.0), wp_mat)
	_make_block(Vector3(3.0, 1.55, z_mid), Vector3(0.4, 3.6, CORRIDOR_LEN + 8.0), wp_mat)
	_make_block(Vector3(0, 1.55, 3.6), Vector3(6.4, 3.6, 0.4), wp_mat)
	_make_block(Vector3(0, 1.55, -CORRIDOR_LEN - 2.0), Vector3(6.4, 3.6, 0.4), wp_mat)

	# Repeating liminal pillars + fluorescent lights
	for i in range(7):
		var z := -2.5 - float(i) * 5.8
		var side := -1.65 if (i % 2 == 0) else 1.65
		_make_block(Vector3(side, 1.55, z), Vector3(0.75, 3.2, 0.75), wp_mat)

		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 2.95, z)
		lamp.light_color = Color(1.0, 0.95, 0.68)
		lamp.light_energy = 1.9
		lamp.omni_range = 10.0
		add_child(lamp)

		var panel := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.2, 0.06, 0.55)
		panel.mesh = pm
		panel.position = Vector3(0, 3.09, z)
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color(1.0, 0.98, 0.85)
		lmat.emission_enabled = true
		lmat.emission = Color(1.0, 0.95, 0.72)
		lmat.emission_energy_multiplier = 2.4
		panel.material_override = lmat
		add_child(panel)

	# Glowing EXIT door at the end of the corridor
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.18, 0.20, 0.18)
	_make_block(Vector3(0, 1.2, -CORRIDOR_LEN - 1.68), Vector3(1.5, 2.4, 0.18), door_mat)

	var exit_sign := Label3D.new()
	exit_sign.position = Vector3(0, 2.68, -CORRIDOR_LEN - 1.5)
	exit_sign.text = "EXIT"
	exit_sign.font_size = 72
	exit_sign.modulate = Color(0.28, 1.0, 0.45)
	exit_sign.pixel_size = 0.006
	add_child(exit_sign)

	var elight := OmniLight3D.new()
	elight.position = Vector3(0, 2.2, -CORRIDOR_LEN - 0.5)
	elight.light_color = Color(0.25, 1.0, 0.45)
	elight.light_energy = 3.2
	elight.omni_range = 10.0
	add_child(elight)


func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, -1.0)
	player.flashlight_on = false
	add_child(player)
	player.flashlight.visible = false
	player.capture_mouse()

	jeremy = JeremyMonster.new()
	add_child(jeremy)
	jeremy.summon(Vector3(0, 0, 2.8), 3.65)
	jeremy.touched_player.connect(_on_caught_in_dream)

	var cl := CanvasLayer.new()
	add_child(cl)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_prompt_label.offset_top = 48
	_prompt_label.offset_bottom = 94
	_prompt_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.text = "LEVEL ??  //  FIND THE EXIT"
	_prompt_label.add_theme_font_size_override("font_size", 28)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.18, 0.14, 0.04, 0.9))
	_prompt_label.add_theme_constant_override("outline_size", 5)
	cl.add_child(_prompt_label)

	_sub_label = Label.new()
	_sub_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub_label.offset_top = -76
	_sub_label.offset_bottom = -34
	_sub_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.text = "[HOLD W + SHIFT]  DON'T LOOK BACK"
	_sub_label.add_theme_font_size_override("font_size", 20)
	_sub_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.65, 0.85))
	cl.add_child(_sub_label)


func _process(delta: float) -> void:
	if _closing:
		return
	_elapsed += delta
	jeremy.tick_jeremy(delta, player.global_position)

	# Escaped!
	if player.global_position.z <= -CORRIDOR_LEN + 0.6:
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
	AudioManager.play_sfx("res://assets/sfx/pink_break_screech.wav", 1.0, 0.72)
	GameState.record_shift_failure("LOST IN THE DREAM", "Jeremy caught you between floors. Nobody woke you up.")
	await get_tree().create_timer(0.75).timeout
	get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
