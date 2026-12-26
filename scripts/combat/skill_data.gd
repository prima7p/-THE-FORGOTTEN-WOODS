class_name SkillData
extends Resource

enum TargetType {
	ENEMY,
	ALLY,
	SELF,
	ALLY_OR_SELF
}

enum EffectType {
	DAMAGE_PHYSICAL,
	DAMAGE_MAGIC,
	HEAL,
	BUFF_MOVEMENT,
	BUFF_SHIELD,
	DEBUFF_STUN,
	AOE_POISON,
	BOSS_REGEN
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var mp_cost: int = 3
@export var range_min: int = 1
@export var range_max: int = 1
@export var aoe_radius: int = 0
@export var cooldown: int = 0
@export var target_type: TargetType = TargetType.ENEMY
@export var effect_type: EffectType = EffectType.DAMAGE_PHYSICAL
@export var power_multiplier: float = 1.5
@export var flat_bonus: int = 0
@export var status_id: String = ""
@export var status_duration: int = 0
@export var status_magnitude: int = 0
@export var vfx_type: String = "slash"
@export var sfx_name: String = "attack"
@export var unlock_level: int = 1
@export var grants_extra_move: bool = false
@export var clears_debuffs: bool = false
