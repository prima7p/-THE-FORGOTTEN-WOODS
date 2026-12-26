extends Node3D

var camera_rig: IsometricCamera
var explorer_party: ExplorerParty
var hud: ExplorationHUD
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D

var _encounters: Array[WorldEncounterTrigger] = []
var _interactables: Array[WorldInteractable] = []
var _fireflies: Array[Node3D] = []
var _current_area: String = ""
var _transitioning: bool = false
var _time: float = 0.0

func _ready() -> void:
	_build_lighting_and_sky()
	_build_forgotten_woods_terrain()
	_build_six_areas_props()
	_spawn_interactables_and_encounters()
	_spawn_party_and_camera()
	_build_hud()
	AudioManager.play_bgm("bgm_forest")
	AudioManager.play_ambient(true)
	_update_area_detection(true)

func _build_lighting_and_sky() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.21, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.74, 0.64)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.30, 0.28)
	env.fog_density = 0.011
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color(0.98, 0.94, 0.82)
	sun_light.light_energy = 1.25
	sun_light.shadow_enabled = true
	sun_light.rotation_degrees = Vector3(-52, 34, 0)
	add_child(sun_light)

func _add_ground_patch(pos: Vector3, size: Vector2, color: Color, y_off: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(size.x, 0.3, size.y)
	mi.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	mi.material_override = mat
	mi.position = Vector3(pos.x, -0.15 + y_off, pos.z)
	add_child(mi)

func _add_static_box_collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _build_forgotten_woods_terrain() -> void:
	# Base meadow terrain (74 x 74)
	_add_ground_patch(Vector3(0, 0, 0), Vector2(74, 74), Color(0.20, 0.42, 0.23), 0.0)

	# 1. Forest Entrance (SW warm moss & dirt clearing)
	_add_ground_patch(Vector3(-20, 0, 20), Vector2(24, 20), Color(0.25, 0.49, 0.25), 0.01)
	_add_ground_patch(Vector3(-18, 0, 14), Vector2(5.5, 22), Color(0.46, 0.37, 0.24), 0.02)
	_add_ground_patch(Vector3(-9, 0, 3), Vector2(18, 4.5), Color(0.46, 0.37, 0.24), 0.02)

	# 2. Mushroom Garden (NW teal-moss soil)
	_add_ground_patch(Vector3(-20, 0, -14), Vector2(26, 26), Color(0.15, 0.36, 0.32), 0.015)

	# 3. River Side (animated shader river running North-South at X = 0)
	_add_ground_patch(Vector3(0, 0, 0), Vector2(8.5, 74), Color(0.42, 0.38, 0.28), 0.005)
	var river := MeshInstance3D.new()
	var rmesh := PlaneMesh.new()
	rmesh.size = Vector2(6.4, 72.0)
	rmesh.subdivide_width = 8
	rmesh.subdivide_depth = 36
	river.mesh = rmesh
	var water_shader := load("res://shaders/water_river.gdshader")
	if water_shader is Shader:
		var smat := ShaderMaterial.new()
		smat.shader = water_shader
		river.material_override = smat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.14, 0.56, 0.72)
		river.material_override = fallback
	river.position = Vector3(0.0, 0.04, 0.0)
	add_child(river)

	# River Side East sandy/lush bank (SE)
	_add_ground_patch(Vector3(17, 0, 18), Vector2(24, 22), Color(0.24, 0.48, 0.30), 0.015)

	# 4. Wooden Bridge spanning the river at Z = 3.0
	var bridge := EnvironmentPropBuilder.create_wooden_bridge(9.2, 5.0)
	bridge.position = Vector3(0.0, 0.05, 3.0)
	add_child(bridge)

	# River colliders North & South of the bridge so player crosses via the Wooden Bridge
	_add_static_box_collider(Vector3(0, 1.0, -18.5), Vector3(5.6, 3.0, 36.0))
	_add_static_box_collider(Vector3(0, 1.0, 22.0), Vector3(5.6, 3.0, 32.0))

	# 5. Ancient Ruins stone plaza (East)
	_add_ground_patch(Vector3(17, 0, -2), Vector2(20, 16), Color(0.36, 0.39, 0.37), 0.02)

	# 6. Dark Forest (NE shadowy indigo soil)
	_add_ground_patch(Vector3(20, 0, -22), Vector2(26, 22), Color(0.13, 0.16, 0.24), 0.02)

	# Outer World Boundaries (-33 to +33)
	_add_static_box_collider(Vector3(0, 1.5, -34.0), Vector3(72, 4, 2))
	_add_static_box_collider(Vector3(0, 1.5, 34.0), Vector3(72, 4, 2))
	_add_static_box_collider(Vector3(-34.0, 1.5, 0), Vector3(2, 4, 72))
	_add_static_box_collider(Vector3(34.0, 1.5, 0), Vector3(2, 4, 72))

