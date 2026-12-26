class_name EncounterMapData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var area_name: String = ""
@export var is_boss_encounter: bool = false
@export var grid_width: int = 15
@export var grid_height: int = 15
@export var ground_color_a: Color = Color(0.24, 0.46, 0.25)
@export var ground_color_b: Color = Color(0.20, 0.40, 0.22)
@export var ambient_color: Color = Color(0.75, 0.88, 0.80)
@export var fog_color: Color = Color(0.18, 0.30, 0.28)
@export var player_spawns: Array[Vector2i] = []
@export var enemy_spawns: Array[Vector2i] = []
@export var enemy_ids: PackedStringArray = PackedStringArray()
@export var obstacle_trees: Array[Vector2i] = []
@export var obstacle_rocks: Array[Vector2i] = []
@export var obstacle_water: Array[Vector2i] = []
@export var obstacle_mushrooms: Array[Vector2i] = []
@export var obstacle_pillars: Array[Vector2i] = []
@export var reward_item_id: String = ""
@export var bonus_gold: int = 25
@export var bonus_exp: int = 30
