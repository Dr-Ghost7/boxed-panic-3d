extends Node3D
## Main 3D Factory Level for Boxed Panic 3D.
## Spacious architectural layout:
## - Hub (12x12m) with North Chute + solid bracket beacon, Rules Board, Buffer Rack, Trash, Exit Door
## - Automatic opaque sliding doors isolating Wing A & Wing B (zero cross-room sightlines)
## - Decontamination levers outside each wing door to seal & purge the Belt Hound
## - Giant Wing A (14x15m) & Wing B (14x15m) with belts facing North (-Z, same wall as chute), well-spaced
## - Corner Breaker Boxes with designed physical hinged levers
## - Rich architectural detailing (pilasters, ceiling trusses, ducts, bollards, crates, floor lanes)

var cfg: Dictionary = {}

# Core nodes
var player: PlayerController
var hud: GameHUD
var chute_monster: ChuteMonster
var belt_monster: BeltMonster
var jeremy: JeremyMonster
var pink_anomaly: PinkAnomaly
var world_env: WorldEnvironment

# Breach lockdown & auto-open Pink Box tracking (max 1 auto-open breach per shift!)
var _auto_breach_used: bool = false
var _armed_pink_box: BoxItem = null
var _armed_pink_timer: float = 0.0
var _armed_pink_rattle_cd: float = 0.0
var _finale_active: bool = false
var _finale_box: BoxItem = null
var _finale_decision: String = ""  # "", "sort", "burn"
var _heartbeat_cd: float = 0.0
var _fuse_warn_sfx_cd: float = 0.0
var jeremy_shadow: JeremyShadow
var _sightings_used: int = 0
var _sighting_next_at: float = 45.0
var _peek_active: bool = false
var _peek_phase: String = "watch"  # "watch", "hold", "blink_off", "fade"
var _peek_t: float = 0.0
var _peek_lamp: OmniLight3D = null
var _peek_lamp_orig_e: float = 1.0
var _peek_seen: bool = false
var _static_bugs: Array = []
var _bug_drops_left: int = 0
var _swatter_root: Node3D
var _swatter_equipped: bool = false
var _swatter_swing_t: float = 0.0
var _swatter_arc_light: OmniLight3D
var _swatter_arc_mesh: MeshInstance3D
var _in_locker_id: String = ""
var _locker_data: Dictionary = {}
var _hub_base_cols: Array[Color] = []
var _wing_a_base_cols: Array[Color] = []
var _wing_b_base_cols: Array[Color] = []
var _hub_fix_base_cols: Array[Color] = []
var _wing_a_fix_base_cols: Array[Color] = []
var _wing_b_fix_base_cols: Array[Color] = []
var _spike_mesh: MeshInstance3D

# Lighting groups & fixture meshes (so tubes visibly turn OFF during blackout!)
var hub_lights: Array[OmniLight3D] = []
var _hub_chute_spot: SpotLight3D
var _hub_rules_wash: OmniLight3D
var _hub_rack_light: OmniLight3D
var _hub_rack_bulb_mat: StandardMaterial3D
var wing_a_lights: Array[OmniLight3D] = []
var wing_b_lights: Array[OmniLight3D] = []
var hub_fixtures: Array[StandardMaterial3D] = []
var wing_a_fixtures: Array[StandardMaterial3D] = []
var wing_b_fixtures: Array[StandardMaterial3D] = []
var _incin_fire_light: OmniLight3D
var _intercom_led_mat: StandardMaterial3D
var _rules_board_mat: StandardMaterial3D
var _belt_cb_labels: Array[Label3D] = []
var _vending_speed_boost: float = 0.0
var _vending_tint_timer: float = 0.0
var _candy_root: Node3D
var _plushie_root: Node3D
var _plush_squish_t: float = 0.0
var _string_light_omni: OmniLight3D
var _string_bulb_mats: Array[StandardMaterial3D] = []
var _vending_snack_meshes: Array[MeshInstance3D] = []
var _vending_light: OmniLight3D
# Shift-local transient vending purchases (ONLY committed on Exit Door victory!)
var _shift_vending_spent: int = 0
var _shift_new_candies: Array = []
# Timed belt jam repair state (must drop held box first!)
var _repairing_belt_id: String = ""
var _repair_progress: float = 0.0
var _repair_tick_timer: float = 0.0
# Ventilation crawlspace & Screwdriver state
var _vents: Dictionary = {}
var _vent_lights: Array[OmniLight3D] = []
var _vent_light_mats: Array[StandardMaterial3D] = []
var _vent_is_red: bool = false
var _unscrewing_vent: String = ""
var _unscrew_progress: float = 0.0
var _unscrew_tick_timer: float = 0.0
var _screwdriver_spawned: bool = false
var _shift_got_screwdriver: bool = false
var _report_spawned_this_night: bool = false
var _held_report: Dictionary = {}
var _held_report_mesh: MeshInstance3D
var _board_pins_root: Node3D
var _report_pin_hint_shown: bool = false
var _peek_target_wing: String = ""
var _peek_restore_lock: bool = false
var _shift_vent_a: bool = false
var _shift_vent_b: bool = false
var _last_vent_entry: String = ""
const UNSCREW_DURATION := 2.6
# Player sticky notes
var _player_notes_root: Node3D
var _pending_note_pos: Vector3 = Vector3.ZERO
var _pending_note_normal: Vector3 = Vector3.FORWARD
const REPAIR_DURATION := 2.6
var breaker_a_lamp: MeshInstance3D
var breaker_b_lamp: MeshInstance3D
var breaker_a_pivot: Node3D
var breaker_b_pivot: Node3D
var shutter_lever_pivot: Node3D
var exit_lamp: MeshInstance3D
var exit_light: OmniLight3D
var clock_south_label_3d: Label3D
var clock_south_glow: OmniLight3D
var _box_deck: Array[String] = []

# Automatic Wing Doors & Decontamination state
var doors: Dictionary = {}  # "A" / "B" -> {panel, open_pos, closed_pos, is_open, sealed, decon_timer, decon_lamp, decon_pivot, decon_light, gas_mesh}

# Chute & Buffer Rack state
var chute_slot_positions: Array[Vector3] = []
var chute_slots: Array = [null, null, null, null]
var chute_spawn_timer: float = 4.0
var chute_total_spawned: int = 0
var rush_queue: int = 0
var rush_timer: float = 0.0

var rack_slot_positions: Array[Vector3] = []
var rack_slots: Array = []

# Belts: belt_id -> {id, wing, center, drop_pos, end_z, dir, active, jammed, jam_lamp, belt_mat, base_color, moving_boxes}
var belts: Dictionary = {}

# Shift tracking
var elapsed_time: float = 0.0
var briefing_done: bool = false
var sorted_count: int = 0
var shift_pay: int = 0
var total_penalties: int = 0
var wrong_count: int = 0
var damaged_count: int = 0
var trash_count: int = 0
var dream_count: int = 0
var quota_announced: bool = false
var exit_unlocked_announced: bool = false
var wing_a_power: bool = true
var wing_b_power: bool = true
var breaker_a_flipped: bool = true
var breaker_b_flipped: bool = true
var is_blackout: bool = false
var is_paused: bool = false
var _shift_closing: bool = false

# Event scheduling
var events_done: Array = []
var _scheduled_events: Array[Dictionary] = []
var _belt_monster_timer: float = 38.0
var _phantom_timer: float = 34.0
var _shutter_anim_t: float = 0.0

# Active boxes list
var active_boxes: Array[BoxItem] = []

# Materials cache
var _mat_floor: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_chute_steel: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_dark_metal: StandardMaterial3D
var _mat_hazard: StandardMaterial3D
var _mat_ceil: StandardMaterial3D
var _mat_concrete_trim: StandardMaterial3D
var _mat_rust_pipe: StandardMaterial3D
var _mat_crate: StandardMaterial3D


func _ready() -> void:
	match GameState.game_mode:
		"relax":
			cfg = NightConfigs.get_relax_config()
		"rush":
			cfg = NightConfigs.get_rush_config()
		_:
			cfg = NightConfigs.get_night(GameState.current_night)
	_create_materials()
	_setup_environment()
	_build_geometry()
	_build_wing_doors_and_decon()
	_build_chute_and_rack()
	_build_wings_and_belts()
	_build_vent_system()
	_build_exit_and_trash()
	_build_break_shelf()
	_build_rules_board()
	_build_hub_speaker()
	_build_architectural_details()
	_build_monsters()
	_spawn_player_and_hud()
	_setup_events()

	if not GameState.settings_changed.is_connected(_apply_colorblind_mode):
		GameState.settings_changed.connect(_apply_colorblind_mode)
	_apply_colorblind_mode()

	# Snapshot original light colors so Containment Lockdown turns ALL ceiling lights stark RED and restores cleanly!
	for l in hub_lights: _hub_base_cols.append(l.light_color)
	for l in wing_a_lights: _wing_a_base_cols.append(l.light_color)
	for l in wing_b_lights: _wing_b_base_cols.append(l.light_color)
	for fm in hub_fixtures: _hub_fix_base_cols.append(fm.emission)
	for fm in wing_a_fixtures: _wing_a_fix_base_cols.append(fm.emission)
	for fm in wing_b_fixtures: _wing_b_fix_base_cols.append(fm.emission)

	AudioManager.play_music_buffered(AudioManager.INGAME_MUSIC, 1.0, 0.50, 0.85)
	AudioManager.play_ambience_buffered("res://assets/sfx/basement_ambience.wav", -13.0, 0.55, 1.0)

	if GameState.returning_from_dream:
		_restore_from_dream()
	else:
		player.controls_locked = true
		player.release_mouse()
		hud.start_briefing(cfg.get("boss_lines", []), str(cfg.get("boss_speaker", "MANAGER")))


func _create_materials() -> void:
	_mat_floor = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles012_color.png"):
		_mat_floor.albedo_texture = load("res://assets/textures/tiles012_color.png")
		_mat_floor.albedo_color = Color(0.76, 0.78, 0.80)
		if ResourceLoader.exists("res://assets/textures/tiles012_normal.png"):
			_mat_floor.normal_enabled = true
			_mat_floor.normal_texture = load("res://assets/textures/tiles012_normal.png")
			_mat_floor.normal_scale = 1.0
		if ResourceLoader.exists("res://assets/textures/tiles012_rough.png"):
			_mat_floor.roughness_texture = load("res://assets/textures/tiles012_rough.png")
			_mat_floor.roughness = 1.0
		if ResourceLoader.exists("res://assets/textures/tiles012_ao.png"):
			_mat_floor.ao_enabled = true
			_mat_floor.ao_texture = load("res://assets/textures/tiles012_ao.png")
		_mat_floor.uv1_triplanar = true
		_mat_floor.uv1_world_triplanar = true
		_mat_floor.uv1_scale = Vector3(0.28, 0.28, 0.28)
	else:
		_mat_floor.albedo_color = Color(0.32, 0.33, 0.34)
		_mat_floor.roughness = 0.96
	_mat_floor.metallic = 0.0

	_mat_wall = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/concrete041c_color.png"):
		_mat_wall.albedo_texture = load("res://assets/textures/concrete041c_color.png")
		_mat_wall.albedo_color = Color(0.86, 0.86, 0.84)
		if ResourceLoader.exists("res://assets/textures/concrete041c_normal.png"):
			_mat_wall.normal_enabled = true
			_mat_wall.normal_texture = load("res://assets/textures/concrete041c_normal.png")
			_mat_wall.normal_scale = 1.0
		if ResourceLoader.exists("res://assets/textures/concrete041c_rough.png"):
			_mat_wall.roughness_texture = load("res://assets/textures/concrete041c_rough.png")
			_mat_wall.roughness = 1.0
		if ResourceLoader.exists("res://assets/textures/concrete041c_ao.png"):
			_mat_wall.ao_enabled = true
			_mat_wall.ao_texture = load("res://assets/textures/concrete041c_ao.png")
		_mat_wall.uv1_triplanar = true
		_mat_wall.uv1_world_triplanar = true
		_mat_wall.uv1_scale = Vector3(0.32, 0.32, 0.32)
	else:
		_mat_wall.albedo_color = Color(0.38, 0.39, 0.38)
		_mat_wall.roughness = 0.95
	_mat_wall.metallic = 0.0

	_mat_chute_steel = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/chute_metal.png"):
		_mat_chute_steel.albedo_texture = load("res://assets/textures/chute_metal.png")
		_mat_chute_steel.uv1_scale = Vector3(2.0, 2.0, 1.0)
	else:
		_mat_chute_steel.albedo_color = Color(0.22, 0.24, 0.26)
	_mat_chute_steel.metallic = 0.55
	_mat_chute_steel.roughness = 0.58

	# Metal026 PBR for metal bars, rails, posts, trusses & structural frames
	_mat_metal = _make_pbr_metal("metal026", Color(0.76, 0.78, 0.80), Vector3(0.55, 0.55, 0.55), Color(0.34, 0.36, 0.38))
	_mat_dark_metal = _make_pbr_metal("metal026", Color(0.36, 0.38, 0.40), Vector3(0.55, 0.55, 0.55), Color(0.16, 0.17, 0.19))

	_mat_hazard = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/hazard_stripe.png"):
		_mat_hazard.albedo_texture = load("res://assets/textures/hazard_stripe.png")
		_mat_hazard.uv1_scale = Vector3(3.0, 1.0, 1.0)
	else:
		_mat_hazard.albedo_color = Color(0.85, 0.68, 0.14)
	_mat_hazard.roughness = 0.75

	_mat_ceil = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/tiles140_color.png"):
		_mat_ceil.albedo_texture = load("res://assets/textures/tiles140_color.png")
		_mat_ceil.albedo_color = Color(0.58, 0.58, 0.56)
		if ResourceLoader.exists("res://assets/textures/tiles140_normal.png"):
			_mat_ceil.normal_enabled = true
			_mat_ceil.normal_texture = load("res://assets/textures/tiles140_normal.png")
		if ResourceLoader.exists("res://assets/textures/tiles140_rough.png"):
			_mat_ceil.roughness_texture = load("res://assets/textures/tiles140_rough.png")
			_mat_ceil.roughness = 1.0
		if ResourceLoader.exists("res://assets/textures/tiles140_ao.png"):
			_mat_ceil.ao_enabled = true
			_mat_ceil.ao_texture = load("res://assets/textures/tiles140_ao.png")
		_mat_ceil.uv1_triplanar = true
		_mat_ceil.uv1_world_triplanar = true
		_mat_ceil.uv1_scale = Vector3(0.36, 0.36, 0.36)
	elif ResourceLoader.exists("res://assets/textures/ceiling_concrete.png"):
		_mat_ceil.albedo_texture = load("res://assets/textures/ceiling_concrete.png")
		_mat_ceil.uv1_scale = Vector3(7.0, 5.0, 1.0)
		_mat_ceil.roughness = 0.96
	else:
		_mat_ceil.albedo_color = Color(0.24, 0.24, 0.22)
		_mat_ceil.roughness = 0.96

	_mat_concrete_trim = StandardMaterial3D.new()
	_mat_concrete_trim.albedo_color = Color(0.24, 0.25, 0.26)
	_mat_concrete_trim.roughness = 0.94

	# Metal041C PBR for all pipes & conduits!
	_mat_rust_pipe = _make_pbr_metal("metal041c", Color(0.86, 0.82, 0.78), Vector3(0.65, 0.65, 0.65), Color(0.32, 0.24, 0.20))

	_mat_crate = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/crate_cardboard.png"):
		_mat_crate.albedo_texture = load("res://assets/textures/crate_cardboard.png")
	else:
		_mat_crate.albedo_color = Color(0.46, 0.36, 0.25)
	_mat_crate.roughness = 0.90


func _make_pbr_metal(prefix: String, tint: Color, uv_scale: Vector3, fallback: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var col_p := "res://assets/textures/%s_color.png" % prefix
	if ResourceLoader.exists(col_p):
		m.albedo_texture = load(col_p)
		m.albedo_color = tint
		var n_p := "res://assets/textures/%s_normal.png" % prefix
		if ResourceLoader.exists(n_p):
			m.normal_enabled = true
			m.normal_texture = load(n_p)
		var r_p := "res://assets/textures/%s_rough.png" % prefix
		if ResourceLoader.exists(r_p):
			m.roughness_texture = load(r_p)
			m.roughness = 1.0
		var m_p := "res://assets/textures/%s_metal.png" % prefix
		if ResourceLoader.exists(m_p):
			m.metallic_texture = load(m_p)
			m.metallic = 1.0
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = uv_scale
	else:
		m.albedo_color = fallback
		m.metallic = 0.65
		m.roughness = 0.45
	return m


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	# Cinematic damp, rusty underground basement atmosphere (no floating particles!)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.014, 0.013)
	if ResourceLoader.exists("res://assets/textures/foil_env.png"):
		var sky := Sky.new()
		var pmat := PanoramaSkyMaterial.new()
		pmat.panorama = load("res://assets/textures/foil_env.png")
		pmat.energy_multiplier = 1.35
		sky.sky_material = pmat
		env.sky = sky
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.125, 0.114, 0.102)
	env.ambient_light_energy = 0.24
	env.fog_enabled = true
	env.fog_light_color = Color(0.021, 0.019, 0.016)
	env.fog_density = 0.042
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.88
	env.ssao_enabled = false  # Disabled for smooth FPS across laptops & friend playtests
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.35
	world_env.environment = env
	add_child(world_env)


func _make_box_solid(pos: Vector3, size: Vector3, mat: Material, group_name: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	if group_name != "":
		body.add_to_group(group_name)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	return body


func _make_cyl_solid(pos: Vector3, radius: float, height: float, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	return body


func _add_ceiling_lamp(pos: Vector3, target_list: Array[OmniLight3D], fixture_list: Array[StandardMaterial3D], color: Color = Color(0.88, 0.94, 0.88), energy: float = 2.8, range_m: float = 14.0) -> OmniLight3D:
	# Flush industrial reflector housing mounted cleanly directly onto the ceiling/truss!
	var hood := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.80, 0.08, 0.36)
	hood.mesh = hm
	hood.position = pos + Vector3(0, -0.06, 0)
	hood.material_override = _mat_dark_metal
	add_child(hood)

	var fixture := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.62, 0.06, 0.22)
	fixture.mesh = fm
	fixture.position = pos + Vector3(0, -0.11, 0)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.95, 0.98, 0.95)
	lmat.emission_enabled = true
	lmat.emission = color
	lmat.emission_energy_multiplier = 2.4
	fixture.material_override = lmat
	add_child(fixture)
	fixture_list.append(lmat)

	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.52, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	light.shadow_enabled = false
	add_child(light)
	target_list.append(light)
	return light


func _make_sign_label(pos: Vector3, rot_y: float, txt: String, col: Color, size: int = 44) -> Label3D:
	var l := Label3D.new()
	l.position = pos
	l.rotation.y = rot_y
	l.text = txt
	l.font_size = size
	l.modulate = col
	l.outline_size = 8
	l.pixel_size = 0.0065
	add_child(l)
	return l


## Builds a chunky machined industrial lever cabinet with rectangular guard,
## recessed LED indicator strip, and angled T-handle lever (no weird spheres/cylinders!).
func _build_lever_station(pos: Vector3, rot_y: float, accent_col: Color, lamp_col: Color) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)

	# Heavy steel back cabinet
	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.46, 0.74, 0.16)
	cab.mesh = cm
	cab.material_override = _mat_dark_metal
	root.add_child(cab)

	# Solid collider for cabinet
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.46, 0.74, 0.18)
	col.shape = cs
	sb.add_child(col)
	root.add_child(sb)

	# Textured worn steel face plate (rivets, scratches, hazard ticks!)
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.36, 0.58, 0.04)
	plate.mesh = pm
	plate.position = Vector3(0, -0.02, 0.09)
	var pmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/lever_plate.png"):
		pmat.albedo_texture = load("res://assets/textures/lever_plate.png")
		pmat.albedo_color = accent_col.lightened(0.18)
	else:
		pmat.albedo_color = accent_col
	pmat.roughness = 0.68
	pmat.metallic = 0.32
	plate.material_override = pmat
	root.add_child(plate)

	# Recessed slot track
	var slot := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.08, 0.34, 0.05)
	slot.mesh = sm
	slot.position = Vector3(0, -0.06, 0.095)
	slot.material_override = _mat_dark_metal
	root.add_child(slot)

	# Flush rectangular LED indicator bar (no floating round ball!)
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.24, 0.055, 0.04)
	lamp.mesh = lm
	lamp.position = Vector3(0, 0.22, 0.105)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = lamp_col
	lmat.emission_enabled = true
	lmat.emission = lamp_col
	lmat.emission_energy_multiplier = 2.0
	lamp.material_override = lmat
	root.add_child(lamp)

	# Hinged flat steel lever arm + chunky rectangular grip bar
	var pivot := Node3D.new()
	pivot.position = Vector3(0, -0.06, 0.11)
	pivot.rotation.x = -0.60
	root.add_child(pivot)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.036, 0.042, 0.28)
	arm.mesh = am
	arm.position = Vector3(0, 0.0, 0.14)
	arm.material_override = _mat_metal
	pivot.add_child(arm)

	var grip := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.18, 0.065, 0.065)
	grip.mesh = gm
	grip.position = Vector3(0, 0.0, 0.28)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = accent_col.darkened(0.20)
	gmat.roughness = 0.72
	grip.material_override = gmat
	pivot.add_child(grip)

	return {"root": root, "pivot": pivot, "lamp": lamp}


## Builds a glowing red LED hallway digital clock housing mounted flush on a wall.
func _build_red_hallway_clock(pos: Vector3, rot_y: float, scale_factor: float = 1.0) -> Label3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	root.scale = Vector3.ONE * scale_factor
	add_child(root)

	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.35, 0.74, 0.22)
	box.mesh = bm
	box.material_override = _mat_dark_metal
	root.add_child(box)

	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.16, 0.56, 0.04)
	screen.mesh = sm
	screen.position = Vector3(0, 0, 0.10)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.05, 0.01, 0.01)
	smat.roughness = 0.25
	screen.material_override = smat
	root.add_child(screen)

	var lbl := Label3D.new()
	lbl.position = Vector3(0, 0, 0.13)
	lbl.text = "22:00"
	lbl.font = UIStyle.mono_font()
	lbl.font_size = 96
	lbl.modulate = Color(1.0, 0.14, 0.12)
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0.35, 0.0, 0.0)
	lbl.pixel_size = 0.0056
	root.add_child(lbl)

	var glow := OmniLight3D.new()
	glow.position = Vector3(0, -0.05, 0.48)
	glow.light_color = Color(1.0, 0.14, 0.10)
	glow.light_energy = 0.75 * scale_factor
	glow.omni_range = 4.5 * scale_factor
	root.add_child(glow)
	clock_south_glow = glow
	return lbl


func _build_geometry() -> void:
	# Hub floor & ceiling (x: -6..6, z: -6..6, ceiling y=4.6)
	_make_box_solid(Vector3(0, -0.25, 0), Vector3(12.6, 0.5, 12.6), _mat_floor, "floor")
	_make_box_solid(Vector3(0, 4.85, 0), Vector3(12.6, 0.5, 12.6), _mat_ceil, "walls")

	# Wing A floor & ceiling (x: -20..-6, z: -7.5..7.5)
	_make_box_solid(Vector3(-13.0, -0.25, 0), Vector3(14.6, 0.5, 15.6), _mat_floor, "floor")
	_make_box_solid(Vector3(-13.0, 4.85, 0), Vector3(14.6, 0.5, 15.6), _mat_ceil, "walls")

	# Wing B floor & ceiling (x: 6..20, z: -7.5..7.5)
	_make_box_solid(Vector3(13.0, -0.25, 0), Vector3(14.6, 0.5, 15.6), _mat_floor, "floor")
	_make_box_solid(Vector3(13.0, 4.85, 0), Vector3(14.6, 0.5, 15.6), _mat_ceil, "walls")

	# Hub outer North & South walls
	_make_box_solid(Vector3(0, 2.3, -6.25), Vector3(12.8, 4.8, 0.5), _mat_wall, "walls")
	_make_box_solid(Vector3(0, 2.3, 6.25), Vector3(12.8, 4.8, 0.5), _mat_wall, "walls")

	# Wing A outer walls (with vent duct opening carved at z = +4.55..+5.85, y = 0..1.24!)
	_make_box_solid(Vector3(-13.0, 2.3, -7.75), Vector3(14.8, 4.8, 0.5), _mat_wall, "walls")
	_make_box_solid(Vector3(-13.0, 2.3, 7.75), Vector3(14.8, 4.8, 0.5), _mat_wall, "walls")
	_make_box_solid(Vector3(-20.25, 2.3, -1.725), Vector3(0.5, 4.8, 12.55), _mat_wall, "walls")
	_make_box_solid(Vector3(-20.25, 2.3, 6.925), Vector3(0.5, 4.8, 2.15), _mat_wall, "walls")
	_make_box_solid(Vector3(-20.25, 2.97, 5.20), Vector3(0.5, 3.46, 1.30), _mat_wall, "walls")

	# Wing B outer walls (with vent duct opening carved at z = +4.55..+5.85, y = 0..1.24!)
	_make_box_solid(Vector3(13.0, 2.3, -7.75), Vector3(14.8, 4.8, 0.5), _mat_wall, "walls")
	_make_box_solid(Vector3(13.0, 2.3, 7.75), Vector3(14.8, 4.8, 0.5), _mat_wall, "walls")
	_make_box_solid(Vector3(20.25, 2.3, -1.725), Vector3(0.5, 4.8, 12.55), _mat_wall, "walls")
	_make_box_solid(Vector3(20.25, 2.3, 6.925), Vector3(0.5, 4.8, 2.15), _mat_wall, "walls")
	_make_box_solid(Vector3(20.25, 2.97, 5.20), Vector3(0.5, 3.46, 1.30), _mat_wall, "walls")

	# Partition wall Hub <-> Wing A (x = -6.0) with centered doorway (z: -1.8..1.8, h: 3.1)
	_make_box_solid(Vector3(-6.0, 2.3, -4.8), Vector3(0.45, 4.8, 6.0), _mat_wall, "walls")
	_make_box_solid(Vector3(-6.0, 2.3, 4.8), Vector3(0.45, 4.8, 6.0), _mat_wall, "walls")
	_make_box_solid(Vector3(-6.0, 3.85, 0), Vector3(0.45, 1.5, 3.6), _mat_wall, "walls")

	# Partition wall Hub <-> Wing B (x = +6.0) with centered doorway
	_make_box_solid(Vector3(6.0, 2.3, -4.8), Vector3(0.45, 4.8, 6.0), _mat_wall, "walls")
	_make_box_solid(Vector3(6.0, 2.3, 4.8), Vector3(0.45, 4.8, 6.0), _mat_wall, "walls")
	_make_box_solid(Vector3(6.0, 3.85, 0), Vector3(0.45, 1.5, 3.6), _mat_wall, "walls")

	# Heavy doorway bulkhead frames
	for wx in [-6.0, 6.0]:
		_make_box_solid(Vector3(wx, 1.55, -1.88), Vector3(0.68, 3.15, 0.24), _mat_dark_metal, "walls")
		_make_box_solid(Vector3(wx, 1.55, 1.88), Vector3(0.68, 3.15, 0.24), _mat_dark_metal, "walls")
		_make_box_solid(Vector3(wx, 3.18, 0), Vector3(0.68, 0.26, 4.0), _mat_dark_metal, "walls")

	# Glowing backlit black door plates with crisp white 'Wing-A' / 'Wing-B' text!
	_build_wing_door_plate(Vector3(-5.60, 3.24, 0), PI * 0.5, "res://assets/textures/door_plate_a.png")
	_build_wing_door_plate(Vector3(5.60, 3.24, 0), -PI * 0.5, "res://assets/textures/door_plate_b.png")

	# Ceiling lamps — centered symmetrically cleanly BETWEEN ceiling trusses (zero beam clipping!)
	# Distinct color mood per zone: sickly aged olive-white Hub, cold clinical Wing A, older rusty-amber Wing B!
	# (OmniLight shadows disabled — each OmniLight shadow costs 6 full cubemap passes per frame!)
	_add_ceiling_lamp(Vector3(0, 4.30, -2.2), hub_lights, hub_fixtures, Color(0.86, 0.90, 0.78), 2.35, 14.5)
	_add_ceiling_lamp(Vector3(0, 4.30, 2.2), hub_lights, hub_fixtures, Color(0.88, 0.84, 0.72), 2.00, 13.5)

	# Focused warm tungsten work-spot illuminating the Chute intake slots & box cracks
	_hub_chute_spot = SpotLight3D.new()
	_hub_chute_spot.position = Vector3(0.0, 4.32, -3.35)
	_hub_chute_spot.look_at_from_position(_hub_chute_spot.position, Vector3(0.0, 0.95, -4.95), Vector3.UP)
	_hub_chute_spot.light_color = Color(1.0, 0.87, 0.66)
	_hub_chute_spot.light_energy = 3.2
	_hub_chute_spot.spot_range = 8.5
	_hub_chute_spot.spot_angle = 44.0
	_hub_chute_spot.shadow_enabled = true
	add_child(_hub_chute_spot)

	# Subtle wall-wash over the RULES board so it stays legible against the darker basement walls
	_hub_rules_wash = OmniLight3D.new()
	_hub_rules_wash.position = Vector3(-3.95, 3.10, -5.18)
	_hub_rules_wash.light_color = Color(0.95, 0.90, 0.78)
	_hub_rules_wash.light_energy = 0.85
	_hub_rules_wash.omni_range = 3.8
	_hub_rules_wash.shadow_enabled = false
	add_child(_hub_rules_wash)

	# (ReflectionProbe removed — static foil_env.png panorama sky handles metallic
	# reflections without D3D12 cubemap bake stalls or DXGI_ERROR_DEVICE_REMOVED crashes.)

	# Wing A trusses at x = -9.5, -13.5, -17.5 -> bay midpoints are -11.5 and -15.5!
	_add_ceiling_lamp(Vector3(-11.5, 4.58, 0.0), wing_a_lights, wing_a_fixtures, Color(0.76, 0.91, 0.79), 2.15, 15.0)
	_add_ceiling_lamp(Vector3(-15.5, 4.58, 0.0), wing_a_lights, wing_a_fixtures, Color(0.74, 0.90, 0.80), 2.00, 14.5)

	# Wing B trusses at x = 10.0, 14.8, 18.4 -> bay midpoints are 12.4 and 16.6!
	_add_ceiling_lamp(Vector3(12.4, 4.58, 0.0), wing_b_lights, wing_b_fixtures, Color(0.93, 0.74, 0.68), 2.00, 15.0)
	_add_ceiling_lamp(Vector3(16.6, 4.58, 0.0), wing_b_lights, wing_b_fixtures, Color(0.90, 0.69, 0.74), 1.85, 14.5)


