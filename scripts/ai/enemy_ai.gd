class_name EnemyAI
extends Node

enum AIState {
	IDLE,
	DETECT,
	EVALUATE_TARGET,
	DECIDE_ACTION,
	MOVE,
	ATTACK,
	USE_SKILL,
	END_TURN
}

signal state_changed(enemy: BattleUnit, new_state: AIState)

var current_state: AIState = AIState.IDLE

func _transition(enemy: BattleUnit, next_state: AIState) -> void:
	current_state = next_state
	state_changed.emit(enemy, next_state)

## Pure planner usable both in live combat and automated tests.
func plan_turn(enemy: BattleUnit, all_units: Array[BattleUnit], grid_manager: GridManager) -> Dictionary:
	var plan := {
		"target": null,
		"move_path": [] as Array[Vector2i],
		"action": "wait", # "attack", "skill", "wait"
		"skill": null,
		"skill_target_coords": Vector2i(-1, -1)
	}

	_transition(enemy, AIState.DETECT)
	var heroes: Array[BattleUnit] = []
	for u in all_units:
		if u.is_player_unit and u.is_alive:
			heroes.append(u)
	if heroes.is_empty():
		_transition(enemy, AIState.END_TURN)
		return plan

	# Boss self-heal check when wounded below 55% HP
	if enemy.ai_archetype == EnemyStatsData.AIArchetype.BOSS_MUSHROOM:
		var regen := _find_usable_skill(enemy, "mycelium_regen")
		if regen != null and float(enemy.current_hp) / float(maxi(1, enemy.max_hp)) < 0.55:
			_transition(enemy, AIState.DECIDE_ACTION)
			plan["target"] = enemy
			plan["action"] = "skill"
			plan["skill"] = regen
			plan["skill_target_coords"] = enemy.grid_coords
			return plan

	_transition(enemy, AIState.EVALUATE_TARGET)
	var chosen_target := _select_best_target(enemy, heroes)
	plan["target"] = chosen_target

	_transition(enemy, AIState.DECIDE_ACTION)
	var reachable := AStarPathfinder.get_reachable_tiles(grid_manager, enemy.grid_coords, enemy.get_effective_movement(), enemy)
	var candidate_positions: Array[Vector2i] = []
	for c in reachable.keys():
		candidate_positions.append(c)

	# 1. Check if Boss can land AoE Spore Nova hitting multiple heroes (or primary target)
	if enemy.ai_archetype == EnemyStatsData.AIArchetype.BOSS_MUSHROOM:
		var nova := _find_usable_skill(enemy, "spore_nova")
		if nova != null:
			var best_aoe := _find_best_aoe_move_and_cast(enemy, nova, candidate_positions, heroes, grid_manager)
			if not best_aoe.is_empty():
				plan["move_path"] = best_aoe["path"]
				plan["action"] = "skill"
				plan["skill"] = nova
				plan["skill_target_coords"] = best_aoe["cast_coords"]
				return plan

	# 2. Check offensive skill usable from any reachable tile on chosen_target (or any hero)
	var offensive_skill := _pick_offensive_skill(enemy)
	if offensive_skill != null:
		var cast_plan := _find_attack_position(enemy, chosen_target, offensive_skill.range_min, offensive_skill.range_max, candidate_positions, grid_manager)
		if cast_plan.is_empty():
			for h in heroes:
				cast_plan = _find_attack_position(enemy, h, offensive_skill.range_min, offensive_skill.range_max, candidate_positions, grid_manager)
				if not cast_plan.is_empty():
					plan["target"] = h
					break
		if not cast_plan.is_empty():
			plan["move_path"] = cast_plan["path"]
			plan["action"] = "skill"
			plan["skill"] = offensive_skill
			plan["skill_target_coords"] = plan["target"].grid_coords
			return plan

	# 3. Check basic attack from any reachable tile
	var atk_plan := _find_attack_position(enemy, chosen_target, 1, enemy.attack_range, candidate_positions, grid_manager)
	if atk_plan.is_empty():
		for h in heroes:
			atk_plan = _find_attack_position(enemy, h, 1, enemy.attack_range, candidate_positions, grid_manager)
			if not atk_plan.is_empty():
				plan["target"] = h
				break
	if not atk_plan.is_empty():
		plan["move_path"] = atk_plan["path"]
		plan["action"] = "attack"
		return plan

	# 4. Otherwise advance as close as possible along A* path toward chosen_target avoiding obstacles!
	var full_path := AStarPathfinder.find_path(grid_manager, enemy.grid_coords, chosen_target.grid_coords, enemy, true)
	if full_path.size() > 2:
		var steps := mini(enemy.get_effective_movement(), full_path.size() - 2)
		var sub_path: Array[Vector2i] = []
		for i in range(steps + 1):
			sub_path.append(full_path[i])
		# Ensure destination is actually unoccupied
		while sub_path.size() > 1 and not grid_manager.is_tile_passable(sub_path[sub_path.size() - 1], enemy):
			sub_path.pop_back()
		if sub_path.size() > 1:
			plan["move_path"] = sub_path
	else:
		# Fallback: pick reachable tile with smallest Manhattan distance to target
		var best_tile := enemy.grid_coords
		var best_dist := AStarPathfinder.manhattan(enemy.grid_coords, chosen_target.grid_coords)
		for pos in candidate_positions:
			var d := AStarPathfinder.manhattan(pos, chosen_target.grid_coords)
			if d < best_dist:
				best_dist = d
				best_tile = pos
		if best_tile != enemy.grid_coords:
			plan["move_path"] = AStarPathfinder.find_path(grid_manager, enemy.grid_coords, best_tile, enemy)

	return plan

