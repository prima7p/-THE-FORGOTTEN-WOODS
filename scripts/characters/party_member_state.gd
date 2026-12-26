class_name PartyMemberState
extends RefCounted

var id: String = ""
var display_name: String = ""
var title: String = ""
var role: String = ""
var level: int = 1
var exp: int = 0
var base_max_hp: int = 20
var base_max_mp: int = 10
var current_hp: int = 20
var current_mp: int = 10
var base_attack: int = 5
var base_defense: int = 3
var base_movement: int = 4
var attack_range: int = 1
var base_crit_chance: float = 0.12
var model_archetype: String = "mira"
var accent_color: Color = Color(0.28, 0.78, 0.56)

var growth_hp: int = 4
var growth_mp: int = 2
var growth_attack: int = 2
var growth_defense: int = 1

var unlocked_skill_ids: Array[String] = []
var unlockable_skill_ids: Array[String] = []

var equipped_weapon: String = ""
var equipped_armor: String = ""
var equipped_accessory: String = ""

static func from_stats_data(data: CharacterStatsData) -> PartyMemberState:
	var st := PartyMemberState.new()
	st.id = data.id
	st.display_name = data.display_name
	st.title = data.title
	st.role = data.role
	st.level = data.level
	st.exp = 0
	st.base_max_hp = data.max_hp
	st.base_max_mp = data.max_mp
	st.current_hp = data.max_hp
	st.current_mp = data.max_mp
	st.base_attack = data.attack
	st.base_defense = data.defense
	st.base_movement = data.movement
	st.attack_range = data.attack_range
	st.base_crit_chance = data.crit_chance
	st.model_archetype = data.model_archetype
	st.accent_color = data.accent_color
	st.growth_hp = data.growth_hp
	st.growth_mp = data.growth_mp
	st.growth_attack = data.growth_attack
	st.growth_defense = data.growth_defense
	st.unlocked_skill_ids.clear()
	for sid in data.starting_skill_ids:
		st.unlocked_skill_ids.append(sid)
	st.unlockable_skill_ids.clear()
	for uid in data.unlockable_skill_ids:
		st.unlockable_skill_ids.append(uid)
	return st

func exp_to_next_level() -> int:
	return 60 + (level * 25)

func _get_equipped_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item_id in [equipped_weapon, equipped_armor, equipped_accessory]:
		if item_id != "":
			var item := DataRegistry.get_item(item_id)
			if item != null:
				result.append(item)
	return result

func get_max_hp() -> int:
	var total := base_max_hp
	for item in _get_equipped_items():
		total += item.bonus_max_hp
	return total

func get_max_mp() -> int:
	var total := base_max_mp
	for item in _get_equipped_items():
		total += item.bonus_max_mp
	return total

func get_attack() -> int:
	var total := base_attack
	for item in _get_equipped_items():
		total += item.bonus_attack
	return total

func get_defense() -> int:
	var total := base_defense
	for item in _get_equipped_items():
		total += item.bonus_defense
	return total

func get_movement() -> int:
	var total := base_movement
	for item in _get_equipped_items():
		total += item.bonus_movement
	return max(1, total)

func get_crit_chance() -> float:
	var total := base_crit_chance
	for item in _get_equipped_items():
		total += item.bonus_crit_chance
	return clampf(total, 0.0, 0.75)

func full_restore() -> void:
	current_hp = get_max_hp()
	current_mp = get_max_mp()

func clamp_vitals() -> void:
	current_hp = clampi(current_hp, 0, get_max_hp())
	current_mp = clampi(current_mp, 0, get_max_mp())

func add_exp(amount: int) -> Dictionary:
	var report := {
		"character_id": id,
		"name": display_name,
		"exp_gained": amount,
		"leveled_up": false,
		"old_level": level,
		"new_level": level,
		"hp_gain": 0,
		"mp_gain": 0,
		"atk_gain": 0,
		"def_gain": 0,
		"unlocked_skills": []
	}
	if amount <= 0:
		return report
	exp += amount
	while exp >= exp_to_next_level():
		exp -= exp_to_next_level()
		level += 1
		report["leveled_up"] = true
		report["new_level"] = level
		base_max_hp += growth_hp
		base_max_mp += growth_mp
		base_attack += growth_attack
		base_defense += growth_defense
		report["hp_gain"] += growth_hp
		report["mp_gain"] += growth_mp
		report["atk_gain"] += growth_attack
		report["def_gain"] += growth_defense
		current_hp = get_max_hp()
		current_mp = get_max_mp()
		for sid in unlockable_skill_ids:
			if not unlocked_skill_ids.has(sid):
				var sk := DataRegistry.get_skill(sid)
				if sk != null and level >= sk.unlock_level:
					unlocked_skill_ids.append(sid)
					report["unlocked_skills"].append(sk.display_name)
	return report

func to_dict() -> Dictionary:
	return {
		"id": id,
		"level": level,
		"exp": exp,
		"base_max_hp": base_max_hp,
		"base_max_mp": base_max_mp,
		"current_hp": current_hp,
		"current_mp": current_mp,
		"base_attack": base_attack,
		"base_defense": base_defense,
		"base_movement": base_movement,
		"unlocked_skill_ids": unlocked_skill_ids.duplicate(),
		"equipped_weapon": equipped_weapon,
		"equipped_armor": equipped_armor,
		"equipped_accessory": equipped_accessory
	}

func apply_dict(d: Dictionary) -> void:
	level = int(d.get("level", level))
	exp = int(d.get("exp", exp))
	base_max_hp = int(d.get("base_max_hp", base_max_hp))
	base_max_mp = int(d.get("base_max_mp", base_max_mp))
	base_attack = int(d.get("base_attack", base_attack))
	base_defense = int(d.get("base_defense", base_defense))
	base_movement = int(d.get("base_movement", base_movement))
	equipped_weapon = str(d.get("equipped_weapon", ""))
	equipped_armor = str(d.get("equipped_armor", ""))
	equipped_accessory = str(d.get("equipped_accessory", ""))
	if d.has("unlocked_skill_ids") and d["unlocked_skill_ids"] is Array:
		unlocked_skill_ids.clear()
		for sid in d["unlocked_skill_ids"]:
			unlocked_skill_ids.append(str(sid))
	current_hp = clampi(int(d.get("current_hp", get_max_hp())), 1, get_max_hp())
	current_mp = clampi(int(d.get("current_mp", get_max_mp())), 0, get_max_mp())
