class_name ActionManager
extends Node

enum Mode {
	IDLE,
	SELECT_MOVE,
	SELECT_ATTACK,
	SELECT_SKILL_TARGET,
	SELECT_ITEM_TARGET,
	BUSY
}

signal mode_changed(new_mode: Mode)
signal unit_selected(unit: BattleUnit)
signal enemy_inspected(unit: BattleUnit)
signal action_completed
signal end_turn_requested
signal status_hint(message: String)

var grid_manager: GridManager
var combat_system: CombatSystem
var turn_manager: TurnManager
var camera_rig: IsometricCamera

var current_mode: Mode = Mode.IDLE
var selected_unit: BattleUnit = null
var active_skill: SkillData = null
var active_item: ItemData = null

var _reachable_tiles: Dictionary = {}
var _valid_target_tiles: Array[Vector2i] = []
var _undo_snapshot: Dictionary = {} # {"unit": BattleUnit, "origin": Vector2i}

func setup(p_grid: GridManager, p_combat: CombatSystem, p_turn: TurnManager, p_cam: IsometricCamera) -> void:
	grid_manager = p_grid
	combat_system = p_combat
	turn_manager = p_turn
	camera_rig = p_cam

func reset_for_phase() -> void:
	clear_undo()
	active_skill = null
	active_item = null
	_reachable_tiles.clear()
	_valid_target_tiles.clear()
	_set_mode(Mode.IDLE)
	if grid_manager:
		grid_manager.clear_all_highlights()

func can_undo() -> bool:
	return not _undo_snapshot.is_empty() and current_mode != Mode.BUSY

func clear_undo() -> void:
	_undo_snapshot.clear()

func select_unit(unit: BattleUnit, focus_cam: bool = true) -> void:
	if selected_unit != null and is_instance_valid(selected_unit):
		selected_unit.set_selected(false)
	if selected_unit != unit:
		clear_undo()
	selected_unit = unit
	active_skill = null
	active_item = null
	_set_mode(Mode.IDLE)
	if grid_manager:
		grid_manager.clear_all_highlights()

	if selected_unit != null and selected_unit.is_alive:
		selected_unit.set_selected(true)
		if grid_manager:
			var tile := grid_manager.get_tile(selected_unit.grid_coords)
			if tile:
				tile.set_base_highlight(GridTile.HighlightMode.SELECTED)
		if focus_cam and camera_rig:
			camera_rig.focus_on(grid_manager.grid_to_world(selected_unit.grid_coords))
		status_hint.emit("Selected %s — Choose an action (Move, Attack, Skill, Item, Wait)." % selected_unit.display_name)
	unit_selected.emit(selected_unit)

func begin_move_mode() -> bool:
	if current_mode == Mode.BUSY or selected_unit == null or not selected_unit.is_player_unit:
		return false
	if selected_unit.is_done or selected_unit.has_moved:
		status_hint.emit("%s has already moved this turn." % selected_unit.display_name)
		return false

	active_skill = null
	active_item = null
	grid_manager.clear_all_highlights()
	_reachable_tiles = AStarPathfinder.get_reachable_tiles(
		grid_manager,
		selected_unit.grid_coords,
		selected_unit.get_effective_movement(),
		selected_unit
	)
	var move_list: Array[Vector2i] = []
	for coords in _reachable_tiles.keys():
		if coords != selected_unit.grid_coords:
			move_list.append(coords)
	grid_manager.highlight_tiles(move_list, GridTile.HighlightMode.MOVE_RANGE)
	var self_tile := grid_manager.get_tile(selected_unit.grid_coords)
	if self_tile:
		self_tile.set_base_highlight(GridTile.HighlightMode.SELECTED)
	_set_mode(Mode.SELECT_MOVE)
	status_hint.emit("Move Mode: Hover a blue tile to preview A* path, click to confirm.")
	return true

