extends Node3D
## Refined Dramatic 3D Alternate Endings for Night 7!
## Uses shared PlushieBuilder so Hub & both endings share the exact same stitched plushie.
## Features hard-cut macro closeups, camera handheld tension, chromatic/tear glitch shader
## bursts synced to audio beats, front fill lighting, scary ending score & rattle/squeak SFX.

var _bought_bunny: bool = false
var _camera: Camera3D
var _spot: SpotLight3D
var _box_root: Node3D
var _lid_left: Node3D
var _lid_right: Node3D
var _tag_mesh: MeshInstance3D
var _tag_pivot: Node3D
var _bunny_root: Node3D
var _bunny_base_scale: float = 1.38
var _locker_scene: Node3D
var _score_player: AudioStreamPlayer

var _t: float = 0.0
var _glitch_rect: ColorRect
var _glitch_mat: ShaderMaterial
var _glitch_burst: float = 0.0
var _glitch_seed: float = 0.0

var _title_lbl: Label
var _sub_lbl: Label
var _fade_rect: ColorRect
var _btn_row: HBoxContainer

var _rattle1_played: bool = false
var _rattle2_played: bool = false
var _precut_glitch: bool = false
var _creak_played: bool = false
var _landed_played: bool = false
var _reveal_glitch: bool = false
var _closeup_glitch: bool = false
var _squeeze1_played: bool = false
var _squeeze2_played: bool = false
var _ending1_squeak_played: bool = false
var _fade_glitch: bool = false
var _done_ui: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_music()
	AudioManager.play_ambience_buffered("res://assets/sfx/dream_hum.wav", -21.0, 0.45, 0.80)

	_bought_bunny = int(GameState.upgrades.get("desk_bobble", 0)) > 0

	_start_ending_score()
	_build_env()
	_build_box_stage()
	_build_locker_reveal_stage()
	_build_ui()


func _start_ending_score() -> void:
	var stream := AudioManager.load_sound("res://assets/sfx/ending_music.wav")
	if stream:
		_score_player = AudioStreamPlayer.new()
		_score_player.bus = "Master"
		_score_player.stream = stream
		_score_player.volume_db = -26.0
		add_child(_score_player)
		for _i in range(4):
			await get_tree().process_frame
		await get_tree().create_timer(0.35, true).timeout
		if is_instance_valid(_score_player):
			_score_player.play()
			var tw := create_tween()
			tw.tween_property(_score_player, "volume_db", -1.5, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stop_all_audio() -> void:
	AudioManager.stop_ambience()
	if _score_player != null:
		_score_player.stop()


func _trigger_glitch(amount: float, with_sfx: bool = false, pitch: float = 1.0, vol_db: float = -16.0) -> void:
	_glitch_burst = maxf(_glitch_burst, clampf(amount, 0.0, 1.0))
	_glitch_seed = randf() * 900.0
	if with_sfx:
		AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", vol_db, pitch)


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.012, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.10, 0.13)
	env.ambient_light_energy = 0.34
	env.fog_enabled = true
	env.fog_light_color = Color(0.018, 0.018, 0.024)
	env.fog_density = 0.048
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(24.0, 24.0)
	fl.mesh = pm
	var fmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles012_color.png"):
		fmat.albedo_texture = load("res://assets/textures/tiles012_color.png")
		fmat.albedo_color = Color(0.68, 0.70, 0.72)
		fmat.uv1_triplanar = true
		fmat.uv1_world_triplanar = true
		fmat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	else:
		fmat.albedo_color = Color(0.20, 0.21, 0.22)
	fmat.roughness = 0.90
	fl.material_override = fmat
	add_child(fl)

	# Main overhead-front spotlight positioned ahead of landing spot so front faces catch light
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.0, 4.9, 1.65)
	_spot.look_at_from_position(_spot.position, Vector3(0.0, 0.28, 0.78), Vector3.UP)
	_spot.light_color = Color(1.0, 0.91, 0.80)
	_spot.light_energy = 7.4
	_spot.spot_range = 14.0
	_spot.spot_angle = 38.0
	_spot.shadow_enabled = true
	add_child(_spot)

	# Front fill lights so the plushie's face, collar, and attached tag are never crushed black
	var fill_key := OmniLight3D.new()
	fill_key.position = Vector3(0.85, 1.35, 2.55)
	fill_key.light_color = Color(0.92, 0.90, 0.97)
	fill_key.light_energy = 2.0
	fill_key.omni_range = 7.5
	fill_key.shadow_enabled = false
	add_child(fill_key)

	var fill_rim := OmniLight3D.new()
	fill_rim.position = Vector3(-0.95, 1.05, 2.25)
	fill_rim.light_color = Color(0.98, 0.84, 0.78)
	fill_rim.light_energy = 0.90
	fill_rim.omni_range = 6.0
	fill_rim.shadow_enabled = false
	add_child(fill_rim)

	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.position = Vector3(0.0, 1.92, 4.15)
	_camera.look_at_from_position(_camera.position, Vector3(0, 0.56, 0.25), Vector3.UP)
	add_child(_camera)


