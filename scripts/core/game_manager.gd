extends Node

enum GameState {
	MAIN_MENU,
	EXPLORATION,
	BATTLE
}

signal state_changed(new_state: GameState)
signal party_updated
signal toast_requested(message: String)
signal area_changed(area_name: String)

var current_state: GameState = GameState.MAIN_MENU
var party: Array[PartyMemberState] = []
var inventory: InventorySystem = InventorySystem.new()
var quests: QuestSystem = QuestSystem.new()

var defeated_encounters: Dictionary = {}
var opened_chests: Dictionary = {}
var player_world_position: Vector3 = Vector3(-24.0, 0.0, 22.0)
var current_area_name: String = "Forest Entrance"
var active_encounter_id: String = "forest_entrance_arena"
var last_battle_was_boss: bool = false
var play_time_seconds: float = 0.0

var settings: Dictionary = {
	"master_volume": 0.85,
	"bgm_volume": 0.70,
	"sfx_volume": 0.85,
	"fullscreen": false,
	"vsync": true
}

const MAIN_MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const WORLD_SCENE := "res://scenes/world/forgotten_woods.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle_scene.tscn"

func _exit_tree() -> void:
	DataRegistry.clear()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DataRegistry.ensure_loaded()
	_setup_input_actions()
	_load_and_apply_settings()
	initialize_new_game_data()

func _process(delta: float) -> void:
	if current_state != GameState.MAIN_MENU:
		play_time_seconds += delta

func _setup_input_actions() -> void:
	var key_map := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E, KEY_ENTER],
		"camera_zoom_in": [KEY_EQUAL, KEY_KP_ADD],
		"camera_zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
		"camera_rotate_left": [KEY_Q],
		"camera_rotate_right": [KEY_R],
		"quick_save": [KEY_F5],
		"open_inventory": [KEY_I, KEY_TAB],
		"action_undo": [KEY_Z],
		"end_turn": [KEY_SPACE]
	}
	for action_name in key_map.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in key_map[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)

func initialize_new_game_data() -> void:
	DataRegistry.ensure_loaded()
	party.clear()
	for cid in DataRegistry.CHARACTER_IDS:
		var stats := DataRegistry.get_character(cid)
		if stats != null:
			party.append(PartyMemberState.from_stats_data(stats))
	inventory.reset_defaults()
	quests.reset_defaults()
	defeated_encounters.clear()
	opened_chests.clear()
	player_world_position = Vector3(-24.0, 0.0, 22.0)
	current_area_name = "Forest Entrance"
	active_encounter_id = "forest_entrance_arena"
	play_time_seconds = 0.0
	party_updated.emit()

func get_party_member(char_id: String) -> PartyMemberState:
	for member in party:
		if member.id == char_id:
			return member
	return null

func heal_entire_party() -> void:
	for member in party:
		member.full_restore()
	party_updated.emit()

func start_new_game() -> void:
	initialize_new_game_data()
	go_to_exploration()

func load_game_and_play(custom_path: String = SaveManager.SAVE_PATH) -> bool:
	var ok := load_from_disk(custom_path)
	if ok:
		go_to_exploration()
	return ok

func go_to_main_menu() -> void:
	current_state = GameState.MAIN_MENU
	state_changed.emit(current_state)
	AudioManager.play_ambient(false)
	AudioManager.play_bgm("bgm_menu")
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func go_to_exploration() -> void:
	current_state = GameState.EXPLORATION
	state_changed.emit(current_state)
	AudioManager.play_bgm("bgm_forest")
	AudioManager.play_ambient(true)
	get_tree().change_scene_to_file(WORLD_SCENE)

func start_battle(encounter_id: String, return_position: Vector3) -> void:
	active_encounter_id = encounter_id
	player_world_position = return_position
	var map_data := DataRegistry.get_map(encounter_id)
	last_battle_was_boss = map_data != null and map_data.is_boss_encounter
	current_state = GameState.BATTLE
	state_changed.emit(current_state)
	AudioManager.play_ambient(false)
	AudioManager.play_bgm("bgm_boss" if last_battle_was_boss else "bgm_battle")
	get_tree().change_scene_to_file(BATTLE_SCENE)

