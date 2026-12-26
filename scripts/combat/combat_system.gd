class_name CombatSystem
extends Node

signal log_message(text: String)
signal unit_defeated(unit: BattleUnit)
signal combat_action_finished

var grid_manager: GridManager
var vfx_manager: VFXManager
var camera_rig: IsometricCamera

func setup(p_grid: GridManager, p_vfx: VFXManager, p_cam: IsometricCamera) -> void:
	grid_manager = p_grid
	vfx_manager = p_vfx
	camera_rig = p_cam

func execute_basic_attack(attacker: BattleUnit, defender: BattleUnit, animate: bool = true) -> Dictionary:
	if attacker == null or defender == null or not attacker.is_alive or not defender.is_alive:
		return {}

	var atk_world := grid_manager.grid_to_world(attacker.grid_coords) if grid_manager else attacker.global_position
	var def_world := grid_manager.grid_to_world(defender.grid_coords) if grid_manager else defender.global_position
	attacker.face_world_position(def_world)
	if camera_rig and animate:
		camera_rig.focus_on((atk_world + def_world) * 0.5)

	if animate and attacker.animator:
		attacker.animator.play_attack()
	AudioManager.play_sfx("magic" if attacker.attack_range > 1 else "attack")
	if vfx_manager and animate:
		vfx_manager.spawn_vfx("fireball" if attacker.attack_range > 1 else "slash", atk_world, def_world)
		await get_tree().create_timer(0.24).timeout

	var calc := DamageCalculator.calculate_damage(attacker, defender, null)
	_apply_damage_result(attacker, defender, calc, "Attack", animate)
	combat_action_finished.emit()
	return calc

func execute_skill(attacker: BattleUnit, skill: SkillData, target_coords: Vector2i, all_units: Array[BattleUnit], animate: bool = true) -> Dictionary:
	var summary := {"success": false, "affected": 0, "total_damage": 0, "total_healing": 0}
	if attacker == null or skill == null or not attacker.is_alive:
		return summary
	if not attacker.can_use_skill(skill):
		log_message.emit("%s cannot use %s right now." % [attacker.display_name, skill.display_name])
		return summary

	attacker.current_mp = maxi(0, attacker.current_mp - skill.mp_cost)
	attacker.put_skill_on_cooldown(skill)
	attacker.stats_changed.emit(attacker)
	summary["success"] = true

	var origin_world := grid_manager.grid_to_world(attacker.grid_coords) if grid_manager else attacker.global_position
	var target_world := grid_manager.grid_to_world(target_coords) if grid_manager else origin_world
	if target_coords != attacker.grid_coords:
		attacker.face_world_position(target_world)
	if camera_rig and animate:
		camera_rig.focus_on(target_world)

	if animate and attacker.animator:
		attacker.animator.play_skill()
	AudioManager.play_sfx(skill.sfx_name if skill.sfx_name != "" else "magic")
	if vfx_manager and animate:
		vfx_manager.spawn_vfx(skill.vfx_type, origin_world, target_world)
		await get_tree().create_timer(0.32).timeout

	# Gather affected units based on AoE radius & TargetType
	var targets := _gather_skill_targets(attacker, skill, target_coords, all_units)
	for tgt in targets:
		if not tgt.is_alive:
			continue
		summary["affected"] = int(summary["affected"]) + 1
		match skill.effect_type:
			SkillData.EffectType.DAMAGE_PHYSICAL, SkillData.EffectType.DAMAGE_MAGIC, SkillData.EffectType.DEBUFF_STUN, SkillData.EffectType.AOE_POISON:
				var calc := DamageCalculator.calculate_damage(attacker, tgt, skill)
				_apply_damage_result(attacker, tgt, calc, skill.display_name, animate)
				summary["total_damage"] = int(summary["total_damage"]) + int(calc["damage"])
				if not bool(calc["is_evaded"]) and tgt.is_alive and skill.status_id != "":
					var ef := StatusEffect.create(skill.status_id, skill.status_duration, skill.status_magnitude)
					tgt.add_status(ef)
					log_message.emit("  -> %s is afflicted with %s (%d turns)!" % [tgt.display_name, ef.display_name, ef.remaining_turns])
					if vfx_manager and animate:
						vfx_manager.spawn_floating_text(tgt.global_position, ef.display_name.to_upper() + "!", Color(0.86, 0.52, 1.0), 34)
			SkillData.EffectType.HEAL, SkillData.EffectType.BOSS_REGEN:
				var heal_amt := DamageCalculator.calculate_healing(attacker, skill)
				var actual := apply_healing(tgt, heal_amt, skill.display_name, animate)
				summary["total_healing"] = int(summary["total_healing"]) + actual
				if skill.clears_debuffs:
					var cleared := tgt.clear_debuffs()
					if cleared > 0:
						log_message.emit("  -> Cleansed %d debuff(s) from %s." % [cleared, tgt.display_name])
				if skill.status_id != "":
					var ef := StatusEffect.create(skill.status_id, skill.status_duration, skill.status_magnitude)
					tgt.add_status(ef)
					log_message.emit("  -> %s gained %s!" % [tgt.display_name, ef.display_name])
			SkillData.EffectType.BUFF_MOVEMENT, SkillData.EffectType.BUFF_SHIELD:
				if skill.status_id != "":
					var ef := StatusEffect.create(skill.status_id, skill.status_duration, skill.status_magnitude)
					tgt.add_status(ef)
					log_message.emit("%s cast %s on %s (%s)!" % [attacker.display_name, skill.display_name, tgt.display_name, ef.description])
					if vfx_manager and animate:
						vfx_manager.spawn_floating_text(tgt.global_position, ef.display_name + "!", Color(0.45, 0.98, 0.92), 36)

	combat_action_finished.emit()
	return summary