func begin_attack_mode() -> bool:
	if current_mode == Mode.BUSY or selected_unit == null or not selected_unit.is_player_unit:
		return false
	if selected_unit.is_done or selected_unit.has_acted:
		status_hint.emit("%s cannot act again this turn." % selected_unit.display_name)
		return false

	active_skill = null
	active_item = null
	grid_manager.clear_all_highlights()
	_valid_target_tiles = AStarPathfinder.get_tiles_in_range(grid_manager, selected_unit.grid_coords, 1, selected_unit.attack_range)
	grid_manager.highlight_tiles(_valid_target_tiles, GridTile.HighlightMode.ATTACK_RANGE)
	var self_tile := grid_manager.get_tile(selected_unit.grid_coords)
	if self_tile:
		self_tile.set_base_highlight(GridTile.HighlightMode.SELECTED)
	_set_mode(Mode.SELECT_ATTACK)
	status_hint.emit("Attack Mode: Click an enemy inside the red range (%d tile%s)." % [selected_unit.attack_range, "s" if selected_unit.attack_range > 1 else ""])
	return true

func begin_skill_mode(skill: SkillData) -> bool:
	if current_mode == Mode.BUSY or selected_unit == null or skill == null:
		return false
	if selected_unit.is_done or selected_unit.has_acted:
		status_hint.emit("%s cannot act again this turn." % selected_unit.display_name)
		return false
	if not selected_unit.can_use_skill(skill):
		status_hint.emit("Not enough MP or skill is on cooldown!")
		return false

	active_skill = skill
	active_item = null
	grid_manager.clear_all_highlights()
	_valid_target_tiles = AStarPathfinder.get_tiles_in_range(grid_manager, selected_unit.grid_coords, skill.range_min, skill.range_max)
	var hl := GridTile.HighlightMode.ATTACK_RANGE if skill.target_type == SkillData.TargetType.ENEMY else GridTile.HighlightMode.ALLY_RANGE
	grid_manager.highlight_tiles(_valid_target_tiles, hl)
	_set_mode(Mode.SELECT_SKILL_TARGET)
	if skill.target_type == SkillData.TargetType.SELF:
		status_hint.emit("%s: Click %s's tile to activate!" % [skill.display_name, selected_unit.display_name])
	else:
		status_hint.emit("%s (MP %d): Click a highlighted target tile." % [skill.display_name, skill.mp_cost])
	return true

func begin_item_mode(item: ItemData) -> bool:
	if current_mode == Mode.BUSY or selected_unit == null or item == null:
		return false
	if selected_unit.is_done or selected_unit.has_acted:
		status_hint.emit("%s cannot act again this turn." % selected_unit.display_name)
		return false
	if GameManager.inventory.get_count(item.id) <= 0:
		status_hint.emit("Out of %s!" % item.display_name)
		return false

	active_item = item
	active_skill = null
	grid_manager.clear_all_highlights()
	_valid_target_tiles = AStarPathfinder.get_tiles_in_range(grid_manager, selected_unit.grid_coords, 0, 2)
	grid_manager.highlight_tiles(_valid_target_tiles, GridTile.HighlightMode.ALLY_RANGE)
	_set_mode(Mode.SELECT_ITEM_TARGET)
	status_hint.emit("Use %s: Click an ally (or self) within 2 tiles." % item.display_name)
	return true

func execute_wait() -> void:
	if current_mode == Mode.BUSY or selected_unit == null or not selected_unit.is_player_unit:
		return
	if selected_unit.is_done:
		return
	clear_undo()
	selected_unit.mark_done()
	grid_manager.clear_all_highlights()
	_set_mode(Mode.IDLE)
	status_hint.emit("%s waits and holds position." % selected_unit.display_name)
	action_completed.emit()