func _place_prop(prop: Node3D, pos: Vector3, yaw_deg: float = 0.0, add_collider: bool = false, col_radius: float = 0.85) -> void:
	prop.position = pos
	prop.rotation_degrees.y = yaw_deg
	add_child(prop)
	if add_collider:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = col_radius
		cyl.height = 2.6
		cs.shape = cyl
		cs.position.y = 1.3
		body.add_child(cs)
		add_child(body)

func _build_six_areas_props() -> void:
	# Perimeter forest ring
	for i in range(-31, 33, 6):
		var is_dark_n := i > 4
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(is_dark_n, 1.25), Vector3(i, 0, -32), i * 17.0)
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(false, 1.2), Vector3(i, 0, 32), i * 23.0)
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(i < -6, 1.15), Vector3(-32, 0, i), i * 19.0)
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(i < -8, 1.25), Vector3(32, 0, i), i * 31.0)

	# 1. Forest Entrance (SW): warm lanterns, flowers, trees, boulders
	_place_prop(EnvironmentPropBuilder.create_lantern_post(), Vector3(-22, 0, 20), 45)
	_place_prop(EnvironmentPropBuilder.create_lantern_post(), Vector3(-11, 0, 11), -30)
	for fp in [Vector3(-26, 0, 19), Vector3(-20, 0, 26), Vector3(-15, 0, 24), Vector3(-12, 0, 18), Vector3(-24, 0, 14)]:
		_place_prop(EnvironmentPropBuilder.create_flower_cluster(Color(0.98, 0.84, 0.28)), fp, fp.x * 13.0)
	for tp in [Vector3(-29, 0, 26), Vector3(-28, 0, 14), Vector3(-9, 0, 25), Vector3(-10, 0, 12)]:
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(false, 1.05), tp, tp.z * 11.0, true, 0.8)

	# 2. Mushroom Garden (NW): bioluminescent mushrooms & fireflies
	var mush_specs := [
		{"pos": Vector3(-25, 0, -6), "col": Color(0.22, 0.95, 0.84), "s": 1.35, "l": true},
		{"pos": Vector3(-21, 0, -18), "col": Color(0.90, 0.34, 0.86), "s": 1.5, "l": true},
		{"pos": Vector3(-13, 0, -6), "col": Color(0.32, 0.86, 0.98), "s": 1.1, "l": false},
		{"pos": Vector3(-11, 0, -19), "col": Color(0.24, 0.96, 0.72), "s": 1.4, "l": true},
		{"pos": Vector3(-27, 0, -22), "col": Color(0.96, 0.42, 0.68), "s": 1.2, "l": false},
		{"pos": Vector3(-18, 0, -25), "col": Color(0.30, 0.92, 0.90), "s": 1.3, "l": false}
	]
	for ms in mush_specs:
		_place_prop(EnvironmentPropBuilder.create_glowing_mushroom(ms["col"], ms["s"], ms["l"]), ms["pos"], 0.0, true, 0.7)

	# 3 & 4. Wooden Bridge & River Side: bridge lanterns, boulders, riverside blooms
	_place_prop(EnvironmentPropBuilder.create_lantern_post(), Vector3(-5.2, 0, 0.2), 0)
	_place_prop(EnvironmentPropBuilder.create_lantern_post(), Vector3(5.2, 0, 5.8), 180)
	for rp in [Vector3(-5.5, 0, 14), Vector3(6.2, 0, 13), Vector3(6.8, 0, 22), Vector3(23, 0, 24), Vector3(11, 0, 26)]:
		_place_prop(EnvironmentPropBuilder.create_rock(1.15), rp, rp.x * 20.0, true, 0.85)
	for fl in [Vector3(9, 0, 15), Vector3(12, 0, 11), Vector3(19, 0, 20), Vector3(22, 0, 14)]:
		_place_prop(EnvironmentPropBuilder.create_flower_cluster(Color(0.48, 0.84, 1.0)), fl, fl.z * 9.0)

	# 5. Ancient Ruins (East): weathered pillars & runic rocks
	var pillars := [
		{"pos": Vector3(10, 0, -7), "broken": false},
		{"pos": Vector3(22, 0, -7), "broken": true},
		{"pos": Vector3(10, 0, 3), "broken": true},
		{"pos": Vector3(22, 0, 3), "broken": false},
		{"pos": Vector3(26, 0, -2), "broken": false}
	]
	for p in pillars:
		_place_prop(EnvironmentPropBuilder.create_ruin_pillar(p["broken"], 1.1), p["pos"], 0.0, true, 0.75)

	# 6. Dark Forest (NE): twisted indigo pines & eerie glowing mushrooms
	for dp in [Vector3(10, 0, -16), Vector3(12, 0, -26), Vector3(27, 0, -15), Vector3(28, 0, -26), Vector3(19, 0, -29)]:
		_place_prop(EnvironmentPropBuilder.create_low_poly_tree(true, 1.3), dp, dp.x * 15.0, true, 0.9)
	for dm in [Vector3(14, 0, -20), Vector3(25, 0, -20), Vector3(17, 0, -15), Vector3(24, 0, -26)]:
		_place_prop(EnvironmentPropBuilder.create_glowing_mushroom(Color(0.72, 0.28, 0.96), 1.15, true), dm, 0.0, true, 0.65)

	# Ambient floating fireflies across the woods
	var ff_mat := StandardMaterial3D.new()
	ff_mat.albedo_color = Color(0.95, 0.98, 0.55)
	ff_mat.emission_enabled = true
	ff_mat.emission = Color(0.92, 0.98, 0.45)
	ff_mat.emission_energy_multiplier = 2.6
	for i in range(28):
		var ff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		ff.mesh = sm
		ff.material_override = ff_mat
		var fx := randf_range(-28.0, 28.0)
		var fz := randf_range(-28.0, 28.0)
		ff.position = Vector3(fx, randf_range(1.1, 3.0), fz)
		ff.set_meta("base_pos", ff.position)
		ff.set_meta("phase", randf_range(0.0, TAU))
		add_child(ff)
		_fireflies.append(ff)