func _build_wing_doors_and_decon() -> void:
	for wing in ["A", "B"]:
		var x_pos := -6.0 if wing == "A" else 6.0
		var wing_open := true if wing == "A" else bool(cfg.get("wing_b_open", true))

		# Opaque heavy steel sliding door blocking sightlines completely!
		var door_body := _make_box_solid(Vector3(x_pos, 1.54, 0), Vector3(0.24, 3.08, 3.56), _mat_dark_metal, "walls")
		# Ribbed crossbars + hazard stripe on both faces
		var haz := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.27, 0.24, 3.52)
		haz.mesh = hm
		haz.position = Vector3(0, -1.15, 0)
		haz.material_override = _mat_hazard
		door_body.add_child(haz)
		for ry in [-0.4, 0.4, 1.0]:
			var rib := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(0.27, 0.08, 3.45)
			rib.mesh = rm
			rib.position = Vector3(0, ry, 0)
			rib.material_override = _mat_metal
			door_body.add_child(rib)

		if not wing_open:
			_make_sign_label(Vector3(x_pos + 0.22, 1.75, 0), -PI * 0.5, "WING B\nSEALED TONIGHT", Color(0.95, 0.30, 0.26), 42)

		# Decontamination Lever Station outside each doorway (inside Hub!)
		var lx := -5.70 if wing == "A" else 5.70
		var lrot := PI * 0.5 if wing == "A" else -PI * 0.5
		var lparts := _build_lever_station(Vector3(lx, 1.38, 2.75), lrot, Color(0.86, 0.56, 0.14), Color(0.2, 0.92, 0.3))

		var d_inter := Interactable.new()
		d_inter.setup("decon", Vector3(0.65, 1.1, 0.85), wing)
		d_inter.position = Vector3(lx + (0.18 if wing == "A" else -0.18), 1.38, 2.75)
		var w_copy: String = str(wing)
		d_inter.custom_prompt_fn = func(_h):
			if not wing_open or is_blackout:
				return "Inactive"
			if float(doors[w_copy]["decon_timer"]) > 0.0:
				return "Purging Wing %s... (%.1fs)" % [w_copy, float(doors[w_copy]["decon_timer"])]
			if float(doors[w_copy].get("lockdown_timer", 0.0)) > 0.0:
				var lt_left := ceilf(float(doors[w_copy]["lockdown_timer"]))
				if bool(doors[w_copy].get("lockdown_gap", false)):
					return "Door Jammed: Crouch (%.0fs)" % lt_left
				return "Door Sealed (%.0fs)" % lt_left
			return "[E] Pull Decontamination Lever (Wing %s)" % w_copy
		d_inter.used.connect(func(_i, _h): _trigger_decontamination(w_copy))
		add_child(d_inter)

		# Inside-wing decontamination strobe light + translucent purge fog sheet
		var wx := -13.0 if wing == "A" else 13.0
		var decon_light := OmniLight3D.new()
		decon_light.position = Vector3(wx, 3.6, 0)
		decon_light.light_color = Color(0.98, 0.42, 0.12)
		decon_light.light_energy = 0.0
		decon_light.omni_range = 18.0
		add_child(decon_light)

		var gas := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(13.2, 4.0, 14.2)
		gas.mesh = gm
		gas.position = Vector3(wx, 2.0, 0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.85, 0.92, 0.75, 0.24)
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		gas.material_override = gmat
		gas.visible = false
		add_child(gas)

		doors[wing] = {
			"panel": door_body,
			"closed_pos": Vector3(x_pos, 1.54, 0),
			"open_pos": Vector3(x_pos, 4.55, 0),  # Slides smoothly UP into ceiling pocket
			"is_open": false,
			"sealed": not wing_open,
			"decon_timer": 0.0,
			"lockdown_timer": 0.0,
			"lockdown_gap": false,
			"decon_lamp": lparts["lamp"],
			"decon_pivot": lparts["pivot"],
			"decon_light": decon_light,
			"gas_mesh": gas,
		}


func _build_chute_and_rack() -> void:
	# Massive vertical riveted-steel chute shaft rising solidly to the ceiling!
	_make_box_solid(Vector3(0, 3.1, -5.65), Vector3(3.6, 3.3, 0.9), _mat_chute_steel, "walls")
	# Subtle S.O.R.T. corporate emblem plaque bolted above the chute hood!
	if ResourceLoader.exists("res://assets/textures/sort_logo.png"):
		var s_logo := MeshInstance3D.new()
		var slq := QuadMesh.new()
		slq.size = Vector2(1.05, 1.05)
		s_logo.mesh = slq
		s_logo.position = Vector3(0.0, 3.92, -5.18)
		var sl_mat := StandardMaterial3D.new()
		sl_mat.albedo_texture = load("res://assets/textures/sort_logo.png")
		sl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sl_mat.roughness = 0.72
		s_logo.material_override = sl_mat
		add_child(s_logo)
	# Side steel cheeks framing the chute drop mouth
	_make_box_solid(Vector3(-1.62, 1.5, -5.45), Vector3(0.36, 1.9, 0.95), _mat_chute_steel, "walls")
	_make_box_solid(Vector3(1.62, 1.5, -5.45), Vector3(0.36, 1.9, 0.95), _mat_chute_steel, "walls")
	# Sloped front hood lip (solidly connects to beacon bracket at y = 2.98!)
	_make_box_solid(Vector3(0, 2.66, -5.32), Vector3(3.6, 0.68, 0.95), _mat_chute_steel, "walls")

	# Dark void inside chute mouth
	var mouth := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(2.9, 1.48, 0.25)
	mouth.mesh = mm
	mouth.position = Vector3(0, 1.58, -5.32)
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.01, 0.01, 0.015)
	mmat.roughness = 1.0
	mouth.material_override = mmat
	add_child(mouth)

	# Drop apron tray with 4 recessed slots
	_make_box_solid(Vector3(0, 0.42, -4.78), Vector3(3.45, 0.84, 1.25), _mat_metal, "floor")
	_make_box_solid(Vector3(0, 0.845, -4.18), Vector3(3.45, 0.04, 0.14), _mat_hazard, "walls")

	chute_slot_positions.clear()
	for i in range(4):
		var sx := -1.16 + float(i) * 0.77
		var sp := Vector3(sx, 1.12, -4.76)
		chute_slot_positions.append(sp)
		var pad := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.66, 0.02, 0.66)
		pad.mesh = pm
		pad.position = Vector3(sx, 0.855, -4.76)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.18, 0.20, 0.22)
		pad.material_override = pmat
		add_child(pad)

	# (Only one red hallway clock is kept — mounted above the South Exit Door.)

	# Designed Emergency Shutter Lever right next to the chute
	var sh := _build_lever_station(Vector3(2.26, 1.38, -5.88), 0.0, Color(0.84, 0.18, 0.16), Color(0.95, 0.65, 0.20))
	shutter_lever_pivot = sh["pivot"]

	var lever_inter := Interactable.new()
	lever_inter.setup("shutter_lever", Vector3(0.65, 1.05, 0.65))
	lever_inter.position = Vector3(2.26, 1.38, -5.58)
	lever_inter.custom_prompt_fn = func(_h):
		return "[E] Pull Chute Shutter"
	lever_inter.used.connect(func(_i, _h):
		_shutter_anim_t = 0.7
		var was_active := chute_monster.stage > 0 or chute_monster.pressure > 0.1
		chute_monster.slam_shutter_reset()
		if was_active:
			GameState.unlock_achievement("not_today")
		hud.show_toast("Chute shutter slammed!", 2.0, Color(0.95, 0.68, 0.35))
		player.add_shake(0.06)
	)
	add_child(lever_inter)

	# Buffer Rack (East side of North wall)
	var total_rack := GameState.get_rack_slot_count()
	rack_slots.resize(total_rack)
	rack_slot_positions.clear()
	for i in range(total_rack):
		rack_slots[i] = null

	# Open-frame industrial steel pallet Buffer Rack (waist/chest eye-level!)
	# Sealed back steel panel flush to North wall so zero boxes can ever fall behind.
	var mat_rack_orange := _make_pbr_metal("metal055b", Color(1.0, 0.54, 0.20), Vector3(0.85, 0.85, 0.85), Color(0.84, 0.38, 0.12))

	# Back wall seal sheet (thin panel flush at z = -5.92) + lower eye-level canopy cap
	_make_box_solid(Vector3(4.15, 1.07, -5.92), Vector3(2.08, 2.14, 0.14), _mat_chute_steel, "walls")
	_make_box_solid(Vector3(4.15, 2.12, -5.36), Vector3(2.12, 0.08, 1.14), _mat_dark_metal, "walls")

	# Clean industrial stenciled plate on the front canopy edge (eye-level sightline)
	var rack_plate := MeshInstance3D.new()
	var rpm := BoxMesh.new()
	rpm.size = Vector3(0.72, 0.20, 0.04)
	rack_plate.mesh = rpm
	rack_plate.position = Vector3(4.15, 2.12, -4.77)
	rack_plate.material_override = _mat_dark_metal
	add_child(rack_plate)

	var rack_lbl := Label3D.new()
	rack_lbl.text = "RACK"
	rack_lbl.position = Vector3(4.15, 2.12, -4.74)
	rack_lbl.font = UIStyle.slim_font()
	rack_lbl.font_size = 56
	rack_lbl.pixel_size = 0.0024
	rack_lbl.modulate = Color(0.812, 0.773, 0.678)
	rack_lbl.outline_size = 4
	rack_lbl.outline_modulate = Color(0.05, 0.05, 0.05, 0.85)
	add_child(rack_lbl)

	# Dedicated warm hooded work-lamp illuminating the empty bays (turns OFF during blackout!)
	var lamp_shade := MeshInstance3D.new()
	var lsm := CylinderMesh.new()
	lsm.top_radius = 0.07
	lsm.bottom_radius = 0.20
	lsm.height = 0.12
	lamp_shade.mesh = lsm
	lamp_shade.position = Vector3(4.15, 2.04, -5.06)
	lamp_shade.material_override = _mat_dark_metal
	add_child(lamp_shade)

	var lamp_bulb := MeshInstance3D.new()
	var lbm := SphereMesh.new()
	lbm.radius = 0.055
	lbm.height = 0.11
	lamp_bulb.mesh = lbm
	lamp_bulb.position = Vector3(4.15, 1.98, -5.06)
	_hub_rack_bulb_mat = StandardMaterial3D.new()
	_hub_rack_bulb_mat.albedo_color = Color(1.0, 0.88, 0.62)
	_hub_rack_bulb_mat.emission_enabled = true
	_hub_rack_bulb_mat.emission = Color(1.0, 0.78, 0.42)
	_hub_rack_bulb_mat.emission_energy_multiplier = 0.82
	lamp_bulb.material_override = _hub_rack_bulb_mat
	add_child(lamp_bulb)

	_hub_rack_light = OmniLight3D.new()
	_hub_rack_light.position = Vector3(4.15, 1.92, -4.72)
	_hub_rack_light.light_color = Color(1.0, 0.84, 0.56)
	_hub_rack_light.light_energy = 0.56
	_hub_rack_light.omni_range = 3.0
	_hub_rack_light.shadow_enabled = false
	add_child(_hub_rack_light)

	# 4 corner upright angle-iron posts + side crossbars
	for px in [3.16, 5.14]:
		_make_box_solid(Vector3(px, 1.06, -4.86), Vector3(0.09, 2.12, 0.09), mat_rack_orange, "walls")
		_make_box_solid(Vector3(px, 1.06, -5.84), Vector3(0.09, 2.12, 0.09), _mat_dark_metal, "walls")
		# Side horizontal rail braces keeping boxes inside
		for by in [0.34, 0.82, 1.24, 1.62, 1.94]:
			_make_box_solid(Vector3(px, by, -5.35), Vector3(0.06, 0.06, 0.96), _mat_metal, "walls")

	# Two open shelf decks lowered to waist/chest height with painted safety-orange front crossbeams
	for sy in [0.66, 1.36]:
		_make_box_solid(Vector3(4.15, sy, -5.35), Vector3(1.94, 0.06, 0.92), _mat_chute_steel, "floor")
		_make_box_solid(Vector3(4.15, sy, -4.87), Vector3(1.98, 0.11, 0.08), mat_rack_orange, "walls")
	# Center upright divider bar between left/right slots
	_make_box_solid(Vector3(4.15, 1.06, -5.35), Vector3(0.06, 2.12, 0.92), _mat_dark_metal, "walls")

	# Painted floor zone directly under the Buffer Rack (chute-to-rack connecting line removed!)
	_add_floor_lane(Vector3(4.15, 0.012, -4.52), Vector3(2.22, 0.01, 0.16), Color(0.56, 0.52, 0.44))

	for i in range(4):
		var col_idx := i % 2
		var row_idx := i / 2
		var rx := 3.68 + float(col_idx) * 0.94
		var ry := 0.70 + float(row_idx) * 0.70

		if i < total_rack:
			var rpos := Vector3(rx, ry + 0.28, -5.26)
			rack_slot_positions.append(rpos)
			# Lighter bay mat pad + subtle orange edge marker so open slots read clearly
			var pad := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.72, 0.016, 0.66)
			pad.mesh = pm
			pad.position = Vector3(rx, ry + 0.005, -5.26)
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.32, 0.36, 0.38)
			pmat.roughness = 0.78
			pad.material_override = pmat
			add_child(pad)

			var edge := MeshInstance3D.new()
			var em := BoxMesh.new()
			em.size = Vector3(0.68, 0.02, 0.05)
			edge.mesh = em
			edge.position = Vector3(rx, ry + 0.01, -4.92)
			var emat := StandardMaterial3D.new()
			emat.albedo_color = Color(0.92, 0.62, 0.18)
			emat.roughness = 0.55
			edge.material_override = emat
			add_child(edge)

			var r_inter := Interactable.new()
			r_inter.setup("rack_slot", Vector3(0.80, 0.66, 0.78), str(i))
			r_inter.position = rpos
			var slot_idx := i
			r_inter.custom_prompt_fn = func(hb: BoxItem):
				var occ = rack_slots[slot_idx]
				if occ == null and hb != null:
					return "[E] Store"
				elif occ != null and hb == null:
					return "[E / LMB] Take %s Box from Rack" % (occ as BoxItem).box_type.capitalize()
				return ""
			r_inter.used.connect(func(_i, hb): _interact_rack_slot(slot_idx, hb))
			add_child(r_inter)
		else:
			# Upper bays permanently occupied by dusty factory clutter + solid blocker collider!
			_build_upper_rack_junk(i, rx, ry - 0.01)


func _build_upper_rack_junk(bay_idx: int, rx: float, deck_y: float) -> void:
	# Invisible solid bay volume so dropped boxes bounce off & can never exploit the upper shelf
	var blocker := StaticBody3D.new()
	blocker.position = Vector3(rx, deck_y + 0.34, -5.32)
	blocker.collision_layer = 1
	blocker.add_to_group("walls")
	var bcol := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(0.88, 0.68, 0.90)
	bcol.shape = bsh
	blocker.add_child(bcol)
	add_child(blocker)

	var crate_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/crate_cardboard.png"):
		crate_mat.albedo_texture = load("res://assets/textures/crate_cardboard.png")
		crate_mat.albedo_color = Color(0.68, 0.64, 0.58)  # Dusty aged cardboard
	else:
		crate_mat.albedo_color = Color(0.38, 0.30, 0.22)
	crate_mat.roughness = 0.94

	var rust_mat := StandardMaterial3D.new()
	rust_mat.albedo_color = Color(0.42, 0.26, 0.20)
	rust_mat.roughness = 0.80
	rust_mat.metallic = 0.38

	var tin_mat := StandardMaterial3D.new()
	tin_mat.albedo_color = Color(0.30, 0.34, 0.36)
	tin_mat.roughness = 0.62
	tin_mat.metallic = 0.55

	var olive_mat := StandardMaterial3D.new()
	olive_mat.albedo_color = Color(0.24, 0.28, 0.22)
	olive_mat.roughness = 0.68
	olive_mat.metallic = 0.35

	var root := Node3D.new()
	root.position = Vector3(rx, deck_y, -5.32)
	add_child(root)

	if bay_idx == 2:
		# Upper Left Bay: crooked storage crate + stacked parts bin + rusted tin + cable spool
		var c1 := MeshInstance3D.new()
		var cm1 := BoxMesh.new()
		cm1.size = Vector3(0.48, 0.32, 0.44)
		c1.mesh = cm1
		c1.position = Vector3(-0.14, 0.16, -0.06)
		c1.rotation.y = 0.18
		c1.material_override = crate_mat
		root.add_child(c1)

		var c2 := MeshInstance3D.new()
		var cm2 := BoxMesh.new()
		cm2.size = Vector3(0.36, 0.20, 0.32)
		c2.mesh = cm2
		c2.position = Vector3(-0.10, 0.42, -0.08)
		c2.rotation.y = -0.34
		c2.material_override = olive_mat
		root.add_child(c2)

		var can := MeshInstance3D.new()
		var canm := CylinderMesh.new()
		canm.top_radius = 0.10; canm.bottom_radius = 0.10; canm.height = 0.26
		can.mesh = canm
		can.position = Vector3(0.24, 0.13, 0.08)
		can.material_override = rust_mat
		root.add_child(can)

		var spool := MeshInstance3D.new()
		var spm := CylinderMesh.new()
		spm.top_radius = 0.13; spm.bottom_radius = 0.13; spm.height = 0.10
		spool.mesh = spm
		spool.position = Vector3(0.22, 0.13, -0.22)
		spool.rotation = Vector3(PI * 0.5, 0.4, 0.0)
		spool.material_override = _mat_dark_metal
		root.add_child(spool)

		# Small tipped crate lid leaning forward
		var lid := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.34, 0.03, 0.28)
		lid.mesh = lm
		lid.position = Vector3(-0.08, 0.14, 0.24)
		lid.rotation = Vector3(1.12, 0.15, 0.0)
		lid.material_override = crate_mat
		root.add_child(lid)
	else:
		# Upper Right Bay: heavy metal toolbox + stacked paint cans + coiled hose + spare crate
		var tb := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.46, 0.24, 0.26)
		tb.mesh = tbm
		tb.position = Vector3(0.14, 0.12, -0.10)
		tb.rotation.y = -0.22
		tb.material_override = tin_mat
		root.add_child(tb)

		var handle := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.18, 0.03, 0.03)
		handle.mesh = hm
		handle.position = Vector3(0.14, 0.26, -0.10)
		handle.rotation.y = -0.22
		handle.material_override = _mat_metal
		root.add_child(handle)

		# Stacked rusted paint cans
		var p1 := MeshInstance3D.new()
		var pm1 := CylinderMesh.new()
		pm1.top_radius = 0.105; pm1.bottom_radius = 0.105; pm1.height = 0.24
		p1.mesh = pm1
		p1.position = Vector3(-0.22, 0.12, 0.06)
		p1.material_override = rust_mat
		root.add_child(p1)

		var p2 := MeshInstance3D.new()
		var pm2 := CylinderMesh.new()
		pm2.top_radius = 0.088; pm2.bottom_radius = 0.088; pm2.height = 0.20
		p2.mesh = pm2
		p2.position = Vector3(-0.20, 0.34, 0.04)
		p2.rotation.z = 0.06
		p2.material_override = tin_mat
		root.add_child(p2)

		# Coiled dark rubber hose leaning against the rear-left corner
		var hose := MeshInstance3D.new()
		var htm := TorusMesh.new()
		htm.inner_radius = 0.10; htm.outer_radius = 0.15
		hose.mesh = htm
		hose.position = Vector3(-0.18, 0.15, -0.24)
		hose.rotation = Vector3(0.32, 0.45, 0.0)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.11, 0.12, 0.13)
		hmat.roughness = 0.88
		hose.material_override = hmat
		root.add_child(hose)

		# Crooked flat cardboard box tucked up front-right
		var sb := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.34, 0.16, 0.30)
		sb.mesh = sbm
		sb.position = Vector3(0.18, 0.08, 0.18)
		sb.rotation.y = 0.28
		sb.material_override = crate_mat
		root.add_child(sb)


func _build_vent_system() -> void:
	# Old rusted steel U-shaped crawlspace duct running behind the South wall connecting Wing A <-> Wing B!
	var duct_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/mplates014_color.png"):
		duct_mat.albedo_texture = load("res://assets/textures/mplates014_color.png")
		duct_mat.albedo_color = Color(0.58, 0.56, 0.54)
		if ResourceLoader.exists("res://assets/textures/mplates014_normal.png"):
			duct_mat.normal_enabled = true
			duct_mat.normal_texture = load("res://assets/textures/mplates014_normal.png")
		if ResourceLoader.exists("res://assets/textures/mplates014_rough.png"):
			duct_mat.roughness_texture = load("res://assets/textures/mplates014_rough.png")
			duct_mat.roughness = 1.0
		duct_mat.uv1_triplanar = true
		duct_mat.uv1_world_triplanar = true
		duct_mat.uv1_scale = Vector3(0.75, 0.75, 0.75)
	else:
		duct_mat.albedo_color = Color(0.24, 0.25, 0.26)
		duct_mat.roughness = 0.78
	duct_mat.metallic = 0.35

	# Floors (y = 0.0 top) & Ceilings (y = 1.24 bottom) — overlapped cleanly for airtight seams!
	_make_box_solid(Vector3(0.0, -0.15, 9.20), Vector3(44.4, 0.30, 1.70), duct_mat, "floor")   # South run
	_make_box_solid(Vector3(0.0, 1.39, 9.20), Vector3(44.4, 0.30, 1.70), duct_mat, "walls")
	_make_box_solid(Vector3(-21.40, -0.15, 7.10), Vector3(1.70, 0.30, 5.80), duct_mat, "floor") # West leg
	_make_box_solid(Vector3(-21.40, 1.39, 7.10), Vector3(1.70, 0.30, 5.80), duct_mat, "walls")
	_make_box_solid(Vector3(21.40, -0.15, 7.10), Vector3(1.70, 0.30, 5.80), duct_mat, "floor")  # East leg
	_make_box_solid(Vector3(21.40, 1.39, 7.10), Vector3(1.70, 0.30, 5.80), duct_mat, "walls")

	# Side walls of South run (z: 8.55..9.85 inner!)
	_make_box_solid(Vector3(0.0, 0.62, 10.00), Vector3(44.4, 1.56, 0.30), duct_mat, "walls")    # Outer South wall
	_make_box_solid(Vector3(0.0, 0.62, 8.40), Vector3(41.8, 1.56, 0.30), duct_mat, "walls")     # Inner North wall

	# Outer West & East walls of duct legs — kept strictly BEHIND concrete walls (x <= -20.25 / x >= 20.25!)
	_make_box_solid(Vector3(-22.20, 0.62, 7.20), Vector3(0.30, 1.56, 5.80), duct_mat, "walls")
	_make_box_solid(Vector3(-21.25, 0.62, 4.40), Vector3(2.00, 1.56, 0.30), duct_mat, "walls")  # End cap North of stub A
	_make_box_solid(Vector3(-20.60, 0.62, 7.20), Vector3(0.30, 1.56, 2.70), duct_mat, "walls")  # Inner leg wall A
	_make_box_solid(Vector3(22.20, 0.62, 7.20), Vector3(0.30, 1.56, 5.80), duct_mat, "walls")
	_make_box_solid(Vector3(21.25, 0.62, 4.40), Vector3(2.00, 1.56, 0.30), duct_mat, "walls")   # End cap North of stub B
	_make_box_solid(Vector3(20.60, 0.62, 7.20), Vector3(0.30, 1.56, 2.70), duct_mat, "walls")   # Inner leg wall B

	# Bridge stubs joining Wing A/B outer walls cleanly into duct legs (ZERO protrusion into wings!)
	_make_box_solid(Vector3(-20.90, -0.15, 5.20), Vector3(1.30, 0.30, 1.70), duct_mat, "floor")
	_make_box_solid(Vector3(-20.90, 1.39, 5.20), Vector3(1.30, 0.30, 1.70), duct_mat, "walls")
	_make_box_solid(Vector3(20.90, -0.15, 5.20), Vector3(1.30, 0.30, 1.70), duct_mat, "floor")
	_make_box_solid(Vector3(20.90, 1.39, 5.20), Vector3(1.30, 0.30, 1.70), duct_mat, "walls")

	# Riveted steel structural seam ribs + old dusty duct junk tucked against the side edges!
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var junk_rust := StandardMaterial3D.new()
	junk_rust.albedo_color = Color(0.36, 0.22, 0.17); junk_rust.roughness = 0.84; junk_rust.metallic = 0.35
	var junk_card := StandardMaterial3D.new()
	junk_card.albedo_color = Color(0.36, 0.30, 0.22); junk_card.roughness = 0.95
	var wire_mat := StandardMaterial3D.new()
	wire_mat.albedo_color = Color(0.10, 0.10, 0.12); wire_mat.roughness = 0.88

	var scrap_mats: Array[StandardMaterial3D] = []
	for si in range(4):
		var sp := "res://assets/textures/cardboard_scrap_%d.png" % si
		if ResourceLoader.exists(sp):
			var scm := StandardMaterial3D.new()
			scm.albedo_texture = load(sp)
			scm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			scm.alpha_scissor_threshold = 0.45
			scm.cull_mode = BaseMaterial3D.CULL_DISABLED
			scm.albedo_color = Color(0.78, 0.74, 0.70)
			scm.roughness = 0.96
			scrap_mats.append(scm)

	for rx in range(-18, 20, 4):
		var top_r := MeshInstance3D.new()
		var trm := BoxMesh.new(); trm.size = Vector3(0.10, 0.06, 1.32)
		top_r.mesh = trm; top_r.position = Vector3(float(rx), 1.21, 9.20); top_r.material_override = _mat_dark_metal
		add_child(top_r)
		for sz in [8.58, 9.82]:
			var sr := MeshInstance3D.new()
			var srm := BoxMesh.new(); srm.size = Vector3(0.10, 1.24, 0.06)
			sr.mesh = srm; sr.position = Vector3(float(rx), 0.62, sz); sr.material_override = _mat_dark_metal
			add_child(sr)
		# Small dusty clutter tucked close to wall corners (never blocks player!)
		var side_z := 9.64 if rng.randf() < 0.5 else 8.76
		if rng.randf() < 0.65:
			var can := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.055; cm.bottom_radius = 0.055; cm.height = 0.16
			can.mesh = cm
			can.position = Vector3(float(rx) + rng.randf_range(-1.2, 1.2), 0.06, side_z)
			can.rotation = Vector3(PI * 0.5, rng.randf_range(0, TAU), 0.0)
			can.material_override = junk_rust
			add_child(can)
		if rng.randf() < 0.72:
			var scrap := MeshInstance3D.new()
			if not scrap_mats.is_empty():
				var sq := QuadMesh.new()
				var s_w := rng.randf_range(0.28, 0.48)
				sq.size = Vector2(s_w, s_w * rng.randf_range(0.75, 1.1))
				scrap.mesh = sq
				scrap.position = Vector3(float(rx) + rng.randf_range(-1.5, 1.5), 0.012, rng.randf_range(8.80, 9.60))
				scrap.rotation = Vector3(-PI * 0.5, rng.randf_range(0.0, TAU), 0.0)
				scrap.material_override = scrap_mats[rng.randi() % scrap_mats.size()]
			else:
				var sm := BoxMesh.new(); sm.size = Vector3(0.32, 0.025, 0.24)
				scrap.mesh = sm
				scrap.position = Vector3(float(rx) + rng.randf_range(-1.4, 1.4), 0.015, side_z)
				scrap.rotation.y = rng.randf_range(-0.6, 0.6)
				scrap.material_override = junk_card
			add_child(scrap)
		if rng.randf() < 0.45:
			var wire := MeshInstance3D.new()
			var wm := CylinderMesh.new(); wm.top_radius = 0.010; wm.bottom_radius = 0.010; wm.height = rng.randf_range(0.28, 0.42)
			wire.mesh = wm
			wire.position = Vector3(float(rx) + 1.8, 1.08, 8.74 if side_z < 9.0 else 9.66)
			wire.rotation.z = rng.randf_range(-0.22, 0.22)
			wire.material_override = wire_mat
			add_child(wire)

	# Build both proper industrial riveted vent collars + full framed hinged hatch doors!
	_build_crawl_vent_grate("A", Vector3(-20.0, 0.0, 5.20), true)
	_build_crawl_vent_grate("B", Vector3(20.0, 0.0, 5.20), false)

	# ONLY 3 dim warm-yellow 3-slat recessed louver lights, ALL on the South wall!
	# Switches to dim emergency Red during blackouts. Tight omni_range prevents wall bleed!
	_vent_lights.clear()
	_vent_light_mats.clear()
	_vent_is_red = is_blackout
	var init_col := Color(0.92, 0.14, 0.10) if is_blackout else Color(0.95, 0.78, 0.42)
	var slat_housing := StandardMaterial3D.new()
	slat_housing.albedo_color = Color(0.09, 0.095, 0.10)
	slat_housing.roughness = 0.78
	slat_housing.metallic = 0.52

	var slat_mat := StandardMaterial3D.new()
	slat_mat.albedo_color = init_col
	slat_mat.emission_enabled = true
	slat_mat.emission = init_col
	slat_mat.emission_energy_multiplier = 0.92
	_vent_light_mats.append(slat_mat)

	var vent_stations: Array = [
		[Vector3(-12.00, 0.72, 9.62), Vector3(-12.00, 0.68, 9.83), PI],
		[Vector3(0.00, 0.72, 9.62),   Vector3(0.00, 0.68, 9.83),   PI],
		[Vector3(12.00, 0.72, 9.62),  Vector3(12.00, 0.68, 9.83),  PI],
	]
	for st in vent_stations:
		var lpos: Vector3 = st[0]
		var fpos: Vector3 = st[1]
		var frot: float = float(st[2])
		var fix_root := Node3D.new()
		fix_root.position = fpos
		fix_root.rotation.y = frot
		add_child(fix_root)
		var hbox := MeshInstance3D.new()
		var hbm := BoxMesh.new(); hbm.size = Vector3(0.46, 0.22, 0.03)
		hbox.mesh = hbm; hbox.material_override = slat_housing
		fix_root.add_child(hbox)
		# 3 horizontal glowing louver slits grouped tightly together
		for sy in [-0.056, 0.0, 0.056]:
			var slat := MeshInstance3D.new()
			var slm := BoxMesh.new(); slm.size = Vector3(0.38, 0.026, 0.018)
			slat.mesh = slm
			slat.position = Vector3(0.0, sy, 0.012)
			slat.material_override = slat_mat
			fix_root.add_child(slat)

		var vlight := OmniLight3D.new()
		vlight.position = lpos
		vlight.light_color = init_col
		vlight.light_energy = 0.46 if is_blackout else 0.34
		vlight.omni_range = 3.6
		vlight.omni_attenuation = 1.65
		vlight.shadow_enabled = false
		add_child(vlight)
		_vent_lights.append(vlight)

	# Old torn damp paper scrap stuck on the center-left South wall (clean edges, logo only!)
	var scrap_logo := MeshInstance3D.new()
	var lq := QuadMesh.new(); lq.size = Vector2(0.44, 0.44)
	scrap_logo.mesh = lq
	scrap_logo.position = Vector3(2.2, 0.62, 9.835)
	scrap_logo.rotation = Vector3(0.0, PI, -0.07)
	var mmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/vent_torn_logo.png"):
		mmat.albedo_texture = load("res://assets/textures/vent_torn_logo.png")
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mmat.alpha_scissor_threshold = 0.45
		mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		mmat.albedo_color = Color(0.72, 0.73, 0.70)
	mmat.roughness = 0.96
	scrap_logo.material_override = mmat
	add_child(scrap_logo)

	# Crucial hidden Report #4 tucked on the vent floor (Story Mode only!)
	if GameState.game_mode == "story" and not GameState.pinned_reports.has(4):
		_spawn_report_paper(
			Vector3(0.85, 0.025, 9.32),
			0.32,
			"to whoever got the screws out",
		"hiding from hat guy? good. keep using this.\n\nNOT for the pink one. If it opens on you, stay OUT of here. It splits into TWO. it knows there's two ends. get in a locker, flashlight off. It'll stare through the slats forever. Don't move.\n\nlast thing. night 7, if there's a quiet one by the exit, don't ship it. don't burn it. take it with you. I think it's scared of this place too.",
		true,
		false
	)