func execute_undo() -> bool:
	if not can_undo():
		return false
	var u: BattleUnit = _undo_snapshot["unit"]
	var orig: Vector2i = _undo_snapshot["origin"]
	clear_undo()
	if u == null or not is_instance_valid(u) or not u.is_alive:
		return false
	grid_manager.set_unit_tile(u, orig)
	u.grid_coords = orig
	u.global_position = grid_manager.grid_to_world(orig)
	u.has_moved = false
	u.is_done = false
	select_unit(u, true)
	AudioManager.play_sfx("ui_click")
	status_hint.emit("Undid %s's movement." % u.display_name)
	action_completed.emit()
	return true

func cancel_current_mode() -> void:
	if current_mode == Mode.BUSY:
		return
	active_skill = null
	active_item = null
	if selected_unit != null and selected_unit.is_alive:
		grid_manager.clear_all_highlights()
		var tile := grid_manager.get_tile(selected_unit.grid_coords)
		if tile:
			tile.set_base_highlight(GridTile.HighlightMode.SELECTED)
	_set_mode(Mode.IDLE)

func request_end_turn() -> void:
	if current_mode == Mode.BUSY:
		return
	clear_undo()
	grid_manager.clear_all_highlights()
	_set_mode(Mode.IDLE)
	end_turn_requested.emit()

func on_tile_hovered(coords: Vector2i) -> void:
	if current_mode == Mode.BUSY or grid_manager == null:
		return
	if not grid_manager.is_in_bounds(coords):
		grid_manager.clear_path_preview()
		grid_manager.clear_aoe_preview()
		return

	var occ := grid_manager.get_occupant(coords)
	if occ is BattleUnit and not occ.is_player_unit and occ.is_alive:
		enemy_inspected.emit(occ)

	if current_mode == Mode.SELECT_MOVE and selected_unit != null:
		if _reachable_tiles.has(coords) and coords != selected_unit.grid_coords:
			var path := AStarPathfinder.find_path(grid_manager, selected_unit.grid_coords, coords, selected_unit)
			grid_manager.show_path_preview(path)
		else:
			grid_manager.clear_path_preview()
	elif current_mode == Mode.SELECT_SKILL_TARGET and active_skill != null:
		if _valid_target_tiles.has(coords) and active_skill.aoe_radius > 0:
			var aoe := AStarPathfinder.get_tiles_in_range(grid_manager, coords, 0, active_skill.aoe_radius)
			grid_manager.show_aoe_preview(aoe)
		else:
			grid_manager.clear_aoe_preview()
	else:
		grid_manager.clear_path_preview()
		grid_manager.clear_aoe_preview()

func on_tile_clicked(coords: Vector2i) -> void:
	if current_mode == Mode.BUSY or not grid_manager.is_in_bounds(coords):
		return

	match current_mode:
		Mode.IDLE:
			var occ := grid_manager.get_occupant(coords)
			if occ is BattleUnit and occ.is_alive:
				if occ.is_player_unit:
					AudioManager.play_sfx("ui_click")
					select_unit(occ, true)
				else:
					enemy_inspected.emit(occ)
		Mode.SELECT_MOVE:
			await _handle_move_click(coords)
		Mode.SELECT_ATTACK:
			await _handle_attack_click(coords)
		Mode.SELECT_SKILL_TARGET:
			await _handle_skill_click(coords)
		Mode.SELECT_ITEM_TARGET:
			await _handle_item_click(coords)