func _build_box_stage() -> void:
	_box_root = Node3D.new()
	add_child(_box_root)

	var pink_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/label_pink.png"):
		pink_mat.albedo_texture = load("res://assets/textures/label_pink.png")
	else:
		pink_mat.albedo_color = Color(0.84, 0.28, 0.64)
	pink_mat.roughness = 0.80

	var dark_in := StandardMaterial3D.new()
	dark_in.albedo_color = Color(0.02, 0.015, 0.02)
	dark_in.roughness = 1.0

	var walls := [
		[Vector3(0, 0.04, 0), Vector3(0.84, 0.06, 0.84), dark_in],
		[Vector3(0, 0.38, -0.39), Vector3(0.84, 0.72, 0.06), pink_mat],
		[Vector3(0, 0.38, 0.39), Vector3(0.84, 0.72, 0.06), pink_mat],
		[Vector3(-0.39, 0.38, 0), Vector3(0.06, 0.72, 0.84), pink_mat],
		[Vector3(0.39, 0.38, 0), Vector3(0.06, 0.72, 0.84), pink_mat],
	]
	for w in walls:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = w[1]
		m.mesh = bm
		m.position = w[0]
		m.material_override = w[2]
		_box_root.add_child(m)

	_lid_left = Node3D.new()
	_lid_left.position = Vector3(-0.40, 0.74, 0)
	_box_root.add_child(_lid_left)
	var fl_l := MeshInstance3D.new()
	var flm := BoxMesh.new()
	flm.size = Vector3(0.42, 0.04, 0.82)
	fl_l.mesh = flm
	fl_l.position = Vector3(0.21, 0, 0)
	fl_l.material_override = pink_mat
	_lid_left.add_child(fl_l)

	_lid_right = Node3D.new()
	_lid_right.position = Vector3(0.40, 0.74, 0)
	_box_root.add_child(_lid_right)
	var fl_r := MeshInstance3D.new()
	fl_r.mesh = flm
	fl_r.position = Vector3(-0.21, 0, 0)
	fl_r.material_override = pink_mat
	_lid_right.add_child(fl_r)

	if _bought_bunny:
		# Ending 1: solo torn ANM-04 tag tumbles out of the box
		_tag_mesh = MeshInstance3D.new()
		var tm := QuadMesh.new()
		tm.size = Vector2(0.26, 0.145)
		_tag_mesh.mesh = tm
		_tag_mesh.position = Vector3(0, 0.44, 0.0)
		var tmat := StandardMaterial3D.new()
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if ResourceLoader.exists("res://assets/textures/ending_tag_torn.png"):
			tmat.albedo_texture = load("res://assets/textures/ending_tag_torn.png")
		else:
			tmat.albedo_color = Color(0.9, 0.86, 0.76)
		tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tmat.roughness = 0.72
		_tag_mesh.material_override = tmat
		_tag_mesh.visible = false
		add_child(_tag_mesh)
	else:
		# Ending 2: exact shop plushie model tumbles out WITH the intact ANM-04 tag tied to its pink collar!
		var built_intact: Dictionary = PlushieBuilder.build("intact")
		_bunny_root = built_intact["root"]
		_tag_pivot = built_intact["tag_pivot"]
		_tag_mesh = built_intact["tag_mesh"]
		_bunny_root.position = Vector3(0, 0.34, 0)
		_bunny_root.scale = Vector3.ONE * _bunny_base_scale
		_bunny_root.visible = false
		add_child(_bunny_root)