func _has_screwdriver_now() -> bool:
	return GameState.has_screwdriver or _shift_got_screwdriver


func _is_vent_unlocked(wing: String) -> bool:
	if wing == "A":
		return GameState.vent_a_unlocked or _shift_vent_a
	return GameState.vent_b_unlocked or _shift_vent_b


func _build_crawl_vent_grate(wing: String, base_pos: Vector3, is_west: bool) -> void:
	# Authentic industrial ventilation hatch:
	# 1) Recessed steel liner sleeve lining all 4 inner edges of the concrete wall hole
	# 2) Heavy riveted dark-iron outer mounting flange + top drip hood + DUCT stencil plate
	# 3) Full 4-bar solid framed hinged hatch door carrying the MetalWalkway004 grating!
	var dir_x := 1.0 if is_west else -1.0

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.13, 0.14, 0.15)
	frame_mat.roughness = 0.72
	frame_mat.metallic = 0.56

	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.18, 0.19, 0.20)
	door_mat.roughness = 0.66
	door_mat.metallic = 0.62

	var rivet_mat := StandardMaterial3D.new()
	rivet_mat.albedo_color = Color(0.32, 0.34, 0.36)
	rivet_mat.roughness = 0.48
	rivet_mat.metallic = 0.75

	# 1) Recessed inner wall tunnel sleeve (x = base_pos.x - dir_x * 0.25)
	var sleeve_x := base_pos.x - dir_x * 0.25
	for sbar in [
		[Vector3(sleeve_x, 1.225, base_pos.z), Vector3(0.54, 0.03, 1.32)],
		[Vector3(sleeve_x, 0.015, base_pos.z), Vector3(0.54, 0.03, 1.32)],
		[Vector3(sleeve_x, 0.62, base_pos.z - 0.635), Vector3(0.54, 1.24, 0.03)],
		[Vector3(sleeve_x, 0.62, base_pos.z + 0.635), Vector3(0.54, 1.24, 0.03)],
	]:
		var sm_lin := MeshInstance3D.new()
		var sbm := BoxMesh.new(); sbm.size = sbar[1]
		sm_lin.mesh = sbm; sm_lin.position = sbar[0]; sm_lin.material_override = frame_mat
		add_child(sm_lin)

	# 2) Heavy outer riveted wall mounting flange (flush on wall face!)
	var fx := base_pos.x + dir_x * 0.032
	for bar in [
		[Vector3(fx, 1.31, base_pos.z), Vector3(0.064, 0.14, 1.58)],          # Top flange
		[Vector3(fx + dir_x * 0.01, 0.03, base_pos.z), Vector3(0.084, 0.06, 1.58)], # Bottom sill
		[Vector3(fx, 0.65, base_pos.z - 0.72), Vector3(0.064, 1.18, 0.14)],   # Left flange
		[Vector3(fx, 0.65, base_pos.z + 0.72), Vector3(0.064, 1.18, 0.14)],   # Right flange
	]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = bar[1]
		m.mesh = bm; m.position = bar[0]; m.material_override = frame_mat
		add_child(m)

	# Subtle angled top sheet-metal hood lip (no glowing DUCT label — let players spot them naturally!)
	var hood := MeshInstance3D.new()
	var hdm := BoxMesh.new(); hdm.size = Vector3(0.14, 0.03, 1.62)
	hood.mesh = hdm
	hood.position = Vector3(base_pos.x + dir_x * 0.085, 1.385, base_pos.z)
	hood.material_override = door_mat
	add_child(hood)

	# 8 small flange rivets anchored cleanly on the outer steel collar
	for rp in [
		Vector3(fx + dir_x * 0.034, 1.31, base_pos.z - 0.71),
		Vector3(fx + dir_x * 0.034, 1.31, base_pos.z),
		Vector3(fx + dir_x * 0.034, 1.31, base_pos.z + 0.71),
		Vector3(fx + dir_x * 0.034, 0.66, base_pos.z - 0.72),
		Vector3(fx + dir_x * 0.034, 0.66, base_pos.z + 0.72),
		Vector3(fx + dir_x * 0.034, 0.14, base_pos.z - 0.72),
		Vector3(fx + dir_x * 0.034, 0.14, base_pos.z + 0.72),
	]:
		var rv := MeshInstance3D.new()
		var rcm := CylinderMesh.new(); rcm.top_radius = 0.017; rcm.bottom_radius = 0.017; rcm.height = 0.018
		rv.mesh = rcm
		rv.position = rp
		rv.rotation.z = PI * 0.5
		rv.material_override = rivet_mat
		add_child(rv)

	# 2 visible cylindrical steel hinge barrels along the top seam
	for hz in [-0.36, 0.36]:
		var hg := MeshInstance3D.new()
		var hgm := CylinderMesh.new(); hgm.top_radius = 0.022; hgm.bottom_radius = 0.022; hgm.height = 0.18
		hg.mesh = hgm
		hg.position = Vector3(base_pos.x + dir_x * 0.056, 1.225, base_pos.z + hz)
		hg.rotation.x = PI * 0.5
		hg.material_override = rivet_mat
		add_child(hg)

	# 3) Full FRAMED hinged vent hatch door (swings solidly upward as one unit!)
	var pivot := Node3D.new()
	pivot.position = Vector3(base_pos.x + dir_x * 0.044, 1.22, base_pos.z)
	add_child(pivot)

	# 4-bar solid perimeter steel door frame + center cross-brace
	for dbar in [
		[Vector3(0.0, -0.032, 0.0),    Vector3(0.042, 0.064, 1.28)],   # Top rail
		[Vector3(0.0, -1.108, 0.0),    Vector3(0.042, 0.064, 1.28)],   # Bottom rail
		[Vector3(0.0, -0.57, -0.608),  Vector3(0.042, 1.012, 0.064)],  # Left stile
		[Vector3(0.0, -0.57, +0.608),  Vector3(0.042, 1.012, 0.064)],  # Right stile
		[Vector3(0.0, -0.57, 0.0),     Vector3(0.030, 0.036, 1.152)],  # Mid horizontal brace
	]:
		var db := MeshInstance3D.new()
		var dbm := BoxMesh.new(); dbm.size = dbar[1]
		db.mesh = dbm; db.position = dbar[0]; db.material_override = door_mat
		pivot.add_child(db)

	# Exterior steel lift handle bar near bottom rail
	var hnd := MeshInstance3D.new()
	var hndm := BoxMesh.new(); hndm.size = Vector3(0.022, 0.026, 0.24)
	hnd.mesh = hndm; hnd.position = Vector3(dir_x * 0.042, -0.99, 0.0); hnd.material_override = rivet_mat
	pivot.add_child(hnd)
	for hsz in [-0.105, 0.105]:
		var hpost := MeshInstance3D.new()
		var hpm := BoxMesh.new(); hpm.size = Vector3(0.032, 0.024, 0.024)
		hpost.mesh = hpm; hpost.position = Vector3(dir_x * 0.026, -0.99, hsz); hpost.material_override = rivet_mat
		pivot.add_child(hpost)

	# Recessed MetalWalkway004 louver grating nested cleanly INSIDE the door frame!
	var grate := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(1.156, 1.016)
	grate.mesh = gq
	grate.position = Vector3(0.0, -0.57, 0.0)
	grate.rotation.y = PI * 0.5 if is_west else -PI * 0.5
	var gmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/walkway004_rgba.png"):
		gmat.albedo_texture = load("res://assets/textures/walkway004_rgba.png")
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		gmat.alpha_scissor_threshold = 0.40
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		gmat.uv1_scale = Vector3(1.5, 1.4, 1.0)
	else:
		gmat.albedo_color = Color(0.28, 0.24, 0.22)
	gmat.roughness = 0.78
	gmat.metallic = 0.55
	grate.material_override = gmat
	pivot.add_child(grate)

	# 4 corner ScrewSet001 bolts mounted right onto the solid steel door frame corners!
	var screw_meshes: Array[MeshInstance3D] = []
	var smat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/vent_screw.png"):
		smat.albedo_texture = load("res://assets/textures/vent_screw.png")
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		smat.alpha_scissor_threshold = 0.45
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		smat.albedo_color = Color(0.68, 0.66, 0.64)
	else:
		smat.albedo_color = Color(0.54, 0.54, 0.56)
	smat.metallic = 0.72
	smat.roughness = 0.42

	var is_unlocked := _is_vent_unlocked(wing)
	for sy in [-0.032, -1.108]:
		for sz in [-0.608, 0.608]:
			var sm := MeshInstance3D.new()
			var sq := QuadMesh.new(); sq.size = Vector2(0.042, 0.042)
			sm.mesh = sq
			sm.position = Vector3(dir_x * 0.025, sy, sz)
			sm.rotation.y = PI * 0.5 if is_west else -PI * 0.5
			sm.material_override = smat
			sm.visible = not is_unlocked
			pivot.add_child(sm)
			screw_meshes.append(sm)

	# Solid blocking collider when hatch is closed!
	var blocker := StaticBody3D.new()
	blocker.position = Vector3(base_pos.x, 0.62, base_pos.z)
	blocker.collision_layer = 1
	blocker.add_to_group("walls")
	var bcol := CollisionShape3D.new()
	var bsh := BoxShape3D.new(); bsh.size = Vector3(0.24, 1.24, 1.32)
	bcol.shape = bsh
	blocker.add_child(bcol)
	add_child(blocker)

	# Interactable reachable from BOTH inside and outside (unscrewing blocked from inside!)
	var inter := Interactable.new()
	inter.setup("vent_grate", Vector3(1.15, 1.30, 1.35), wing)
	inter.position = Vector3(base_pos.x, 0.64, base_pos.z)
	var w_copy := wing
	inter.custom_prompt_fn = func(_hb: BoxItem):
		var unlocked := _is_vent_unlocked(w_copy)
		if not unlocked:
			if player.inside_vent:
				return "Locked (Unscrew from outside)"
			if _has_screwdriver_now():
				return "[E / LMB] Unscrew Vent"
			return "Locked (Needs Screwdriver)"
		var v: Dictionary = _vents[w_copy]
		if float(v["open_timer"]) > 0.0:
			return ""
		return "[E / LMB] Open Vent"
	inter.used.connect(func(_i, _hb): _interact_vent_grate(w_copy))
	add_child(inter)

	_vents[wing] = {
		"pivot": pivot,
		"blocker": blocker,
		"bcol": bcol,
		"screws": screw_meshes,
		"is_west": is_west,
		"open_timer": 0.0,
		"pos": base_pos,
	}


func _interact_vent_grate(wing: String) -> void:
	var unlocked := _is_vent_unlocked(wing)
	if not unlocked:
		if player.inside_vent or not _has_screwdriver_now():
			AudioManager.play_sfx(AudioManager.REJECT_SFX, -9.0)
			return
		_unscrewing_vent = wing
		_unscrew_progress = 0.0
		_unscrew_tick_timer = 0.05
		return
	var v: Dictionary = _vents[wing]
	if float(v["open_timer"]) <= 0.0:
		v["open_timer"] = 3.4
		(v["bcol"] as CollisionShape3D).disabled = true
		AudioManager.play_sfx_3d("res://assets/sfx/vent_slam.wav", v["pos"], self, -1.5, 22.0, 1.08)


func _update_vents(delta: float) -> void:
	# Track whether player is physically inside the crawlspace duct!
	var px := player.global_position.x
	var pz := player.global_position.z
	var in_duct := (px < -20.15 or px > 20.15 or pz > 8.15)
	if in_duct != player.inside_vent:
		player.inside_vent = in_duct
		if in_duct:
			_last_vent_entry = "A" if px < 0.0 else "B"
			if jeremy.is_active and not jeremy.in_vent_chase:
				var ent := Vector3(-20.35 if _last_vent_entry == "A" else 20.35, 0.0, 5.20)
				var wps: Array[Vector3] = [
					Vector3(-21.40, 0.0, 5.20),
					Vector3(-21.40, 0.0, 9.20),
					Vector3(21.40, 0.0, 9.20),
					Vector3(21.40, 0.0, 5.20),
					Vector3(20.0, 0.0, 5.20),
				]
				if _last_vent_entry == "B":
					wps.reverse()
				jeremy.enter_vent_chase(ent, wps, 1.72)
		else:
			if jeremy.in_vent_chase:
				jeremy.notify_player_left_vent()

	# Switch vent 3-slat louver lights: WARM YELLOW normally, EMERGENCY RED during blackout OR anomaly breach!
	var vent_red := is_blackout or pink_anomaly.is_active
	if _vent_is_red != vent_red:
		_vent_is_red = vent_red
		var lcol := Color(0.92, 0.14, 0.10) if vent_red else Color(0.95, 0.78, 0.42)
		for smat in _vent_light_mats:
			smat.albedo_color = lcol
			smat.emission = lcol
		for vl in _vent_lights:
			vl.light_color = lcol
			vl.light_energy = 0.46 if vent_red else 0.34

	# Atmospheric duct fog/ambient (flashlight + 4 dim 3-slat louver lights!)
	var env: Environment = world_env.environment
	if env != null:
		var target_fog := 0.048 if player.inside_vent else 0.042
		var target_amb := 0.065 if player.inside_vent else 0.24
		env.fog_density = lerpf(env.fog_density, target_fog, minf(1.0, delta * 9.0))
		env.ambient_light_energy = lerpf(env.ambient_light_energy, target_amb, minf(1.0, delta * 9.0))

	# Animate hinged grates swinging UP & falling shut behind you!
	for wing in _vents.keys():
		var v: Dictionary = _vents[wing]
		var t_open := float(v["open_timer"])
		if t_open > 0.0:
			t_open = maxf(0.0, t_open - delta)
			v["open_timer"] = t_open
			if t_open <= 0.0:
				(v["bcol"] as CollisionShape3D).disabled = false
				AudioManager.play_sfx_3d("res://assets/sfx/vent_slam.wav", v["pos"], self, -2.5, 22.0, 0.88)
		var is_west: bool = bool(v["is_west"])
		var target_z := (1.42 if is_west else -1.42) if t_open > 0.0 else 0.0
		var piv: Node3D = v["pivot"]
		piv.rotation.z = lerpf(piv.rotation.z, target_z, delta * (12.0 if t_open > 0.0 else 9.0))

	# Timed hold-E unscrewing with the Screwdriver (shift-local until Night victory!)
	if _unscrewing_vent == "":
		return
	var uv: Dictionary = _vents[_unscrewing_vent]
	var dist := player.global_position.distance_to(uv["pos"])
	var still_holding := Input.is_action_pressed("interact") and dist < 2.8 and _has_screwdriver_now() and not player.inside_vent
	if not still_holding:
		_unscrewing_vent = ""
		_unscrew_progress = 0.0
		hud.set_repair_progress(0.0)
		return
	_unscrew_progress += delta
	_unscrew_tick_timer -= delta
	if _unscrew_tick_timer <= 0.0:
		_unscrew_tick_timer = 0.34
		AudioManager.play_sfx_3d("res://assets/sfx/screw_turn.wav", uv["pos"], self, -4.0, 14.0, randf_range(0.92, 1.12))
	var frac := clampf(_unscrew_progress / UNSCREW_DURATION, 0.0, 1.0)
	hud.set_repair_progress(frac)
	var screws: Array = uv["screws"]
	var removed := int(frac * 4.0)
	for si in range(screws.size()):
		(screws[si] as MeshInstance3D).visible = (si >= removed)
	if _unscrew_progress >= UNSCREW_DURATION:
		var done_wing := _unscrewing_vent
		if done_wing == "A":
			_shift_vent_a = true
		else:
			_shift_vent_b = true
		for sm in screws:
			(sm as MeshInstance3D).visible = false
		_unscrewing_vent = ""
		_unscrew_progress = 0.0
		hud.set_repair_progress(0.0)
		AudioManager.play_sfx_3d("res://assets/sfx/vent_slam.wav", uv["pos"], self, -5.0, 18.0, 1.25)
		hud.show_toast("Vent %s unlocked." % done_wing, 2.2)


func _spawn_screwdriver_pickup() -> void:
	_screwdriver_spawned = true
	# Clear front-right chute apron resting directly on y=0.84 surface with warm glint so boxes never overlap or bury it!
	var spawn_pos := Vector3(0.82, 0.875, -4.32)
	var root := Node3D.new()
	root.position = spawn_pos
	root.rotation = Vector3(0.0, 0.72, PI * 0.5)
	root.scale = Vector3.ONE * 1.28
	add_child(root)

	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.026; hm.bottom_radius = 0.022; hm.height = 0.16
	handle.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.92, 0.30, 0.14)
	hmat.roughness = 0.38
	handle.material_override = hmat
	root.add_child(handle)

	var shaft := MeshInstance3D.new()
	var shm := CylinderMesh.new()
	shm.top_radius = 0.007; shm.bottom_radius = 0.007; shm.height = 0.22
	shaft.mesh = shm
	shaft.position = Vector3(0.0, 0.18, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.86, 0.88, 0.90)
	smat.metallic = 0.88; smat.roughness = 0.22
	shaft.material_override = smat
	root.add_child(shaft)

	var glint := OmniLight3D.new()
	glint.position = spawn_pos + Vector3(0.0, 0.28, 0.05)
	glint.light_color = Color(1.0, 0.82, 0.48)
	glint.light_energy = 0.65
	glint.omni_range = 1.65
	add_child(glint)

	var sd_inter := Interactable.new()
	sd_inter.setup("screwdriver", Vector3(0.65, 0.55, 0.65))
	sd_inter.position = spawn_pos + Vector3(0.0, 0.06, 0.0)
	sd_inter.prompt_empty = "[E / LMB] Pick up [Screwdriver]"
	sd_inter.used.connect(func(_i, _hb):
		_shift_got_screwdriver = true
		hud.refresh_gear_hud(true)
		hud.show_toast("Screwdriver added to gear.", 2.6)
		AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -4.0, 1.35)
		root.queue_free()
		glint.queue_free()
		sd_inter.queue_free()
	)
	add_child(sd_inter)
	AudioManager.play_sfx_3d("res://assets/sfx/screw_turn.wav", spawn_pos, self, -3.0, 18.0, 0.82)


func _spawn_night_report(night_num: int) -> void:
	# Clear front-left chute apron resting flat on y=0.84 surface — zero overlap with the 4 box slots (z=-4.76)!
	var pos := Vector3(-0.78, 0.852, -4.34)
	if GameState.pinned_reports.has(night_num - 1):
		return
	match night_num:
		2:
			_spawn_report_paper(
				pos, -0.24,
				"S.O.R.T.  |  Sub-Level 04\nSubject: Belt tunnels",
				"Quit cleaning the back of the lines after Tuesday. Something's nesting past the shutters and it bites. Pull the decon lever on that wing and wait till the hissing stops. Management says \"pests.\" Never heard one growling like that. - R.K.",
				false, true
			)
		3:
			_spawn_report_paper(
				pos, 0.18,
				"S.O.R.T.  |  ANM-04 Handling\nStop asking what's inside",
				"Third new hire checked the manifest for the pink ones. There's no weight listed. Just keep it level, don't drop it, don't shake it either.\n\nWe sent one back up the chute once. It was back in an hour, scratched up. Bloodied.\n\nP.S. Had a quiet one on my shift. I think it was breathing.",
				false, true
			)
		4:
			_spawn_report_paper(
				pos, -0.15,
				"INTERNAL. Keep this off the rules board.",
				"Marv says there's no tall guy in a hat. The tall guy in the hat stood outside Wing B last blackout. Those eyes never blinked.\n\nWhen lights go out, don't look at the doorway. Flip both breakers, then move.\n\nAlso maintenance dropped a screwdriver down the chute again. You find it, you keep quiet.",
				false, true
			)
	AudioManager.play_sfx_3d("res://assets/sfx/box_drop.wav", pos, self, -10.0, 14.0, 1.45)


func _get_report_data(report_id: int) -> Dictionary:
	match report_id:
		1:
			return {
				"header": "S.O.R.T.  |  Sub-Level 04\nSubject: Belt tunnels",
				"body": "Quit cleaning the back of the lines after Tuesday. Something's nesting past the shutters and it bites. Pull the decon lever on that wing and wait till the hissing stops. Management says \"pests.\" Never heard one growling like that. - R.K.",
				"handwritten": false,
			}
		2:
			return {
				"header": "S.O.R.T.  |  ANM-04 Handling\nStop asking what's inside",
				"body": "Third new hire checked the manifest for the pink ones. There's no weight listed. Just keep it level, don't drop it, don't shake it either.\n\nWe sent one back up the chute once. It was back in an hour, scratched up. Bloodied.\n\nP.S. Had a quiet one on my shift. I think it was breathing.",
				"handwritten": false,
			}
		3:
			return {
				"header": "INTERNAL. Keep this off the rules board.",
				"body": "Marv says there's no tall guy in a hat. The tall guy in the hat stood outside Wing B last blackout. Those eyes never blinked.\n\nWhen lights go out, don't look at the doorway. Flip both breakers, then move.\n\nAlso maintenance dropped a screwdriver down the chute again. You find it, you keep quiet.",
				"handwritten": false,
			}
		_:
			return {
				"header": "to whoever got the screws out",
				"body": "hiding from hat guy? good. keep using this.\n\nNOT for the pink one. If it opens on you, stay OUT of here. It splits into TWO. it knows there's two ends. get in a locker, flashlight off. It'll stare through the slats forever. Don't move.\n\nlast thing. night 7, if there's a quiet one by the exit, don't ship it. don't burn it. take it with you. I think it's scared of this place too.",
				"handwritten": true,
			}


func _infer_report_id(header_text: String) -> int:
	if header_text.find("Belt tunnels") >= 0: return 1
	if header_text.find("ANM-04") >= 0: return 2
	if header_text.find("INTERNAL") >= 0: return 3
	return 4


func _make_report_paper_mat(pickable_glow: bool) -> StandardMaterial3D:
	var pmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/paper005_color.png"):
		pmat.albedo_texture = load("res://assets/textures/paper005_color.png")
		pmat.albedo_color = Color(1.0, 1.0, 1.0)
	elif ResourceLoader.exists("res://assets/textures/paper003_color.png"):
		pmat.albedo_texture = load("res://assets/textures/paper003_color.png")
		pmat.albedo_color = Color(0.86, 0.82, 0.72)
	else:
		pmat.albedo_color = Color(0.82, 0.78, 0.68)
	pmat.roughness = 0.92
	if pickable_glow:
		pmat.emission_enabled = true
		pmat.emission = Color(0.82, 0.78, 0.68)
		pmat.emission_energy_multiplier = 0.08
	return pmat


func _spawn_report_paper(world_pos: Vector3, yaw: float, header_text: String, body_text: String, handwritten: bool, pickable_glow: bool) -> void:
	var rid := _infer_report_id(header_text)
	var paper := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.32, 0.008, 0.42)
	paper.mesh = pm
	paper.position = world_pos
	paper.rotation.y = yaw
	paper.material_override = _make_report_paper_mat(pickable_glow)
	add_child(paper)

	var ri := Interactable.new()
	ri.setup("report_paper", Vector3(0.50, 0.30, 0.56))
	ri.position = world_pos + Vector3(0.0, 0.08, 0.0)
	ri.custom_prompt_fn = func(hb):
		return "" if (hb != null or not _held_report.is_empty()) else "[E / LMB] Pick up Document"
	var h_copy := header_text
	var b_copy := body_text
	var hw_copy := handwritten
	ri.used.connect(func(inter, _hb):
		if player.held_box != null or not _held_report.is_empty():
			return
		_pickup_report(rid, h_copy, b_copy, hw_copy)
		paper.queue_free()
		inter.queue_free()
		player.controls_locked = true
		player.release_mouse()
		hud.open_report_viewer(h_copy, b_copy, hw_copy)
		if not _report_pin_hint_shown:
			_report_pin_hint_shown = true
			hud.show_toast("Maybe stick this paper to the board by the incinerator.", 4.0)
	)
	add_child(ri)


func _pickup_report(rid: int, header_text: String, body_text: String, handwritten: bool) -> void:
	_held_report = {
		"id": rid,
		"header": header_text,
		"body": body_text,
		"handwritten": handwritten,
	}
	if _held_report_mesh == null and player and player.camera:
		_held_report_mesh = MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 0.008, 0.31)
		_held_report_mesh.mesh = pm
		_held_report_mesh.material_override = _make_report_paper_mat(false)
		_held_report_mesh.position = Vector3(0.28, -0.22, -0.46)
		_held_report_mesh.rotation = Vector3(1.18, -0.22, 0.12)
		player.camera.add_child(_held_report_mesh)
	if is_instance_valid(_held_report_mesh):
		_held_report_mesh.visible = true
	AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -7.0, 1.48)


func _drop_held_report() -> void:
	if _held_report.is_empty():
		return
	var r := _held_report.duplicate()
	_held_report.clear()
	if is_instance_valid(_held_report_mesh):
		_held_report_mesh.visible = false
	var fwd := -player.transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var dpos := Vector3(player.global_position.x + fwd.x * 0.85, 0.025, player.global_position.z + fwd.z * 0.85)
	_spawn_report_paper(dpos, player.rotation.y + randf_range(-0.25, 0.25), str(r["header"]), str(r["body"]), bool(r["handwritten"]), true)
	AudioManager.play_sfx("res://assets/sfx/box_drop.wav", -12.0, 1.65)


func _build_bulletin_board() -> void:
	# Cork Bulletin Board on South wall centered cleanly between Exit Door keypad and Incinerator!
	var board_pos := Vector3(2.44, 1.72, 5.91)
	var wood_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/wood018_color.png"):
		wood_mat.albedo_texture = load("res://assets/textures/wood018_color.png")
		wood_mat.albedo_color = Color(0.42, 0.31, 0.21)
	else:
		wood_mat.albedo_color = Color(0.32, 0.22, 0.14)
	wood_mat.roughness = 0.84

	var cork_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/fabric022_color.jpg"):
		cork_mat.albedo_texture = load("res://assets/textures/fabric022_color.jpg")
		cork_mat.albedo_color = Color(0.94, 0.96, 1.0)
		if ResourceLoader.exists("res://assets/textures/fabric022_normal.jpg"):
			cork_mat.normal_enabled = true
			cork_mat.normal_scale = 0.85
			cork_mat.normal_texture = load("res://assets/textures/fabric022_normal.jpg")
		if ResourceLoader.exists("res://assets/textures/fabric022_rough.jpg"):
			cork_mat.roughness_texture = load("res://assets/textures/fabric022_rough.jpg")
			cork_mat.roughness = 1.0
		cork_mat.uv1_triplanar = true
		cork_mat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	else:
		cork_mat.albedo_color = Color(0.54, 0.38, 0.24)
		cork_mat.roughness = 0.96

	_make_box_solid(board_pos, Vector3(1.52, 1.18, 0.06), wood_mat, "walls")
	var cork := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(1.38, 1.04, 0.02)
	cork.mesh = cm; cork.position = board_pos + Vector3(0.0, 0.0, -0.032); cork.material_override = cork_mat
	add_child(cork)

	_board_pins_root = Node3D.new()
	add_child(_board_pins_root)
	_rebuild_board_pins()

	var bi := Interactable.new()
	bi.setup("bulletin_board", Vector3(1.62, 1.35, 0.72))
	bi.position = board_pos + Vector3(0.0, 0.0, -0.25)
	bi.custom_prompt_fn = func(_hb):
		if not _held_report.is_empty():
			return "[E / LMB] Pin Document to Board"
		return "[E / LMB] View Pinned Files" if not GameState.pinned_reports.is_empty() else ""
	bi.used.connect(func(_i, _hb):
		if not _held_report.is_empty():
			var rid := int(_held_report["id"])
			_held_report.clear()
			if is_instance_valid(_held_report_mesh):
				_held_report_mesh.visible = false
			if not GameState.pinned_reports.has(rid):
				GameState.pinned_reports.append(rid)
				GameState.save_game()
			_rebuild_board_pins()
			AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -6.0, 1.72)
			hud.show_toast("Pinned to the board.", 2.2)
		elif not GameState.pinned_reports.is_empty():
			var last_id := int(GameState.pinned_reports[GameState.pinned_reports.size() - 1])
			var d := _get_report_data(last_id)
			player.controls_locked = true
			player.release_mouse()
			hud.open_report_viewer(str(d["header"]), str(d["body"]), bool(d["handwritten"]))
	)
	add_child(bi)


func _rebuild_board_pins() -> void:
	if not is_instance_valid(_board_pins_root):
		return
	for c in _board_pins_root.get_children():
		c.queue_free()
	var slots := [
		Vector3(1.98, 1.94, 5.862),
		Vector3(2.44, 1.92, 5.862),
		Vector3(2.90, 1.95, 5.862),
		Vector3(2.44, 1.46, 5.862),
	]
	var pin_mat := StandardMaterial3D.new()
	pin_mat.albedo_color = Color(0.82, 0.14, 0.14)
	pin_mat.roughness = 0.35
	for pid in GameState.pinned_reports:
		var idx := clampi(int(pid) - 1, 0, slots.size() - 1)
		var pos: Vector3 = slots[idx]
		var sheet := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(0.32, 0.42, 0.008)
		sheet.mesh = sm; sheet.position = pos; sheet.rotation.z = randf_range(-0.07, 0.07)
		sheet.material_override = _make_report_paper_mat(false)
		_board_pins_root.add_child(sheet)
		var tack := MeshInstance3D.new()
		var tm := SphereMesh.new(); tm.radius = 0.018; tm.height = 0.036
		tack.mesh = tm; tack.position = pos + Vector3(0.0, 0.16, -0.012); tack.material_override = pin_mat
		_board_pins_root.add_child(tack)


func _build_wings_and_belts() -> void:
	var active_list: Array = cfg.get("active_belts", ["green", "yellow"])
	# ALL 4 BELTS FACE NORTH (-Z, exact same wall as the Chute!), generously spaced inside bigger wings!
	_build_belt("green", "A", Vector3(-15.8, 0.55, -2.5), NightConfigs.BOX_COLORS["green"], active_list.has("green"))
	_build_belt("yellow", "A", Vector3(-10.2, 0.55, -2.5), NightConfigs.BOX_COLORS["yellow"], active_list.has("yellow"))
	_build_belt("red", "B", Vector3(10.2, 0.55, -2.5), NightConfigs.BOX_COLORS["red"], active_list.has("red"))
	_build_belt("pink", "B", Vector3(15.8, 0.55, -2.5), NightConfigs.BOX_COLORS["pink"], active_list.has("pink"))

	# Painted floor lane guides leading from doorways to each belt's load end
	_add_floor_lane(Vector3(-8.2, 0.012, 0.0), Vector3(4.2, 0.01, 0.22), NightConfigs.BOX_COLORS["yellow"])
	_add_floor_lane(Vector3(-11.0, 0.012, 2.2), Vector3(9.6, 0.01, 0.22), NightConfigs.BOX_COLORS["green"])
	_add_floor_lane(Vector3(8.2, 0.012, 0.0), Vector3(4.2, 0.01, 0.22), NightConfigs.BOX_COLORS["red"])
	_add_floor_lane(Vector3(11.0, 0.012, 2.2), Vector3(9.6, 0.01, 0.22), NightConfigs.BOX_COLORS["pink"])

	# Breakers tucked in the FAR CORNERS of Wing A & Wing B with designed physical levers!
	var ba := _build_lever_station(Vector3(-19.86, 1.42, -6.55), PI * 0.5, Color(0.88, 0.72, 0.18), Color(0.2, 0.95, 0.3))
	breaker_a_lamp = ba["lamp"]
	breaker_a_pivot = ba["pivot"]
	var ba_inter := Interactable.new()
	ba_inter.setup("breaker", Vector3(0.75, 1.15, 0.95), "A")
	ba_inter.position = Vector3(-19.55, 1.42, -6.55)
	ba_inter.custom_prompt_fn = func(_h): return "[E] FLIP BREAKER A" if not breaker_a_flipped else ""
	ba_inter.used.connect(func(_i, _h): _flip_breaker("A"))
	add_child(ba_inter)

	var bb := _build_lever_station(Vector3(19.86, 1.42, -6.55), -PI * 0.5, Color(0.88, 0.72, 0.18), Color(0.2, 0.95, 0.3))
	breaker_b_lamp = bb["lamp"]
	breaker_b_pivot = bb["pivot"]
	var bb_inter := Interactable.new()
	bb_inter.setup("breaker", Vector3(0.75, 1.15, 0.95), "B")
	bb_inter.position = Vector3(19.55, 1.42, -6.55)
	bb_inter.custom_prompt_fn = func(_h): return "[E] FLIP BREAKER B" if not breaker_b_flipped else ""
	bb_inter.used.connect(func(_i, _h): _flip_breaker("B"))
	add_child(bb_inter)