func _spawn_interactables_and_encounters() -> void:
	# Camp Shrine at Forest Entrance
	var shrine := WorldInteractable.new()
	shrine.position = Vector3(-26.5, 0.0, 24.5)
	shrine.configure_shrine("entrance_shrine")
	add_child(shrine)
	_interactables.append(shrine)

	# Treasure Chests
	var chest_garden := WorldInteractable.new()
	chest_garden.position = Vector3(-26.0, 0.0, -14.0)
	chest_garden.configure_chest("chest_mushroom_garden", "forest_elixir", 45)
	add_child(chest_garden)
	_interactables.append(chest_garden)

	var chest_ruins := WorldInteractable.new()
	chest_ruins.position = Vector3(24.5, 0.0, -3.0)
	chest_ruins.configure_chest("chest_ancient_ruins", "ancient_bark_plate", 65)
	add_child(chest_ruins)
	_interactables.append(chest_ruins)

	# 5 Tactical Battle Encounters across the Forgotten Woods
	var encounter_defs := [
		{"id": "forest_entrance_arena", "label": "Mushroom Slimes", "arch": "mushroom_slime", "pos": Vector3(-14.0, 0, 17.0), "boss": false},
		{"id": "mushroom_garden_arena", "label": "Fungal Ambush", "arch": "mushroom_slime", "pos": Vector3(-17.0, 0, -12.0), "boss": false},
		{"id": "river_side_arena", "label": "Forest Goblins", "arch": "forest_goblin", "pos": Vector3(15.0, 0, 17.0), "boss": false},
		{"id": "ancient_ruins_arena", "label": "Shadow Cats", "arch": "shadow_cat", "pos": Vector3(16.0, 0, -2.0), "boss": false},
		{"id": "dark_forest_boss_arena", "label": "Ancient Mushroom", "arch": "ancient_mushroom", "pos": Vector3(20.0, 0, -22.0), "boss": true}
	]
	for ed in encounter_defs:
		var trig := WorldEncounterTrigger.new()
		trig.position = ed["pos"]
		trig.configure(ed["id"], ed["label"], ed["arch"], ed["boss"])
		trig.encounter_triggered.connect(_on_encounter_triggered)
		add_child(trig)
		_encounters.append(trig)