func _build_locker_reveal_stage() -> void:
	_locker_scene = Node3D.new()
	_locker_scene.position = Vector3(16.0, 0, 0)
	_locker_scene.visible = false
	add_child(_locker_scene)

	var shelf := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.35, 0.08, 0.85)
	shelf.mesh = sm
	shelf.position = Vector3(0, 0.84, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.20, 0.22, 0.24)
	smat.roughness = 0.6
	shelf.material_override = smat
	_locker_scene.add_child(shelf)

	# Blurred Contract Release sheet lying FLAT on the shelf surface!
	var letter := MeshInstance3D.new()
	var lm := QuadMesh.new()
	lm.size = Vector2(0.60, 0.79)  # Matches 620:820 aspect ratio, fits cleanly on shelf
	letter.mesh = lm
	letter.position = Vector3(-0.32, 0.888, 0.03)
	letter.rotation = Vector3(-PI * 0.5, 0.14, 0.0)
	var lmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/ending_contract_letter.png"):
		lmat.albedo_texture = load("res://assets/textures/ending_contract_letter.png")
	else:
		lmat.albedo_color = Color(0.88, 0.85, 0.78)
	lmat.roughness = 0.88
	letter.material_override = lmat
	_locker_scene.add_child(letter)

	# Razor-sharp dynamic total payout figure (never reduced by shop/vending spending!)
	var earned_val: int = maxi(GameState.total_earned, GameState.money)
	var pay_lbl := Label3D.new()
	pay_lbl.text = "$%d" % earned_val
	pay_lbl.position = Vector3(0.0, -0.068, 0.004)
	pay_lbl.font = UIStyle.slim_font()
	pay_lbl.font_size = 54
	pay_lbl.pixel_size = 0.00155
	pay_lbl.modulate = Color(0.11, 0.10, 0.09)
	pay_lbl.outline_size = 0
	pay_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	letter.add_child(pay_lbl)

	# Exact shop plushie model standing quietly on the right side of the shelf
	var built_stub: Dictionary = PlushieBuilder.build("stub")
	var bunny: Node3D = built_stub["root"]
	bunny.position = Vector3(0.42, 0.88, -0.06)
	bunny.rotation.y = -0.26
	bunny.scale = Vector3.ONE * 1.88
	_locker_scene.add_child(bunny)

	var pname := GameState.get_plushie_display_name()
	if pname != "":
		var name_lbl := Label3D.new()
		name_lbl.text = pname
		name_lbl.position = Vector3(0.0, 0.48, 0.0)
		name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_lbl.font = UIStyle.body_font()
		name_lbl.font_size = 44
		name_lbl.pixel_size = 0.0014
		name_lbl.modulate = Color(0.96, 0.96, 0.96, 0.94)
		name_lbl.outline_size = 12
		name_lbl.outline_modulate = Color(0.05, 0.05, 0.06, 0.82)
		bunny.add_child(name_lbl)

	var lspot := SpotLight3D.new()
	lspot.position = Vector3(0.15, 2.95, 1.55)
	lspot.look_at_from_position(lspot.position, Vector3(0.0, 1.00, 0.04), Vector3.UP)
	lspot.light_color = Color(0.96, 0.90, 0.84)
	lspot.light_energy = 7.2
	lspot.spot_angle = 40.0
	lspot.shadow_enabled = true
	_locker_scene.add_child(lspot)

	var lfill := OmniLight3D.new()
	lfill.position = Vector3(-0.55, 1.58, 1.55)
	lfill.light_color = Color(0.94, 0.92, 0.96)
	lfill.light_energy = 2.0
	lfill.omni_range = 6.2
	lfill.shadow_enabled = false
	_locker_scene.add_child(lfill)