func _add_floor_lane(pos: Vector3, size: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col * 0.75
	mat.roughness = 0.85
	m.material_override = mat
	add_child(m)


func _build_wing_door_plate(pos: Vector3, rot_y: float, tex_path: String) -> void:
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.18, 0.38, 0.08)
	frame.mesh = fm
	frame.position = pos
	frame.rotation.y = rot_y
	frame.material_override = _mat_dark_metal
	add_child(frame)

	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.10, 0.31)
	face.mesh = qm
	face.position = Vector3(0, 0, 0.045)
	var fmat := StandardMaterial3D.new()
	if ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path)
		fmat.albedo_texture = tex
		fmat.emission_enabled = true
		fmat.emission_texture = tex
		fmat.emission_energy_multiplier = 1.65
	else:
		fmat.albedo_color = Color(0.1, 0.1, 0.1)
	face.material_override = fmat
	frame.add_child(face)


func _build_belt(belt_id: String, wing: String, center_pos: Vector3, col: Color, is_active: bool) -> void:
	# Remodeled Industrial Conveyor Belt — NO neon glowing whole belt!
	# Support legs with foot plates, exposed steel channels, visible steel rollers,
	# dark matte rubber belt, muted intake hood with ONE crisp accent stripe!
	var width := 1.42
	var length := 8.8
	var top_y := center_pos.y + 0.30

	# Single clean collider for belt frame body
	var belt_body := StaticBody3D.new()
	belt_body.position = center_pos + Vector3(0, -0.06, 0)
	belt_body.collision_layer = 1
	var bcol := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(width + 0.18, 0.72, length)
	bcol.shape = bshape
	belt_body.add_child(bcol)
	add_child(belt_body)

	# 4 pairs of steel support legs + floor foot pads
	for lz in [-3.6, -1.2, 1.2, 3.6]:
		for lx in [-width * 0.48, width * 0.48]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.09, top_y - 0.08, 0.09)
			leg.mesh = lm
			leg.position = Vector3(center_pos.x + lx, (top_y - 0.08) * 0.5, center_pos.z + lz)
			leg.material_override = _mat_dark_metal
			add_child(leg)
			var foot := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.20, 0.03, 0.20)
			foot.mesh = fm
			foot.position = Vector3(center_pos.x + lx, 0.015, center_pos.z + lz)
			foot.material_override = _mat_chute_steel
			add_child(foot)

	# Steel cross braces under belt bed
	var bed := MeshInstance3D.new()
	var bdm := BoxMesh.new()
	bdm.size = Vector3(width + 0.06, 0.14, length)
	bed.mesh = bdm
	bed.position = Vector3(center_pos.x, top_y - 0.10, center_pos.z)
	bed.material_override = _mat_chute_steel
	add_child(bed)

	# Scrolling matte dark rubber belt surface (ZERO neon glow!)
	var surf := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(width - 0.16, 0.06, length - 0.24)
	surf.mesh = sm
	surf.position = Vector3(center_pos.x, top_y, center_pos.z)
	var bmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/belt_rubber.png"):
		bmat.albedo_texture = load("res://assets/textures/belt_rubber.png")
		bmat.uv1_scale = Vector3(1.0, 5.5, 1.0)
	else:
		bmat.albedo_color = Color(0.14, 0.15, 0.16)
	bmat.roughness = 0.88
	surf.material_override = bmat
	add_child(surf)

	# Matte painted industrial steel side rails (dark grey with thin color ID stripe — NO glow!)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = (col.darkened(0.18)) if is_active else Color(0.20, 0.20, 0.21)
	stripe_mat.roughness = 0.62
	for side_x in [-width * 0.54, width * 0.54]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.10, 0.18, length)
		rail.mesh = rm
		rail.position = Vector3(center_pos.x + side_x, top_y + 0.04, center_pos.z)
		rail.material_override = _mat_dark_metal
		add_child(rail)

		var stripe := MeshInstance3D.new()
		var stm := BoxMesh.new()
		stm.size = Vector3(0.12, 0.055, length - 0.2)
		stripe.mesh = stm
		stripe.position = Vector3(center_pos.x + side_x, top_y + 0.05, center_pos.z)
		stripe.material_override = stripe_mat
		add_child(stripe)

	# Exposed metallic end rollers at the South loading edge
	for rz_off in [length * 0.5 - 0.14, length * 0.5 - 0.42]:
		var roller := MeshInstance3D.new()
		var rlm := CylinderMesh.new()
		rlm.top_radius = 0.065
		rlm.bottom_radius = 0.065
		rlm.height = width - 0.08
		roller.mesh = rlm
		roller.rotation.z = PI * 0.5
		roller.position = Vector3(center_pos.x, top_y - 0.01, center_pos.z + rz_off)
		roller.material_override = _mat_metal
		add_child(roller)

	# Industrial riveted steel intake tunnel arch (matte dark steel + ONE painted accent band!)
	var end_z := center_pos.z - length * 0.5 + 0.15
	_make_box_solid(Vector3(center_pos.x, center_pos.y + 0.95, end_z - 0.22), Vector3(width + 0.58, 1.56, 0.78), _mat_chute_steel, "walls")

	# Colorblind-only floating belt label with shape symbol (hidden by default!)
	var cb_sym := {"green": "●", "yellow": "▲", "red": "■", "pink": "◆"}
	var cb_lbl := Label3D.new()
	cb_lbl.text = "%s %s" % [belt_id.to_upper(), str(cb_sym.get(belt_id, ""))]
	cb_lbl.position = Vector3(center_pos.x, 2.72, end_z + 0.18)
	cb_lbl.font = UIStyle.slim_font()
	cb_lbl.font_size = 56
	cb_lbl.pixel_size = 0.0068
	cb_lbl.modulate = col.lightened(0.28) if is_active else Color(0.55, 0.55, 0.55)
	cb_lbl.outline_size = 10
	cb_lbl.outline_modulate = Color(0.04, 0.04, 0.04, 0.92)
	cb_lbl.visible = GameState.colorblind_mode
	add_child(cb_lbl)
	_belt_cb_labels.append(cb_lbl)
	var band := MeshInstance3D.new()
	var bndm := BoxMesh.new()
	bndm.size = Vector3(width + 0.62, 0.22, 0.14)
	band.mesh = bndm
	band.position = Vector3(center_pos.x, center_pos.y + 1.52, end_z + 0.14)
	band.material_override = stripe_mat
	add_child(band)
	# Dark inner tunnel opening
	var opening := MeshInstance3D.new()
	var opm := BoxMesh.new()
	opm.size = Vector3(width - 0.06, 0.98, 0.08)
	opening.mesh = opm
	opening.position = Vector3(center_pos.x, top_y + 0.48, end_z + 0.16)
	var opmat := StandardMaterial3D.new()
	opmat.albedo_color = Color(0.015, 0.015, 0.02)
	opening.material_override = opmat
	add_child(opening)

	# (No floating color text above belts — color band + floor lane clearly mark each line.)

	# Low hazard steel floor bumper curb flush with belt front
	_make_box_solid(Vector3(center_pos.x, 0.14, center_pos.z + length * 0.5 + 0.08), Vector3(width + 0.20, 0.28, 0.16), _mat_hazard, "walls")

	# Status LED bezel mounted SOLIDLY onto the front steel bed beam (zero floating!)
	var led_bezel := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.42, 0.10, 0.05)
	led_bezel.mesh = lbm
	led_bezel.position = Vector3(center_pos.x, top_y - 0.10, center_pos.z + length * 0.5 + 0.025)
	led_bezel.material_override = _mat_dark_metal
	add_child(led_bezel)

	var jam_lamp := MeshInstance3D.new()
	var jlm := BoxMesh.new()
	jlm.size = Vector3(0.32, 0.055, 0.03)
	jam_lamp.mesh = jlm
	jam_lamp.position = Vector3(center_pos.x, top_y - 0.10, center_pos.z + length * 0.5 + 0.052)
	var jmat := StandardMaterial3D.new()
	jmat.albedo_color = Color(0.18, 0.20, 0.18)
	jmat.emission_enabled = true
	jmat.emission = col if is_active else Color.BLACK
	jmat.emission_energy_multiplier = 0.85 if is_active else 0.0
	jam_lamp.material_override = jmat
	add_child(jam_lamp)

	# Interactable drop / timed-repair zone along the belt
	var drop_pos := Vector3(center_pos.x, center_pos.y + 0.64, center_pos.z + length * 0.5 - 1.25)
	var b_inter := Interactable.new()
	b_inter.setup("belt", Vector3(width + 0.45, 1.35, length), belt_id)
	b_inter.position = center_pos + Vector3(0, 0.55, 0)
	b_inter.custom_prompt_fn = func(hb: BoxItem):
		var bdata: Dictionary = belts[belt_id]
		if not bdata["active"]:
			return "Belt Offline"
		if bdata["jammed"]:
			if hb != null:
				return "[G / RMB] Repair"
			return "[E / LMB] Repair"
		if hb != null:
			return "[E] Place"
		return ""
	b_inter.used.connect(func(_i, hb): _interact_belt(belt_id, hb))
	add_child(b_inter)

	var belt_audio := AudioStreamPlayer3D.new()
	var belt_stream := AudioManager.load_sound("res://assets/sfx/belt_run.wav")
	if belt_stream:
		belt_audio.stream = belt_stream
	belt_audio.position = center_pos + Vector3(0, 0.5, 0)
	belt_audio.volume_db = -13.5
	belt_audio.max_distance = 13.0
	belt_audio.unit_size = 2.6
	belt_audio.finished.connect(func():
		if is_instance_valid(belt_audio) and belt_audio.stream and not belt_audio.stream_paused:
			belt_audio.play()
	)
	add_child(belt_audio)
	if is_active and belt_stream:
		belt_audio.play()

	belts[belt_id] = {
		"id": belt_id,
		"wing": wing,
		"center": center_pos,
		"drop_pos": drop_pos,
		"end_z": end_z,
		"front_z": center_pos.z + length * 0.5 - 0.12,
		"dir": Vector3(0, 0, -1),
		"active": is_active,
		"jammed": false,
		"jam_lamp": jam_lamp,
		"belt_mat": bmat,
		"belt_audio": belt_audio,
		"base_color": col,
		"moving_boxes": [],
		"reverse_armed": false,
		"reverse_state": "none",
		"reverse_pause": 0.0,
	}


func _build_exit_and_trash() -> void:
	# Clean symmetrical heavy steel double Exit Door (beveled frame, twin leaves, matching framed glass, push-bars, keypad!)
	_make_box_solid(Vector3(-1.08, 1.44, 5.88), Vector3(0.22, 2.88, 0.30), _mat_dark_metal, "walls")
	_make_box_solid(Vector3(1.08, 1.44, 5.88), Vector3(0.22, 2.88, 0.30), _mat_dark_metal, "walls")
	_make_box_solid(Vector3(0.0, 2.90, 5.88), Vector3(2.38, 0.24, 0.32), _mat_dark_metal, "walls")
	# Threshold plate on floor
	_make_box_solid(Vector3(0.0, 0.015, 5.84), Vector3(1.96, 0.03, 0.34), _mat_metal, "floor")

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.06, 0.10, 0.11, 0.92)
	glass_mat.roughness = 0.18
	glass_mat.metallic = 0.45

	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = Color(0.58, 0.60, 0.62)
	bar_mat.metallic = 0.80
	bar_mat.roughness = 0.34

	# Twin symmetrical door leaves separated by clean dark center seam
	for side_x in [-0.49, 0.49]:
		var leaf := _make_box_solid(Vector3(side_x, 1.40, 5.92), Vector3(0.92, 2.74, 0.14), _mat_chute_steel, "walls")
		# Bottom kickplate
		var kick := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(0.86, 0.36, 0.03)
		kick.mesh = km
		kick.position = Vector3(0, -1.16, -0.08)
		kick.material_override = _mat_metal
		leaf.add_child(kick)
		# Clean framed upper observation window (no bars overlapping!)
		var wf := MeshInstance3D.new()
		var wfm := BoxMesh.new()
		wfm.size = Vector3(0.38, 0.62, 0.035)
		wf.mesh = wfm
		wf.position = Vector3(0, 0.62, -0.075)
		wf.material_override = _mat_dark_metal
		leaf.add_child(wf)
		var wp := MeshInstance3D.new()
		var wpm := BoxMesh.new()
		wpm.size = Vector3(0.30, 0.54, 0.04)
		wp.mesh = wpm
		wp.position = Vector3(0, 0.62, -0.08)
		wp.material_override = glass_mat
		leaf.add_child(wp)
		# Horizontal crash push-bar on brackets
		var pbar := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.68, 0.07, 0.06)
		pbar.mesh = pbm
		pbar.position = Vector3(0, -0.22, -0.13)
		pbar.material_override = bar_mat
		leaf.add_child(pbar)
		for brx in [-0.28, 0.28]:
			var br := MeshInstance3D.new()
			var brm := BoxMesh.new()
			brm.size = Vector3(0.06, 0.09, 0.06)
			br.mesh = brm
			br.position = Vector3(brx, -0.22, -0.09)
			br.material_override = _mat_dark_metal
			leaf.add_child(br)

	# Clean wall keycard reader (slim casing + keypad grid + LED strip)
	var reader := _make_box_solid(Vector3(1.42, 1.32, 5.90), Vector3(0.18, 0.30, 0.08), _mat_dark_metal, "walls")
	var kpad := MeshInstance3D.new()
	var kpm := BoxMesh.new()
	kpm.size = Vector3(0.11, 0.14, 0.02)
	kpad.mesh = kpm
	kpad.position = Vector3(0, -0.03, -0.045)
	kpad.material_override = _mat_metal
	reader.add_child(kpad)
	var r_led := MeshInstance3D.new()
	var rlm := BoxMesh.new()
	rlm.size = Vector3(0.10, 0.025, 0.02)
	r_led.mesh = rlm
	r_led.position = Vector3(0, 0.09, -0.045)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.25, 0.9, 0.4)
	rmat.emission_enabled = true
	rmat.emission = Color(0.25, 0.9, 0.4)
	rmat.emission_energy_multiplier = 1.6
	r_led.material_override = rmat
	reader.add_child(r_led)

	# Single glowing red LED hallway clock above Exit Door
	clock_south_label_3d = _build_red_hallway_clock(Vector3(0, 3.68, 5.84), PI, 0.82)

	exit_lamp = MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.68, 0.11, 0.08)
	exit_lamp.mesh = em
	exit_lamp.position = Vector3(0, 2.90, 5.71)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.85, 0.15, 0.15)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.18, 0.14)
	emat.emission_energy_multiplier = 2.0
	exit_lamp.material_override = emat
	add_child(exit_lamp)

	exit_light = OmniLight3D.new()
	exit_light.position = Vector3(0, 2.45, 5.1)
	exit_light.light_color = Color(1.0, 0.2, 0.18)
	exit_light.light_energy = 1.2
	exit_light.omni_range = 6.0
	add_child(exit_light)

	var exit_inter := Interactable.new()
	exit_inter.setup("exit_door", Vector3(2.0, 2.7, 0.85))
	exit_inter.position = Vector3(0, 1.4, 5.6)
	exit_inter.custom_prompt_fn = func(hb):
		var quota := int(cfg.get("quota", 11))
		if sorted_count < quota and not _finale_active:
			return "Locked"
		if _finale_active:
			if hb != null and hb.is_finale_box:
				return "[E] Take It Home"
			if _finale_decision == "":
				return "Deal with the box"
			return "[E] Clock Out ($%d)" % max(0, shift_pay - total_penalties)
		return "[E] Clock Out ($%d)" % max(0, shift_pay - total_penalties)
	exit_inter.used.connect(func(_i, _h): _try_exit_shift())
	add_child(exit_inter)

	# Rebuilt Industrial Trash Incinerator (riveted firebox, smokestack to ceiling, iron grate fire, stencil on door — NO floating text!)
	_make_box_solid(Vector3(4.15, 0.90, 5.36), Vector3(1.56, 1.80, 1.08), _mat_chute_steel, "walls")
	# Tapered exhaust flue rising straight into the ceiling
	_make_box_solid(Vector3(4.15, 2.20, 5.56), Vector3(0.92, 0.84, 0.72), _mat_dark_metal, "walls")
	_make_cyl_solid(Vector3(4.15, 3.60, 5.58), 0.26, 2.1, _mat_dark_metal)
	# Bottom ash drawer lip
	_make_box_solid(Vector3(4.15, 0.24, 4.82), Vector3(1.22, 0.26, 0.12), _mat_dark_metal, "walls")
	# Recessed glowing furnace firebox behind vertical iron grate bars!
	var t_glow := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.06, 0.62, 0.08)
	t_glow.mesh = tm
	t_glow.position = Vector3(4.15, 1.08, 4.81)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.95, 0.42, 0.08)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.36, 0.06)
	tmat.emission_energy_multiplier = 2.6
	t_glow.material_override = tmat
	add_child(t_glow)
	for bi in range(6):
		var bx := 3.70 + float(bi) * 0.18
		_make_box_solid(Vector3(bx, 1.08, 4.76), Vector3(0.04, 0.64, 0.05), _mat_dark_metal, "walls")
	_incin_fire_light = OmniLight3D.new()
	_incin_fire_light.position = Vector3(4.15, 1.08, 4.35)
	_incin_fire_light.light_color = Color(1.0, 0.42, 0.12)
	_incin_fire_light.light_energy = 1.4
	_incin_fire_light.omni_range = 4.5
	add_child(_incin_fire_light)

	var t_inter := Interactable.new()
	t_inter.setup("trash", Vector3(1.6, 1.85, 1.25))
	t_inter.position = Vector3(4.15, 0.98, 4.82)
	t_inter.requires_box = false
	t_inter.custom_prompt_fn = func(hb):
		if hb != null:
			return "[E / LMB] Burn"
		if not _held_report.is_empty():
			return "[E / LMB] Burn Paper"
		return ""
	t_inter.used.connect(func(_i, hb):
		if hb != null:
			_interact_trash(hb)
		elif not _held_report.is_empty():
			_held_report.clear()
			if is_instance_valid(_held_report_mesh):
				_held_report_mesh.visible = false
			AudioManager.play_sfx("res://assets/sfx/shutter_slam.wav", -10.0, 1.65)
			hud.show_toast("Burned the paper.", 1.8)
	)
	add_child(t_inter)
	if GameState.game_mode == "story":
		_build_bulletin_board()


func _build_break_shelf() -> void:
	# Sturdy industrial locker shelf (South-West corner)
	_make_box_solid(Vector3(-4.15, 0.86, 5.52), Vector3(1.5, 0.08, 0.72), _mat_chute_steel, "walls")
	_make_box_solid(Vector3(-4.82, 0.43, 5.52), Vector3(0.08, 0.86, 0.68), _mat_dark_metal, "walls")
	_make_box_solid(Vector3(-3.48, 0.43, 5.52), Vector3(0.08, 0.86, 0.68), _mat_dark_metal, "walls")

	# Detailed hollow ceramic Coffee Mug with C-handle!
	if GameState.can_show_decor() and int(GameState.upgrades.get("desk_mug", 0)) > 0:
		var mug_root := Node3D.new()
		mug_root.position = Vector3(-4.42, 0.90, 5.48)
		add_child(mug_root)

		var mug_mat := StandardMaterial3D.new()
		mug_mat.albedo_color = Color(0.76, 0.72, 0.62)  # Faded ceramic cream
		mug_mat.roughness = 0.35

		var band_mat := StandardMaterial3D.new()
		band_mat.albedo_color = Color(0.58, 0.28, 0.22)
		band_mat.roughness = 0.42

		# Bottom base disc + hollow ring walls (built from 8 thin curved segments so candies visually sit INSIDE!)
		var base := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.105
		b_cyl.bottom_radius = 0.095
		b_cyl.height = 0.03
		base.mesh = b_cyl
		base.position = Vector3(0, 0.015, 0)
		base.material_override = mug_mat
		mug_root.add_child(base)

		for si in range(8):
			var ang := float(si) * (TAU / 8.0)
			var wall := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.088, 0.21, 0.024)
			wall.mesh = wm
			wall.position = Vector3(cos(ang) * 0.095, 0.12, sin(ang) * 0.095)
			wall.rotation.y = -ang + PI * 0.5
			wall.material_override = mug_mat if si % 2 == 0 else band_mat
			mug_root.add_child(wall)

		# Ceramic C-handle on side
		var handle_top := MeshInstance3D.new()
		var hbm := BoxMesh.new()
		hbm.size = Vector3(0.06, 0.022, 0.024)
		handle_top.mesh = hbm
		handle_top.position = Vector3(-0.125, 0.17, 0)
		handle_top.material_override = mug_mat
		mug_root.add_child(handle_top)
		var handle_bot := MeshInstance3D.new()
		handle_bot.mesh = hbm
		handle_bot.position = Vector3(-0.125, 0.07, 0)
		handle_bot.material_override = mug_mat
		mug_root.add_child(handle_bot)
		var handle_side := MeshInstance3D.new()
		var hsm := BoxMesh.new()
		hsm.size = Vector3(0.022, 0.12, 0.024)
		handle_side.mesh = hsm
		handle_side.position = Vector3(-0.155, 0.12, 0)
		handle_side.material_override = mug_mat
		mug_root.add_child(handle_side)

	# Interactive Squeaky Stitched Plushie (uses shared PlushieBuilder so Hub & Endings match 100%!)
	if GameState.can_show_decor() and int(GameState.upgrades.get("desk_bobble", 0)) > 0:
		var built: Dictionary = PlushieBuilder.build("stub")
		_plushie_root = built["root"]
		_plushie_root.position = Vector3(-3.84, 0.90, 5.46)
		_plushie_root.rotation.y = PI  # Faces toward Hub!
		add_child(_plushie_root)

		var pname := GameState.get_plushie_display_name()
		if pname != "":
			# Minecraft-style floating nametag above the plushie
			var tag_lbl := Label3D.new()
			tag_lbl.text = pname
			tag_lbl.position = Vector3(0.0, 0.50, 0.0)
			tag_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag_lbl.no_depth_test = false
			tag_lbl.font = UIStyle.body_font()
			tag_lbl.font_size = 44
			tag_lbl.pixel_size = 0.0022
			tag_lbl.modulate = Color(0.96, 0.96, 0.96, 0.94)
			tag_lbl.outline_size = 12
			tag_lbl.outline_modulate = Color(0.06, 0.06, 0.07, 0.78)
			_plushie_root.add_child(tag_lbl)

		var p_inter := Interactable.new()
		p_inter.setup("plushie", Vector3(0.32, 0.44, 0.30))
		p_inter.position = Vector3(-3.84, 1.10, 5.46)
		p_inter.prompt_empty = ("[E] Hug %s" % pname) if pname != "" else "[E] Hug Plushie"
		p_inter.used.connect(func(_i, _h):
			_plush_squish_t = 0.28
			AudioManager.play_sfx("res://assets/sfx/plush_squeak.wav", -4.0, randf_range(0.92, 1.10))
			GameState.record_plush_hug()
		)
		add_child(p_inter)

	# Lv1 = full lush floor fern & broad leaves; Lv2 adds the small ivy sprout on the shelf corner!
	var plant_lvl: int = int(GameState.upgrades.get("desk_plant", 0)) if GameState.can_show_decor() else 0
	if plant_lvl > 0:
		_build_floor_plant(Vector3(-3.04, 0.0, 5.42), true)
		if plant_lvl >= 2:
			_build_table_sprout(Vector3(-4.74, 0.90, 5.56))

	# Warm amber String Lights draped along the South-West wall above the break shelf
	if GameState.can_show_decor() and int(GameState.upgrades.get("string_lights", 0)) > 0:
		_build_shelf_string_lights()

	# Framed Photo hung on the South wall right beside the Exit Door (larger wall frame!)
	if GameState.can_show_decor() and int(GameState.upgrades.get("desk_photo", 0)) > 0:
		_build_wall_photo_frame(Vector3(-1.82, 1.72, 5.91))

	# Persistent wrapped candy pile (inside mug, overflowing onto shelf and floor!)
	_candy_root = Node3D.new()
	add_child(_candy_root)
	_rebuild_candy_pile()


func _build_floor_plant(pos: Vector3, is_full_fern: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var pot_mat := StandardMaterial3D.new()
	pot_mat.albedo_color = Color(0.46, 0.31, 0.25)
	pot_mat.roughness = 0.78

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.36, 0.24, 0.19)
	rim_mat.roughness = 0.74

	var pot := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.21
	pm.bottom_radius = 0.16
	pm.height = 0.38
	pot.mesh = pm
	pot.position = Vector3(0, 0.19, 0)
	pot.material_override = pot_mat
	root.add_child(pot)

	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.23
	rm.bottom_radius = 0.22
	rm.height = 0.055
	rim.mesh = rm
	rim.position = Vector3(0, 0.37, 0)
	rim.material_override = rim_mat
	root.add_child(rim)

	var soil := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.195
	sm.bottom_radius = 0.195
	sm.height = 0.03
	soil.mesh = sm
	soil.position = Vector3(0, 0.37, 0)
	var soil_mat := StandardMaterial3D.new()
	soil_mat.albedo_color = Color(0.14, 0.10, 0.08)
	soil_mat.roughness = 0.96
	soil.material_override = soil_mat
	root.add_child(soil)

	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.24, 0.22, 0.16)
	stem_mat.roughness = 0.90

	# Build real alpha-cutout botanical leaf materials from AmbientCG LeafSet019 & LeafSet022!
	var broad_mats: Array[StandardMaterial3D] = []
	for bi in range(3):
		var bp := "res://assets/textures/leaf_broad_%d.png" % bi
		if ResourceLoader.exists(bp):
			var lm := StandardMaterial3D.new()
			lm.albedo_texture = load(bp)
			lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			lm.alpha_scissor_threshold = 0.45
			lm.cull_mode = BaseMaterial3D.CULL_DISABLED
			lm.roughness = 0.72
			broad_mats.append(lm)

	var fern_mat: StandardMaterial3D = null
	if ResourceLoader.exists("res://assets/textures/leaf_fern_frond.png"):
		fern_mat = StandardMaterial3D.new()
		fern_mat.albedo_texture = load("res://assets/textures/leaf_fern_frond.png")
		fern_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fern_mat.alpha_scissor_threshold = 0.40
		fern_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fern_mat.roughness = 0.76

	# Inner crown of weathered broad houseplant leaves (Lv1 & Lv2)
	var bcount := 8 if is_full_fern else 7
	for i in range(bcount):
		var ang := float(i) * (TAU / float(bcount)) + randf_range(-0.14, 0.14)
		var piv := Node3D.new()
		piv.position = Vector3(cos(ang) * 0.04, 0.36, sin(ang) * 0.04)
		piv.rotation = Vector3(0.0, -ang + PI * 0.5, 0.0)
		root.add_child(piv)

		var h := (0.44 + float(i % 3) * 0.08) if is_full_fern else (0.36 + float(i % 2) * 0.08)
		var qm := QuadMesh.new()
		qm.size = Vector2(h * 0.58, h)
		var leaf := MeshInstance3D.new()
		leaf.mesh = qm
		leaf.position = Vector3(0.0, h * 0.46, 0.0)
		piv.rotation.x = randf_range(0.32, 0.62)
		if not broad_mats.is_empty():
			leaf.material_override = broad_mats[i % broad_mats.size()]
		else:
			leaf.material_override = stem_mat
		piv.add_child(leaf)

	# Outer ring of arching photorealistic cypress/fern fronds on Lv2!
	if is_full_fern and fern_mat != null:
		var fcount := 9
		for fi in range(fcount):
			var ang := float(fi) * (TAU / float(fcount)) + 0.22
			var fpiv := Node3D.new()
			fpiv.position = Vector3(cos(ang) * 0.09, 0.37, sin(ang) * 0.09)
			fpiv.rotation = Vector3(0.0, -ang + PI * 0.5, 0.0)
			root.add_child(fpiv)
			var fh := 0.58 + float(fi % 2) * 0.12
			var fq := QuadMesh.new()
			fq.size = Vector2(fh * 0.48, fh)
			var fleaf := MeshInstance3D.new()
			fleaf.mesh = fq
			fleaf.position = Vector3(0.0, fh * 0.44, 0.0)
			fpiv.rotation.x = randf_range(0.68, 0.98)
			fleaf.material_override = fern_mat
			fpiv.add_child(fleaf)