func apply_battle_victory(encounter_id: String, total_exp: int, total_gold: int, dropped_items: Array[String]) -> Dictionary:
	defeated_encounters[encounter_id] = true
	inventory.add_gold(total_gold)
	for item_id in dropped_items:
		if item_id != "":
			inventory.add_item(item_id, 1)

	var completed_quests := quests.on_encounter_defeated(encounter_id)
	var bonus_quest_exp := 0
	var bonus_quest_gold := 0
	var quest_items: Array[String] = []
	var quest_titles: Array[String] = []
	for q in completed_quests:
		bonus_quest_exp += int(q.get("reward_exp", 0))
		bonus_quest_gold += int(q.get("reward_gold", 0))
		var q_item := str(q.get("reward_item", ""))
		if q_item != "":
			inventory.add_item(q_item, 1)
			quest_items.append(q_item)
		quest_titles.append(str(q.get("title", "")))
	if bonus_quest_gold > 0:
		inventory.add_gold(bonus_quest_gold)

	var final_exp := total_exp + bonus_quest_exp
	var level_reports: Array[Dictionary] = []
	for member in party:
		if member.current_hp <= 0:
			member.current_hp = maxi(1, int(member.get_max_hp() * 0.35))
		var rep := member.add_exp(final_exp)
		level_reports.append(rep)

	party_updated.emit()
	save_to_disk()
	return {
		"total_exp": final_exp,
		"total_gold": total_gold + bonus_quest_gold,
		"items": dropped_items + quest_items,
		"completed_quests": quest_titles,
		"level_reports": level_reports
	}

func serialize_game_state() -> Dictionary:
	var party_arr: Array = []
	for member in party:
		party_arr.append(member.to_dict())
	return {
		"party": party_arr,
		"inventory": inventory.to_dict(),
		"quests": quests.to_dict(),
		"defeated_encounters": defeated_encounters.duplicate(true),
		"opened_chests": opened_chests.duplicate(true),
		"player_world_position": [player_world_position.x, player_world_position.y, player_world_position.z],
		"current_area_name": current_area_name,
		"play_time_seconds": play_time_seconds
	}

func deserialize_game_state(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	initialize_new_game_data()
	if data.has("party") and data["party"] is Array:
		for p_entry in data["party"]:
			if p_entry is Dictionary and p_entry.has("id"):
				var member := get_party_member(str(p_entry["id"]))
				if member != null:
					member.apply_dict(p_entry)
	if data.has("inventory") and data["inventory"] is Dictionary:
		inventory.apply_dict(data["inventory"])
	if data.has("quests"):
		quests.apply_dict(data["quests"])
	if data.has("defeated_encounters") and data["defeated_encounters"] is Dictionary:
		defeated_encounters = data["defeated_encounters"].duplicate(true)
	if data.has("opened_chests") and data["opened_chests"] is Dictionary:
		opened_chests = data["opened_chests"].duplicate(true)
	if data.has("player_world_position") and data["player_world_position"] is Array and data["player_world_position"].size() == 3:
		var pos = data["player_world_position"]
		player_world_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	current_area_name = str(data.get("current_area_name", "Forest Entrance"))
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
	party_updated.emit()
	return true

func save_to_disk(custom_path: String = SaveManager.SAVE_PATH) -> bool:
	var ok := SaveManager.save_game_data(serialize_game_state(), custom_path)
	if ok:
		toast_requested.emit("Progress saved successfully!")
	return ok

func load_from_disk(custom_path: String = SaveManager.SAVE_PATH) -> bool:
	var data := SaveManager.load_game_data(custom_path)
	if data.is_empty():
		return false
	return deserialize_game_state(data)

func apply_settings(new_settings: Dictionary) -> void:
	for k in new_settings.keys():
		settings[k] = new_settings[k]
	AudioManager.set_volumes(
		float(settings.get("master_volume", 0.85)),
		float(settings.get("bgm_volume", 0.70)),
		float(settings.get("sfx_volume", 0.85))
	)
	if DisplayServer.get_name() != "headless":
		var is_fs := bool(settings.get("fullscreen", false))
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if is_fs else DisplayServer.WINDOW_MODE_WINDOWED
		)
		var vsync_on := bool(settings.get("vsync", true))
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
		)
	SaveManager.save_settings(settings)

func _load_and_apply_settings() -> void:
	var saved := SaveManager.load_settings()
	if not saved.is_empty():
		for k in saved.keys():
			settings[k] = saved[k]
	AudioManager.set_volumes(
		float(settings.get("master_volume", 0.85)),
		float(settings.get("bgm_volume", 0.70)),
		float(settings.get("sfx_volume", 0.85))
	)
