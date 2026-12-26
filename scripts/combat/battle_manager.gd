class_name BattleManager
extends Node3D

var grid_manager: GridManager
var turn_manager: TurnManager
var combat_system: CombatSystem
var action_manager: ActionManager
var enemy_ai: EnemyAI
var vfx_manager: VFXManager
var camera_rig: IsometricCamera
var hud: BattleHUD

var map_data: EncounterMapData
var _units_root: Node3D
var _battle_ended: bool = false
var _enemy_phase_running: bool = false

func _ready() -> void:
	DataRegistry.ensure_loaded()
	map_data = DataRegistry.get_map(GameManager.active_encounter_id)
	if map_data == null:
		map_data = DataRegistry.get_map("forest_entrance_arena")
	_setup_scene_systems()
	_spawn_units()
	_start_battle()

func _setup_scene_systems() -> void:
	# Atmospheric lighting tailored to the arena map
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = map_data.fog_color.darkened(0.4) if map_data else Color(0.08, 0.14, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = map_data.ambient_color if map_data else Color(0.7, 0.85, 0.78)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = map_data.fog_color if map_data else Color(0.15, 0.28, 0.25)
	env.fog_density = 0.012
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.98, 0.94, 0.86)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-52, 36, 0)
	add_child(sun)

	# 15x15 Tactical Grid
	grid_manager = GridManager.new()
	grid_manager.name = "GridManager"
	add_child(grid_manager)
	grid_manager.build_from_map(map_data)

	_units_root = Node3D.new()
	_units_root.name = "UnitsRoot"
	add_child(_units_root)

	vfx_manager = VFXManager.new()
	vfx_manager.name = "VFXManager"
	add_child(vfx_manager)

	# Isometric Battle Camera
	camera_rig = IsometricCamera.new()
	camera_rig.name = "IsometricCamera"
	camera_rig.default_zoom = 23.0
	camera_rig.min_zoom = 13.0
	camera_rig.max_zoom = 34.0
	camera_rig.allow_keyboard_pan = true
	camera_rig.set_bounds(Vector2(-16.0, -16.0), Vector2(16.0, 16.0))
	add_child(camera_rig)
	camera_rig.focus_on(Vector3.ZERO, true)

	# Core Combat Managers
	turn_manager = TurnManager.new()
	turn_manager.name = "TurnManager"
	add_child(turn_manager)

	combat_system = CombatSystem.new()
	combat_system.name = "CombatSystem"
	add_child(combat_system)
	combat_system.setup(grid_manager, vfx_manager, camera_rig)
	combat_system.log_message.connect(_on_combat_log)
	combat_system.unit_defeated.connect(_on_unit_defeated)

	action_manager = ActionManager.new()
	action_manager.name = "ActionManager"
	add_child(action_manager)
	action_manager.setup(grid_manager, combat_system, turn_manager, camera_rig)
	action_manager.unit_selected.connect(_on_unit_selected)
	action_manager.enemy_inspected.connect(_on_enemy_inspected)
	action_manager.action_completed.connect(_on_player_action_completed)
	action_manager.end_turn_requested.connect(_on_end_turn_requested)
	action_manager.status_hint.connect(func(msg: String):
		if hud:
			hud.set_hint(msg)
	)
	action_manager.mode_changed.connect(func(_m): _refresh_hud())

	enemy_ai = EnemyAI.new()
	enemy_ai.name = "EnemyAI"
	add_child(enemy_ai)

	# Tactical Battle HUD
	hud = BattleHUD.new()
	hud.name = "BattleHUD"
	add_child(hud)
	hud.set_arena_title("%s — %s (15x15 Grid)" % [map_data.area_name, map_data.display_name])
	hud.move_pressed.connect(action_manager.begin_move_mode)
	hud.attack_pressed.connect(action_manager.begin_attack_mode)
	hud.skill_selected.connect(action_manager.begin_skill_mode)
	hud.item_selected.connect(action_manager.begin_item_mode)
	hud.wait_pressed.connect(action_manager.execute_wait)
	hud.undo_pressed.connect(action_manager.execute_undo)
	hud.end_turn_pressed.connect(action_manager.request_end_turn)
	hud.unit_chip_clicked.connect(_on_turn_chip_clicked)
	hud.result_continue_pressed.connect(_on_result_continue)
	hud.result_retry_pressed.connect(_on_result_retry)
	hud.result_menu_pressed.connect(GameManager.go_to_main_menu)

	turn_manager.phase_changed.connect(_on_phase_changed)

