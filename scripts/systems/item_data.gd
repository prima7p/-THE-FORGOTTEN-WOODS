class_name ItemData
extends Resource

enum ItemCategory {
	CONSUMABLE,
	WEAPON,
	ARMOR,
	ACCESSORY
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: ItemCategory = ItemCategory.CONSUMABLE
@export var value_gold: int = 15
@export var heal_hp: int = 0
@export var restore_mp: int = 0
@export var cures_debuffs: bool = false
@export var bonus_attack: int = 0
@export var bonus_defense: int = 0
@export var bonus_max_hp: int = 0
@export var bonus_max_mp: int = 0
@export var bonus_movement: int = 0
@export var bonus_crit_chance: float = 0.0
@export var allowed_roles: PackedStringArray = PackedStringArray()
