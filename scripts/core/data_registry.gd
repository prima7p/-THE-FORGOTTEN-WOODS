class_name DataRegistry
extends RefCounted

static var _loaded: bool = false
static var skills: Dictionary = {}
static var items: Dictionary = {}
static var characters: Dictionary = {}
static var enemies: Dictionary = {}
static var maps: Dictionary = {}

const SKILL_IDS := [
	"power_slash", "quick_step", "whirlwind_cut",
	"fireball", "healing", "forest_blessing",
	"shield_bash", "guardian_shield", "iron_bastion",
	"slime_splash", "goblin_ambush", "shadow_pounce",
	"spore_nova", "root_bind", "mycelium_regen"
]

const ITEM_IDS := [
	"health_potion", "mana_dew", "antidote_herb", "forest_elixir",
	"silver_leaf_sword", "mystic_wand", "ancient_bark_plate", "moss_cloak"
]

const CHARACTER_IDS := ["mira", "elowen", "rowan"]
const ENEMY_IDS := ["mushroom_slime", "forest_goblin", "shadow_cat", "ancient_mushroom"]
const MAP_IDS := [
	"forest_entrance_arena",
	"mushroom_garden_arena",
	"river_side_arena",
	"ancient_ruins_arena",
	"dark_forest_boss_arena"
]

static func clear() -> void:
	skills.clear()
	items.clear()
	characters.clear()
	enemies.clear()
	maps.clear()
	_loaded = false

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for sid in SKILL_IDS:
		var res := load("res://resources/skills/%s.tres" % sid)
		if res is SkillData:
			skills[sid] = res
	for iid in ITEM_IDS:
		var res := load("res://resources/items/%s.tres" % iid)
		if res is ItemData:
			items[iid] = res
	for cid in CHARACTER_IDS:
		var res := load("res://resources/characters/%s.tres" % cid)
		if res is CharacterStatsData:
			characters[cid] = res
	for eid in ENEMY_IDS:
		var res := load("res://resources/enemies/%s.tres" % eid)
		if res is EnemyStatsData:
			enemies[eid] = res
	for mid in MAP_IDS:
		var res := load("res://resources/maps/%s.tres" % mid)
		if res is EncounterMapData:
			maps[mid] = res

static func get_skill(skill_id: String) -> SkillData:
	ensure_loaded()
	return skills.get(skill_id, null)

static func get_item(item_id: String) -> ItemData:
	ensure_loaded()
	return items.get(item_id, null)

static func get_character(char_id: String) -> CharacterStatsData:
	ensure_loaded()
	return characters.get(char_id, null)

static func get_enemy(enemy_id: String) -> EnemyStatsData:
	ensure_loaded()
	return enemies.get(enemy_id, null)

static func get_map(map_id: String) -> EncounterMapData:
	ensure_loaded()
	return maps.get(map_id, null)