func _spawn_units() -> void:
	var players: Array[BattleUnit] = []
	var enemies: Array[BattleUnit] = []

	for i in range(GameManager.party.size()):
		var member := GameManager.party[i]
		var spawn := map_data.player_spawns[i] if i < map_data.player_spawns.size() else Vector2i(2, 5 + i * 2)
		var unit := BattleUnit.new()
		unit.setup_from_party_member(member, spawn)
		unit.position = grid_manager.grid_to_world(spawn)
		unit.rotation_degrees.y = 90.0
		_units_root.add_child(unit)
		grid_manager.set_unit_tile(unit, spawn)
		unit.stats_changed.connect(func(_u): _refresh_hud())
		players.append(unit)

	var name_counts: Dictionary = {}
	for i in range(map_data.enemy_ids.size()):
		var eid := map_data.enemy_ids[i]
		var edata := DataRegistry.get_enemy(eid)
		if edata == null:
			continue
		var count: int = int(name_counts.get(eid, 0)) + 1
		name_counts[eid] = count
		var suffix := "" if (edata.is_boss or count == 1) else " #%d" % count
		var spawn := map_data.enemy_spawns[i] if i < map_data.enemy_spawns.size() else Vector2i(11, 5 + i * 2)
		var unit := BattleUnit.new()
		unit.setup_from_enemy_data(edata, spawn, suffix)
		unit.position = grid_manager.grid_to_world(spawn)
		unit.rotation_degrees.y = -90.0
		_units_root.add_child(unit)
		grid_manager.set_unit_tile(unit, spawn)
		unit.stats_changed.connect(func(_u): _refresh_hud())
		enemies.append(unit)

	turn_manager.initialize(players, enemies)

func _start_battle() -> void:
	_battle_ended = false
	hud.append_log("Battle started: %s (%s)!" % [map_data.display_name, map_data.area_name])
	var living_enemies := turn_manager.get_living_enemies()
	if living_enemies.size() > 0:
		hud.update_enemy_inspector(living_enemies[0])
	turn_manager.start_player_phase(combat_system, true)
	var first_hero := turn_manager.get_first_ready_player()
	if first_hero != null:
		action_manager.select_unit(first_hero, true)
	_refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
	if _battle_ended or turn_manager.current_phase != TurnManager.Phase.PLAYER_PHASE:
		return

	if event is InputEventMouseMotion:
		var coords := grid_manager.screen_point_to_grid(camera_rig.camera, event.position)
		grid_manager.update_hover(coords)
		action_manager.on_tile_hovered(coords)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var coords := grid_manager.screen_point_to_grid(camera_rig.camera, event.position)
			if grid_manager.is_in_bounds(coords):
				action_manager.on_tile_clicked(coords)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if action_manager.current_mode != ActionManager.Mode.IDLE:
				hud.close_sub_panel()
				action_manager.cancel_current_mode()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				action_manager.begin_move_mode()
			KEY_2:
				action_manager.begin_attack_mode()
			KEY_5:
				action_manager.execute_wait()
			KEY_Z:
				action_manager.execute_undo()
			KEY_SPACE:
				action_manager.request_end_turn()
			KEY_ESCAPE:
				hud.close_sub_panel()
				action_manager.cancel_current_mode()

func _on_combat_log(text: String) -> void:
	if hud:
		hud.append_log(text)

func _on_unit_selected(unit: BattleUnit) -> void:
	if hud:
		hud.update_selected_hero(unit)
	_refresh_hud()

func _on_enemy_inspected(enemy: BattleUnit) -> void:
	if hud:
		hud.update_enemy_inspector(enemy)

func _on_turn_chip_clicked(unit: BattleUnit) -> void:
	if _battle_ended:
		return
	if unit.is_player_unit and turn_manager.current_phase == TurnManager.Phase.PLAYER_PHASE:
		action_manager.select_unit(unit, true)
	else:
		camera_rig.focus_on(grid_manager.grid_to_world(unit.grid_coords))
		if not unit.is_player_unit:
			hud.update_enemy_inspector(unit)

func _on_unit_defeated(_unit: BattleUnit) -> void:
	_refresh_hud()
	_check_battle_end()