func _build_table_sprout(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var pot := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.070
	pm.bottom_radius = 0.056
	pm.height = 0.125
	pot.mesh = pm
	pot.position = Vector3(0, 0.0625, 0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.52, 0.36, 0.28)
	pmat.roughness = 0.84
	pot.material_override = pmat
	root.add_child(pot)

	# Real botanical Ivy leaves from AmbientCG LeafSet017!
	var ivy_mats: Array[StandardMaterial3D] = []
	for ii in range(2):
		var ip := "res://assets/textures/leaf_ivy_%d.png" % ii
		if ResourceLoader.exists(ip):
			var im := StandardMaterial3D.new()
			im.albedo_texture = load(ip)
			im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			im.alpha_scissor_threshold = 0.45
			im.cull_mode = BaseMaterial3D.CULL_DISABLED
			im.roughness = 0.72
			ivy_mats.append(im)

	for i in range(6):
		var ang := float(i) * (TAU / 6.0) + 0.3
		var piv := Node3D.new()
		piv.position = Vector3(cos(ang) * 0.022, 0.122, sin(ang) * 0.022)
		piv.rotation = Vector3(randf_range(0.42, 0.82), -ang + PI * 0.5, 0.0)
		root.add_child(piv)
		var qm := QuadMesh.new()
		var s := randf_range(0.115, 0.155)
		qm.size = Vector2(s, s)
		var leaf := MeshInstance3D.new()
		leaf.mesh = qm
		leaf.position = Vector3(0.0, s * 0.44, 0.0)
		if not ivy_mats.is_empty():
			leaf.material_override = ivy_mats[i % ivy_mats.size()]
		piv.add_child(leaf)


func _build_wall_photo_frame(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = PI  # Flush on South wall, facing straight into Hub!
	add_child(root)

	# Real PBR wood grain from AmbientCG Wood018!
	var frame_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/wood018_color.png"):
		frame_mat.albedo_texture = load("res://assets/textures/wood018_color.png")
		if ResourceLoader.exists("res://assets/textures/wood018_normal.png"):
			frame_mat.normal_enabled = true
			frame_mat.normal_texture = load("res://assets/textures/wood018_normal.png")
		if ResourceLoader.exists("res://assets/textures/wood018_rough.png"):
			frame_mat.roughness_texture = load("res://assets/textures/wood018_rough.png")
			frame_mat.roughness = 1.0
		frame_mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	else:
		frame_mat.albedo_color = Color(0.28, 0.18, 0.12)
		frame_mat.roughness = 0.58

	var backing := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.60, 0.60, 0.032)
	backing.mesh = bm
	backing.material_override = frame_mat
	root.add_child(backing)

	# Raised wooden frame molding bars framing the photo realistically
	for bar in [
		[Vector3(0.0, 0.275, 0.024), Vector3(0.60, 0.052, 0.028)],
		[Vector3(0.0, -0.275, 0.024), Vector3(0.60, 0.052, 0.028)],
		[Vector3(-0.275, 0.0, 0.024), Vector3(0.052, 0.50, 0.028)],
		[Vector3(0.275, 0.0, 0.024), Vector3(0.052, 0.50, 0.028)],
	]:
		var m := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = bar[1]
		m.mesh = mb
		m.position = bar[0]
		m.material_override = frame_mat
		root.add_child(m)

	var mat_border := MeshInstance3D.new()
	var mbm := QuadMesh.new()
	mbm.size = Vector2(0.50, 0.50)
	mat_border.mesh = mbm
	mat_border.position = Vector3(0.0, 0.0, 0.019)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.86, 0.83, 0.77)
	bmat.roughness = 0.90
	mat_border.material_override = bmat
	root.add_child(mat_border)

	var photo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.43, 0.43)
	photo.mesh = qm
	photo.position = Vector3(0.0, 0.0, 0.022)
	var pmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/creator_pfp.png"):
		pmat.albedo_texture = load("res://assets/textures/creator_pfp.png")
	else:
		pmat.albedo_color = Color(0.76, 0.72, 0.68)
	pmat.roughness = 0.35
	photo.material_override = pmat
	root.add_child(photo)


func _build_shelf_string_lights() -> void:
	_string_bulb_mats.clear()
	var wire_mat := StandardMaterial3D.new()
	wire_mat.albedo_color = Color(0.10, 0.10, 0.11)
	wire_mat.roughness = 0.90

	var pts: Array[Vector3] = []
	var count := 9
	for i in range(count):
		var t := float(i) / float(count - 1)
		var x := lerpf(-5.12, -3.12, t)
		var sag := sin(t * PI) * 0.30
		pts.append(Vector3(x, 2.34 - sag, 5.88))

	for i in range(count):
		var p := pts[i]
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.028
		sm.height = 0.056
		sm.radial_segments = 10
		bulb.mesh = sm
		bulb.position = p + Vector3(0, -0.032, -0.01)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(1.0, 0.82, 0.48)
		bmat.emission_enabled = true
		bmat.emission = Color(1.0, 0.72, 0.34)
		bmat.emission_energy_multiplier = 2.8
		bulb.material_override = bmat
		add_child(bulb)
		_string_bulb_mats.append(bmat)

		if i < count - 1:
			var p2 := pts[i + 1]
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var d := p.distance_to(p2)
			bm.size = Vector3(d, 0.010, 0.010)
			seg.mesh = bm
			seg.position = (p + p2) * 0.5
			seg.look_at_from_position(seg.position, p2, Vector3.UP)
			seg.rotate_object_local(Vector3.UP, PI * 0.5)
			seg.material_override = wire_mat
			add_child(seg)

	_string_light_omni = OmniLight3D.new()
	_string_light_omni.position = Vector3(-4.12, 1.98, 5.45)
	_string_light_omni.light_color = Color(1.0, 0.78, 0.46)
	_string_light_omni.light_energy = 0.72
	_string_light_omni.omni_range = 3.8
	_string_light_omni.shadow_enabled = false
	add_child(_string_light_omni)


func _rebuild_candy_pile() -> void:
	if not is_instance_valid(_candy_root):
		return
	for c in _candy_root.get_children():
		c.queue_free()

	var rr := RandomNumberGenerator.new()
	rr.seed = 4242
	for i in range(GameState.candies_bought.size() + _shift_new_candies.size()):
		var raw_idx = GameState.candies_bought[i] if i < GameState.candies_bought.size() else _shift_new_candies[i - GameState.candies_bought.size()]
		var fidx: int = clampi(int(raw_idx), 0, GameState.CANDY_FLAVORS.size() - 1)
		var col: Color = GameState.CANDY_FLAVORS[fidx]["col"]

		var pos: Vector3
		var rot := Vector3(rr.randf_range(-0.35, 0.35), rr.randf_range(0, TAU), rr.randf_range(-0.35, 0.35))
		var has_mug := int(GameState.upgrades.get("desk_mug", 0)) > 0

		if i == 0:
			# Candy #1 sits front-and-center right beside the mug (impossible to miss!)
			pos = Vector3(-4.22, 0.928, 5.26)
			rot = Vector3(0.05, 0.65, 0.0)
		elif i == 1:
			# Candy #2 sits clearly visible right in front of the mug
			pos = Vector3(-4.56, 0.928, 5.28)
			rot = Vector3(0.05, -0.55, 0.0)
		elif i < 6 and has_mug:
			# Candies #3..#6 peek boldly UP over the top rim of the ceramic mug!
			var ang := float(i - 2) * (TAU / 4.0) + 0.4
			pos = Vector3(-4.42 + cos(ang) * 0.042, 1.11 + float(i - 2) * 0.018, 5.48 + sin(ang) * 0.042)
			rot = Vector3(0.55, ang, 0.35)
		elif i < 14:
			# Spilling generously across the front & top of the locker shelf!
			pos = Vector3(-4.35 + rr.randf_range(-0.38, 0.48), 0.928, 5.38 + rr.randf_range(-0.22, 0.16))
		else:
			# Overflowing onto the floor right beneath the shelf!
			pos = Vector3(-4.25 + rr.randf_range(-0.85, 0.85), 0.032, 5.0 + rr.randf_range(-0.65, 0.25))

		_spawn_wrapped_candy_mesh(pos, col, rot)


func _spawn_wrapped_candy_mesh(pos: Vector3, col: Color, rot: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation = rot
	c.scale = Vector3.ONE * 1.38  # Bigger, clearly readable shiny foil wrappers!
	_candy_root.add_child(c)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col.lightened(0.12)
	mat.metallic = 0.72
	mat.roughness = 0.14
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.14  # Faint wrapper gleam in dim light!

	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.052, 0.032, 0.036)
	core.mesh = cm
	core.material_override = mat
	c.add_child(core)

	# Pinched wrapper tails on both ends
	for sx in [-0.036, 0.036]:
		var tail := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.026, 0.018, 0.040)
		tail.mesh = tm
		tail.position = Vector3(sx, 0, 0)
		tail.rotation.z = sx * 6.0
		tail.material_override = mat
		c.add_child(tail)


func _build_hub_speaker() -> void:
	# Industrial PA intercom speaker mounted high in the Hub's NW corner, aimed toward player spawn
	var mount := Node3D.new()
	mount.position = Vector3(-5.28, 3.82, -5.36)
	mount.rotation.y = PI * 0.25
	add_child(mount)

	# Steel back bracket & vertical conduit pipe running straight into the ceiling
	var bracket := MeshInstance3D.new()
	var brm := BoxMesh.new()
	brm.size = Vector3(0.26, 0.34, 0.34)
	bracket.mesh = brm
	bracket.position = Vector3(0.0, 0.04, -0.34)
	bracket.material_override = _mat_dark_metal
	mount.add_child(bracket)

	var conduit := MeshInstance3D.new()
	var cym := CylinderMesh.new()
	cym.top_radius = 0.032
	cym.bottom_radius = 0.032
	cym.height = 0.90
	conduit.mesh = cym
	conduit.position = Vector3(0.0, 0.44, -0.18)
	conduit.material_override = _mat_metal
	mount.add_child(conduit)

	# Slanted steel PA enclosure
	var body_pivot := Node3D.new()
	body_pivot.rotation.x = 0.22
	mount.add_child(body_pivot)

	var casing := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.58, 0.42, 0.30)
	casing.mesh = cm
	casing.material_override = _mat_chute_steel
	body_pivot.add_child(casing)

	# Outer rim bezel framing the grille
	var top_lip := MeshInstance3D.new()
	var hlm := BoxMesh.new()
	hlm.size = Vector3(0.58, 0.035, 0.04)
	top_lip.mesh = hlm; top_lip.position = Vector3(0, 0.193, 0.155); top_lip.material_override = _mat_dark_metal
	body_pivot.add_child(top_lip)
	var bot_lip := MeshInstance3D.new()
	bot_lip.mesh = hlm; bot_lip.position = Vector3(0, -0.193, 0.155); bot_lip.material_override = _mat_dark_metal
	body_pivot.add_child(bot_lip)

	for sx in [-0.273, 0.273]:
		var side_lip := MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(0.035, 0.42, 0.04)
		side_lip.mesh = slm; side_lip.position = Vector3(sx, 0, 0.155); side_lip.material_override = _mat_dark_metal
		body_pivot.add_child(side_lip)

	# Recessed dark acoustic mesh backing
	var cavity := MeshInstance3D.new()
	var cavm := BoxMesh.new()
	cavm.size = Vector3(0.50, 0.34, 0.02)
	cavity.mesh = cavm
	cavity.position = Vector3(0, 0, 0.145)
	var cav_mat := StandardMaterial3D.new()
	cav_mat.albedo_color = Color(0.05, 0.055, 0.06)
	cav_mat.roughness = 0.95
	cavity.material_override = cav_mat
	body_pivot.add_child(cavity)

	# 5 crisp horizontal louver slats across the speaker grille
	for i in range(5):
		var slat := MeshInstance3D.new()
		var sltm := BoxMesh.new()
		sltm.size = Vector3(0.49, 0.026, 0.03)
		slat.mesh = sltm
		slat.position = Vector3(0, -0.11 + float(i) * 0.055, 0.162)
		slat.rotation.x = 0.25
		slat.material_override = _mat_dark_metal
		body_pivot.add_child(slat)

	# Tiny status LED in bottom-right bezel (pulses amber while Manager speaks)
	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.036, 0.022, 0.022)
	led.mesh = lm
	led.position = Vector3(0.22, -0.155, 0.168)
	_intercom_led_mat = StandardMaterial3D.new()
	_intercom_led_mat.albedo_color = Color(0.25, 0.18, 0.08)
	_intercom_led_mat.emission_enabled = true
	_intercom_led_mat.emission = Color(0.95, 0.68, 0.22)
	_intercom_led_mat.emission_energy_multiplier = 0.0
	led.material_override = _intercom_led_mat
	body_pivot.add_child(led)


func _build_rules_board() -> void:
	var frame := _make_box_solid(Vector3(-3.95, 2.08, -5.92), Vector3(2.58, 1.94, 0.08), _mat_dark_metal, "walls")
	var poster := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(2.46, 1.82)
	poster.mesh = pm
	poster.position = Vector3(0, 0, 0.048)
	var mat := StandardMaterial3D.new()
	_rules_board_mat = mat
	var rb_path := "res://assets/textures/rules_board_cb.png" if GameState.colorblind_mode else "res://assets/textures/rules_board.png"
	if ResourceLoader.exists(rb_path):
		mat.albedo_texture = load(rb_path)
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 0.18
	else:
		mat.albedo_color = Color(0.85, 0.85, 0.80)
	mat.roughness = 0.84
	poster.material_override = mat
	frame.add_child(poster)


func _apply_colorblind_mode() -> void:
	var on := GameState.colorblind_mode
	for l in _belt_cb_labels:
		if is_instance_valid(l):
			l.visible = on
	if _rules_board_mat != null:
		var rb_path := "res://assets/textures/rules_board_cb.png" if on else "res://assets/textures/rules_board.png"
		if ResourceLoader.exists(rb_path):
			var tex: Texture2D = load(rb_path)
			_rules_board_mat.albedo_texture = tex
			_rules_board_mat.emission_texture = tex


func _build_ribbed_drum(pos: Vector3) -> void:
	var drum_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/drum_metal.png"):
		drum_mat.albedo_texture = load("res://assets/textures/drum_metal.png")
	else:
		drum_mat.albedo_color = Color(0.32, 0.22, 0.18)
	drum_mat.metallic = 0.45
	drum_mat.roughness = 0.62

	var body := _make_cyl_solid(pos + Vector3(0, 0.48, 0), 0.31, 0.96, drum_mat)
	# Hollow TorusMesh perimeter rim rings (zero coplanar Z-fighting on the top lid!)
	for ry in [-0.46, -0.15, 0.15, 0.465]:
		var rim := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.292
		rm.outer_radius = 0.326
		rim.mesh = rm
		rim.position = Vector3(0, ry, 0)
		rim.scale = Vector3(1.0, 0.65, 1.0)
		rim.material_override = _mat_dark_metal
		body.add_child(rim)
	# Recessed clean steel top lid plate sitting slightly above cylinder cap (no dancing stripes!)
	var lid := MeshInstance3D.new()
	var ldm := CylinderMesh.new()
	ldm.top_radius = 0.295
	ldm.bottom_radius = 0.295
	ldm.height = 0.02
	lid.mesh = ldm
	lid.position = Vector3(0, 0.486, 0)
	lid.material_override = drum_mat
	body.add_child(lid)
	var bung := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.040
	bm.bottom_radius = 0.040
	bm.height = 0.036
	bung.mesh = bm
	bung.position = Vector3(0.14, 0.506, 0.08)
	bung.material_override = _mat_metal
	body.add_child(bung)


func _build_taped_controls_paper(pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation = Vector3(0.0, PI * 0.5, 0.035)  # Faces East (+X) from West wall, slight crooked tilt!
	add_child(holder)

	var sheet := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.86, 1.09)  # Matches 680:860 aspect ratio!
	sheet.mesh = qm
	var smat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/controls_paper.png"):
		smat.albedo_texture = load("res://assets/textures/controls_paper.png")
	else:
		smat.albedo_color = Color(0.86, 0.82, 0.74)
	if ResourceLoader.exists("res://assets/textures/paper003_normal.png"):
		smat.normal_enabled = true
		smat.normal_texture = load("res://assets/textures/paper003_normal.png")
		smat.normal_scale = 0.75
	if ResourceLoader.exists("res://assets/textures/paper003_rough.png"):
		smat.roughness_texture = load("res://assets/textures/paper003_rough.png")
		smat.roughness = 1.0
	else:
		smat.roughness = 0.92
	sheet.material_override = smat
	holder.add_child(sheet)

	# Translucent masking tape strips holding the corners to the concrete wall!
	var tape_mat := StandardMaterial3D.new()
	tape_mat.albedo_color = Color(0.82, 0.76, 0.58, 0.72)
	tape_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tape_mat.roughness = 0.55

	for tcfg in [
		[Vector3(-0.34, 0.50, 0.008), 0.58, Vector2(0.24, 0.072)],   # Top-left angled
		[Vector3(0.35, 0.49, 0.008), -0.46, Vector2(0.23, 0.072)],   # Top-right angled
		[Vector3(0.02, -0.535, 0.008), 0.06, Vector2(0.28, 0.065)],  # Bottom center
	]:
		var tape := MeshInstance3D.new()
		var tq := QuadMesh.new()
		tq.size = tcfg[2]
		tape.mesh = tq
		tape.position = tcfg[0]
		tape.rotation.z = float(tcfg[1])
		tape.material_override = tape_mat
		holder.add_child(tape)


func _build_sticky_note(pos: Vector3, rot_y: float, rot_z: float, tex_path: String) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var n := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.28)
	n.mesh = qm
	n.position = pos
	n.rotation = Vector3(0, rot_y, rot_z)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(tex_path)
	mat.roughness = 0.92
	n.material_override = mat
	add_child(n)


func _build_vent_grate(pos: Vector3, rot_y: float) -> void:
	var frame := _make_box_solid(pos, Vector3(1.5, 0.72, 0.10), _mat_dark_metal, "walls")
	frame.rotation.y = rot_y
	if ResourceLoader.exists("res://assets/textures/vent_grate.png"):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.44, 0.66)
		q.mesh = qm
		q.position = Vector3(0, 0, 0.056)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_texture = load("res://assets/textures/vent_grate.png")
		gmat.roughness = 0.6
		q.material_override = gmat
		frame.add_child(q)


func _build_architectural_details() -> void:
	# Concrete wall pilasters (solid collisions)
	for px in [-5.6, 5.6]:
		for pz in [-5.6, 5.6]:
			_make_box_solid(Vector3(px, 2.3, pz), Vector3(0.42, 4.6, 0.42), _mat_concrete_trim, "walls")

	# Overhead Hub trusses
	_make_box_solid(Vector3(0, 4.46, -2.2), Vector3(12.0, 0.30, 0.28), _mat_dark_metal, "walls")
	_make_box_solid(Vector3(0, 4.46, 2.2), Vector3(12.0, 0.30, 0.28), _mat_dark_metal, "walls")

	# Retro glowing Vending Machine in Hub South-West corner
	_build_vending_machine(Vector3(-5.12, 0.0, 3.85), PI * 0.5)

	# --- WING A (intentionally asymmetric from Wing B!) ---
	for px in [-10.0, -15.6, -19.6]:
		_make_box_solid(Vector3(px, 2.3, 7.28), Vector3(0.48, 4.6, 0.42), _mat_concrete_trim, "walls")
	for tx in [-9.5, -13.5, -17.5]:
		_make_box_solid(Vector3(tx, 4.46, 0), Vector3(0.28, 0.34, 15.0), _mat_dark_metal, "walls")
	# Hideable double-door employee lockers — 2 total (1 in Wing A, 1 in Wing B)
	_build_hideable_locker("A", Vector3(-7.6, 0.98, 6.92))
	_build_hideable_locker("B", Vector3(7.6, 0.98, 6.92))
	# Ribbed rusted steel drums clustered West of Green belt
	_build_ribbed_drum(Vector3(-18.6, 0.0, 5.8))
	_build_ribbed_drum(Vector3(-17.7, 0.0, 6.35))
	# Textured cardboard crate cluster
	_make_box_solid(Vector3(-13.2, 0.40, 6.6), Vector3(0.95, 0.80, 0.90), _mat_crate, "walls")
	_make_box_solid(Vector3(-13.1, 1.08, 6.6), Vector3(0.72, 0.56, 0.68), _mat_crate, "walls")
	# Real slatted galvanized vent grate (offset cleanly, NOT between green & yellow!)
	_build_vent_grate(Vector3(-15.8, 3.45, -7.45), 0.0)
	# Horizontal overhead rust pipe along Wing A South wall
	var pipe_a := MeshInstance3D.new()
	var pma := CylinderMesh.new()
	pma.top_radius = 0.16
	pma.bottom_radius = 0.16
	pma.height = 13.6
	pipe_a.mesh = pma
	pipe_a.rotation.z = PI * 0.5
	pipe_a.position = Vector3(-13.0, 3.85, 7.05)
	pipe_a.material_override = _mat_rust_pipe
	add_child(pipe_a)

	# --- WING B (distinct asymmetric layout!) ---
	for px in [9.2, 14.4, 19.6]:
		_make_box_solid(Vector3(px, 2.3, 7.28), Vector3(0.48, 4.6, 0.42), _mat_concrete_trim, "walls")
	for tx in [10.0, 14.8, 18.4]:
		_make_box_solid(Vector3(tx, 4.46, 0), Vector3(0.28, 0.34, 15.0), _mat_dark_metal, "walls")
	# Grounded industrial Electrical Transformer / Breaker Cabinet flush to South wall (no random red squares!)
	var cab := _make_box_solid(Vector3(13.0, 1.15, 7.22), Vector3(2.4, 2.1, 0.56), _mat_chute_steel, "walls")
	# Bottom hazard plinth base
	_make_box_solid(Vector3(13.0, 0.12, 7.20), Vector3(2.46, 0.24, 0.62), _mat_hazard, "walls")
	# Twin recessed cabinet door panels + muted grey dial meters
	for cx in [-0.58, 0.58]:
		var dp := MeshInstance3D.new()
		var dpm := BoxMesh.new()
		dpm.size = Vector3(1.02, 1.72, 0.04)
		dp.mesh = dpm
		dp.position = Vector3(cx, 0.06, -0.28)
		dp.material_override = _mat_metal
		cab.add_child(dp)
		var dial := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.28, 0.18, 0.03)
		dial.mesh = dm
		dial.position = Vector3(cx, 0.58, -0.31)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.14, 0.16, 0.15)
		dial.material_override = dmat
		cab.add_child(dial)
	# Clean slender steel conduit pipes rising straight from top of cabinet into ceiling
	for cx in [12.35, 13.0, 13.65]:
		_make_cyl_solid(Vector3(cx, 3.40, 7.30), 0.055, 2.40, _mat_rust_pipe)
		_make_box_solid(Vector3(cx, 4.55, 7.30), Vector3(0.18, 0.10, 0.18), _mat_dark_metal, "walls")
	# Single large wooden crate stack near East wall
	_make_box_solid(Vector3(18.6, 0.45, 5.6), Vector3(1.15, 0.90, 1.05), _mat_crate, "walls")
	_make_box_solid(Vector3(18.6, 1.24, 5.55), Vector3(0.86, 0.68, 0.82), _mat_crate, "walls")
	_build_ribbed_drum(Vector3(18.4, 0.0, 2.1))
	_build_vent_grate(Vector3(10.2, 3.45, -7.45), 0.0)

	# Only ONE pre-existing sticky note: pale-blue warning about Jeremy (distinct from player's yellow pad!)
	_build_sticky_note(Vector3(-2.22, 1.62, -5.96), 0.0, 0.05, "res://assets/textures/note_jeremy.png")

	# Taped Paper003 pencil-scribbled Controls sheet on the Hub West wall beside the Rules Board!
	_build_taped_controls_paper(Vector3(-5.76, 1.84, -3.72))

	# Persistent player-written yellow sticky notes
	_player_notes_root = Node3D.new()
	add_child(_player_notes_root)
	_rebuild_player_notes()


func _build_hideable_locker(lid: String, pos: Vector3) -> void:
	var locker := _make_box_solid(pos, Vector3(1.48, 1.96, 0.56), _mat_chute_steel, "walls")
	for lx in [-0.36, 0.36]:
		var dline := MeshInstance3D.new()
		var dlm := BoxMesh.new()
		dlm.size = Vector3(0.64, 1.76, 0.03)
		dline.mesh = dlm
		dline.position = Vector3(lx, 0, -0.29)
		dline.material_override = _mat_metal
		locker.add_child(dline)
		var lhandle := MeshInstance3D.new()
		var lhm := BoxMesh.new()
		lhm.size = Vector3(0.05, 0.22, 0.05)
		lhandle.mesh = lhm
		lhandle.position = Vector3(lx + (0.22 if lx < 0 else -0.22), 0.06, -0.32)
		lhandle.material_override = _mat_dark_metal
		locker.add_child(lhandle)

	# Build full enclosed 3D dark steel locker interior + front louver slats so peeking is completely boxed in!
	var slat_root := Node3D.new()
	slat_root.position = Vector3(pos.x, 0.0, pos.z - 0.68)
	slat_root.visible = false
	add_child(slat_root)
	var slat_mat := StandardMaterial3D.new()
	slat_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slat_mat.albedo_color = Color(0.015, 0.015, 0.018)
	# Front louver bars (eye-level viewing slits stay open!)
	for sy in [0.55, 1.18, 1.38, 1.56, 1.74, 1.90]:
		var sbar := MeshInstance3D.new()
		var sbm := BoxMesh.new(); sbm.size = Vector3(1.16, 0.90 if sy < 1.0 else 0.078, 0.04)
		sbar.mesh = sbm; sbar.position = Vector3(0.0, sy, 0.0); sbar.material_override = slat_mat
		slat_root.add_child(sbar)
	# Front frame side strips
	for sx in [-0.46, 0.46]:
		var side := MeshInstance3D.new()
		var sbm2 := BoxMesh.new(); sbm2.size = Vector3(0.26, 2.02, 0.04)
		side.mesh = sbm2; side.position = Vector3(sx, 1.01, 0.0); side.material_override = slat_mat
		slat_root.add_child(side)
	# Enclosed left & right side walls packing the camera snugly inside (no open factory leak when turning!)
	for wx in [-0.44, 0.44]:
		var wside := MeshInstance3D.new()
		var wsm := BoxMesh.new(); wsm.size = Vector3(0.06, 2.06, 0.92)
		wside.mesh = wsm; wside.position = Vector3(wx, 1.03, 0.42); wside.material_override = slat_mat
		slat_root.add_child(wside)
	# Back wall, ceiling & floor
	var wback := MeshInstance3D.new()
	var wbm := BoxMesh.new(); wbm.size = Vector3(0.96, 2.06, 0.06)
	wback.mesh = wbm; wback.position = Vector3(0.0, 1.03, 0.85); wback.material_override = slat_mat
	slat_root.add_child(wback)
	var wtop := MeshInstance3D.new()
	var wtm := BoxMesh.new(); wtm.size = Vector3(0.96, 0.06, 0.92)
	wtop.mesh = wtm; wtop.position = Vector3(0.0, 1.98, 0.42); wtop.material_override = slat_mat
	slat_root.add_child(wtop)
	var wbot := MeshInstance3D.new()
	var wfm := BoxMesh.new(); wfm.size = Vector3(0.96, 0.06, 0.92)
	wbot.mesh = wfm; wbot.position = Vector3(0.0, 0.04, 0.42); wbot.material_override = slat_mat
	slat_root.add_child(wbot)

	var li := Interactable.new()
	li.setup("locker", Vector3(1.56, 2.02, 1.15), lid)
	li.position = Vector3(pos.x, pos.y, pos.z - 0.24)
	var id_copy := lid
	li.custom_prompt_fn = func(_hb: BoxItem):
		if player.in_locker and _in_locker_id == id_copy:
			return "[E] Exit Locker"
		if player.in_locker:
			return ""
		return "[E] Hide"
	li.used.connect(func(_i, _hb): _toggle_locker(id_copy))
	add_child(li)
	_locker_data[lid] = {
		"inside": Vector3(pos.x, 0.05, pos.z - 0.34),
		"outside": Vector3(pos.x, 0.05, pos.z - 1.08),
		"slats": slat_root,
	}


func _toggle_locker(lid: String) -> void:
	if not _locker_data.has(lid):
		return
	if player.in_locker and _in_locker_id == lid:
		(_locker_data[lid]["slats"] as Node3D).visible = false
		_in_locker_id = ""
		player.exit_locker(_locker_data[lid]["outside"])
	elif not player.in_locker:
		if player.held_box != null:
			hud.show_toast("I need to drop the box.", 1.8)
			AudioManager.play_sfx(AudioManager.REJECT_SFX, -10.0)
			return
		_in_locker_id = lid
		(_locker_data[lid]["slats"] as Node3D).visible = true
		player.enter_locker(_locker_data[lid]["inside"], 0.0)


func _build_monsters() -> void:
	chute_monster = ChuteMonster.new()
	chute_monster.position = Vector3(0, 0, -5.32)
	chute_monster.grace_duration = float(cfg.get("chute_grace", 12.0))
	chute_monster.active = bool(cfg.get("chute_enabled", true))
	chute_monster.grabbed_player.connect(_on_chute_grabbed_cinematic)
	chute_monster.ate_box.connect(_on_chute_monster_ate_box)
	add_child(chute_monster)

	belt_monster = BeltMonster.new()
	belt_monster.killed_player.connect(_on_hound_killed_cinematic)
	add_child(belt_monster)

	jeremy = JeremyMonster.new()
	jeremy.touched_player.connect(_on_jeremy_touched)
	add_child(jeremy)

	jeremy_shadow = JeremyShadow.new()
	add_child(jeremy_shadow)

	pink_anomaly = PinkAnomaly.new()
	pink_anomaly.caught_player.connect(_on_anomaly_caught_cinematic)
	pink_anomaly.escaped_to_chute.connect(_on_anomaly_escaped_to_chute)
	pink_anomaly.killed_by_decon.connect(_on_anomaly_killed_by_decon)
	add_child(pink_anomaly)

	# Long obsidian tendril skewer mesh shown during the 22s impale death cam!
	_spike_mesh = MeshInstance3D.new()
	var spm := CylinderMesh.new()
	spm.top_radius = 0.02; spm.bottom_radius = 0.22; spm.height = 14.0
	_spike_mesh.mesh = spm
	var spmat := StandardMaterial3D.new()
	spmat.albedo_color = Color(0.015, 0.012, 0.018); spmat.roughness = 0.14; spmat.metallic = 0.35
	_spike_mesh.material_override = spmat
	_spike_mesh.visible = false
	add_child(_spike_mesh)


func _spawn_player_and_hud() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 2.4)
	player.rotation.y = 0.0
	add_child(player)

	hud = GameHUD.new()
	add_child(hud)

	player.interaction_changed.connect(hud.set_prompt)
	player.interacted_target.connect(_on_player_interacted)
	player.radiation_killed.connect(func(): _trigger_game_over("EXPOSURE", "You held it too long."))
	player.heat_killed.connect(func(): _trigger_game_over("BURNED", "HOT-03 wasn't bluffing."))
	player.box_dropped_on_floor.connect(func(b: BoxItem):
		if b.box_type == "pink":
			hud.show_toast("WAIT...", 0.5, Color(1.0, 0.3, 0.75))
	)

	hud.briefing_finished.connect(func():
		briefing_done = true
		player.controls_locked = false
		player.capture_mouse()
		_spawn_chute_box()
	)
	hud.note_submitted.connect(_on_note_submitted)
	hud.note_cancelled.connect(func():
		player.controls_locked = false
		player.capture_mouse()
	)
	hud.report_closed.connect(func():
		player.controls_locked = false
		player.capture_mouse()
	)
	hud.resume_requested.connect(_toggle_pause)
	hud.restart_night_requested.connect(func():
		get_tree().paused = false
		GameState.clear_dream_snapshot()
		get_tree().change_scene_to_file("res://scenes/game_level.tscn")
	)
	hud.return_menu_requested.connect(func():
		get_tree().paused = false
		GameState.clear_dream_snapshot()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)


func _setup_events() -> void:
	_scheduled_events.clear()
	var dur: float = 480.0 if GameState.game_mode == "relax" else float(cfg.get("shift_duration", 210.0))

	var lo_count: int = int(cfg.get("lights_out_count", 0))
	for i in range(lo_count):
		_scheduled_events.append({"id": "lights_out_%d" % i, "type": "lights_out", "at": dur * (0.26 + float(i) * 0.30)})

	var rush_count: int = int(cfg.get("rush_count", 0))
	for i in range(rush_count):
		_scheduled_events.append({"id": "rush_%d" % i, "type": "rush", "at": dur * (0.28 + float(i) * 0.28)})

	var jam_count: int = int(cfg.get("jam_count", 0))
	for i in range(jam_count):
		var frac := (float(i) + 1.0) / (float(jam_count) + 1.0)
		var at_t := dur * lerpf(0.16, 0.84, frac) + randf_range(-5.0, 5.0)
		_scheduled_events.append({"id": "jam_%d" % i, "type": "jam", "at": clampf(at_t, 18.0, dur - 24.0)})

	var rev_count: int = int(cfg.get("reverse_count", 0))
	for i in range(rev_count):
		var frac := (float(i) + 1.0) / (float(rev_count) + 1.0)
		var at_t := dur * lerpf(0.22, 0.78, frac) + randf_range(-6.0, 6.0)
		_scheduled_events.append({"id": "reverse_%d" % i, "type": "reverse", "at": clampf(at_t, 24.0, dur - 35.0)})

	var lock_count: int = int(cfg.get("lockdown_count", 0))
	for i in range(lock_count):
		var frac := (float(i) + 1.0) / (float(lock_count) + 1.0)
		var at_t := dur * lerpf(0.26, 0.76, frac) + randf_range(-5.0, 5.0)
		_scheduled_events.append({"id": "lockdown_%d" % i, "type": "lockdown", "at": clampf(at_t, 30.0, dur - 28.0)})

	_belt_monster_timer = float(cfg.get("belt_monster_interval", 50.0)) * randf_range(0.55, 0.85)