func _handle_move_click(coords: Vector2i) -> void:
	if selected_unit == null or not _reachable_tiles.has(coords) or coords == selected_unit.grid_coords:
		cancel_current_mode()
		return
	var path := AStarPathfinder.find_path(grid_manager, selected_unit.grid_coords, coords, selected_unit)
	if path.size() <= 1:
		return

	var origin := selected_unit.grid_coords
	_set_mode(Mode.BUSY)
	grid_manager.clear_all_highlights()
	await selected_unit.move_along_path(path, grid_manager)

	selected_unit.has_moved = true
	_undo_snapshot = {"unit": selected_unit, "origin": origin}
	_set_mode(Mode.IDLE)

	# If unit already acted (e.g., Quick Step followed by bonus move), finish its turn
	if selected_unit.has_acted:
		clear_undo()
		selected_unit.mark_done()
		status_hint.emit("%s finished moving." % selected_unit.display_name)
	else:
		var tile := grid_manager.get_tile(selected_unit.grid_coords)
		if tile:
			tile.set_base_highlight(GridTile.HighlightMode.SELECTED)
		status_hint.emit("%s moved! Choose Attack, Skill, Item, Wait, or Undo [Z]." % selected_unit.display_name)
	action_completed.emit()

func _handle_attack_click(coords: Vector2i) -> void:
	if selected_unit == null or not _valid_target_tiles.has(coords):
		cancel_current_mode()
		return
	var target := grid_manager.get_occupant(coords)
	if not (target is BattleUnit) or target.is_player_unit or not target.is_alive:
		status_hint.emit("Select an enemy unit inside the red attack range.")
		return

	clear_undo()
	_set_mode(Mode.BUSY)
	grid_manager.clear_all_highlights()
	await combat_system.execute_basic_attack(selected_unit, target, true)
	selected_unit.mark_done()
	_set_mode(Mode.IDLE)
	action_completed.emit()

func _handle_skill_click(coords: Vector2i) -> void:
	if selected_unit == null or active_skill == null or not _valid_target_tiles.has(coords):
		cancel_current_mode()
		return

	var skill := active_skill
	# Validate at least one valid target exists in the targeted tile/AoE
	var has_valid_target := false
	for u in turn_manager.get_all_units():
		if not u.is_alive:
			continue
		if AStarPathfinder.manhattan(coords, u.grid_coords) <= skill.aoe_radius:
			match skill.target_type:
				SkillData.TargetType.ENEMY:
					if not u.is_player_unit:
						has_valid_target = true
				SkillData.TargetType.ALLY:
					if u.is_player_unit and u != selected_unit:
						has_valid_target = true
				SkillData.TargetType.SELF:
					if u == selected_unit:
						has_valid_target = true
				SkillData.TargetType.ALLY_OR_SELF:
					if u.is_player_unit:
						has_valid_target = true

	if not has_valid_target:
		status_hint.emit("No valid target in that tile for %s." % skill.display_name)
		return

	clear_undo()
	_set_mode(Mode.BUSY)
	grid_manager.clear_all_highlights()
	await combat_system.execute_skill(selected_unit, skill, coords, turn_manager.get_all_units(), true)
	active_skill = null
	selected_unit.has_acted = true

	if skill.grants_extra_move:
		# Quick Step grants bonus movement & refreshes move availability!
		selected_unit.has_moved = false
		selected_unit.is_done = false
		_set_mode(Mode.IDLE)
		begin_move_mode()
		status_hint.emit("Quick Step active! Move up to %d tiles!" % selected_unit.get_effective_movement())
	else:
		selected_unit.mark_done()
		_set_mode(Mode.IDLE)

	action_completed.emit()

func _handle_item_click(coords: Vector2i) -> void:
	if selected_unit == null or active_item == null or not _valid_target_tiles.has(coords):
		cancel_current_mode()
		return
	var target := grid_manager.get_occupant(coords)
	if not (target is BattleUnit) or not target.is_player_unit or not target.is_alive:
		status_hint.emit("Select a living ally (or self) within range.")
		return

	var item := active_item
	clear_undo()
	_set_mode(Mode.BUSY)
	grid_manager.clear_all_highlights()
	await combat_system.execute_item(selected_unit, target, item, true)
	active_item = null
	selected_unit.mark_done()
	_set_mode(Mode.IDLE)
	action_completed.emit()

func _set_mode(m: Mode) -> void:
	current_mode = m
	mode_changed.emit(m)
