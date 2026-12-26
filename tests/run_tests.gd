extends Node

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []

func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("  [FAIL] ", label)

func _ready() -> void:
	call_deferred("_run_all_tests")

func _run_all_tests() -> void:
	var tree := get_tree()
	var root := tree.root
	print("==============================================================")
	print("  FORESTBOUND: THE FORGOTTEN WOODS — AUTOMATED TEST SUITE")
	print("==============================================================")

	# 1. Data Registry & Resource Loading
	print("\n[1] Testing DataRegistry & .tres Resources...")
	DataRegistry.ensure_loaded()
	_assert(DataRegistry.characters.size() == 3, "Loaded all 3 hero CharacterStatsData resources")
	_assert(DataRegistry.enemies.size() == 4, "Loaded all 4 enemy EnemyStatsData resources (including Boss)")
	_assert(DataRegistry.skills.size() == 15, "Loaded all 15 SkillData resources")
	_assert(DataRegistry.items.size() == 8, "Loaded all 8 ItemData resources (consumables & equipment)")
	_assert(DataRegistry.maps.size() == 5, "Loaded all 5 15x15 EncounterMapData resources")
	_assert(AudioManager._streams.size() == 14, "AudioManager loaded all 14 WAV BGM, Ambient & SFX streams")

	var mira_data := DataRegistry.get_character("mira")
	_assert(mira_data != null and mira_data.level == 6 and mira_data.max_hp == 24 and mira_data.max_mp == 12 and mira_data.attack == 6 and mira_data.defense == 3 and mira_data.movement == 4,
		"Mira exact spec stats verified (Lv.6, HP 24, MP 12, ATK 6, DEF 3, MOV 4)")

	# 2. Main Menu Scene
	print("\n[2] Testing Main Menu Scene & Settings...")
	var menu_packed := load("res://scenes/menu/main_menu.tscn") as PackedScene
	_assert(menu_packed != null, "Main Menu scene loads cleanly")
	var menu_inst := menu_packed.instantiate()
	root.add_child(menu_inst)
	await tree.process_frame
	_assert(menu_inst.find_child("NewGameButton", true, false) != null, "Main Menu has New Game button")
	_assert(menu_inst.find_child("ContinueButton", true, false) != null, "Main Menu has Continue button")
	_assert(menu_inst.find_child("SettingsButton", true, false) != null, "Main Menu has Settings button")
	_assert(menu_inst.find_child("ExitButton", true, false) != null, "Main Menu has Exit button")
	menu_inst.queue_free()
	await tree.process_frame

	# 3. Exploration World & Isometric Camera & 6 Forgotten Woods Areas
	print("\n[3] Testing Forgotten Woods World, Character Movement & Isometric Camera...")
	GameManager.initialize_new_game_data()
	var world_packed := load("res://scenes/world/forgotten_woods.tscn") as PackedScene
	_assert(world_packed != null, "Forgotten Woods exploration scene loads cleanly")
	var world_inst := world_packed.instantiate()
	root.add_child(world_inst)
	await tree.process_frame
	await tree.process_frame
	_assert(world_inst.explorer_party != null, "ExplorerParty spawned in Forgotten Woods")
	_assert(world_inst.camera_rig != null and is_equal_approx(world_inst.camera_rig.pitch_degrees, -45.0),
		"IsometricCamera initialized at 45-degree pitch")

	# Verify camera zoom clamping & focus boundary clamping
	world_inst.camera_rig.zoom_by(-100.0)
	_assert(is_equal_approx(world_inst.camera_rig._target_zoom, world_inst.camera_rig.min_zoom), "Camera zoom-in respects min_zoom clamp")
	world_inst.camera_rig.zoom_by(100.0)
	_assert(is_equal_approx(world_inst.camera_rig._target_zoom, world_inst.camera_rig.max_zoom), "Camera zoom-out respects max_zoom clamp")
	world_inst.camera_rig.focus_on(Vector3(999.0, 0.0, -999.0), true)
	_assert(world_inst.camera_rig.global_position.x <= 30.01 and world_inst.camera_rig.global_position.z >= -30.01,
		"Camera boundary clamping prevents leaving map bounds")

	# Verify all 6 Forgotten Woods regions resolve accurately
	_assert(world_inst._get_area_for_position(Vector3(-22, 0, 20)) == "Forest Entrance", "Area detection: Forest Entrance")
	_assert(world_inst._get_area_for_position(Vector3(-18, 0, -12)) == "Mushroom Garden", "Area detection: Mushroom Garden")
	_assert(world_inst._get_area_for_position(Vector3(0, 0, 3)) == "Wooden Bridge", "Area detection: Wooden Bridge")
	_assert(world_inst._get_area_for_position(Vector3(14, 0, 18)) == "River Side", "Area detection: River Side")
	_assert(world_inst._get_area_for_position(Vector3(16, 0, -2)) == "Ancient Ruins", "Area detection: Ancient Ruins")
	_assert(world_inst._get_area_for_position(Vector3(20, 0, -22)) == "Dark Forest", "Area detection: Dark Forest")

	# Test party teleport / movement update
	var start_pos: Vector3 = world_inst.explorer_party.global_position
	world_inst.explorer_party.teleport_party(Vector3(-10.0, 0.0, 12.0))
	_assert(world_inst.explorer_party.global_position.distance_to(start_pos) > 5.0, "ExplorerParty position updates smoothly")
	world_inst.queue_free()
	await tree.process_frame

	# 4. 15x15 Grid System & A* Pathfinding
	print("\n[4] Testing 15x15 Grid System & A* Pathfinding...")
	var grid := GridManager.new()
	root.add_child(grid)
	var river_map := DataRegistry.get_map("river_side_arena")
	grid.build_from_map(river_map)
	await tree.process_frame
	_assert(grid.grid_width == 15 and grid.grid_height == 15, "Grid is 15x15 tiles")
	_assert(grid._tiles.size() == 225, "All 225 GridTile instances created")
	_assert(not grid.get_tile(Vector2i(7, 7)).is_walkable, "River water tile (7,7) is non-walkable obstacle")
	_assert(grid.get_tile(Vector2i(7, 4)).is_walkable, "River crossing ford tile (7,4) is walkable")

	# Verify coordinate conversion round-trip
	var test_coord := Vector2i(9, 4)
	_assert(grid.world_to_grid(grid.grid_to_world(test_coord)) == test_coord, "Grid <-> World coordinate conversion round-trips accurately")

	# Verify A* routes around river obstacle through the crossing!
	var astar_path := AStarPathfinder.find_path(grid, Vector2i(5, 7), Vector2i(9, 7))
	_assert(astar_path.size() > 5, "A* finds valid path detouring around river obstacle")
	var touched_obstacle := false
	for step in astar_path:
		if not grid.get_tile(step).is_walkable:
			touched_obstacle = true
	_assert(not touched_obstacle, "A* path never steps onto an obstacle tile")

	# Verify tile occupancy blocks pathfinding
	var blocker := BattleUnit.new()
	blocker.setup_from_enemy_data(DataRegistry.get_enemy("mushroom_slime"), Vector2i(3, 5))
	root.add_child(blocker)
	grid.set_unit_tile(blocker, Vector2i(3, 5))
	_assert(not grid.is_tile_passable(Vector2i(3, 5), null), "Occupied tile is impassable to other units")
	var reach := AStarPathfinder.get_reachable_tiles(grid, Vector2i(2, 5), 4, null)
	_assert(not reach.has(Vector2i(3, 5)), "Reachable movement range excludes tiles occupied by another unit")

	# 5. Combat, Damage Formula, Skills, Healing, Status Effects, Undo
	print("\n[5] Testing CombatSystem, DamageCalculator, Skills, Healing, Status & Undo...")
	var vfx := VFXManager.new()
	var combat := CombatSystem.new()
	var turn_mgr := TurnManager.new()
	var action_mgr := ActionManager.new()
	root.add_child(vfx)
	root.add_child(combat)
	root.add_child(turn_mgr)
	root.add_child(action_mgr)
	combat.setup(grid, vfx, null)
	action_mgr.setup(grid, combat, turn_mgr, null)

	var mira := BattleUnit.new()
	mira.setup_from_party_member(GameManager.get_party_member("mira"), Vector2i(2, 7))
	var elowen := BattleUnit.new()
	elowen.setup_from_party_member(GameManager.get_party_member("elowen"), Vector2i(2, 5))
	var rowan := BattleUnit.new()
	rowan.setup_from_party_member(GameManager.get_party_member("rowan"), Vector2i(2, 9))

	var slime := BattleUnit.new()
	slime.setup_from_enemy_data(DataRegistry.get_enemy("mushroom_slime"), Vector2i(3, 7))
	var boss := BattleUnit.new()
	boss.setup_from_enemy_data(DataRegistry.get_enemy("ancient_mushroom"), Vector2i(11, 7))

	for u in [mira, elowen, rowan, slime, boss]:
		root.add_child(u)
		grid.set_unit_tile(u, u.grid_coords)
	blocker.queue_free()
	grid.clear_unit_tile(blocker)
	await tree.process_frame

	turn_mgr.initialize([mira, elowen, rowan], [slime, boss])

	# Exact base damage formula: Damage = max(1, Attack - Defense)
	var calc_normal := DamageCalculator.calculate_damage(mira, slime, null, 0)
	_assert(int(calc_normal["damage"]) == maxi(1, mira.base_attack - slime.base_defense),
		"Damage formula exact: max(1, ATK 6 - DEF 2) = 4")
	var calc_crit := DamageCalculator.calculate_damage(mira, slime, null, 1)
	_assert(bool(calc_crit["is_crit"]) and int(calc_crit["damage"]) == 6,
		"Critical hit applies 1.5x multiplier (4 -> 6)")

	# Basic Attack execution reduces enemy HP
	var slime_hp_before := slime.current_hp
	await combat.execute_basic_attack(mira, slime, false)
	_assert(slime.current_hp < slime_hp_before, "Basic attack deals real damage to enemy")

	# Skill: Mira Power Slash costs MP & puts on cooldown
	var mira_mp_before := mira.current_mp
	var power_slash := DataRegistry.get_skill("power_slash")
	await combat.execute_skill(mira, power_slash, slime.grid_coords, turn_mgr.get_all_units(), false)
	_assert(mira.current_mp == mira_mp_before - power_slash.mp_cost, "Power Slash deducts MP correctly")
	_assert(mira.get_skill_cooldown("power_slash") == 1, "Power Slash applies cooldown")

	# Skill: Mira Quick Step boosts movement (+3)
	var mov_before := mira.get_effective_movement()
	var quick_step := DataRegistry.get_skill("quick_step")
	await combat.execute_skill(mira, quick_step, mira.grid_coords, turn_mgr.get_all_units(), false)
	_assert(mira.get_effective_movement() == mov_before + 3, "Quick Step increases Movement by +3 tiles")

	# Skill: Elowen Fireball AoE + Burn
	var fire_sk := DataRegistry.get_skill("fireball")
	var boss_hp_before := boss.current_hp
	await combat.execute_skill(elowen, fire_sk, boss.grid_coords, turn_mgr.get_all_units(), false)
	_assert(boss.current_hp < boss_hp_before, "Elowen Fireball deals ranged magic damage")
	_assert(boss.has_status("burn"), "Fireball inflicts Burn status effect")

	# Skill: Elowen Healing restores HP & clears debuffs
	mira.current_hp = 10
	mira.add_status(StatusEffect.create("poison", 2, 3))
	var heal_sk := DataRegistry.get_skill("healing")
	await combat.execute_skill(elowen, heal_sk, mira.grid_coords, turn_mgr.get_all_units(), false)
	_assert(mira.current_hp > 10 and mira.current_hp <= mira.max_hp, "Elowen Healing restores HP properly")
	_assert(not mira.has_status("poison"), "Healing cleanses Poison debuff")

	# Skill: Rowan Guardian Shield (+4 DEF + 35% mitigation) & Shield Bash (Stun)
	var def_before := rowan.get_effective_defense()
	await combat.execute_skill(rowan, DataRegistry.get_skill("guardian_shield"), rowan.grid_coords, turn_mgr.get_all_units(), false)
	_assert(rowan.get_effective_defense() == def_before + 4 and rowan.get_damage_reduction() > 0.3,
		"Guardian Shield adds +4 DEF and damage mitigation")

	var dmg_with_shield := DamageCalculator.calculate_damage(boss, rowan, null, 0)
	_assert(int(dmg_with_shield["damage"]) == 1 and bool(dmg_with_shield["shield_mitigated"]),
		"Guardian Shield mitigates boss attack to minimum 1 damage")

	# Shield Bash stuns target
	await combat.execute_skill(rowan, DataRegistry.get_skill("shield_bash"), boss.grid_coords, turn_mgr.get_all_units(), false)
	_assert(boss.is_stunned(), "Shield Bash inflicts Stun status")

	# Test Consumable Item in Combat
	mira.current_hp = 8
	var potions_before := GameManager.inventory.get_count("health_potion")
	var used := await combat.execute_item(mira, mira, DataRegistry.get_item("health_potion"), false)
	_assert(used and mira.current_hp == 22 and GameManager.inventory.get_count("health_potion") == potions_before - 1,
		"Consumable Health Potion heals +14 HP and decrements inventory")

	# Test ActionManager Move & Undo
	action_mgr.select_unit(rowan, false)
	rowan.reset_turn_flags()
	var orig_rowan := rowan.grid_coords
	var dest_rowan := Vector2i(2, 8)
	action_mgr._undo_snapshot = {"unit": rowan, "origin": orig_rowan}
	grid.set_unit_tile(rowan, dest_rowan)
	rowan.grid_coords = dest_rowan
	rowan.has_moved = true
	var undid := action_mgr.execute_undo()
	_assert(undid and rowan.grid_coords == orig_rowan and not rowan.has_moved and grid.get_occupant(orig_rowan) == rowan,
		"Undo restores unit coordinates, grid occupancy, and movement availability")

	# 6. Turn Order & Stun / DoT Ticking
	print("\n[6] Testing TurnManager & Status Ticks...")
	turn_mgr.start_enemy_phase(combat, false)
	_assert(turn_mgr.current_phase == TurnManager.Phase.ENEMY_PHASE, "TurnManager transitions to ENEMY_PHASE")
	_assert(boss.is_done, "Stunned Boss automatically skips its turn during Enemy Phase")
	turn_mgr.advance_to_next_round(combat, false)
	_assert(turn_mgr.current_phase == TurnManager.Phase.PLAYER_PHASE and turn_mgr.turn_number == 2,
		"TurnManager advances to Turn 2 PLAYER_PHASE")

	# 7. Enemy AI Finite State Machine (Normal + Boss Archetypes)
	print("\n[7] Testing Enemy AI FSM (Slime, Goblin, Shadow Cat, Boss)...")
	var ai := EnemyAI.new()
	root.add_child(ai)
	var visited_states: Array[int] = []
	ai.state_changed.connect(func(_e, st): visited_states.append(st))

	# Boss wounded -> should choose mycelium_regen!
	boss.reset_turn_flags()
	boss.status_effects.clear()
	boss.skill_cooldowns.clear()
	boss.current_hp = 20 # < 55% of 68
	var boss_regen_plan := ai.plan_turn(boss, turn_mgr.get_all_units(), grid)
	_assert(str(boss_regen_plan["action"]) == "skill" and boss_regen_plan["skill"] != null and boss_regen_plan["skill"].id == "mycelium_regen",
		"Ancient Mushroom Boss uses Mycelium Regen when HP < 55%")

	# Boss full HP near heroes -> should pick Spore Nova AoE!
	boss.current_hp = boss.max_hp
	grid.set_unit_tile(boss, Vector2i(4, 7))
	boss.grid_coords = Vector2i(4, 7)
	var boss_aoe_plan := ai.plan_turn(boss, turn_mgr.get_all_units(), grid)
	_assert(str(boss_aoe_plan["action"]) == "skill" and boss_aoe_plan["skill"] != null and boss_aoe_plan["skill"].id == "spore_nova",
		"Ancient Mushroom Boss targets clustered heroes with Spore Nova AoE")
	_assert(visited_states.has(EnemyAI.AIState.DETECT) and visited_states.has(EnemyAI.AIState.DECIDE_ACTION),
		"Enemy AI executes full Finite State Machine state transitions")

	# Execute enemy turn end-to-end
	await ai.execute_enemy_turn(boss, turn_mgr.get_all_units(), grid, combat, null, false)
	_assert(boss.is_done, "Enemy AI completes turn and marks unit done")

	# 8. Victory & Defeat Outcomes
	print("\n[8] Testing Victory & Defeat Detection...")
	for e in turn_mgr.enemy_units:
		e.is_alive = false
	_assert(turn_mgr.check_battle_outcome() == "victory", "Victory triggered when all enemies are defeated")
	boss.is_alive = true
	for p in turn_mgr.player_units:
		p.is_alive = false
	_assert(turn_mgr.check_battle_outcome() == "defeat", "Defeat triggered when all heroes are defeated")

	# Cleanup battle test nodes
	for n in [grid, vfx, combat, turn_mgr, action_mgr, ai, mira, elowen, rowan, slime, boss]:
		n.queue_free()
	await tree.process_frame

	# 9. Progression (EXP, Level Up, Skill Unlocks, Equipment) & Save/Load JSON
	print("\n[9] Testing EXP, Level Up, Equipment, Quests & Save/Load...")
	GameManager.initialize_new_game_data()
	var mira_st := GameManager.get_party_member("mira")
	var old_lv := mira_st.level
	var old_hp := mira_st.get_max_hp()
	var summary := GameManager.apply_battle_victory("forest_entrance_arena", 260, 50, ["silver_leaf_sword"])
	_assert(mira_st.level > old_lv and mira_st.get_max_hp() > old_hp,
		"EXP award triggers Level Up and increases stats")
	_assert(mira_st.unlocked_skill_ids.has("whirlwind_cut"),
		"Leveling Mira to 7+ unlocks Whirlwind Cut skill")
	_assert(GameManager.quests.get_completed_count() >= 1,
		"Defeating Forest Entrance encounter completes Quest #1")

	# Equipment bonus test
	var atk_before_eq := mira_st.get_attack()
	GameManager.inventory.equip_item(mira_st, "silver_leaf_sword")
	_assert(mira_st.get_attack() == atk_before_eq + 3, "Equipping Silver Leaf Sword adds +3 ATK")

	# Save & Load round-trip using isolated test file
	var test_save_path := "user://forestbound_unit_test_save.json"
	GameManager.player_world_position = Vector3(12.5, 0.0, -4.5)
	GameManager.current_area_name = "Ancient Ruins"
	var saved_ok := GameManager.save_to_disk(test_save_path)
	_assert(saved_ok and SaveManager.has_save_file(test_save_path), "SaveManager writes JSON save file cleanly")

	# Reset state then reload
	var expected_level := mira_st.level
	var expected_gold := GameManager.inventory.gold
	GameManager.initialize_new_game_data()
	_assert(GameManager.get_party_member("mira").level == 6, "State cleanly reset before Load verification")

	var loaded_ok := GameManager.load_from_disk(test_save_path)
	_assert(loaded_ok, "SaveManager loads JSON save file cleanly")
	_assert(GameManager.get_party_member("mira").level == expected_level, "Loaded Mira level matches saved level")
	_assert(GameManager.get_party_member("mira").equipped_weapon == "silver_leaf_sword", "Loaded equipment persists")
	_assert(GameManager.inventory.gold == expected_gold, "Loaded gold persists")
	_assert(GameManager.defeated_encounters.get("forest_entrance_arena", false), "Loaded defeated encounters persist")
	_assert(GameManager.player_world_position.distance_to(Vector3(12.5, 0.0, -4.5)) < 0.01, "Loaded world position persists")
	SaveManager.delete_save(test_save_path)

	# 10. Full Battle Scene Instantiation Smoke Test
	print("\n[10] Testing Full Battle Scene Instantiation (Boss Arena)...")
	GameManager.initialize_new_game_data()
	GameManager.active_encounter_id = "dark_forest_boss_arena"
	var battle_packed := load("res://scenes/battle/battle_scene.tscn") as PackedScene
	_assert(battle_packed != null, "Battle scene loads cleanly")
	var battle_inst := battle_packed.instantiate()
	root.add_child(battle_inst)
	await tree.process_frame
	await tree.process_frame
	_assert(battle_inst.grid_manager != null and battle_inst.grid_manager._tiles.size() == 225, "Boss BattleScene builds 15x15 grid")
	_assert(battle_inst.turn_manager.get_living_players().size() == 3, "Boss BattleScene spawns all 3 heroes")
	_assert(battle_inst.turn_manager.get_living_enemies().size() == 3, "Boss BattleScene spawns Ancient Mushroom Boss + escorts")
	_assert(battle_inst.hud != null, "BattleHUD mounted cleanly")
	battle_inst.queue_free()
	await tree.process_frame

	print("\n==============================================================")
	print("  TEST SUMMARY: %d PASSED, %d FAILED" % [_passed, _failed])
	print("==============================================================")
	AudioManager.stop_all()
	await tree.process_frame
	if _failed > 0:
		for f in _failures:
			printerr("  FAILURE: ", f)
		tree.quit(1)
	else:
		print("  ALL SYSTEMS VERIFIED SUCCESSFULLY!")
		tree.quit(0)