func execute_item(user: BattleUnit, target: BattleUnit, item: ItemData, animate: bool = true) -> bool:
	if user == null or target == null or item == null or not target.is_alive:
		return false
	if item.category != ItemData.ItemCategory.CONSUMABLE:
		return false
	if not GameManager.inventory.remove_item(item.id, 1):
		return false

	if animate and user.animator:
		user.animator.play_skill()
	AudioManager.play_sfx("heal")
	if vfx_manager and animate:
		vfx_manager.spawn_vfx("heal", user.global_position, target.global_position)
		await get_tree().create_timer(0.24).timeout

	if item.heal_hp > 0:
		apply_healing(target, item.heal_hp, item.display_name, animate)
	if item.restore_mp > 0:
		var before_mp := target.current_mp
		target.current_mp = mini(target.max_mp, target.current_mp + item.restore_mp)
		var gained := target.current_mp - before_mp
		target.stats_changed.emit(target)
		log_message.emit("%s restored +%d MP with %s!" % [target.display_name, gained, item.display_name])
		if vfx_manager and animate:
			vfx_manager.spawn_floating_text(target.global_position, "+%d MP" % gained, Color(0.38, 0.72, 1.0), 38)
	if item.cures_debuffs:
		var cleared := target.clear_debuffs()
		if cleared > 0:
			log_message.emit("%s cured %d status effect(s)!" % [target.display_name, cleared])

	combat_action_finished.emit()
	return true

func apply_healing(target: BattleUnit, amount: int, source_name: String, animate: bool = true) -> int:
	if target == null or not target.is_alive:
		return 0
	var before := target.current_hp
	target.current_hp = mini(target.max_hp, target.current_hp + maxi(1, amount))
	var actual := target.current_hp - before
	target.refresh_visual_bars()
	target.stats_changed.emit(target)
	log_message.emit("%s restored +%d HP via %s! (%d/%d)" % [target.display_name, actual, source_name, target.current_hp, target.max_hp])
	if vfx_manager and animate:
		vfx_manager.spawn_floating_text(target.global_position, "+%d HP" % actual, Color(0.32, 0.98, 0.56), 42)
	return actual

