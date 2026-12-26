class_name QuestSystem
extends RefCounted

signal quests_updated
signal quest_completed(quest_title: String, reward_summary: String)

var quests: Array[Dictionary] = []

func reset_defaults() -> void:
	quests = [
		{
			"id": "q_entrance",
			"title": "Clear the Forest Entrance",
			"description": "Defeat the Mushroom Slimes blocking the path near Forest Entrance.",
			"target_encounter": "forest_entrance_arena",
			"completed": false,
			"reward_exp": 30,
			"reward_gold": 25,
			"reward_item": "health_potion"
		},
		{
			"id": "q_mushroom_garden",
			"title": "Cleanse the Mushroom Garden",
			"description": "Venture north into the glowing Mushroom Garden and clear the infected grove.",
			"target_encounter": "mushroom_garden_arena",
			"completed": false,
			"reward_exp": 45,
			"reward_gold": 40,
			"reward_item": "mana_dew"
		},
		{
			"id": "q_ruins",
			"title": "Secrets of the Ancient Ruins",
			"description": "Cross the Wooden Bridge or River Side and defeat the Shadow Cats haunting Ancient Ruins.",
			"target_encounter": "ancient_ruins_arena",
			"completed": false,
			"reward_exp": 65,
			"reward_gold": 60,
			"reward_item": "forest_elixir"
		},
		{
			"id": "q_boss",
			"title": "Sovereign of the Dark Forest",
			"description": "Enter the Dark Forest in the northeast and vanquish the Ancient Mushroom Boss.",
			"target_encounter": "dark_forest_boss_arena",
			"completed": false,
			"reward_exp": 120,
			"reward_gold": 150,
			"reward_item": "moss_cloak"
		}
	]
	quests_updated.emit()

func on_encounter_defeated(encounter_id: String) -> Array[Dictionary]:
	var completed_now: Array[Dictionary] = []
	for q in quests:
		if not q["completed"] and q["target_encounter"] == encounter_id:
			q["completed"] = true
			completed_now.append(q)
	if completed_now.size() > 0:
		quests_updated.emit()
	return completed_now

func get_active_quest() -> Dictionary:
	for q in quests:
		if not q["completed"]:
			return q
	return {}

func get_completed_count() -> int:
	var count := 0
	for q in quests:
		if q["completed"]:
			count += 1
	return count

func to_dict() -> Array:
	var out: Array = []
	for q in quests:
		out.append({"id": q["id"], "completed": q["completed"]})
	return out

func apply_dict(saved_list: Variant) -> void:
	reset_defaults()
	if not (saved_list is Array):
		return
	var map: Dictionary = {}
	for entry in saved_list:
		if entry is Dictionary and entry.has("id"):
			map[str(entry["id"])] = bool(entry.get("completed", false))
	for q in quests:
		if map.has(q["id"]):
			q["completed"] = map[q["id"]]
	quests_updated.emit()
