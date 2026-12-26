class_name DamageCalculator
extends RefCounted

const CRIT_MULTIPLIER := 1.5

## Centralized damage calculation ensuring consistent rules across basic attacks, skills, and AI.
## Base formula: Damage = max(1, Attack - Defense)
static func calculate_damage(
	attacker: BattleUnit,
	defender: BattleUnit,
	skill: SkillData = null,
	crit_override: int = -1 # -1 = random roll, 0 = force no crit, 1 = force crit
) -> Dictionary:
	var result := {
		"damage": 1,
		"is_crit": false,
		"is_evaded": false,
		"shield_mitigated": false
	}

	if attacker == null or defender == null:
		return result

	# Evasion check (only when not forced)
	if crit_override == -1:
		var evade := defender.get_evade_chance()
		if evade > 0.0 and randf() < evade:
			result["damage"] = 0
			result["is_evaded"] = true
			return result

	var atk: int = attacker.get_effective_attack()
	var def: int = defender.get_effective_defense()
	var base_damage: int = maxi(1, atk - def)

	var dmg_float: float = float(base_damage)
	if skill != null:
		# For magic/special skills, scale base_damage and add flat_bonus
		dmg_float = float(base_damage) * skill.power_multiplier + float(skill.flat_bonus)

	var is_crit := false
	if crit_override == 1:
		is_crit = true
	elif crit_override == 0:
		is_crit = false
	else:
		is_crit = randf() < attacker.crit_chance

	if is_crit:
		dmg_float *= CRIT_MULTIPLIER
		result["is_crit"] = true

	var reduction := defender.get_damage_reduction()
	if reduction > 0.0:
		dmg_float *= (1.0 - reduction)
		result["shield_mitigated"] = true

	result["damage"] = maxi(1, int(round(dmg_float)))
	return result

static func calculate_healing(caster: BattleUnit, skill: SkillData) -> int:
	if caster == null or skill == null:
		return 0
	return maxi(1, int(round(float(caster.get_effective_attack()) * skill.power_multiplier)) + skill.flat_bonus)