func _spawn_party_and_camera() -> void:
	explorer_party = ExplorerParty.new()
	explorer_party.position = GameManager.player_world_position
	add_child(explorer_party)

	camera_rig = IsometricCamera.new()
	camera_rig.default_zoom = 18.0
	camera_rig.min_zoom = 11.0
	camera_rig.max_zoom = 29.0
	camera_rig.allow_keyboard_pan = false
	camera_rig.set_bounds(Vector2(-30.0, -30.0), Vector2(30.0, 30.0))
	add_child(camera_rig)
	camera_rig.focus_on(explorer_party.position, true)
	camera_rig.set_follow_target(explorer_party)

	explorer_party.camera_ref = camera_rig

func _build_hud() -> void:
	hud = ExplorationHUD.new()
	hud.modal_toggled.connect(func(is_open: bool):
		explorer_party.movement_locked = is_open
	)
	hud.quick_save_requested.connect(_on_quick_save)
	hud.respawn_enemies_requested.connect(_on_respawn_enemies)
	add_child(hud)

func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event.is_action_pressed("open_inventory"):
		if hud.is_modal_open():
			hud.close_modal()
		else:
			hud.open_modal(0)
	elif event.is_action_pressed("ui_cancel") and hud.is_modal_open():
		hud.close_modal()
	elif event.is_action_pressed("quick_save") and not hud.is_modal_open():
		_on_quick_save()
	elif event.is_action_pressed("interact") and not hud.is_modal_open():
		_try_interact_nearest()

func _process(delta: float) -> void:
	_time += delta
	for ff in _fireflies:
		var bp: Vector3 = ff.get_meta("base_pos")
		var ph: float = float(ff.get_meta("phase"))
		ff.position = bp + Vector3(sin(_time * 0.9 + ph) * 0.7, sin(_time * 1.7 + ph) * 0.35, cos(_time * 0.8 + ph) * 0.7)

	if _transitioning or explorer_party == null:
		return

	_update_area_detection(false)
	_check_proximity_and_prompts()

func _get_area_for_position(pos: Vector3) -> String:
	if absf(pos.x) <= 5.2 and pos.z >= -0.5 and pos.z <= 6.5:
		return "Wooden Bridge"
	if pos.x < -5.2:
		if pos.z > 7.5:
			return "Forest Entrance"
		return "Mushroom Garden"
	else:
		if pos.z > 8.5:
			return "River Side"
		elif pos.z > -11.5:
			return "Ancient Ruins"
		return "Dark Forest"