func _on_player_action_completed() -> void:
	_refresh_hud()
	if _check_battle_end():
		return
	if turn_manager.are_all_players_done():
		_begin_enemy_phase()
	elif action_manager.selected_unit == null or action_manager.selected_unit.is_done or not action_manager.selected_unit.is_alive:
		var next_hero := turn_manager.get_first_ready_player()
		if next_hero != null:
			action_manager.select_unit(next_hero, true)

func _on_end_turn_requested() -> void:
	if _battle_ended or turn_manager.current_phase != TurnManager.Phase.PLAYER_PHASE:
		return
	_begin_enemy_phase()

func _on_phase_changed(new_phase: TurnManager.Phase, turn_num: int) -> void:
	if hud:
		hud.show_phase_banner(new_phase, turn_num)
		hud.append_log("=== %s (Turn %d) ===" % [
			"PLAYER PHASE" if new_phase == TurnManager.Phase.PLAYER_PHASE else "ENEMY PHASE", turn_num
		])
	_refresh_hud()

func _begin_enemy_phase() -> void:
	if _battle_ended or _enemy_phase_running:
		return
	_enemy_phase_running = true
	action_manager.reset_for_phase()
	hud.close_sub_panel()
	turn_manager.start_enemy_phase(combat_system, true)
	_refresh_hud()

	if _check_battle_end():
		_enemy_phase_running = false
		return

	await get_tree().create_timer(0.65).timeout

	for enemy in turn_manager.get_living_enemies():
		if _battle_ended:
			break
		if not enemy.is_alive or enemy.is_done:
			continue
		hud.update_enemy_inspector(enemy)
		hud.set_hint("%s is planning its move..." % enemy.display_name)
		await enemy_ai.execute_enemy_turn(
			enemy,
			turn_manager.get_all_units(),
			grid_manager,
			combat_system,
			camera_rig,
			true
		)
		_refresh_hud()
		if _check_battle_end():
			_enemy_phase_running = false
			return

	_enemy_phase_running = false
	if not _battle_ended:
		turn_manager.advance_to_next_round(combat_system, true)
		if _check_battle_end():
			return
		var ready_hero := turn_manager.get_first_ready_player()
		if ready_hero != null:
			action_manager.select_unit(ready_hero, true)
		_refresh_hud()

func _check_battle_end() -> bool:
	if _battle_ended:
		return true
	var outcome := turn_manager.check_battle_outcome()
	if outcome == "ongoing":
		return false

	_battle_ended = true
	action_manager.reset_for_phase()

	for p in turn_manager.player_units:
		p.sync_back_to_party()

	if outcome == "victory":
		AudioManager.stop_bgm()
		AudioManager.play_sfx("victory")
		var total_exp := map_data.bonus_exp
		var total_gold := map_data.bonus_gold
		var drops: Array[String] = []
		if map_data.reward_item_id != "":
			drops.append(map_data.reward_item_id)
		for e in turn_manager.enemy_units:
			total_exp += e.exp_reward
			total_gold += e.gold_reward
			if e.drop_item_id != "" and not drops.has(e.drop_item_id):
				drops.append(e.drop_item_id)
		var summary := GameManager.apply_battle_victory(map_data.id, total_exp, total_gold, drops)
		hud.append_log("VICTORY! Earned %d EXP & %d Gold!" % [int(summary["total_exp"]), int(summary["total_gold"])])
		hud.show_battle_result(true, summary)
	else:
		AudioManager.stop_bgm()
		AudioManager.play_sfx("defeat")
		hud.append_log("DEFEAT... The party was overwhelmed.")
		hud.show_battle_result(false, {})
	return true

func _refresh_hud() -> void:
	if hud == null:
		return
	var is_player := (turn_manager.current_phase == TurnManager.Phase.PLAYER_PHASE)
	var busy := (action_manager.current_mode == ActionManager.Mode.BUSY) or _enemy_phase_running or _battle_ended
	hud.update_turn_order(turn_manager.get_turn_order_list(), action_manager.selected_unit)
	hud.update_selected_hero(action_manager.selected_unit)
	hud.update_action_buttons(is_player, action_manager.selected_unit, action_manager.can_undo(), busy)
	if hud._inspected_enemy != null and is_instance_valid(hud._inspected_enemy):
		hud.update_enemy_inspector(hud._inspected_enemy)

func _on_result_continue() -> void:
	GameManager.go_to_exploration()

func _on_result_retry() -> void:
	GameManager.heal_entire_party()
	GameManager.start_battle(map_data.id, GameManager.player_world_position)