func execute_enemy_turn(
	enemy: BattleUnit,
	all_units: Array[BattleUnit],
	grid_manager: GridManager,
	combat_system: CombatSystem,
	camera_rig: IsometricCamera,
	animate: bool = true
) -> Dictionary:
	if enemy == null or not enemy.is_alive or enemy.is_done:
		_transition(enemy, AIState.END_TURN)
		return {}

	if camera_rig and animate:
		camera_rig.focus_on(grid_manager.grid_to_world(enemy.grid_coords))
		await get_tree().create_timer(0.25).timeout

	var plan := plan_turn(enemy, all_units, grid_manager)
	var move_path: Array[Vector2i] = plan["move_path"]

	if move_path.size() > 1:
		_transition(enemy, AIState.MOVE)
		if animate:
			grid_manager.show_path_preview(move_path)
			await get_tree().create_timer(0.22).timeout
			grid_manager.clear_path_preview()
			await enemy.move_along_path(move_path, grid_manager)
		else:
			var dest := move_path[move_path.size() - 1]
			enemy.grid_coords = dest
			enemy.global_position = grid_manager.grid_to_world(dest)
			grid_manager.set_unit_tile(enemy, dest)
		enemy.has_moved = true

	var action: String = str(plan["action"])
	if action == "skill" and plan["skill"] != null:
		_transition(enemy, AIState.USE_SKILL)
		var sk: SkillData = plan["skill"]
		var cast_coords: Vector2i = plan["skill_target_coords"]
		await combat_system.execute_skill(enemy, sk, cast_coords, all_units, animate)
	elif action == "attack" and plan["target"] != null:
		_transition(enemy, AIState.ATTACK)
		var tgt: BattleUnit = plan["target"]
		if tgt.is_alive:
			await combat_system.execute_basic_attack(enemy, tgt, animate)

	_transition(enemy, AIState.END_TURN)
	enemy.mark_done()
	if animate:
		await get_tree().create_timer(0.22).timeout
	_transition(enemy, AIState.IDLE)
	return plan

func _select_best_target(enemy: BattleUnit, heroes: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = heroes[0]
	var best_score := -99999.0
	for h in heroes:
		var dist := float(AStarPathfinder.manhattan(enemy.grid_coords, h.grid_coords))
		var score := 0.0
		match enemy.ai_archetype:
			EnemyStatsData.AIArchetype.BRUISER_SLIME:
				# Prefers closest hero directly ahead
				score = 100.0 - dist * 12.0 - float(h.current_hp) * 0.4
			EnemyStatsData.AIArchetype.SKIRMISHER_GOBLIN:
				# Targets lower defense and wounded heroes
				score = 90.0 - dist * 8.0 - float(h.get_effective_defense()) * 7.0 - float(h.current_hp) * 1.1
			EnemyStatsData.AIArchetype.ASSASSIN_CAT:
				# Relentlessly hunts lowest HP / mage hero
				score = 110.0 - dist * 5.0 - float(h.current_hp) * 2.2 - float(h.get_effective_defense()) * 6.0
			EnemyStatsData.AIArchetype.BOSS_MUSHROOM:
				# Balances threat (high attack) and closeness
				score = 100.0 - dist * 7.0 + float(h.get_effective_attack()) * 4.0 - float(h.current_hp) * 0.5
		if score > best_score:
			best_score = score
			best = h
	return best

func _find_usable_skill(enemy: BattleUnit, skill_id: String) -> SkillData:
	for sk in enemy.skills:
		if sk.id == skill_id and enemy.can_use_skill(sk):
			return sk
	return null

func _pick_offensive_skill(enemy: BattleUnit) -> SkillData:
	for sk in enemy.skills:
		if sk.target_type == SkillData.TargetType.ENEMY and enemy.can_use_skill(sk):
			return sk
	return null

func _find_attack_position(
	enemy: BattleUnit,
	target: BattleUnit,
	min_range: int,
	max_range: int,
	candidate_positions: Array[Vector2i],
	grid_manager: GridManager
) -> Dictionary:
	var best_pos := Vector2i(-1, -1)
	var best_path: Array[Vector2i] = []
	var best_cost := 9999

	for pos in candidate_positions:
		var d := AStarPathfinder.manhattan(pos, target.grid_coords)
		if d >= min_range and d <= max_range:
			var path := AStarPathfinder.find_path(grid_manager, enemy.grid_coords, pos, enemy)
			if path.is_empty():
				continue
			# Prefer shortest move; ranged units slightly prefer staying at max_range
			var cost := path.size() - (d if max_range > 1 else 0)
			if cost < best_cost:
				best_cost = cost
				best_pos = pos
				best_path = path

	if best_pos == Vector2i(-1, -1):
		return {}
	return {"pos": best_pos, "path": best_path}

func _find_best_aoe_move_and_cast(
	enemy: BattleUnit,
	skill: SkillData,
	candidate_positions: Array[Vector2i],
	heroes: Array[BattleUnit],
	grid_manager: GridManager
) -> Dictionary:
	var best_hits := 0
	var best_result := {}
	for pos in candidate_positions:
		for h in heroes:
			var d := AStarPathfinder.manhattan(pos, h.grid_coords)
			if d < skill.range_min or d > skill.range_max:
				continue
			var hits := 0
			for other in heroes:
				if AStarPathfinder.manhattan(h.grid_coords, other.grid_coords) <= skill.aoe_radius:
					hits += 1
			if hits > best_hits:
				var path := AStarPathfinder.find_path(grid_manager, enemy.grid_coords, pos, enemy)
				if not path.is_empty():
					best_hits = hits
					best_result = {"path": path, "cast_coords": h.grid_coords, "hits": hits}
	if best_hits >= 1:
		return best_result
	return {}
