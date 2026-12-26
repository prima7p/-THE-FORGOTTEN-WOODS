class_name TurnManager
extends Node

enum Phase {
	PLAYER_PHASE,
	ENEMY_PHASE,
	BATTLE_ENDED
}

signal phase_changed(new_phase: Phase, turn_number: int)
signal turn_order_updated(ordered_units: Array[BattleUnit])

var current_phase: Phase = Phase.PLAYER_PHASE
var turn_number: int = 1
var player_units: Array[BattleUnit] = []
var enemy_units: Array[BattleUnit] = []

func initialize(players: Array[BattleUnit], enemies: Array[BattleUnit]) -> void:
	player_units = players
	enemy_units = enemies
	turn_number = 1
	current_phase = Phase.PLAYER_PHASE

func get_all_units() -> Array[BattleUnit]:
	var all: Array[BattleUnit] = []
	all.append_array(player_units)
	all.append_array(enemy_units)
	return all

func get_living_players() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in player_units:
		if u.is_alive:
			out.append(u)
	return out

func get_living_enemies() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in enemy_units:
		if u.is_alive:
			out.append(u)
	return out

func get_turn_order_list() -> Array[BattleUnit]:
	var ordered: Array[BattleUnit] = []
	if current_phase == Phase.PLAYER_PHASE:
		for u in player_units:
			if u.is_alive:
				ordered.append(u)
		for e in enemy_units:
			if e.is_alive:
				ordered.append(e)
	else:
		for e in enemy_units:
			if e.is_alive:
				ordered.append(e)
		for u in player_units:
			if u.is_alive:
				ordered.append(u)
	return ordered

func start_player_phase(combat_system: CombatSystem, animate: bool = true) -> void:
	current_phase = Phase.PLAYER_PHASE
	for u in get_living_players():
		u.reset_turn_flags()
		var rep := combat_system.process_turn_start_statuses(u, animate)
		if bool(rep["stunned"]) and u.is_alive:
			u.mark_done()
	turn_order_updated.emit(get_turn_order_list())
	phase_changed.emit(current_phase, turn_number)

func start_enemy_phase(combat_system: CombatSystem, animate: bool = true) -> void:
	current_phase = Phase.ENEMY_PHASE
	for e in get_living_enemies():
		e.reset_turn_flags()
		var rep := combat_system.process_turn_start_statuses(e, animate)
		if bool(rep["stunned"]) and e.is_alive:
			e.mark_done()
	turn_order_updated.emit(get_turn_order_list())
	phase_changed.emit(current_phase, turn_number)

func advance_to_next_round(combat_system: CombatSystem, animate: bool = true) -> void:
	turn_number += 1
	start_player_phase(combat_system, animate)

func are_all_players_done() -> bool:
	var living := get_living_players()
	if living.is_empty():
		return true
	for u in living:
		if not u.is_done:
			return false
	return true

func get_first_ready_player() -> BattleUnit:
	for u in get_living_players():
		if not u.is_done:
			return u
	return null

func check_battle_outcome() -> String:
	if get_living_enemies().is_empty():
		current_phase = Phase.BATTLE_ENDED
		return "victory"
	if get_living_players().is_empty():
		current_phase = Phase.BATTLE_ENDED
		return "defeat"
	return "ongoing"
