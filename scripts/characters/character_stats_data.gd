class_name CharacterStatsData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var title: String = ""
@export var role: String = ""
@export var level: int = 1
@export var max_hp: int = 20
@export var max_mp: int = 10
@export var attack: int = 5
@export var defense: int = 3
@export var movement: int = 4
@export var attack_range: int = 1
@export var crit_chance: float = 0.12
@export var model_archetype: String = "mira"
@export var accent_color: Color = Color(0.28, 0.78, 0.56)
@export var starting_skill_ids: PackedStringArray = PackedStringArray()
@export var unlockable_skill_ids: PackedStringArray = PackedStringArray()
@export var growth_hp: int = 4
@export var growth_mp: int = 2
@export var growth_attack: int = 2
@export var growth_defense: int = 1