func _is_exit_time_open() -> bool:
	if GameState.game_mode == "relax":
		return true
	# Door unlocks immediately once quota is met!
	return sorted_count >= int(cfg.get("quota", 11))


func _rebuild_player_notes() -> void:
	if _player_notes_root == null:
		return
	for c in _player_notes_root.get_children():
		c.queue_free()
	if not GameState.can_show_decor():
		return

	for i in range(GameState.player_notes.size()):
		var entry = GameState.player_notes[i]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var pa: Array = entry.get("pos", [0.0, 1.5, -5.0])
		var na: Array = entry.get("normal", [0.0, 0.0, 1.0])
		var pos := Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
		var nrm := Vector3(float(na[0]), float(na[1]), float(na[2])).normalized()
		var rz: float = float(entry.get("rot_z", 0.0))
		var txt: String = str(entry.get("text", ""))
		_spawn_player_note_mesh(i, pos, nrm, rz, txt)


func _spawn_player_note_mesh(idx: int, pos: Vector3, normal: Vector3, rot_z: float, txt: String) -> void:
	var holder := Node3D.new()
	holder.position = pos
	# Aim local +Z straight out along wall normal
	holder.look_at_from_position(pos, pos + normal, Vector3.UP)
	# Default look_at aligns -Z toward target, so flip PI around Y to bring +Z outward
	holder.rotate_object_local(Vector3.UP, PI)
	holder.rotate_object_local(Vector3.FORWARD, rot_z)
	_player_notes_root.add_child(holder)

	# Render the sticky note + wrapped text inside a 256x256 clipped SubViewport
	# so text is physically 100% contained inside the paper margins (never spills out!).
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	holder.add_child(vp)

	var bg := ColorRect.new()
	bg.color = Color(0.87, 0.79, 0.44)
	bg.size = Vector2(256, 256)
	vp.add_child(bg)

	var strip := ColorRect.new()
	strip.color = Color(0.73, 0.65, 0.30)
	strip.size = Vector2(256, 30)
	vp.add_child(strip)

	var txt_lbl := Label.new()
	txt_lbl.text = txt
	txt_lbl.position = Vector2(18, 40)
	txt_lbl.size = Vector2(220, 198)
	txt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_lbl.clip_text = true
	txt_lbl.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT
	txt_lbl.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_TOP
	txt_lbl.add_theme_font_override("font", UIStyle.hand_font())
	txt_lbl.add_theme_font_size_override("font_size", 28)
	txt_lbl.add_theme_color_override("font_color", Color(0.10, 0.09, 0.08))
	vp.add_child(txt_lbl)

	var paper := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.28)
	paper.mesh = qm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = vp.get_texture()
	pmat.roughness = 0.94
	paper.material_override = pmat
	holder.add_child(paper)

	# Interactable to peel/remove the note
	var p_inter := Interactable.new()
	p_inter.setup("player_note", Vector3(0.30, 0.30, 0.14), str(idx))
	p_inter.prompt_empty = "[E] Peel Note"
	var idx_copy := idx
	p_inter.used.connect(func(_i, _h):
		GameState.remove_player_note(idx_copy)
		AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -12.0, 1.8)
		_rebuild_player_notes()
	)
	holder.add_child(p_inter)


func _try_open_note_writer() -> void:
	if not GameState.can_show_decor() or int(GameState.upgrades.get("sticky_pad", 0)) <= 0:
		hud.show_toast("Buy Sticky Notes in the Shop first.", 2.2)
		return
	if GameState.player_notes.size() >= GameState.MAX_PLAYER_NOTES:
		hud.show_toast("Max %d notes placed. Peel one with [E]." % GameState.MAX_PLAYER_NOTES, 2.5)
		return
	if player == null or player.camera == null:
		return
	var cam := player.camera
	var from := cam.global_position
	var to := from - cam.global_basis.z * 3.8
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		hud.show_toast("Move closer to a wall.", 1.6)
		return
	var nrm: Vector3 = hit["normal"]
	if absf(nrm.y) > 0.45:
		hud.show_toast("Aim at a wall to stick a note.", 1.6)
		return
	_pending_note_pos = hit["position"] + nrm * 0.015
	_pending_note_normal = nrm.normalized()
	player.controls_locked = true
	player.release_mouse()
	hud.open_note_editor()


func _on_note_submitted(txt: String) -> void:
	var rz := randf_range(-0.08, 0.08)
	var added_idx := GameState.add_player_note(_pending_note_pos, _pending_note_normal, rz, txt)
	if added_idx >= 0:
		_rebuild_player_notes()
		AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -10.5, 1.65)
	player.controls_locked = false
	player.capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if hud.is_note_editor_active() or hud.is_report_viewer_active():
		return
	if event.is_action_pressed("pause") and briefing_done and not _shift_closing:
		_toggle_pause()
		return
	if event is InputEventKey and event.pressed and not event.echo and not _shift_closing:
		if event.keycode == KEY_N and briefing_done and not get_tree().paused:
			_try_open_note_writer()
			return
		# Arc Swatter: [Q] after buying it in the shop
		if briefing_done and not get_tree().paused:
			if event.keycode == KEY_Q and GameState.has_arc_swatter():
				_toggle_or_swing_swatter()
				return
	if event.is_action_pressed("drop") and not _held_report.is_empty() and briefing_done and not get_tree().paused and not _shift_closing:
		_drop_held_report()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _swatter_equipped and briefing_done and not get_tree().paused and not _shift_closing:
		_swing_swatter()


func _toggle_pause() -> void:
	is_paused = not is_paused
	get_tree().paused = is_paused
	hud.set_paused(is_paused)
	if is_paused:
		player.release_mouse()
	else:
		player.capture_mouse()


func _process(delta: float) -> void:
	if is_paused or _shift_closing or not briefing_done:
		return

	elapsed_time += delta
	var dur: float = float(cfg.get("shift_duration", 340.0))
	var quota: int = int(cfg.get("quota", 16))
	var quota_met := sorted_count >= quota
	var exit_open := _is_exit_time_open()
	var clock_str := ""
	var night_title := "NIGHT %d" % int(cfg["night"])

	if GameState.game_mode == "relax":
		night_title = "RELAX"
		clock_str = "ENDLESS"
		if sorted_count >= 25:
			GameState.unlock_achievement("zen_sorter")
		if is_instance_valid(clock_south_label_3d):
			clock_south_label_3d.text = "RELAX"
		if is_instance_valid(clock_south_glow):
			clock_south_glow.light_energy = 0.45
		hud.update_stats(night_title, clock_str, sorted_count, quota, 0, false, true, true, wrong_count + damaged_count)
	elif GameState.game_mode == "rush":
		night_title = "RUSH"
		var rem := maxf(0.0, dur - elapsed_time)
		if rem <= 0.0 and not quota_met:
			_trigger_game_over("FIRED", "Time expired (%d / %d)." % [sorted_count, quota])
			return
		var mins := int(rem) / 60
		var secs := int(rem) % 60
		clock_str = "--:--" if quota_met else "%d:%02d" % [mins, secs]
		if is_instance_valid(clock_south_label_3d):
			clock_south_label_3d.text = "" if quota_met else clock_str
		if is_instance_valid(clock_south_glow):
			clock_south_glow.light_energy = 0.0 if quota_met else 0.75
		hud.update_stats(night_title, clock_str, sorted_count, quota, 0, quota_met, exit_open, true, wrong_count + damaged_count)
	else:
		if elapsed_time >= dur:
			elapsed_time = dur
			# Only get fired if quota was NOT met; once quota is done, you can stay as long as you like!
			if sorted_count < quota:
				_trigger_game_over("FIRED", "%02d:00. Quota missed (%d / %d)." % [int(cfg.get("end_hour", 6)), sorted_count, quota])
				return
		# Dynamic hour-wise shift clock (22:00 -> 23:00 -> 00:00 -> ... -> 06:00)
		var pct := clampf(elapsed_time / dur, 0.0, 1.0)
		var total_hrs: int = (int(cfg.get("end_hour", 6)) - int(cfg.get("start_hour", 22)) + 24) % 24
		if total_hrs <= 0:
			total_hrs = 8
		var whole_hours := mini(total_hrs - 1, int(pct * float(total_hrs)))
		var hr := (int(cfg.get("start_hour", 22)) + whole_hours) % 24
		clock_str = "--:--" if quota_met else "%02d:00" % hr
		if is_instance_valid(clock_south_label_3d):
			clock_south_label_3d.text = "" if quota_met else clock_str
		if is_instance_valid(clock_south_glow):
			clock_south_glow.light_energy = 0.0 if quota_met else 0.65
		hud.update_stats(night_title, clock_str, sorted_count, quota, max(0, shift_pay - total_penalties), quota_met, exit_open)

	# Radiation / Orange HOT-03 heat warning overlay feedback
	var rad_ratio := 0.0
	if is_instance_valid(player.held_box):
		rad_ratio = maxf(player.held_box.get_radiation_ratio(), player.held_box.get_heat_ratio())
	hud.set_radiation_level(rad_ratio)

	# Events (no blackout or hound during Pink Anomaly containment lockdown!)
	var lockdown_on := pink_anomaly.is_active
	for ev in _scheduled_events:
		if not events_done.has(ev["id"]) and elapsed_time >= float(ev["at"]):
			if lockdown_on and str(ev["type"]) == "lights_out":
				continue
			events_done.append(ev["id"])
			_fire_event(ev["type"])

	# Chute spawning — STOP immediately once quota is met OR during Pink Anomaly lockdown!
	if sorted_count >= quota or lockdown_on or _finale_active:
		if sorted_count >= quota and not _finale_active and GameState.game_mode == "story" and int(cfg.get("night", 1)) >= GameState.MAX_NIGHT:
			_start_finale_sequence(false)
		rush_queue = 0
	elif rush_queue > 0:
		rush_timer -= delta
		if rush_timer <= 0.0:
			rush_timer = 2.1
			rush_queue -= 1
			_spawn_chute_box()
	elif not is_blackout:
		chute_spawn_timer -= delta
		if chute_spawn_timer <= 0.0:
			chute_spawn_timer = randf_range(float(cfg.get("spawn_min", 8.5)), float(cfg.get("spawn_max", 13.0)))
			_spawn_chute_box()

	# Chute monster (paused during blackout & Pink Anomaly lockdown!)
	chute_monster.paused_by_blackout = is_blackout or lockdown_on
	chute_monster.tick_monster(delta, _is_chute_full(), _get_oldest_chute_slot(), player.global_position)

	# Belt hound (never overlaps with Lights Out, imminent blackout, or Pink Anomaly!)
	if bool(cfg.get("belt_monster_enabled", false)):
		if not belt_monster.is_present:
			if not is_blackout and not lockdown_on and not _is_blackout_imminent(18.0):
				_belt_monster_timer -= delta
				if _belt_monster_timer <= 0.0:
					_belt_monster_timer = float(cfg.get("belt_monster_interval", 48.0)) * randf_range(0.85, 1.2)
					_try_spawn_belt_monster()
		else:
			belt_monster.tick_monster(delta, player.global_position, false)
			if belt_monster.is_lunging:
				# Cinematic hound kill camera tracks its jump & floor slam even if player wasn't looking!
				player.start_death_cam(belt_monster.global_position + Vector3(0, 0.25, 0), 48.0, Vector3.ZERO, false, 16.0)
				player.add_shake(0.24)

	# Auto-open Pink Box timer when holding the rare haunted box (starts Night 4+, max once per shift!)
	if _armed_pink_box != null:
		if not is_instance_valid(_armed_pink_box) or player.held_box != _armed_pink_box:
			_armed_pink_box = null
		else:
			_armed_pink_timer -= delta
			_armed_pink_rattle_cd -= delta
			if _armed_pink_rattle_cd <= 0.0:
				_armed_pink_rattle_cd = 0.65
				AudioManager.play_sfx("res://assets/sfx/anomaly_rattle.wav", -3.0, randf_range(0.92, 1.15))
				player.add_shake(0.06)
			if _armed_pink_timer <= 0.0:
				_trigger_auto_open_breach(_armed_pink_box)

	# Jeremy doorway-peek early scare (quiet Night 2 tease, loud Night 3+ jumpscare!)
	_update_jeremy_peek(delta)

	# Static Bugs buzzing from the Backrooms + Arc Swatter animation!
	_update_static_bugs_and_swatter(delta)

	# Pink Anomaly smart containment hunt tick + dynamic proximity heartbeat!
	if pink_anomaly.is_active:
		pink_anomaly.tick_anomaly(delta, player.global_position, player.in_locker, player.flashlight_on, player.inside_vent, doors)
		var adist := pink_anomaly.get_min_door_dist(player.global_position)
		var fear := clampf(1.0 - (adist / 15.0), 0.0, 1.0)
		hud.set_danger_level(clampf(fear * 0.92, 0.18, 0.92))
		player.monster_proximity = 0.85
		_heartbeat_cd -= delta
		if _heartbeat_cd <= 0.0:
			_heartbeat_cd = lerpf(1.05, 0.36, fear * fear)
			AudioManager.play_sfx("res://assets/sfx/pink_heartbeat_tap.wav", lerpf(-11.0, 1.5, fear), lerpf(0.92, 1.24, fear))
			if adist < 5.2:
				player.add_shake(0.015 * fear)
	else:
		_heartbeat_cd = 0.15
		# Jeremy
		var pfwd := -player.global_transform.basis.z
		var jeremy_prox := jeremy.tick_jeremy(delta, player.global_position, pfwd)
		player.monster_proximity = maxf(jeremy_prox, 0.45 if belt_monster.is_present else 0.0)
		hud.set_danger_level(jeremy_prox)

	# (Phantom chute beeps removed so every sound stays trustworthy and readable!)

	# Timed hold-E belt jam repair & vent unscrewing
	_update_belt_repair(delta)
	_update_vents(delta)

	# Spawn the rusted Screwdriver from the chute once on Night 4+ if the player doesn't own it yet!
	if not _has_screwdriver_now() and not _screwdriver_spawned and int(cfg.get("night", 1)) >= 4 and elapsed_time >= 22.0:
		_spawn_screwdriver_pickup()

	# Spawn organic S.O.R.T. field reports early — BEFORE the player faces each threat!
	if GameState.game_mode == "story" and not _report_spawned_this_night:
		var nn := int(cfg.get("night", 1))
		if nn == 2 and elapsed_time >= 8.0:
			_report_spawned_this_night = true
			_spawn_night_report(2)
		elif nn == 3 and elapsed_time >= 3.0:
			_report_spawned_this_night = true
			_spawn_night_report(3)
		elif nn == 4 and elapsed_time >= 4.0:
			_report_spawned_this_night = true
			_spawn_night_report(4)

	# Automatic doors & decontamination updates
	_update_doors_and_decon(delta)
	_update_levers(delta)
	_update_belts(delta)
	_update_lights(delta)


func _update_doors_and_decon(delta: float) -> void:
	for wing in doors.keys():
		var d: Dictionary = doors[wing]
		var panel: StaticBody3D = d["panel"]
		var door_pos: Vector3 = d["closed_pos"]
		var dist_to_door := Vector2(player.global_position.x - door_pos.x, player.global_position.z - door_pos.z).length()

		var decon_t := float(d["decon_timer"])
		var lock_t := float(d.get("lockdown_timer", 0.0))
		if decon_t > 0.0:
			decon_t = maxf(0.0, decon_t - delta)
			d["decon_timer"] = decon_t
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
			(d["decon_light"] as OmniLight3D).light_energy = lerpf(1.2, 4.2, pulse)
			(d["gas_mesh"] as MeshInstance3D).visible = true
			_set_lamp_color(d["decon_lamp"], Color(1.0, 0.25, 0.12))
			if decon_t <= 0.0:
				(d["decon_light"] as OmniLight3D).light_energy = 0.0
				(d["gas_mesh"] as MeshInstance3D).visible = false
				d["sealed"] = false if (lock_t <= 0.0 and (wing == "A" or bool(cfg.get("wing_b_open", true)))) else true
				if belt_monster.is_present and belt_monster.target_wing == wing:
					belt_monster.banish()
					GameState.unlock_achievement("pest_control")
				_set_lamp_color(d["decon_lamp"], Color(0.2, 0.92, 0.3) if not d["sealed"] else Color(0.95, 0.22, 0.18))
		elif lock_t > 0.0:
			if is_blackout:
				d["lockdown_timer"] = 0.0
				d["lockdown_gap"] = false
				d["sealed"] = false if (wing == "A" or bool(cfg.get("wing_b_open", true))) else true
			else:
				lock_t = maxf(0.0, lock_t - delta)
				d["lockdown_timer"] = lock_t
				var lp := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.010)
				_set_lamp_color(d["decon_lamp"], Color(1.0, 0.0, 0.0).lerp(Color(0.32, 0.0, 0.0), lp))
				if lock_t <= 0.0:
					d["lockdown_gap"] = false
					d["sealed"] = false if (wing == "A" or bool(cfg.get("wing_b_open", true))) else true
					_set_lamp_color(d["decon_lamp"], Color(0.0, 1.0, 0.0))
					hud.show_status_banner("Wing %s Door Online" % wing, 2.2, Color(0.0, 1.0, 0.0))
		else:
			_set_lamp_color(d["decon_lamp"], Color(0.2, 0.92, 0.3) if not d["sealed"] else Color(0.95, 0.22, 0.18))

		# Automatic doors open for BOTH the player AND the Pink Anomaly (never if sealed/decon!)
		var anom_dist := 999.0
		if pink_anomaly.is_active and pink_anomaly.visible:
			anom_dist = pink_anomaly.get_min_door_dist(door_pos)
		var should_open: bool = (not d["sealed"]) and (is_blackout or dist_to_door < 2.75 or anom_dist < 2.75)
		if should_open != bool(d["is_open"]):
			d["is_open"] = should_open
			AudioManager.play_sfx_3d("res://assets/sfx/door_slide.wav", door_pos, self, -8.0, 18.0, 1.0 if should_open else 0.92)

		var target_pos: Vector3 = d["open_pos"] if d["is_open"] else d["closed_pos"]
		# Randomized half-jammed crouch gap (bottom sits at y=1.10m so crouching at 0.88m clears cleanly!)
		if (not d["is_open"]) and float(d.get("lockdown_timer", 0.0)) > 0.0 and bool(d.get("lockdown_gap", false)):
			var cp: Vector3 = d["closed_pos"]
			target_pos = Vector3(cp.x, 2.64, cp.z)
		panel.position = panel.position.lerp(target_pos, delta * 6.0)


func _find_nearest_lamp(pos: Vector3) -> OmniLight3D:
	var best: OmniLight3D = null
	var best_d := 999.0
	for grp in [hub_lights, wing_a_lights, wing_b_lights]:
		for l in grp:
			if is_instance_valid(l):
				var dl: float = (l as OmniLight3D).global_position.distance_to(pos)
				if dl < best_d:
					best_d = dl
					best = l as OmniLight3D
	return best


func _pick_shadow_spot() -> Vector3:
	var pp := player.global_position
	var cam_fwd := -player.camera.global_transform.basis.z
	cam_fwd.y = 0.0
	cam_fwd = cam_fwd.normalized() if cam_fwd.length() > 0.01 else Vector3.FORWARD
	var wing_b_open := bool(cfg.get("wing_b_open", true))

	# ONLY the dark Wing A & Wing B corners (NO lit Hub spots!)
	var wing_a_spots: Array[Vector3] = [
		Vector3(-18.25, 0.0, 5.45),   # Wing A far SW corner (barrels / vent)
		Vector3(-18.35, 0.0, -5.20),  # Wing A far NW corner (Green belt tunnel)
		Vector3(-7.70, 0.0, -5.45),   # Wing A NE corner (Yellow belt tunnel)
		Vector3(-7.65, 0.0, 5.55),    # Wing A SE corner (inside doorway)
	]
	var wing_b_spots: Array[Vector3] = [
		Vector3(18.25, 0.0, 5.45),    # Wing B far SE corner (crates / pink belt)
		Vector3(18.35, 0.0, -5.20),   # Wing B far NE corner (Pink belt tunnel)
		Vector3(7.70, 0.0, 5.55),     # Wing B SW corner (locker wall)
		Vector3(7.65, 0.0, -5.45),    # Wing B NW corner (breaker wall)
	]

	var cands: Array[Vector3] = []
	# Prefer the wing the player is currently inside (or either open wing when in Hub!)
	if pp.x < -5.8:
		cands.append_array(wing_a_spots)
	elif pp.x > 5.8 and wing_b_open:
		cands.append_array(wing_b_spots)
	else:
		cands.append_array(wing_a_spots)
		if wing_b_open:
			cands.append_array(wing_b_spots)

	var good: Array[Vector3] = []
	var fallback: Vector3 = cands[0]
	var worst_dot := 999.0
	for c in cands:
		var to_c := Vector3(c.x - pp.x, 0.0, c.z - pp.z)
		var dist := to_c.length()
		if dist < 4.5:
			continue
		var dt := cam_fwd.dot(to_c / dist)
		if dt < worst_dot:
			worst_dot = dt
			fallback = c
		if dt < 0.40:
			good.append(c)
	if not good.is_empty():
		return good[randi() % good.size()]
	return fallback


func _start_jeremy_peek(_wing: String = "") -> void:
	if jeremy_shadow == null:
		return
	var spot := _pick_shadow_spot()
	_peek_active = true
	_peek_phase = "watch"
	_peek_t = 0.0
	_peek_seen = false
	jeremy_shadow.appear_at(spot, player.global_position, false)
	# Subtle environmental shift: dim only the single corner lamp & play faint pressure hum
	_peek_lamp = _find_nearest_lamp(spot)
	if is_instance_valid(_peek_lamp):
		_peek_lamp_orig_e = _peek_lamp.light_energy
		_peek_lamp.light_energy = _peek_lamp_orig_e * 0.38
	AudioManager.play_sfx_3d("res://assets/sfx/dread_presence.wav", spot + Vector3(0.0, 1.8, 0.0), self, -8.5, 18.0, 1.0)


func _end_jeremy_peek() -> void:
	if is_instance_valid(_peek_lamp):
		_peek_lamp.light_energy = _peek_lamp_orig_e
	_peek_lamp = null
	_peek_active = false
	_peek_phase = "watch"
	_peek_seen = false
	if jeremy_shadow:
		jeremy_shadow.hide_instant()


func _update_jeremy_peek(delta: float) -> void:
	if _peek_active:
		if is_blackout or pink_anomaly.is_active or jeremy.is_active or _finale_active:
			_end_jeremy_peek()
			return
		_peek_t += delta
		jeremy_shadow.face_target(player.global_position)

		if _peek_phase == "watch":
			# Subtle barely-noticeable lamp dip tremor in that corner
			if is_instance_valid(_peek_lamp) and randf() < 0.08:
				_peek_lamp.light_energy = _peek_lamp_orig_e * randf_range(0.28, 0.44)
			var cam_fwd := -player.camera.global_transform.basis.z
			var to_eyes := jeremy_shadow.get_eye_center() - player.camera.global_position
			var dist := to_eyes.length()
			# Stay completely still watching until the player actually catches him in view!
			if _peek_t > 0.6 and dist > 0.5 and (cam_fwd.dot(to_eyes / dist) > 0.80 or dist < 3.4):
				_peek_seen = true
				_peek_phase = "hold"
				_peek_t = 0.0

		elif _peek_phase == "hold":
			# Unnerving still beat: he does NOT flinch when you look at him
			if is_instance_valid(_peek_lamp):
				_peek_lamp.light_energy = _peek_lamp_orig_e * 0.30
			if _peek_t >= 0.85:
				_peek_phase = "blink_off"
				_peek_t = 0.0
				if is_instance_valid(_peek_lamp):
					_peek_lamp.light_energy = 0.02
				AudioManager.play_sfx_3d("res://assets/sfx/lamp_snap_off.wav", jeremy_shadow.global_position + Vector3(0.0, 2.2, 0.0), self, -6.5, 18.0, randf_range(0.92, 1.06))
				jeremy_shadow.hide_instant()

		elif _peek_phase == "blink_off":
			# Lamp stays dead for a split second — when it comes back on, he's simply gone
			if _peek_t >= 0.22:
				_end_jeremy_peek()

		else:
			if is_instance_valid(_peek_lamp):
				_peek_lamp.light_energy = lerpf(_peek_lamp.light_energy, _peek_lamp_orig_e, minf(1.0, delta * 3.0))
			if _peek_t >= 1.1:
				_end_jeremy_peek()
		return

	# Well-paced Story Mode sighting schedule across dark Wing A & Wing B corners:
	# Night 1: 0 | Night 2: 1 | Nights 3-5: 2 | Nights 6-7: 3 (min ~85-100s apart!)
	if GameState.game_mode != "story":
		return
	var night_n := int(cfg.get("night", 1))
	var max_sightings := 0 if night_n < 2 else (1 if night_n == 2 else (2 if night_n <= 5 else 3))
	if _sightings_used >= max_sightings or elapsed_time < _sighting_next_at:
		return
	if is_blackout or pink_anomaly.is_active or jeremy.is_active or _finale_active:
		return
	if player.in_locker or player.inside_vent:
		return
	# Trigger when entering/working inside Wing A or Wing B (never the bright Hub!)
	if absf(player.global_position.x) > 6.6:
		_sightings_used += 1
		_sighting_next_at = elapsed_time + (100.0 if night_n <= 4 else 85.0) + randf_range(0.0, 28.0)
		_start_jeremy_peek()


func _update_levers(delta: float) -> void:
	if _shutter_anim_t > 0.0:
		_shutter_anim_t = maxf(0.0, _shutter_anim_t - delta)
		shutter_lever_pivot.rotation.x = lerpf(shutter_lever_pivot.rotation.x, 0.68, delta * 14.0)
	else:
		shutter_lever_pivot.rotation.x = lerpf(shutter_lever_pivot.rotation.x, -0.65, delta * 6.0)

	breaker_a_pivot.rotation.x = lerpf(breaker_a_pivot.rotation.x, -0.65 if breaker_a_flipped else 0.68, delta * 10.0)
	breaker_b_pivot.rotation.x = lerpf(breaker_b_pivot.rotation.x, -0.65 if breaker_b_flipped else 0.68, delta * 10.0)

	for wing in doors.keys():
		var d: Dictionary = doors[wing]
		var target_x := 0.68 if float(d["decon_timer"]) > 0.0 else -0.65
		(d["decon_pivot"] as Node3D).rotation.x = lerpf((d["decon_pivot"] as Node3D).rotation.x, target_x, delta * 10.0)


func _trigger_decontamination(wing: String) -> void:
	var d: Dictionary = doors[wing]
	if is_blackout:
		return
	if wing == "B" and not bool(cfg.get("wing_b_open", true)):
		return
	if float(d["decon_timer"]) > 0.0 or float(d.get("lockdown_timer", 0.0)) > 0.0:
		return

	# Pull lever to seal & purge the wing (banishes Belt Hound or traps/kills Pink Anomaly!)
	d["sealed"] = true
	d["is_open"] = false
	d["decon_timer"] = 6.5 if ((belt_monster.is_present and belt_monster.target_wing == wing) or (pink_anomaly.is_active and pink_anomaly.get_current_wing() == wing)) else 3.5
	if pink_anomaly.is_active:
		pink_anomaly.notify_decon_started(wing)
	AudioManager.play_sfx_3d("res://assets/sfx/decon_hiss.wav", Vector3(-8.0 if wing == "A" else 8.0, 2.0, 0), self, -3.0, 24.0)
	player.add_shake(0.05)


func _update_belts(delta: float) -> void:
	for belt_id in belts.keys():
		var b: Dictionary = belts[belt_id]
		var power_ok: bool = b["active"] and not b["jammed"] and ((b["wing"] == "A" and wing_a_power) or (b["wing"] == "B" and wing_b_power))
		var rev_state: String = str(b.get("reverse_state", "none"))
		var bmat: StandardMaterial3D = b["belt_mat"]
		var baudio: AudioStreamPlayer3D = b.get("belt_audio", null)

		# Stall pause right before reversing!
		if power_ok and rev_state == "stall":
			b["reverse_pause"] = float(b["reverse_pause"]) - delta
			if is_instance_valid(baudio):
				baudio.stream_paused = true
			if float(b["reverse_pause"]) <= 0.0:
				b["reverse_state"] = "reversing"
				rev_state = "reversing"
				if is_instance_valid(baudio):
					baudio.pitch_scale = 0.84
					baudio.stream_paused = false
					if not baudio.playing and baudio.stream:
						baudio.play()
		elif power_ok:
			if is_instance_valid(baudio):
				baudio.stream_paused = false
				if not baudio.playing and baudio.stream:
					baudio.play()
				baudio.pitch_scale = 0.84 if rev_state == "reversing" else 1.0
		else:
			if is_instance_valid(baudio):
				baudio.stream_paused = true

		# Scroll rubber belt texture forward OR backward!
		if power_ok:
			if rev_state == "reversing":
				bmat.uv1_offset.y += delta * 0.78
			elif rev_state == "none":
				bmat.uv1_offset.y -= delta * 0.78

		var jl: MeshInstance3D = b["jam_lamp"]
		var jmat := jl.material_override as StandardMaterial3D
		if jmat and b["jammed"]:
			var p := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
			jmat.emission = Color(1.0, 0.55, 0.05)
			jmat.emission_energy_multiplier = lerpf(0.2, 3.6, p)
		elif jmat and b["active"]:
			jmat.emission = b["base_color"]
			jmat.emission_energy_multiplier = 0.9 if (power_ok and rev_state != "stall") else 0.1

		var moving: Array = b["moving_boxes"]
		var mid_trigger_z: float = (b["center"] as Vector3).z - 0.95
		var front_z: float = float(b["front_z"])
		for i in range(moving.size() - 1, -1, -1):
			var box: BoxItem = moving[i]
			if not is_instance_valid(box):
				moving.remove_at(i)
				continue
			if not power_ok or rev_state == "stall":
				continue
			var dir: Vector3 = b["dir"]
			if rev_state == "reversing":
				box.global_position -= dir * 2.35 * delta
				if box.global_position.z >= front_z - 0.12:
					moving.remove_at(i)
					box.global_position = Vector3((b["center"] as Vector3).x, 0.72, front_z + 0.42)
					box.eject_safely_from_belt(Vector3(randf_range(-0.25, 0.25), -0.35, 0.95))
					if not box.is_finale_box:
						GameState.unlock_achievement("return_to_sender")
					AudioManager.play_sfx_3d("res://assets/sfx/box_drop.wav", box.global_position, self, -10.0, 14.0, 0.92)
					if moving.is_empty():
						b["reverse_state"] = "none"
			else:
				box.global_position += dir * 2.15 * delta
				# Non-pink belts ALWAYS reject & reverse the calm Finale Box so you're damned to use the Pink Belt!
				if (bool(b.get("reverse_armed", false)) or (box.is_finale_box and belt_id != "pink")) and box.global_position.z <= mid_trigger_z:
					if not box.is_finale_box:
						b["reverse_armed"] = false
					b["reverse_state"] = "stall"
					b["reverse_pause"] = 0.62
					if is_instance_valid(baudio):
						baudio.stream_paused = true
					AudioManager.play_sfx_3d("res://assets/sfx/belt_stuck.wav", b["center"], self, -2.5, 22.0, 0.92)
				elif box.global_position.z <= float(b["end_z"]) + 0.28:
					moving.remove_at(i)
					_score_belt_delivery(belt_id, box)
		if rev_state == "reversing" and moving.is_empty():
			b["reverse_state"] = "none"