func _build_ui() -> void:
	# Dedicated glitch layer UNDER the fade/title UI so text & buttons stay crisp
	var gl_layer := CanvasLayer.new()
	gl_layer.layer = 1
	add_child(gl_layer)

	_glitch_rect = ColorRect.new()
	_glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_mat = ShaderMaterial.new()
	_glitch_mat.shader = load("res://scripts/ui/ending_glitch.gdshader")
	_glitch_mat.set_shader_parameter("intensity", 0.0)
	_glitch_mat.set_shader_parameter("tear_seed", 0.0)
	_glitch_rect.material = _glitch_mat
	gl_layer.add_child(_glitch_rect)

	var cl := CanvasLayer.new()
	cl.layer = 2
	add_child(cl)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade_rect)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -360; vb.offset_right = 360
	vb.offset_top = -110; vb.offset_bottom = 120
	vb.add_theme_constant_override("separation", 16)
	cl.add_child(vb)

	var slim_font := UIStyle.slim_font()

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", slim_font)
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", UIStyle.TEXT_PRIMARY)
	_title_lbl.modulate.a = 0.0
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", UIStyle.body_font())
	_sub_lbl.add_theme_font_size_override("font_size", 17)
	_sub_lbl.add_theme_color_override("font_color", UIStyle.TEXT_MUTED)
	_sub_lbl.modulate.a = 0.0
	vb.add_child(_sub_lbl)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 14)
	_btn_row.visible = false
	vb.add_child(_btn_row)

	var btn_menu := Button.new()
	btn_menu.text = "MAIN MENU"
	UIStyle.style_button(btn_menu, false, 15, Vector2(180, 42))
	btn_menu.pressed.connect(func():
		_stop_all_audio()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_btn_row.add_child(btn_menu)

	var btn_replay := Button.new()
	btn_replay.text = "NEW SHIFT"
	UIStyle.style_button(btn_replay, false, 15, Vector2(180, 42))
	btn_replay.pressed.connect(func():
		_stop_all_audio()
		GameState.reset_new_run()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	_btn_row.add_child(btn_replay)


func _apply_bunny_squash(sy: float) -> void:
	if _bunny_root == null:
		return
	var xz := 1.0 / sqrt(maxf(0.50, sy))
	_bunny_root.scale = Vector3(xz, sy, xz) * _bunny_base_scale


func _set_cam(pos: Vector3, target: Vector3, fov: float, jitter: float = 0.0) -> void:
	var j := Vector3.ZERO
	if jitter > 0.0:
		j = Vector3(
			randf_range(-jitter, jitter),
			randf_range(-jitter, jitter),
			0.0
		)
	_camera.fov = fov
	_camera.position = pos + j
	_camera.look_at_from_position(_camera.position, target, Vector3.UP)


func _process(delta: float) -> void:
	_t += delta
	_glitch_burst = maxf(0.0, _glitch_burst - delta * 2.15)
	_glitch_seed += delta * (12.0 + _glitch_burst * 45.0)

	var ambient_glitch: float = 0.0
	var phase2_end: float = 14.0 if _bought_bunny else 12.4
	if _t < phase2_end:
		ambient_glitch = 0.025 + 0.035 * clampf(_t / phase2_end, 0.0, 1.0)
		# Rare micro signal blip during tense moments
		if randf() < delta * (0.45 + (_t / phase2_end) * 1.15):
			_trigger_glitch(randf_range(0.20, 0.42), false)

	# Phase 0 (0.0..3.2s): Wide suspense -> hard-cut CLOSEUP on trembling pink box seam
	if _t < 3.2:
		var intensity := clampf(_t / 3.2, 0.0, 1.0) * 0.024
		_box_root.position = Vector3(randf_range(-intensity, intensity), 0, randf_range(-intensity, intensity))
		if _t >= 0.78 and not _rattle1_played:
			_rattle1_played = true
			AudioManager.play_sfx("res://assets/sfx/ending_rattle.wav", -6.0, 0.92)
			_trigger_glitch(0.42, false)
		if _t >= 2.08 and not _rattle2_played:
			_rattle2_played = true
			AudioManager.play_sfx("res://assets/sfx/ending_rattle.wav", -3.5, 1.04)
		if _t >= 2.05 and not _precut_glitch:
			_precut_glitch = true
			_trigger_glitch(0.68, true, 1.25, -18.0)

		if _t < 2.05:
			var pt := _t / 2.05
			_set_cam(
				Vector3(0.0, lerpf(1.92, 1.68, pt), lerpf(4.15, 3.45, pt)),
				Vector3(0.0, 0.56, 0.25),
				52.0,
				0.004
			)
		else:
			# Hard-cut low-side closeup on the sealed seam & ANM-04 box label
			var ct := (_t - 2.05) / 1.15
			_set_cam(
				Vector3(lerpf(0.86, 0.70, ct), lerpf(0.96, 0.88, ct), lerpf(1.62, 1.38, ct)),
				Vector3(0.0, 0.56, 0.04),
				42.0,
				0.008 + ct * 0.010
			)

		if randf() < 0.08:
			_spot.light_energy = randf_range(2.6, 7.4)
		else:
			_spot.light_energy = lerpf(_spot.light_energy, 7.4, delta * 10.0)

	# Phase 1 (3.2..7.8s): Snap wide so opening flaps & arc never crop, then drift to close shot
	elif _t < 7.8:
		if not _creak_played:
			_creak_played = true
			AudioManager.play_sfx("res://assets/sfx/box_creak_open.wav", 0.0)
			_trigger_glitch(0.62, true, 0.92, -16.0)
		var open_t := clampf((_t - 3.2) / 1.05, 0.0, 1.0)
		_box_root.position = Vector3.ZERO
		_lid_left.rotation.z = lerpf(0.0, 2.22, open_t)
		_lid_right.rotation.z = lerpf(0.0, -2.22, open_t)

		if _bought_bunny:
			var tag_t := clampf((_t - 3.9) / 1.25, 0.0, 1.0)
			if tag_t > 0.0 and _tag_mesh != null:
				_tag_mesh.visible = true
				_tag_mesh.position = Vector3(
					0.0,
					lerpf(0.76, 0.12, tag_t) + sin(tag_t * PI) * 0.42,
					lerpf(0.0, 1.15, tag_t)
				)
				_tag_mesh.rotation = Vector3(lerpf(-0.35, -0.78, tag_t), sin(tag_t * PI) * 0.20, 0.04)
		else:
			if _t >= 3.92 and _bunny_root != null:
				_bunny_root.visible = true
				var bt := clampf((_t - 3.92) / 1.12, 0.0, 1.0)
				_bunny_root.position = Vector3(
					lerpf(0.0, 0.08, bt),
					lerpf(0.72, 0.0, bt) + sin(bt * PI) * 0.46,
					lerpf(0.0, 1.14, bt)
				)
				_bunny_root.rotation = Vector3(
					lerpf(-0.22, 0.0, bt),
					lerpf(-0.18, 0.10, bt),
					sin(bt * PI) * -0.10
				)
				if _tag_pivot != null:
					_tag_pivot.rotation.z = sin(bt * PI * 2.0) * 0.30 * (1.0 - bt * 0.5)
					_tag_pivot.rotation.x = sin(bt * PI) * 0.22

				if bt >= 0.99:
					if not _landed_played:
						_landed_played = true
						AudioManager.play_sfx("res://assets/sfx/box_drop.wav", -8.0, 0.78)
						AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -1.5, 1.05)
					var lt := _t - (3.92 + 1.12)
					if lt < 0.9:
						var sy := 1.0 - 0.25 * exp(-lt * 5.2) * cos(lt * 17.0)
						_apply_bunny_squash(sy)
						if _tag_pivot != null:
							_tag_pivot.rotation.z = 0.20 * exp(-lt * 4.2) * sin(lt * 12.0)
					else:
						_apply_bunny_squash(1.0)

		if _t < 5.45:
			var wt := (_t - 3.2) / 2.25
			_set_cam(
				Vector3(0.0, lerpf(1.92, 1.56, wt), lerpf(3.98, 3.25, wt)),
				Vector3(0.0, 0.46, 0.55),
				52.0,
				0.004
			)
		elif _bought_bunny:
			# Close push-in onto the fallen torn tag
			var ft := (_t - 5.45) / 2.35
			_set_cam(
				Vector3(lerpf(0.22, 0.08, ft), lerpf(0.68, 0.46, ft), lerpf(1.92, 1.52, ft)),
				Vector3(0.0, 0.14, 1.14),
				42.0,
				0.005
			)
		else:
			# Close push-in onto the landed plushie + intact tag
			var ft := (_t - 5.45) / 2.35
			_set_cam(
				Vector3(lerpf(0.12, 0.08, ft), lerpf(0.76, 0.58, ft), lerpf(2.82, 2.38, ft)),
				Vector3(0.06, 0.25, 1.18),
				44.0,
				0.005
			)

	# Phase 2 (7.8..phase2_end): Reveal shot -> HARD-CUT MACRO CLOSEUP + intense glitches!
	elif _t < phase2_end:
		if not _reveal_glitch:
			_reveal_glitch = true
			_trigger_glitch(0.88, true, 0.78, -14.0)

		if _bought_bunny:
			_locker_scene.visible = true
			if _t < 11.25:
				# High angled overhead shot looking down at the FLAT contract letter (total paid + stamp) & plushie!
				var lt := (_t - 7.8) / 3.45
				_set_cam(
					Vector3(lerpf(15.72, 15.86, lt), lerpf(2.02, 1.84, lt), lerpf(1.26, 1.02, lt)),
					Vector3(15.92, 0.92, 0.06),
					46.0,
					0.005
				)
			else:
				if not _closeup_glitch:
					_closeup_glitch = true
					_trigger_glitch(0.86, true, 0.62, -14.0)
				if not _ending1_squeak_played:
					_ending1_squeak_played = true
					AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", 1.5, 0.44)
				# Hard-cut macro closeup right onto the shelf plushie's pink collar, torn stub & button eyes
				var mt := (_t - 11.25) / 2.75
				_set_cam(
					Vector3(16.30, lerpf(1.28, 1.25, mt), lerpf(0.96, 0.78, mt)),
					Vector3(16.42, 1.24, 0.06),
					40.0,
					0.011
				)
		else:
			var sy := 1.0
			var tag_sway := 0.0
			if _t >= 8.55 and _t < 9.85:
				var p1 := (_t - 8.55) / 1.30
				sy = 1.0 - 0.24 * sin(p1 * PI)
				tag_sway = 0.24 * sin(p1 * PI)
				if p1 > 0.22 and not _squeeze1_played:
					_squeeze1_played = true
					AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -0.5, 0.86)
					_trigger_glitch(0.55, false)
			elif _t >= 10.30 and _t < 11.75:
				var p2 := (_t - 10.30) / 1.45
				sy = 1.0 - 0.30 * sin(p2 * PI)
				tag_sway = 0.32 * sin(p2 * PI)
				if p2 > 0.20 and not _squeeze2_played:
					_squeeze2_played = true
					AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", 1.0, 0.58)
					_trigger_glitch(0.88, true, 0.64, -14.0)
			_apply_bunny_squash(sy)
			if _tag_pivot != null:
				_tag_pivot.rotation.z = tag_sway

			if _t < 10.25:
				var lt := (_t - 7.8) / 2.45
				_set_cam(
					Vector3(lerpf(0.10, 0.08, lt), lerpf(0.54, 0.48, lt), lerpf(2.26, 2.02, lt)),
					Vector3(0.06, 0.25, 1.20),
					42.0,
					0.007
				)
			else:
				if not _closeup_glitch:
					_closeup_glitch = true
					_trigger_glitch(0.90, true, 0.72, -14.0)
				# Dramatic ECU closeup framing plushie eyes, pink collar & attached intact ANM-04 tag
				var mt := (_t - 10.25) / 2.15
				_set_cam(
					Vector3(lerpf(0.18, 0.14, mt), lerpf(0.46, 0.40, mt), lerpf(2.04, 1.82, mt)),
					Vector3(0.08, 0.25, 1.22),
					40.0,
					0.012
				)

	# Phase 3 (phase2_end+): Sharp exit glitch into pure black + crisp title card
	else:
		if not _fade_glitch:
			_fade_glitch = true
			_trigger_glitch(0.95, true, 0.52, -15.0)
		_fade_rect.color.a = clampf((_t - phase2_end) / 0.85, 0.0, 1.0)
		ambient_glitch = 0.0
		if _t > phase2_end + 0.9 and not _done_ui:
			_done_ui = true
			if _bought_bunny:
				GameState.unlock_achievement("bad_ending")
				var pname := GameState.get_plushie_display_name()
				_title_lbl.text = "IT WASN'T A PLUSHIE"
				if pname != "":
					_sub_lbl.text = "Ending 1 of 2  —  You kept \"%s\" on your shelf. The ANM-04 crate was already empty." % pname
				else:
					_sub_lbl.text = "Ending 1 of 2  —  You bought the plushie. The ANM-04 crate was already empty."
			else:
				GameState.unlock_achievement("good_ending")
				_title_lbl.text = "CONTRACT ENDED"
				_sub_lbl.text = "Ending 2 of 2  —  You never bought the plushie. ANM-04 stayed in its crate... until now."
			_btn_row.visible = true
		if _done_ui:
			_title_lbl.modulate.a = minf(1.0, _title_lbl.modulate.a + delta * 1.3)
			_sub_lbl.modulate.a = minf(1.0, _sub_lbl.modulate.a + delta * 1.0)

	# Push final glitch intensity (0 on title card so UI stays razor sharp)
	var final_glitch: float = maxf(ambient_glitch, _glitch_burst)
	if _t > phase2_end + 0.7:
		final_glitch = 0.0
	if _glitch_mat != null:
		_glitch_mat.set_shader_parameter("intensity", final_glitch)
		_glitch_mat.set_shader_parameter("tear_seed", _glitch_seed)