func process_turn_start_statuses(unit: BattleUnit, animate: bool = true) -> Dictionary:
	var report := {"stunned": false, "dot_damage": 0, "died": false}
	if unit == null or not unit.is_alive:
		return report

	unit.tick_cooldowns()
	var remaining: Array[StatusEffect] = []

	for st in unit.status_effects:
		if st.id == "stun":
			report["stunned"] = true
			log_message.emit("%s is STUNNED and skips this turn!" % unit.display_name)
			if vfx_manager and animate:
				vfx_manager.spawn_floating_text(unit.global_position, "STUNNED!", Color(1.0, 0.84, 0.24), 40)
		elif st.id == "poison" or st.id == "burn":
			var dmg := maxi(1, st.magnitude)
			unit.current_hp = maxi(0, unit.current_hp - dmg)
			report["dot_damage"] = int(report["dot_damage"]) + dmg
			unit.refresh_visual_bars()
			unit.stats_changed.emit(unit)
			var col := Color(0.62, 0.96, 0.34) if st.id == "poison" else Color(1.0, 0.48, 0.16)
			log_message.emit("%s took %d %s damage! (%d/%d HP)" % [unit.display_name, dmg, st.display_name, unit.current_hp, unit.max_hp])
			if vfx_manager and animate:
				vfx_manager.spawn_floating_text(unit.global_position, "%s -%d" % [st.display_name, dmg], col, 36)
			if unit.current_hp <= 0:
				_handle_unit_death(unit, animate)
				report["died"] = true

		st.remaining_turns -= 1
		if st.remaining_turns > 0:
			remaining.append(st)
		else:
			log_message.emit("%s's %s wore off." % [unit.display_name, st.display_name])

	unit.status_effects = remaining
	unit.refresh_visual_bars()
	unit.stats_changed.emit(unit)
	return report

func _apply_damage_result(attacker: BattleUnit, defender: BattleUnit, calc: Dictionary, source_name: String, animate: bool) -> void:
	if bool(calc.get("is_evaded", false)):
		log_message.emit("%s evaded %s's %s!" % [defender.display_name, attacker.display_name, source_name])
		if vfx_manager and animate:
			vfx_manager.spawn_floating_text(defender.global_position, "MISS!", Color(0.85, 0.90, 1.0), 38)
		return

	var dmg: int = int(calc["damage"])
	var is_crit: bool = bool(calc["is_crit"])
	defender.current_hp = maxi(0, defender.current_hp - dmg)
	defender.refresh_visual_bars()
	defender.stats_changed.emit(defender)

	AudioManager.play_sfx("damage")
	if animate and defender.animator:
		defender.animator.play_hit()
	if vfx_manager and animate:
		vfx_manager.spawn_hit_sparks(defender.global_position, is_crit)
		var label_txt := ("CRIT! -%d" % dmg) if is_crit else ("-%d" % dmg)
		var label_col := Color(1.0, 0.88, 0.24) if is_crit else Color(1.0, 0.34, 0.34)
		vfx_manager.spawn_floating_text(defender.global_position, label_txt, label_col, 52 if is_crit else 44)
	if camera_rig and animate and (is_crit or attacker.is_boss):
		camera_rig.trigger_shake(0.32 if is_crit else 0.24)

	var shield_note := " [Shielded]" if bool(calc.get("shield_mitigated", false)) else ""
	var crit_note := " CRITICAL!" if is_crit else ""
	log_message.emit("%s used %s on %s for %d damage!%s%s (%d/%d HP)" % [
		attacker.display_name, source_name, defender.display_name, dmg, crit_note, shield_note, defender.current_hp, defender.max_hp
	])

	if defender.current_hp <= 0:
		_handle_unit_death(defender, animate)

func _handle_unit_death(unit: BattleUnit, animate: bool) -> void:
	if not unit.is_alive:
		return
	unit.is_alive = false
	unit.is_done = true
	if grid_manager:
		grid_manager.clear_unit_tile(unit)
	if animate and unit.animator:
		unit.animator.play_death()
	log_message.emit("%s was defeated!" % unit.display_name)
	unit.died.emit(unit)
	unit_defeated.emit(unit)

func _gather_skill_targets(attacker: BattleUnit, skill: SkillData, center: Vector2i, all_units: Array[BattleUnit]) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for u in all_units:
		if not u.is_alive:
			continue
		var d := AStarPathfinder.manhattan(center, u.grid_coords)
		if d > skill.aoe_radius:
			continue
		match skill.target_type:
			SkillData.TargetType.ENEMY:
				if u.is_player_unit != attacker.is_player_unit:
					result.append(u)
			SkillData.TargetType.ALLY:
				if u.is_player_unit == attacker.is_player_unit and u != attacker:
					result.append(u)
			SkillData.TargetType.SELF:
				if u == attacker:
					result.append(u)
			SkillData.TargetType.ALLY_OR_SELF:
				if u.is_player_unit == attacker.is_player_unit:
					result.append(u)
	return result