func _build_vending_machine(pos: Vector3, rot_y: float) -> void:
	# Carved-out recessed cabinet with REAL interior shelves, muted snacks, and dirty glass pane!
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)

	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.36, 0.15, 0.14)  # Faded dusty burgundy steel
	vmat.roughness = 0.66
	vmat.metallic = 0.35

	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color(0.11, 0.12, 0.13)
	inner_mat.roughness = 0.85

	# Single invisible outer solid collider for player
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.24, 2.20, 0.88)
	col.shape = cs
	sb.position = Vector3(0, 1.10, 0)
	sb.add_child(col)
	root.add_child(sb)

	# Outer cabinet built from hollow shell panels carving out the front cavity!
	var parts := [
		[Vector3(0, 1.10, -0.34), Vector3(1.24, 2.20, 0.20), vmat],   # Back wall
		[Vector3(-0.56, 1.10, 0.04), Vector3(0.12, 2.20, 0.72), vmat], # Left wall
		[Vector3(0.42, 1.10, 0.04), Vector3(0.40, 2.20, 0.72), vmat],  # Right coin/panel pillar
		[Vector3(0, 2.08, 0.04), Vector3(1.24, 0.24, 0.72), vmat],     # Top header cap
		[Vector3(-0.14, 0.34, 0.04), Vector3(0.76, 0.68, 0.72), vmat], # Lower bin base
		[Vector3(-0.14, 1.32, -0.22), Vector3(0.72, 1.28, 0.04), inner_mat], # Dark recess backdrop
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		m.mesh = bm
		m.position = p[0]
		m.material_override = p[2]
		root.add_child(m)

	# 3 interior metal shelves tucked cleanly INSIDE cavity + muted realistic candy/cans!
	_vending_snack_meshes.clear()
	var snack_idx := 0
	for r in range(3):
		var sy := 1.62 - float(r) * 0.34
		var shelf := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.72, 0.025, 0.44)
		shelf.mesh = sm
		shelf.position = Vector3(-0.14, sy, 0.02)
		shelf.material_override = _mat_metal
		root.add_child(shelf)

		for c in range(4):
			var can := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.11, 0.14, 0.10)
			can.mesh = cm
			can.position = Vector3(-0.37 + float(c) * 0.155, sy + 0.082, 0.04)
			var fcol: Color = GameState.CANDY_FLAVORS[(r * 4 + c) % GameState.CANDY_FLAVORS.size()]["col"]
			var smat := StandardMaterial3D.new()
			smat.albedo_color = fcol.darkened(0.15)  # Muted, grounded, non-neon!
			smat.roughness = 0.42
			smat.metallic = 0.25
			can.material_override = smat
			# Hide sold items persistently + shift-local purchases!
			can.visible = (snack_idx < (GameState.vending_stock - _shift_new_candies.size()))
			root.add_child(can)
			_vending_snack_meshes.append(can)
			snack_idx += 1

	# Dirty translucent glass cover sitting flush INSIDE the front frame (items NEVER stick out!)
	var glass := MeshInstance3D.new()
	var gm := QuadMesh.new()
	gm.size = Vector2(0.74, 1.28)
	glass.mesh = gm
	glass.position = Vector3(-0.14, 1.32, 0.37)
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ResourceLoader.exists("res://assets/textures/glass_dirty.png"):
		gmat.albedo_texture = load("res://assets/textures/glass_dirty.png")
	else:
		gmat.albedo_color = Color(0.70, 0.78, 0.76, 0.28)
	gmat.roughness = 0.14
	gmat.metallic = 0.12
	glass.material_override = gmat
	root.add_child(glass)

	# Coin slot + tiny muted button grid + bottom pickup recess
	var coin_plate := MeshInstance3D.new()
	var cpm := BoxMesh.new()
	cpm.size = Vector3(0.24, 0.62, 0.03)
	coin_plate.mesh = cpm
	coin_plate.position = Vector3(0.42, 1.28, 0.405)
	coin_plate.material_override = _mat_metal
	root.add_child(coin_plate)

	var flap := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.62, 0.24, 0.05)
	flap.mesh = fm
	flap.position = Vector3(-0.14, 0.34, 0.40)
	flap.material_override = _mat_dark_metal
	root.add_child(flap)

	# Soft interior fluorescent tube lighting the recessed snacks behind dirty glass!
	_vending_light = OmniLight3D.new()
	_vending_light.position = Vector3(-0.14, 1.84, 0.16)
	_vending_light.light_color = Color(0.78, 0.88, 0.82)
	_vending_light.light_energy = 1.05 if GameState.vending_stock > 0 else 0.18
	_vending_light.omni_range = 3.2
	root.add_child(_vending_light)

	var v_inter := Interactable.new()
	v_inter.setup("vending", Vector3(1.25, 2.0, 0.95))
	v_inter.position = pos + Vector3(0.45, 1.1, 0)
	v_inter.custom_prompt_fn = func(_h):
		var left := GameState.vending_stock - _shift_new_candies.size()
		if left <= 0:
			return "SOLD OUT"
		return "[E] Buy candy ($5 · %d left)" % left
	v_inter.used.connect(func(_i, _h): _use_vending_machine())
	add_child(v_inter)


func _use_vending_machine() -> void:
	var stock_left := GameState.vending_stock - _shift_new_candies.size()
	var cash_left := GameState.money - _shift_vending_spent
	if stock_left <= 0:
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -8.0)
		hud.show_toast("Empty. Never gets refilled.", 2.2, Color(0.78, 0.72, 0.68))
		return
	if cash_left < 5:
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -8.0)
		hud.show_toast("Need $5 banked cash.", 2.2, Color(1.0, 0.52, 0.42))
		return

	# Transient shift-local purchase — rolls back automatically if you die or leave!
	_shift_vending_spent += 5
	var fidx := randi() % GameState.CANDY_FLAVORS.size()
	_shift_new_candies.append(fidx)
	stock_left -= 1

	var flavor_name: String = str(GameState.CANDY_FLAVORS[fidx]["name"])
	var flavor_col: Color = GameState.CANDY_FLAVORS[fidx]["col"]

	for idx in range(_vending_snack_meshes.size()):
		_vending_snack_meshes[idx].visible = (idx < stock_left)
	if stock_left <= 0:
		GameState.unlock_achievement("dentist_love")
		if is_instance_valid(_vending_light):
			_vending_light.light_energy = 0.16

	_rebuild_candy_pile()
	AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -5.0, randf_range(1.08, 1.24))

	var total_candies := GameState.candies_bought.size() + _shift_new_candies.size()
	if total_candies > 6 and GameState.can_show_decor() and int(GameState.upgrades.get("desk_mug", 0)) > 0:
		hud.show_toast("%s candy. Mug's overflowing!" % flavor_name, 2.8, flavor_col.lightened(0.28))
	elif GameState.can_show_decor() and int(GameState.upgrades.get("desk_mug", 0)) > 0:
		hud.show_toast("Got %s candy." % flavor_name, 2.5, flavor_col.lightened(0.28))
	else:
		hud.show_toast("Got %s candy." % flavor_name, 2.5, flavor_col.lightened(0.28))


func _update_lights(delta: float) -> void:
	var lockdown := pink_anomaly.is_active
	var red_col := Color(0.95, 0.08, 0.08)
	var hub_on := wing_a_power and wing_b_power
	# Make 5.5s blackout warning flicker baseline for everyone (replaces removed Backup Fuse)!
	var fuse_warn := not is_blackout and not lockdown and hub_on and _is_blackout_imminent(5.5)
	var fuse_dip := 1.0
	if fuse_warn:
		var pulse := sin(Time.get_ticks_msec() * 0.028)
		fuse_dip = 0.14 if (pulse < -0.25 or randf() < 0.22) else 1.0
		_fuse_warn_sfx_cd -= delta
		if _fuse_warn_sfx_cd <= 0.0:
			_fuse_warn_sfx_cd = randf_range(0.55, 1.15)
			AudioManager.play_sfx("res://assets/sfx/flashlight_click.wav", -13.0, randf_range(0.62, 0.85))
	else:
		_fuse_warn_sfx_cd = 0.0
	var hub_target := (1.85 if lockdown else (2.15 * fuse_dip)) if hub_on else (0.10 if is_blackout else 0.78)
	for i in range(hub_lights.size()):
		var l := hub_lights[i]
		var t := hub_target
		if is_blackout and randf() < 0.015:
			t = 0.36
		elif lockdown and randf() < 0.03:
			t *= 0.45
		elif hub_on and randf() < 0.008:
			t *= 0.72
		l.light_energy = lerpf(l.light_energy, t, delta * 10.0)
		if i < _hub_base_cols.size():
			l.light_color = l.light_color.lerp(red_col if lockdown else _hub_base_cols[i], delta * 8.0)
	if is_instance_valid(_hub_chute_spot):
		var st := 0.0 if lockdown else (3.2 if hub_on else 0.0)
		if hub_on and not lockdown and randf() < 0.006:
			st *= 0.65
		_hub_chute_spot.light_energy = lerpf(_hub_chute_spot.light_energy, st, delta * 12.0)
	if is_instance_valid(_hub_rules_wash):
		_hub_rules_wash.light_energy = lerpf(_hub_rules_wash.light_energy, (0.35 if lockdown else 0.85) if hub_on else 0.0, delta * 12.0)
	if is_instance_valid(_hub_rack_light):
		var rt := 0.56 if hub_on else 0.0
		if hub_on and randf() < 0.005:
			rt *= 0.72
		_hub_rack_light.light_energy = lerpf(_hub_rack_light.light_energy, rt, delta * 12.0)
	if _hub_rack_bulb_mat != null:
		_hub_rack_bulb_mat.emission_energy_multiplier = 0.82 if hub_on else 0.0
		_hub_rack_bulb_mat.albedo_color = Color(1.0, 0.88, 0.62) if hub_on else Color(0.16, 0.15, 0.14)
	# String Lights garland stays NORMAL even during Containment Lockdown!
	if is_instance_valid(_string_light_omni):
		var slt := 0.72 if hub_on else 0.0
		if hub_on and randf() < 0.01:
			slt *= 0.82
		_string_light_omni.light_energy = lerpf(_string_light_omni.light_energy, slt, delta * 10.0)
	for smat in _string_bulb_mats:
		smat.emission_energy_multiplier = 2.8 if hub_on else 0.0
		smat.albedo_color = Color(1.0, 0.82, 0.48) if hub_on else Color(0.18, 0.16, 0.14)
	for i in range(hub_fixtures.size()):
		var fm := hub_fixtures[i]
		fm.emission_energy_multiplier = (2.15 * fuse_dip) if hub_on else 0.0
		if lockdown:
			fm.emission = red_col; fm.albedo_color = Color(1.0, 0.40, 0.40)
		elif i < _hub_fix_base_cols.size():
			fm.emission = _hub_fix_base_cols[i]; fm.albedo_color = Color(0.92, 0.94, 0.88) if hub_on else Color(0.12, 0.12, 0.13)

	for i in range(wing_a_lights.size()):
		var l := wing_a_lights[i]
		var target := (1.85 if lockdown else (2.05 * fuse_dip)) if wing_a_power else 0.04
		if belt_monster.is_present and belt_monster.target_wing == "A" and randf() < 0.12:
			target *= 0.22
		elif lockdown and randf() < 0.03:
			target *= 0.45
		elif wing_a_power and randf() < 0.007:
			target *= 0.70
		l.light_energy = lerpf(l.light_energy, target, delta * 12.0)
		if i < _wing_a_base_cols.size():
			l.light_color = l.light_color.lerp(red_col if lockdown else _wing_a_base_cols[i], delta * 8.0)
	for i in range(wing_a_fixtures.size()):
		var fm := wing_a_fixtures[i]
		fm.emission_energy_multiplier = (2.1 * fuse_dip) if wing_a_power else 0.0
		if lockdown:
			fm.emission = red_col; fm.albedo_color = Color(1.0, 0.40, 0.40)
		elif i < _wing_a_fix_base_cols.size():
			fm.emission = _wing_a_fix_base_cols[i]; fm.albedo_color = Color(0.88, 0.95, 0.88) if wing_a_power else Color(0.12, 0.13, 0.12)

	for i in range(wing_b_lights.size()):
		var l := wing_b_lights[i]
		var target := (1.80 if lockdown else (1.92 * fuse_dip)) if wing_b_power else 0.04
		if belt_monster.is_present and belt_monster.target_wing == "B" and randf() < 0.12:
			target *= 0.22
		elif lockdown and randf() < 0.03:
			target *= 0.45
		elif wing_b_power and randf() < 0.009:
			target *= 0.66
		l.light_energy = lerpf(l.light_energy, target, delta * 12.0)
		if i < _wing_b_base_cols.size():
			l.light_color = l.light_color.lerp(red_col if lockdown else _wing_b_base_cols[i], delta * 8.0)
	for i in range(wing_b_fixtures.size()):
		var fm := wing_b_fixtures[i]
		fm.emission_energy_multiplier = (2.0 * fuse_dip) if wing_b_power else 0.0
		if lockdown:
			fm.emission = red_col; fm.albedo_color = Color(1.0, 0.40, 0.40)
		elif i < _wing_b_fix_base_cols.size():
			fm.emission = _wing_b_fix_base_cols[i]; fm.albedo_color = Color(0.95, 0.86, 0.82) if wing_b_power else Color(0.13, 0.12, 0.12)

	if is_instance_valid(_vending_light):
		var vt := (1.05 if (GameState.vending_stock - _shift_new_candies.size()) > 0 else 0.16) if hub_on else 0.0
		_vending_light.light_energy = lerpf(_vending_light.light_energy, vt, delta * 12.0)
	if is_instance_valid(_incin_fire_light):
		_incin_fire_light.light_energy = 1.2 + sin(Time.get_ticks_msec() * 0.011) * 0.35 + randf_range(-0.1, 0.1)

	if _intercom_led_mat != null:
		if hud.is_briefing_active():
			var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.018)
			_intercom_led_mat.albedo_color = Color(0.98, 0.72, 0.24)
			_intercom_led_mat.emission_energy_multiplier = 1.8 * pulse
		else:
			_intercom_led_mat.albedo_color = Color(0.22, 0.16, 0.08)
			_intercom_led_mat.emission_energy_multiplier = 0.0

	if _plush_squish_t > 0.0 and is_instance_valid(_plushie_root):
		_plush_squish_t = maxf(0.0, _plush_squish_t - delta)
		var sq := sin((_plush_squish_t / 0.28) * PI)
		_plushie_root.scale = Vector3(1.0 + sq * 0.28, 1.0 - sq * 0.34, 1.0 + sq * 0.28)
	elif is_instance_valid(_plushie_root):
		_plushie_root.scale = Vector3.ONE

	if _vending_speed_boost > 0.0:
		_vending_speed_boost = maxf(0.0, _vending_speed_boost - delta)
		player.walk_speed = 3.9 if _vending_speed_boost > 0.0 else 3.15
	if _vending_tint_timer > 0.0:
		_vending_tint_timer = maxf(0.0, _vending_tint_timer - delta)
		hud.set_radiation_level(0.35)

	_set_lamp_color(breaker_a_lamp, Color(0.2, 0.95, 0.3) if breaker_a_flipped else Color(1.0, 0.55, 0.08))
	_set_lamp_color(breaker_b_lamp, Color(0.2, 0.95, 0.3) if breaker_b_flipped else Color(1.0, 0.55, 0.08))

	var quota_met := sorted_count >= int(cfg.get("quota", 11))
	var exit_open := quota_met
	if quota_met and not quota_announced:
		quota_announced = true
		exit_unlocked_announced = true
		AudioManager.stop_music()
		AudioManager.play_sfx("res://assets/sfx/door_unlock.wav", -3.0)
	_set_lamp_color(exit_lamp, Color(0.2, 1.0, 0.4) if exit_open else Color(1.0, 0.18, 0.14))
	exit_light.light_color = Color(0.2, 1.0, 0.4) if exit_open else Color(1.0, 0.18, 0.14)


func _set_lamp_color(lamp: MeshInstance3D, col: Color) -> void:
	if not is_instance_valid(lamp):
		return
	var mat := lamp.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = 2.0


func _is_blackout_imminent(window_sec: float) -> bool:
	for ev in _scheduled_events:
		if str(ev["type"]) == "lights_out" and not events_done.has(ev["id"]):
			var time_until: float = float(ev["at"]) - elapsed_time
			if time_until >= 0.0 and time_until <= window_sec:
				return true
	return false


func _fire_event(ev_type: String) -> void:
	match ev_type:
		"lights_out":
			# Never overlap Lights Out with an active Belt Hound!
			if belt_monster.is_present:
				belt_monster.banish()
			is_blackout = true
			wing_a_power = false
			wing_b_power = false
			breaker_a_flipped = false
			breaker_b_flipped = false
			player.blackout_active = true
			AudioManager.play_sfx("res://assets/sfx/power_down.wav", -1.0)
			AudioManager.play_music_buffered(AudioManager.BLACKOUT_MUSIC, -1.5, 0.12, 0.55)
			player.add_shake(0.08)
			if bool(cfg.get("jeremy_enabled", false)):
				var sx := 10.5 if player.global_position.x < 0 else -10.5
				jeremy.summon(Vector3(sx, 0.0, randf_range(-1.8, 3.0)), 1.98 + float(int(cfg["night"])) * 0.14)
				if player.inside_vent:
					var vw := "A" if player.global_position.x < 0.0 else "B"
					var ent := Vector3(-20.35 if vw == "A" else 20.35, 0.0, 5.20)
					var wps: Array[Vector3] = [
						Vector3(-21.40, 0.0, 5.20),
						Vector3(-21.40, 0.0, 9.20),
						Vector3(21.40, 0.0, 9.20),
						Vector3(21.40, 0.0, 5.20),
						Vector3(20.0, 0.0, 5.20),
					]
					if vw == "B":
						wps.reverse()
					jeremy.enter_vent_chase(ent, wps, 1.72)
		"rush":
			if sorted_count < int(cfg.get("quota", 11)):
				rush_queue = 3
				rush_timer = 0.6
		"jam":
			var cands: Array = []
			for bid in belts.keys():
				if belts[bid]["active"] and not belts[bid]["jammed"]:
					cands.append(bid)
			if not cands.is_empty():
				var pick: String = cands[randi() % cands.size()]
				belts[pick]["jammed"] = true
				AudioManager.play_sfx_3d("res://assets/sfx/belt_stuck.wav", belts[pick]["center"], self, -1.5, 24.0, randf_range(0.92, 1.06))
		"reverse":
			var rcands: Array = []
			for bid in belts.keys():
				var bd: Dictionary = belts[bid]
				if bd["active"] and not bd["jammed"] and not bool(bd.get("reverse_armed", false)) and str(bd.get("reverse_state", "none")) == "none":
					rcands.append(bid)
			if not rcands.is_empty():
				var rpick: String = rcands[randi() % rcands.size()]
				belts[rpick]["reverse_armed"] = true
		"lockdown":
			if is_blackout:
				return
			var lcands: Array[String] = []
			for w in ["A", "B"]:
				if (w == "A" or bool(cfg.get("wing_b_open", true))) and float(doors[w]["decon_timer"]) <= 0.0 and float(doors[w].get("lockdown_timer", 0.0)) <= 0.0:
					lcands.append(w)
			if not lcands.is_empty():
				var lpick: String = lcands[randi() % lcands.size()]
				doors[lpick]["sealed"] = true
				doors[lpick]["lockdown_timer"] = 18.0
				var half_jam := randf() < 0.5
				doors[lpick]["lockdown_gap"] = half_jam
				AudioManager.play_sfx("res://assets/sfx/shutter_slam.wav", -2.5, 0.72)
				if half_jam:
					hud.show_status_banner("Wing %s Door Jammed (18s)" % lpick, 3.0, Color(1.0, 0.0, 0.0))
				else:
					hud.show_status_banner("Wing %s Door Sealed (18s)" % lpick, 3.0, Color(1.0, 0.0, 0.0))


func _flip_breaker(wing: String) -> void:
	if wing == "A" and not breaker_a_flipped:
		breaker_a_flipped = true
		AudioManager.play_sfx("res://assets/sfx/breaker_flip.wav", -2.0)
	elif wing == "B" and not breaker_b_flipped:
		breaker_b_flipped = true
		AudioManager.play_sfx("res://assets/sfx/breaker_flip.wav", -2.0)

	# BOTH breakers must be flipped before ANY electricity/lights return!
	if is_blackout and breaker_a_flipped and breaker_b_flipped:
		wing_a_power = true
		wing_b_power = true
		is_blackout = false
		player.blackout_active = false
		jeremy.dismiss()
		AudioManager.play_music_buffered(AudioManager.INGAME_MUSIC, 1.0, 0.25, 0.85)
		_belt_monster_timer = maxf(_belt_monster_timer, 14.0)  # Grace buffer before hound can spawn
		hud.trigger_flash(0.45)
	elif is_blackout and (breaker_a_flipped or breaker_b_flipped) and jeremy.is_active:
		# Flipping the first breaker agitates Jeremy for the sprint to the second!
		jeremy.set_enraged(true)
		player.add_shake(0.06)


func _is_chute_full() -> bool:
	for s in chute_slots:
		if s == null:
			return false
	return true


func _get_oldest_chute_slot() -> int:
	for i in range(chute_slots.size()):
		if chute_slots[i] != null:
			return i
	return -1


func _build_box_deck() -> void:
	# Fair fixed-ratio shuffled deck! Same exact box ratio every replay of a level,
	# only reordered randomly so RNG never starves or floods a night unfairly.
	_box_deck.clear()
	var weights: Dictionary = cfg.get("weights", {"green": 100})
	var quota: int = int(cfg.get("quota", 11))
	var trash_w: int = int(weights.get("trash", 0))
	var non_trash_w := 0
	for k in weights.keys():
		if str(k) != "trash":
			non_trash_w += int(weights[k])

	# Compute exact proportional counts summing cleanly to quota for sortable boxes!
	var remaining := quota
	var keys: Array = []
	for k in weights.keys():
		if str(k) != "trash":
			keys.append(str(k))
	for i in range(keys.size()):
		var k: String = keys[i]
		var count: int
		if i == keys.size() - 1:
			count = maxi(0, remaining)
		else:
			count = maxi(1, int(round(float(quota) * (float(weights[k]) / maxf(1.0, float(non_trash_w))))))
			count = mini(count, remaining)
		remaining -= count
		for _c in range(count):
			_box_deck.append(k)

	# Add proportional trash/useless items into the same shuffled deck!
	if trash_w > 0:
		var trash_count := maxi(2, int(round(float(quota) * (float(trash_w) / maxf(1.0, float(non_trash_w))))))
		for _t in range(trash_count):
			_box_deck.append("trash")

	_box_deck.shuffle()


func _roll_box_type() -> String:
	if _box_deck.is_empty():
		_build_box_deck()
	return str(_box_deck.pop_front())


func _spawn_chute_box(forced_type: String = "") -> BoxItem:
	var slot_idx := -1
	for i in range(chute_slots.size()):
		if chute_slots[i] == null:
			slot_idx = i
			break
	if slot_idx == -1:
		return null

	var btype := forced_type if forced_type != "" else _roll_box_type()
	var pre_damaged := false
	# Starting Night 2, ~half of trash rolls arrive as pre-damaged colored cargo (never Pink!)
	# Keeps quota box counts 100% intact while requiring players to inspect labels/cracks.
	if forced_type == "" and btype == "trash" and int(cfg.get("night", 1)) >= 2 and randf() < 0.55:
		var dmg_pool: Array = []
		for candidate in cfg.get("active_belts", ["green", "yellow"]):
			if str(candidate) != "pink":
				dmg_pool.append(str(candidate))
		if not dmg_pool.is_empty():
			btype = str(dmg_pool[randi() % dmg_pool.size()])
			pre_damaged = true

	var box := BoxItem.new()
	add_child(box)
	box.setup(btype, pre_damaged)
	box.global_position = chute_slot_positions[slot_idx] + Vector3(0, 0.45, 0)
	box.anomaly_broken.connect(_on_pink_anomaly_broken)
	box.box_damaged.connect(_on_box_damaged_by_player)
	if box.box_type == "trash" and box.trash_variant == 3:
		# Balloons immediately drift upward out of the chute & never clog chute_slots!
		box.global_position += Vector3(0, 0.12, 0.48)
		box.linear_velocity = Vector3(randf_range(-0.32, 0.32), 1.35, 0.85)
	else:
		box.chute_slot_index = slot_idx
		chute_slots[slot_idx] = box
	active_boxes.append(box)
	chute_total_spawned += 1
	AudioManager.play_sfx_3d("res://assets/sfx/chute_clunk.wav", chute_slot_positions[slot_idx], self, -6.0, 20.0)
	return box


func _on_box_damaged_by_player(box: BoxItem) -> void:
	if box == null or box.penalty_charged or box.is_trash_weird or box.box_type == "trash":
		return
	if GameState.game_mode == "rush":
		box.penalty_charged = true
		_trigger_game_over("TERMINATED", "Zero damage allowed in Rush Mode.")
		return
	var dmg_pen := int(cfg.get("damage_penalty", 12))
	box.penalty_charged = true
	damaged_count += 1
	total_penalties += dmg_pen
	AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0)
	if GameState.game_mode == "story":
		hud.show_money_delta(-dmg_pen)
	else:
		hud.show_sort_delta(false)


func _on_chute_monster_ate_box(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= chute_slots.size():
		return
	var b: BoxItem = chute_slots[slot_idx]
	if is_instance_valid(b):
		active_boxes.erase(b)
		b.queue_free()
	chute_slots[slot_idx] = null
	var pen := int(cfg.get("wrong_penalty", 15))
	total_penalties += pen
	AudioManager.play_sfx_3d("res://assets/sfx/chute_clunk.wav", Vector3(0, 1.5, -4.8), self, 0.0, 22.0, 0.65)
	player.add_shake(0.14)


func _on_player_interacted(target: Node, held_box: BoxItem) -> void:
	if target is BoxItem:
		var box := target as BoxItem
		if box.on_belt != null:
			return
		if box.chute_slot_index >= 0 and box.chute_slot_index < chute_slots.size():
			chute_slots[box.chute_slot_index] = null
			box.chute_slot_index = -1
		if box.rack_slot_index >= 0 and box.rack_slot_index < rack_slots.size():
			rack_slots[box.rack_slot_index] = null
			box.rack_slot_index = -1
		player.grab_box(box)
		# Rare auto-open Pink Box breach on Story Nights 4-7 ONLY (hard-capped at 1 per shift,
		# persisted across Backrooms/Poolrooms returns, never in first 55s of a night!)
		var night_n := int(cfg.get("night", 1))
		if box.box_type == "pink" and not box.is_finale_box and GameState.game_mode == "story" and not _auto_breach_used and not pink_anomaly.is_active and not is_blackout and night_n >= 4 and elapsed_time >= 55.0:
			var breach_chance := 0.18 if night_n >= 7 else 0.11
			if randf() < breach_chance:
				_auto_breach_used = true
				_armed_pink_box = box
				_armed_pink_timer = randf_range(2.2, 3.0)
				_armed_pink_rattle_cd = 0.05
	elif target is Interactable:
		(target as Interactable).trigger(held_box)


func _interact_rack_slot(slot_idx: int, held_box: BoxItem) -> void:
	var occ = rack_slots[slot_idx]
	if occ == null and held_box != null:
		var b := player.release_box_silently()
		b.place_safely()
		b.global_position = rack_slot_positions[slot_idx]
		b.global_rotation = Vector3.ZERO
		b.rack_slot_index = slot_idx
		rack_slots[slot_idx] = b
		AudioManager.play_sfx("res://assets/sfx/box_drop.wav", -9.0, 1.1)
	elif occ != null and held_box == null:
		var b := occ as BoxItem
		rack_slots[slot_idx] = null
		b.rack_slot_index = -1
		player.grab_box(b)


func _update_belt_repair(delta: float) -> void:
	if _repairing_belt_id == "":
		if _unscrewing_vent == "":
			hud.set_repair_progress(0.0)
		return
	var bdata: Dictionary = belts.get(_repairing_belt_id, {})
	if bdata.is_empty() or not bool(bdata.get("jammed", false)):
		_repairing_belt_id = ""
		_repair_progress = 0.0
		hud.set_repair_progress(0.0)
		return
	var dist := player.global_position.distance_to(bdata["center"])
	var still_holding := Input.is_action_pressed("interact") and player.held_box == null and dist < 5.6
	if not still_holding:
		_repairing_belt_id = ""
		_repair_progress = 0.0
		hud.set_repair_progress(0.0)
		return
	_repair_progress += delta
	_repair_tick_timer -= delta
	if _repair_tick_timer <= 0.0:
		_repair_tick_timer = 0.42
		AudioManager.play_sfx_3d("res://assets/sfx/chute_clunk.wav", bdata["center"], self, -10.0, 14.0, randf_range(1.25, 1.55))
	var req_dur := GameState.get_repair_duration()
	hud.set_repair_progress(_repair_progress / req_dur)
	if _repair_progress >= req_dur:
		bdata["jammed"] = false
		_repairing_belt_id = ""
		_repair_progress = 0.0
		hud.set_repair_progress(0.0)
		AudioManager.play_sfx("res://assets/sfx/intercom_chime.wav", -4.0, 1.0)
		hud.show_status_banner("Belt Online", 2.2, Color(0.0, 1.0, 0.0))


func _interact_belt(belt_id: String, held_box: BoxItem) -> void:
	var bdata: Dictionary = belts[belt_id]
	if not bdata["active"]:
		return
	if belt_monster.is_present and belt_monster.target_belt_id == belt_id:
		player.controls_locked = true
		player.add_shake(0.22)
		belt_monster.trigger_lunge_kill(player.global_position)
		return
	if bdata["jammed"]:
		if held_box != null:
			AudioManager.play_sfx(AudioManager.REJECT_SFX, -10.0)
			hud.show_toast("I need to drop the box.", 2.0, Color(1.0, 0.85, 0.45))
			return
		_repairing_belt_id = belt_id
		_repair_progress = 0.0
		_repair_tick_timer = 0.05
		return
	if held_box == null:
		return
	if str(bdata.get("reverse_state", "none")) != "none":
		return
	var box := player.release_box_silently()
	box.put_on_belt(self)
	box.global_position = bdata["drop_pos"]
	box.global_rotation = Vector3.ZERO
	(bdata["moving_boxes"] as Array).append(box)
	AudioManager.play_sfx("res://assets/sfx/box_drop.wav", -9.0, 0.95)


func _score_belt_delivery(belt_id: String, box: BoxItem) -> void:
	if box.is_finale_box:
		active_boxes.erase(box)
		_finale_box = null
		_finale_decision = "sort"
		AudioManager.play_sfx(AudioManager.ACCEPT_SFX, -5.0, 0.85)
		hud.show_toast("Door unlocked.", 2.4, Color(0.812, 0.773, 0.678))
		box.queue_free()
		return
	active_boxes.erase(box)
	var pay := int(cfg.get("pay_per_box", 18))
	var wrong_pen := int(cfg.get("wrong_penalty", 15))
	var dmg_pen := int(cfg.get("damage_penalty", 12))

	if box.is_damaged:
		if GameState.game_mode == "rush":
			box.queue_free()
			_trigger_game_over("TERMINATED", "Zero mistakes allowed in Rush Mode.")
			return
		# Do not double-charge if already penalized when the player dropped it a 4th time
		if not box.penalty_charged:
			box.penalty_charged = true
			damaged_count += 1
			total_penalties += dmg_pen
			if GameState.game_mode == "story":
				hud.show_money_delta(-dmg_pen)
			else:
				hud.show_sort_delta(false)
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0)
	elif box.box_type == "trash":
		if GameState.game_mode == "rush":
			box.queue_free()
			_trigger_game_over("TERMINATED", "Trash sent down a belt in Rush Mode.")
			return
		wrong_count += 1
		total_penalties += wrong_pen
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0)
		if GameState.game_mode == "story":
			hud.show_money_delta(-wrong_pen)
		else:
			hud.show_sort_delta(false)
	elif box.box_type == belt_id:
		sorted_count += 1
		shift_pay += pay
		AudioManager.play_sfx(AudioManager.ACCEPT_SFX, -3.5)
		if GameState.game_mode == "story":
			hud.show_money_delta(pay)
		else:
			hud.show_sort_delta(true)
	else:
		if GameState.game_mode == "rush":
			box.queue_free()
			_trigger_game_over("TERMINATED", "Wrong belt in Rush Mode.")
			return
		wrong_count += 1
		total_penalties += wrong_pen
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0)
		if GameState.game_mode == "story":
			hud.show_money_delta(-wrong_pen)
		else:
			hud.show_sort_delta(false)

	box.queue_free()


