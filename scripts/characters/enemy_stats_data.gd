class_name EnemyStatsData
extends Resource

enum AIArchetype {
	BRUISER_SLIME,
	SKIRMISHER_GOBLIN,
	ASSASSIN_CAT,
	BOSS_MUSHROOM
}

@export var id: String = ""
@export var display_name: String = ""
@export var title: String = ""
@export var level: int = 4
@export var max_hp: int = 16
@export var max_mp: int = 8
@export var attack: int = 5
@export var defense: int = 2
@export var movement: int = 3
@export var attack_range: int = 1
@export var crit_chance: float = 0.08
@export var is_boss: bool = false
@export var ai_archetype: AIArchetype = AIArchetype.BRUISER_SLIME
@export var model_archetype: String = "mushroom_slime"
@export var accent_color: Color = Color(0.85, 0.32, 0.42)
@export var skill_ids: PackedStringArray = PackedStringArray()
@export var exp_reward: int = 35
@export var gold_reward: int = 20
@export var drop_item_id: String = ""