func _update_area_detection(initial: bool) -> void:
	var detected := _get_area_for_position(explorer_party.global_position)
	if detected != _current_area:
		_current_area = detected
		GameManager.current_area_name = detected
		GameManager.area_changed.emit(detected)
		if hud:
			hud.set_area_name(detected, not initial)
		_tint_atmosphere_for_area(detected)

func _tint_atmosphere_for_area(area: String) -> void:
	if world_env == null or world_env.environment == null:
		return
	var target_fog := Color(0.16, 0.30, 0.28)
	var target_ambient := Color(0.55, 0.74, 0.64)
	match area:
		"Forest Entrance":
			target_fog = Color(0.18, 0.34, 0.27)
			target_ambient = Color(0.66, 0.82, 0.66)
		"Mushroom Garden":
			target_fog = Color(0.10, 0.28, 0.32)
			target_ambient = Color(0.45, 0.80, 0.78)
		"Wooden Bridge", "River Side":
			target_fog = Color(0.14, 0.30, 0.36)
			target_ambient = Color(0.62, 0.82, 0.88)
		"Ancient Ruins":
			target_fog = Color(0.18, 0.22, 0.28)
			target_ambient = Color(0.66, 0.70, 0.78)
		"Dark Forest":
			target_fog = Color(0.10, 0.08, 0.18)
			target_ambient = Color(0.46, 0.36, 0.68)
	var tw := create_tween()
	tw.tween_property(world_env.environment, "fog_light_color", target_fog, 0.9)
	tw.parallel().tween_property(world_env.environment, "ambient_light_color", target_ambient, 0.9)

func _check_proximity_and_prompts() -> void:
	var ppos := explorer_party.global_position
	var prompt := ""

	# Check direct battle collision with roaming enemy encounters
	for enc in _encounters:
		if not enc.is_active():
			continue
		var d := enc.distance_to_player(ppos)
		if d <= enc.trigger_radius:
			enc.trigger_battle()
			return
		elif d <= enc.trigger_radius + 2.4:
			prompt = "[E] Engage %s in Tactical Battle!" % enc.encounter_label

	# Check shrine & treasure chests
	if prompt == "":
		for inter in _interactables:
			if inter.distance_to_player(ppos) <= inter.interact_radius:
				prompt = inter.prompt_text
				break

	if hud:
		hud.set_interaction_prompt(prompt)

func _try_interact_nearest() -> void:
	var ppos := explorer_party.global_position
	for enc in _encounters:
		if enc.is_active() and enc.distance_to_player(ppos) <= enc.trigger_radius + 2.6:
			enc.trigger_battle()
			return
	for inter in _interactables:
		if inter.distance_to_player(ppos) <= inter.interact_radius:
			var msg := inter.interact()
			if hud:
				hud.show_toast(msg)
				hud.refresh_all()
			return

func _on_encounter_triggered(encounter_id: String, encounter_label: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	explorer_party.movement_locked = true
	AudioManager.play_sfx("attack")
	if hud:
		hud.set_interaction_prompt("")
		hud.show_toast("Encountered %s! Entering Tactical Grid..." % encounter_label)
	var retreat_offset := Vector3(0.0, 0.0, 2.8)
	var safe_return := explorer_party.global_position + retreat_offset
	safe_return.x = clampf(safe_return.x, -30.0, 30.0)
	safe_return.z = clampf(safe_return.z, -30.0, 30.0)
	get_tree().create_timer(0.45).timeout.connect(func():
		GameManager.start_battle(encounter_id, safe_return)
	)

func _on_quick_save() -> void:
	GameManager.player_world_position = explorer_party.global_position
	GameManager.save_to_disk()

func _on_respawn_enemies() -> void:
	GameManager.defeated_encounters.clear()
	GameManager.player_world_position = explorer_party.global_position
	GameManager.go_to_exploration()