func _interact_trash(held_box: BoxItem) -> void:
	if held_box == null:
		return
	var box := player.release_box_silently()
	active_boxes.erase(box)
	if box.is_finale_box:
		_finale_box = null
		_finale_decision = "burn"
		AudioManager.play_sfx("res://assets/sfx/shutter_slam.wav", -6.0, 1.05)
		hud.show_toast("Door unlocked.", 2.4, Color(0.812, 0.773, 0.678))
		box.queue_free()
		return
	if box.box_type == "trash" and box.trash_variant == 3 and not box.is_empty_pink:
		GameState.unlock_achievement("duck_murder")
	if box.box_type == "trash" or box.is_damaged:
		trash_count += 1
		AudioManager.play_sfx("res://assets/sfx/shutter_slam.wav", -10.0, 1.45)
	else:
		var pen := int(cfg.get("wrong_penalty", 12))
		wrong_count += 1
		total_penalties += pen
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -6.0)
		if GameState.game_mode == "story":
			hud.show_money_delta(-pen)
		else:
			hud.show_sort_delta(false)
	box.queue_free()


func _try_spawn_belt_monster() -> void:
	var cands: Array = []
	for bid in belts.keys():
		var b: Dictionary = belts[bid]
		if not b["active"]:
			continue
		var player_in_wing: bool = (b["wing"] == "A" and player.global_position.x < -5.9) or (b["wing"] == "B" and player.global_position.x > 5.9)
		if not player_in_wing:
			cands.append(b)
	if cands.is_empty():
		return
	var pick: Dictionary = cands[randi() % cands.size()]
	# Emerges halfway out of the dark intake tunnel at the far end of the belt!
	var pos: Vector3 = pick["center"] + Vector3(0, 0.36, -3.72)
	var face: Vector3 = Vector3(0, 0, 1)  # Faces South toward the doorway!
	belt_monster.spawn_on_belt(pick["id"], pick["wing"], pos, face)


func _trigger_auto_open_breach(box: BoxItem) -> void:
	_armed_pink_box = null
	if player.held_box == box:
		player.release_box_silently()
	if belt_monster.is_present:
		belt_monster.banish()
	# Turn the Pink Box into a pickable, incineratable empty discarded shell on the floor!
	var bpos := player.global_position + (-player.transform.basis.z * 0.95)
	bpos.y = 0.28
	box.global_position = bpos
	box.global_rotation = Vector3(0.0, randf_range(-0.4, 0.4), 0.0)
	box.mark_empty_pink_shell()
	# Cut in-game music to TRUE SILENCE for maximum dread!
	AudioManager.stop_music()
	hud.show_status_banner("HIDE", 2.8, Color(1.0, 0.0, 0.0))
	player.add_shake(0.18)
	pink_anomaly.spawn_breach(Vector3(bpos.x, 0.0, bpos.z), int(cfg.get("night", 4)), "auto")


func _on_anomaly_escaped_to_chute() -> void:
	GameState.unlock_achievement("anomaly_survivor")
	hud.show_status_banner("All Clear", 2.6, Color(0.0, 1.0, 0.0))
	AudioManager.play_music_buffered(AudioManager.INGAME_MUSIC, 1.0, 0.55, 1.1)


func _on_anomaly_killed_by_decon() -> void:
	GameState.unlock_achievement("anomaly_killed")
	hud.show_status_banner("Anomaly Purged", 2.6, Color(0.0, 1.0, 0.0))
	AudioManager.play_music_buffered(AudioManager.INGAME_MUSIC, 1.0, 0.55, 1.1)


func _on_hound_killed_cinematic() -> void:
	if _shift_closing:
		return
	var face_pos := belt_monster.show_face_closeup(player.camera.global_position, -player.transform.basis.z)
	player.start_death_cam(face_pos, 40.0, Vector3.ZERO, false, 20.0)
	player.add_shake(0.24)
	AudioManager.play_sfx("res://assets/sfx/belt_monster_snarl.wav", 3.0, 0.92)
	await get_tree().create_timer(0.68).timeout
	_trigger_game_over("MAULED", "Something was on the belt.")


func _on_anomaly_caught_cinematic(reason: String, focus_pos: Vector3) -> void:
	if _shift_closing or _spike_mesh.visible:
		return
	if _in_locker_id != "" and _locker_data.has(_in_locker_id):
		(_locker_data[_in_locker_id]["slats"] as Node3D).visible = false
		_in_locker_id = ""
	pink_anomaly.is_active = false
	pink_anomaly.play_kill_lunge()
	hud.set_locker_view(false)
	AudioManager.stop_music()
	hud.set_danger_level(1.0)
	# Layered visceral audio — NO dead silence!
	AudioManager.play_sfx("res://assets/sfx/pink_break_screech.wav", 3.0, 0.84)
	if reason == "vent_pincer":
		player.start_death_cam(focus_pos, 52.0, Vector3.ZERO, false, 14.0)
	elif reason == "spike":
		var p_eye := player.camera.global_position
		var anom_chest := pink_anomaly.global_position + Vector3(0.0, 1.62, 0.0)
		var to_eye := (p_eye - anom_chest)
		var tip := p_eye - to_eye.normalized() * 0.42 if to_eye.length() > 0.55 else p_eye
		var mid := (anom_chest + tip) * 0.5
		_spike_mesh.global_position = mid
		_spike_mesh.look_at(tip, Vector3.UP)
		_spike_mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_spike_mesh.visible = true
		player.start_death_cam(anom_chest, 42.0, Vector3.ZERO, false, 16.0)
	else:
		# Aggressive lunging whip-zoom RIGHT toward the thrashing void husk!
		var anom_face := pink_anomaly.global_position + Vector3(0.0, 1.62, 0.0)
		var toward := pink_anomaly.global_position - player.global_position
		toward.y = 0.0
		toward = toward.normalized() if toward.length() > 0.05 else Vector3.FORWARD
		var lunge_goal := Vector3(pink_anomaly.global_position.x, player.global_position.y, pink_anomaly.global_position.z) - toward * 1.15
		player.start_death_cam(anom_face, 30.0, lunge_goal, true, 16.0)
	player.add_shake(0.32)
	GameState.unlock_achievement("anomaly_death")
	await get_tree().create_timer(0.20).timeout
	AudioManager.play_sfx("res://assets/sfx/anomaly_breach.wav", 3.5, 1.24)
	AudioManager.play_sfx("res://assets/sfx/anomaly_spike.wav", 2.5, 0.78)
	player.add_shake(0.36)
	player.camera.rotation.z = 0.24
	await get_tree().create_timer(0.26).timeout
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", 1.5, 0.90)
	hud.trigger_static(0.92)
	player.add_shake(0.40)
	player.camera.rotation.z = -0.22
	await get_tree().create_timer(0.42).timeout
	_spike_mesh.visible = false
	pink_anomaly.dismiss()
	_trigger_game_over("???", "Empty pink box. No sign of employee.")


func _on_chute_grabbed_cinematic() -> void:
	if _shift_closing:
		return
	chute_monster.active = false
	# Attach the pale articulated hand DIRECTLY onto the camera lens while dragging into the chute!
	chute_monster.start_face_grab(player.camera)
	player.start_death_cam(Vector3(0.0, 1.56, -5.45), 58.0, Vector3(0.0, 0.0, -4.95), true, 9.0)
	player.add_shake(0.26)
	AudioManager.play_sfx("res://assets/sfx/chute_monster_grab.wav", 2.5, 0.88)
	await get_tree().create_timer(0.92).timeout
	_trigger_game_over("TAKEN", "The chute was full.")


func _on_pink_anomaly_broken(box: BoxItem) -> void:
	if _shift_closing:
		return
	# Dropped Pink Box: stay ABOVE floor (y=0.52), pull slightly back, watch the void husk erupt upward!
	AudioManager.stop_music()
	var bp := box.global_position if is_instance_valid(box) else (player.global_position + (-player.transform.basis.z * 1.2))
	pink_anomaly.spawn_breach(Vector3(bp.x, 0.0, bp.z), int(cfg.get("night", 3)), "drop")
	var back_dir := player.global_position - Vector3(bp.x, player.global_position.y, bp.z)
	back_dir.y = 0.0
	back_dir = back_dir.normalized() if back_dir.length() > 0.05 else Vector3.BACK
	var cam_stand := Vector3(bp.x, 0.52, bp.z) + back_dir * 1.75
	player.start_death_cam(Vector3(bp.x, 1.05, bp.z), 56.0, cam_stand, true, 7.5)
	player.add_shake(0.22)
	await get_tree().create_timer(1.20).timeout
	pink_anomaly.dismiss()
	_trigger_game_over("BREACHED", "It isn't inside anymore.")


func _on_jeremy_touched() -> void:
	if player.inside_vent and (not _is_vent_unlocked("A") or not _is_vent_unlocked("B")):
		GameState.unlock_achievement("forgetful_fella")
	# Lock dead-on onto Jeremy's actual eye height (y=2.73m when standing — NOT his chest at 1.92m!)
	jeremy.visible = true
	var pf := -player.transform.basis.z
	pf.y = 0.0
	pf = pf.normalized() if pf.length() > 0.01 else Vector3.FORWARD
	if player.inside_vent:
		jeremy.global_position = player.global_position + pf * 0.95
		jeremy.global_position.y = 0.0
		jeremy.look_at(Vector3(player.global_position.x, 0.0, player.global_position.z), Vector3.UP)
		player.start_death_cam(jeremy.global_position + Vector3(0.0, 0.72, 0.0), 46.0, Vector3.ZERO, false, 20.0)
	else:
		jeremy.global_position = player.global_position + pf * 1.55
		jeremy.global_position.y = 0.0
		jeremy.look_at(Vector3(player.global_position.x, 0.0, player.global_position.z), Vector3.UP)
		player.start_death_cam(jeremy.global_position + Vector3(0.0, 2.24, 0.0), 52.0, Vector3.ZERO, false, 24.0)
	player.add_shake(0.18)
	AudioManager.play_sfx("res://assets/sfx/jeremy_drone.wav", 2.5, 0.72)
	await get_tree().create_timer(0.65).timeout
	# 75% Backrooms maze, 25% rare Flooded Ankle-Deep Water Cave!
	var scene_path := "res://scenes/flooded_cave.tscn" if randf() < 0.25 else "res://scenes/dreamcore.tscn"
	_send_to_dream(scene_path)


func _send_to_dream(scene_path: String) -> void:
	if _shift_closing:
		return
	_shift_closing = true
	player.controls_locked = true
	hud.trigger_static(0.75)
	AudioManager.play_sfx("res://assets/sfx/jeremy_drone.wav", 2.0, 0.72)

	# Safely drop held box right where the player stood (zero drop count, zero damage, zero Pink breach!)
	# so it's waiting right back in the factory when you escape the Backrooms / Poolrooms.
	var hb := player.release_box_silently()
	if is_instance_valid(hb):
		hb.place_safely()
		hb.chute_slot_index = -1
		hb.rack_slot_index = -1
		var drop_xz := Vector2(player.global_position.x, player.global_position.z)
		if player.inside_vent:
			drop_xz = Vector2(-18.8 if drop_xz.x < 0.0 else 18.8, 5.20)
		hb.global_position = Vector3(drop_xz.x, maxf(0.26, hb.size.y * 0.5), drop_xz.y)
		hb.global_rotation = Vector3.ZERO
		if not active_boxes.has(hb):
			active_boxes.append(hb)

	GameState.returning_from_dream = true
	GameState.dream_return_elapsed = elapsed_time
	GameState.dream_return_bugs = 0
	GameState.dream_return_sorted = sorted_count
	GameState.dream_return_cash = shift_pay
	GameState.dream_return_penalties = total_penalties
	GameState.dream_return_quota_spawned = chute_total_spawned
	GameState.dream_return_wrong_count = wrong_count
	GameState.dream_return_damaged_count = damaged_count
	GameState.dream_return_trash_count = trash_count
	GameState.dream_return_dream_count = dream_count + 1
	GameState.dream_return_events_done = events_done.duplicate()
	GameState.dream_return_wing_a_power = true
	GameState.dream_return_wing_b_power = true
	GameState.dream_return_vending_spent = _shift_vending_spent
	GameState.dream_return_candies = _shift_new_candies.duplicate()
	GameState.dream_return_got_screwdriver = _shift_got_screwdriver
	GameState.dream_return_vent_a = _shift_vent_a
	GameState.dream_return_vent_b = _shift_vent_b
	GameState.dream_return_auto_breach_used = _auto_breach_used
	GameState.dream_return_sightings_used = _sightings_used

	var snap: Array = []
	for b in active_boxes:
		if is_instance_valid(b) and b.on_belt == null:
			snap.append(b.serialize_state())
	GameState.dream_return_boxes_state = snap

	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(scene_path)


func _restore_from_dream() -> void:
	briefing_done = true
	elapsed_time = GameState.dream_return_elapsed
	sorted_count = GameState.dream_return_sorted
	shift_pay = GameState.dream_return_cash
	total_penalties = GameState.dream_return_penalties
	chute_total_spawned = GameState.dream_return_quota_spawned
	wrong_count = GameState.dream_return_wrong_count
	damaged_count = GameState.dream_return_damaged_count
	trash_count = GameState.dream_return_trash_count
	dream_count = GameState.dream_return_dream_count
	events_done = GameState.dream_return_events_done.duplicate()
	is_blackout = false
	wing_a_power = true
	wing_b_power = true
	breaker_a_flipped = true
	breaker_b_flipped = true
	_shift_vending_spent = GameState.dream_return_vending_spent
	_shift_new_candies = GameState.dream_return_candies.duplicate()
	_shift_got_screwdriver = GameState.dream_return_got_screwdriver
	_shift_vent_a = GameState.dream_return_vent_a
	_shift_vent_b = GameState.dream_return_vent_b
	_auto_breach_used = GameState.dream_return_auto_breach_used
	_sightings_used = GameState.dream_return_sightings_used
	# Spawn any Static Bugs that followed the player out of the Backrooms / Poolrooms (3 normally, sometimes 4-5!)
	var n_bugs: int = clampi(GameState.dream_return_bugs, 0, 5)
	GameState.dream_return_bugs = 0
	if n_bugs > 0:
		_bug_drops_left = 2 + (randi() % 2)  # 2-3 forced drops max per bug wave (never Pink!)
		for bi in range(n_bugs):
			var bug := StaticBug.new()
			add_child(bug)
			bug.global_position = player.global_position + Vector3(randf_range(-1.2, 1.2), 1.55 + randf_range(-0.15, 0.25), randf_range(-1.2, 1.2))
			bug.touched_player.connect(_on_static_bug_touched)
			bug.expired.connect(func(b): _static_bugs.erase(b))
			_static_bugs.append(bug)
		hud.show_toast("Something followed you out...", 3.0)
	if _shift_got_screwdriver:
		_screwdriver_spawned = true
	for vw in ["A", "B"]:
		if _vents.has(vw) and _is_vent_unlocked(vw):
			for sm in (_vents[vw]["screws"] as Array):
				(sm as MeshInstance3D).visible = false
	hud.refresh_gear_hud(_shift_got_screwdriver)
	_rebuild_candy_pile()

	for s in GameState.dream_return_boxes_state:
		var box := BoxItem.new()
		add_child(box)
		box.setup(
			str(s.get("type", "green")),
			bool(s.get("damaged", false)),
			int(s.get("trash_variant", -1)),
			int(s.get("cake_flavor", -1)),
			int(s.get("pink_variant", -1)),
			int(s.get("balloon_shape", -1)),
			int(s.get("balloon_color_idx", -1))
		)
		box.penalty_charged = bool(s.get("penalty_charged", false))
		box.drop_count = int(s.get("drop_count", 0))
		var p: Array = s.get("pos", [0, 1.2, -4.76])
		box.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		var cs := int(s.get("chute_slot", -1))
		var rs := int(s.get("rack_slot", -1))
		if cs >= 0 and cs < chute_slots.size():
			box.chute_slot_index = cs
			chute_slots[cs] = box
		elif rs >= 0 and rs < rack_slots.size():
			box.rack_slot_index = rs
			box.place_safely()
			rack_slots[rs] = box
		box.anomaly_broken.connect(_on_pink_anomaly_broken)
		box.box_damaged.connect(_on_box_damaged_by_player)
		active_boxes.append(box)

	GameState.clear_dream_snapshot()
	player.controls_locked = false
	player.capture_mouse()
	hud.trigger_flash(0.9)
	hud.show_toast("You woke up at the chute... power breakers reset.", 4.0)


func _build_arc_swatter() -> void:
	if _swatter_root != null or player == null or player.camera == null:
		return
	_swatter_root = Node3D.new()
	_swatter_root.position = Vector3(0.32, -0.26, -0.52)
	_swatter_root.rotation = Vector3(0.28, -0.18, 0.12)
	_swatter_root.visible = false
	player.camera.add_child(_swatter_root)

	var handle_mat := StandardMaterial3D.new(); handle_mat.albedo_color = Color(0.16, 0.16, 0.18); handle_mat.roughness = 0.72
	var rim_mat := StandardMaterial3D.new(); rim_mat.albedo_color = Color(0.66, 0.20, 0.18); rim_mat.roughness = 0.45
	var grid_mat := StandardMaterial3D.new(); grid_mat.albedo_color = Color(0.68, 0.74, 0.80); grid_mat.metallic = 0.88; grid_mat.roughness = 0.26
	var led_mat := StandardMaterial3D.new(); led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; led_mat.albedo_color = Color(0.25, 0.78, 1.0)

	# Insulated handle + neck + blue charge LED
	var handle := MeshInstance3D.new(); var hm := CapsuleMesh.new(); hm.radius = 0.022; hm.height = 0.24
	handle.mesh = hm; handle.position = Vector3(0.0, -0.10, 0.0); handle.material_override = handle_mat
	_swatter_root.add_child(handle)
	var neck := MeshInstance3D.new(); var nm := BoxMesh.new(); nm.size = Vector3(0.032, 0.08, 0.022)
	neck.mesh = nm; neck.position = Vector3(0.0, 0.05, 0.0); neck.material_override = rim_mat
	_swatter_root.add_child(neck)
	var led := MeshInstance3D.new(); var lm := SphereMesh.new(); lm.radius = 0.008; lm.height = 0.016
	led.mesh = lm; led.position = Vector3(0.0, -0.02, 0.022); led.material_override = led_mat
	_swatter_root.add_child(led)

	# Oval electric hoop frame
	var hoop := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.108; tm.outer_radius = 0.128; tm.rings = 16; tm.ring_segments = 8
	hoop.mesh = tm; hoop.position = Vector3(0.0, 0.20, 0.0); hoop.rotation.x = PI * 0.5; hoop.scale = Vector3(0.92, 1.0, 1.18); hoop.material_override = rim_mat
	_swatter_root.add_child(hoop)

	# Thin crisscrossing electric wire grid
	for gx in [-0.06, -0.03, 0.0, 0.03, 0.06]:
		var wire := MeshInstance3D.new(); var wm := BoxMesh.new(); wm.size = Vector3(0.004, 0.22, 0.004)
		wire.mesh = wm; wire.position = Vector3(gx, 0.20, 0.0); wire.material_override = grid_mat
		_swatter_root.add_child(wire)
	for gy in [0.12, 0.16, 0.20, 0.24, 0.28]:
		var hwire := MeshInstance3D.new(); var hwm := BoxMesh.new(); hwm.size = Vector3(0.18, 0.004, 0.004)
		hwire.mesh = hwm; hwire.position = Vector3(0.0, gy, 0.0); hwire.material_override = grid_mat
		_swatter_root.add_child(hwire)

	# Brief blue electric spark flash mesh + light when swinging!
	_swatter_arc_mesh = MeshInstance3D.new()
	var am := SphereMesh.new(); am.radius = 0.11; am.height = 0.26
	_swatter_arc_mesh.mesh = am; _swatter_arc_mesh.position = Vector3(0.0, 0.20, 0.0)
	_swatter_arc_mesh.scale = Vector3(1.0, 1.0, 0.28)
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.albedo_color = Color(0.32, 0.80, 1.0, 0.72)
	_swatter_arc_mesh.material_override = amat
	_swatter_arc_mesh.visible = false
	_swatter_root.add_child(_swatter_arc_mesh)

	_swatter_arc_light = OmniLight3D.new()
	_swatter_arc_light.position = Vector3(0.0, 0.20, -0.05)
	_swatter_arc_light.light_color = Color(0.28, 0.74, 1.0)
	_swatter_arc_light.light_energy = 0.0
	_swatter_arc_light.omni_range = 4.0
	_swatter_root.add_child(_swatter_arc_light)


func _toggle_or_swing_swatter() -> void:
	if _swatter_root == null:
		_build_arc_swatter()
	# Only equip / unequip on Q / V — clicking LMB manually swings & zaps!
	if not _swatter_equipped:
		_swatter_equipped = true
		_swatter_root.visible = true
		AudioManager.play_sfx("res://assets/sfx/box_pickup.wav", -10.0, 1.35)
		hud.show_toast("Arc Swatter ready [LMB] Swat", 1.8)
	else:
		_swatter_equipped = false
		_swatter_root.visible = false


func _swing_swatter() -> void:
	if _swatter_root == null or _swatter_swing_t > 0.08:
		return
	_swatter_swing_t = 0.26
	_swatter_arc_mesh.visible = true
	_swatter_arc_light.light_energy = 3.8
	AudioManager.play_sfx("res://assets/sfx/swatter_zap.wav", -6.0, randf_range(0.95, 1.15))
	var cam_pos := player.camera.global_position
	var cam_fwd := -player.camera.global_transform.basis.z
	# Zap ONLY the single closest bug in front of the player per swat (3 bugs = 3 swats!)
	var best_idx := -1
	var best_score := 999.0
	for i in range(_static_bugs.size() - 1, -1, -1):
		var bug: StaticBug = _static_bugs[i]
		if not is_instance_valid(bug) or bug.is_dead:
			_static_bugs.remove_at(i)
			continue
		var d := bug.global_position.distance_to(cam_pos)
		var dir_to := (bug.global_position - cam_pos).normalized()
		var aligned := cam_fwd.dot(dir_to)
		if d < 1.15 or (d < 2.25 and aligned > 0.45):
			var score := d - aligned * 0.65
			if score < best_score:
				best_score = score
				best_idx = i
	if best_idx >= 0:
		var hit_bug: StaticBug = _static_bugs[best_idx]
		hit_bug.zap()
		_static_bugs.remove_at(best_idx)


func _on_static_bug_touched(_bug: StaticBug) -> void:
	hud.trigger_bw_glitch(0.42)
	player.add_shake(0.08)
	AudioManager.play_sfx("res://assets/sfx/death_glitch.wav", -14.0, randf_range(1.45, 1.85))
	# Randomized safe drop on non-Pink boxes ONLY (capped at 2-3 drops per bug wave, never breaks or breaches!)
	if _bug_drops_left > 0 and player.held_box != null and player.held_box.box_type != "pink" and not player.held_box.is_finale_box:
		if randf() < 0.55:
			_bug_drops_left -= 1
			var hb := player.release_box_silently()
			var fwd := -player.transform.basis.z
			fwd.y = 0.0; fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
			hb.global_position = player.global_position + fwd * 0.95 + Vector3(0.0, 0.72, 0.0)
			hb.eject_safely_from_belt(fwd * 0.7 + Vector3(0.0, -0.4, 0.0))
			hud.show_toast("Dropped it!", 1.2)


func _update_static_bugs_and_swatter(delta: float) -> void:
	for i in range(_static_bugs.size() - 1, -1, -1):
		var bug: StaticBug = _static_bugs[i]
		if not is_instance_valid(bug) or bug.is_dead:
			_static_bugs.remove_at(i)
			continue
		bug.tick_bug(delta, player.camera)
	if _swatter_root != null and _swatter_swing_t > 0.0:
		_swatter_swing_t = maxf(0.0, _swatter_swing_t - delta)
		var st := 1.0 - (_swatter_swing_t / 0.28)
		var swing := sin(st * PI)
		_swatter_root.position = Vector3(0.32 - swing * 0.28, -0.26 + swing * 0.14, -0.52 - swing * 0.08)
		_swatter_root.rotation = Vector3(0.28 - swing * 0.65, -0.18 + swing * 0.42, 0.12 + swing * 0.55)
		_swatter_arc_light.light_energy = maxf(0.0, _swatter_swing_t * 14.0)
		if _swatter_swing_t <= 0.12:
			_swatter_arc_mesh.visible = false
		if _swatter_swing_t <= 0.0:
			_swatter_root.position = Vector3(0.32, -0.26, -0.52)
			_swatter_root.rotation = Vector3(0.28, -0.18, 0.12)
			_swatter_arc_light.light_energy = 0.0


func _start_finale_sequence(from_hotkey: bool) -> void:
	if _finale_active:
		return
	_finale_active = true
	_finale_decision = ""
	if from_hotkey:
		sorted_count = maxi(sorted_count, int(cfg.get("quota", 14)))
	# Total eerie silence — stop music, chute, monsters & events!
	AudioManager.stop_music()
	if pink_anomaly.is_active:
		pink_anomaly.dismiss()
	if belt_monster.is_present:
		belt_monster.banish()
	chute_monster.active = false
	chute_monster.slam_shutter_reset()
	is_blackout = false
	if jeremy.is_active:
		jeremy.is_active = false
		jeremy.visible = false
	# Spawn one calm, intact, sealed ANM-04 Pink Box right in front of the Exit Door!
	var box := BoxItem.new()
	add_child(box)
	box.setup("pink", false, -1, -1, 0)
	box.is_finale_box = true
	box.is_damaged = false
	box.global_position = Vector3(0.0, 0.27, 4.35)
	box.global_rotation = Vector3(0.0, 0.08, 0.0)
	box.linear_velocity = Vector3.ZERO
	box.angular_velocity = Vector3.ZERO
	active_boxes.append(box)
	_finale_box = box
	AudioManager.play_sfx("res://assets/sfx/shutter_slam.wav", -8.0, 0.72)
	hud.show_status_banner("One last box.", 3.0, Color(0.812, 0.773, 0.678))


func _try_exit_shift() -> void:
	if _shift_closing:
		return
	if GameState.game_mode == "relax":
		_shift_closing = true
		player.controls_locked = true
		player.release_mouse()
		AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -3.0)
		GameState.commit_relax_finish(sorted_count, wrong_count + damaged_count)
		hud.trigger_flash(0.45)
		await get_tree().create_timer(0.50).timeout
		get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
		return
	var quota := int(cfg.get("quota", 16))
	if sorted_count < quota and not _finale_active:
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -8.0)
		hud.show_toast("Sort %d more box(es) first." % (quota - sorted_count), 2.6, Color(1.0, 0.52, 0.42))
		return

	# Check Night 7 Finale decision before committing exit!
	var taking_home := (player.held_box != null and player.held_box.is_finale_box)
	if _finale_active and not taking_home and _finale_decision == "":
		AudioManager.play_sfx(AudioManager.REJECT_SFX, -8.0)
		hud.show_toast("Take care of the box by the door.", 2.6, Color(0.812, 0.773, 0.678))
		return

	_shift_closing = true
	player.controls_locked = true
	player.release_mouse()
	AudioManager.play_sfx("res://assets/sfx/cash_register.wav", -2.0)

	if GameState.game_mode == "rush":
		GameState.commit_rush_victory(elapsed_time, sorted_count, wrong_count + damaged_count)
		hud.trigger_flash(0.5)
		await get_tree().create_timer(0.55).timeout
		get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
		return

	if _finale_active:
		GameState.ending_choice = "home" if taking_home else _finale_decision
		GameState.campaign_completed = true
		GameState.modes_unlocked = true
		GameState.save_game()
		hud.trigger_flash(0.45)
		await get_tree().create_timer(0.55).timeout
		if taking_home:
			get_tree().change_scene_to_file("res://scenes/home_ending.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/ending_scene.tscn")
		return

	var net_pay: int = maxi(0, shift_pay - total_penalties)
	var summary := {
		"night": int(cfg["night"]),
		"sorted": sorted_count,
		"quota": quota,
		"gross_pay": shift_pay,
		"penalties": total_penalties,
		"net_pay": net_pay,
		"vending_spent": _shift_vending_spent,
		"new_candies": _shift_new_candies.duplicate(),
		"wrong_count": wrong_count,
		"damaged_count": damaged_count,
		"trash_count": trash_count,
		"dreams_survived": dream_count,
		"got_screwdriver": _shift_got_screwdriver,
		"vent_a_unlocked": _shift_vent_a,
		"vent_b_unlocked": _shift_vent_b,
	}
	GameState.commit_shift_victory(summary)
	hud.trigger_flash(0.5)
	await get_tree().create_timer(0.55).timeout
	if GameState.campaign_completed:
		get_tree().change_scene_to_file("res://scenes/ending_scene.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")


func _trigger_game_over(title: String, body: String) -> void:
	if _shift_closing:
		return
	match title:
		"FIRED": GameState.unlock_achievement("late")
		"MAULED": GameState.unlock_achievement("pet_hound")
		"TAKEN": GameState.unlock_achievement("chosen_one")
		"BREACHED": GameState.unlock_achievement("butterfingers")
		"EXPOSURE": GameState.unlock_achievement("spicy_cargo")
	_shift_closing = true
	player.controls_locked = true
	player.release_mouse()
	player.add_shake(0.22)
	hud.trigger_death_glitch(title, 1.25)
	GameState.record_shift_failure(title, body)
	await get_tree().create_timer(1.28).timeout
	get_tree().change_scene_to_file("res://scenes/shift_summary.tscn")
