class_name StatusEffect
extends RefCounted

enum Type {
	QUICK_STEP,
	GUARDIAN_SHIELD,
	STUN,
	SLOW,
	POISON,
	BURN,
	ATTACK_UP,
	DEFENSE_UP,
	EVADE_UP
}

var id: String
var display_name: String
var is_buff: bool
var remaining_turns: int
var magnitude: int
var description: String

func _init(
	p_id: String = "",
	p_name: String = "",
	p_is_buff: bool = true,
	p_turns: int = 2,
	p_magnitude: int = 0,
	p_desc: String = ""
) -> void:
	id = p_id
	display_name = p_name
	is_buff = p_is_buff
	remaining_turns = p_turns
	magnitude = p_magnitude
	description = p_desc

static func create(status_id: String, duration: int = 2, magnitude: int = 0) -> StatusEffect:
	match status_id:
		"quick_step":
			return StatusEffect.new(
				"quick_step", "Quick Step", true, max(1, duration),
				magnitude if magnitude > 0 else 3,
				"+%d Movement range" % (magnitude if magnitude > 0 else 3)
			)
		"guardian_shield":
			return StatusEffect.new(
				"guardian_shield", "Guardian Shield", true, max(1, duration),
				magnitude if magnitude > 0 else 4,
				"+%d Defense & 35%% damage reduction" % (magnitude if magnitude > 0 else 4)
			)
		"stun":
			return StatusEffect.new(
				"stun", "Stunned", false, max(1, duration),
				1, "Unable to move or act this turn"
			)
		"slow":
			return StatusEffect.new(
				"slow", "Slowed", false, max(1, duration),
				magnitude if magnitude > 0 else 2,
				"-%d Movement range" % (magnitude if magnitude > 0 else 2)
			)
		"poison":
			return StatusEffect.new(
				"poison", "Poisoned", false, max(1, duration),
				magnitude if magnitude > 0 else 3,
				"Takes %d poison damage each turn" % (magnitude if magnitude > 0 else 3)
			)
		"burn":
			return StatusEffect.new(
				"burn", "Burned", false, max(1, duration),
				magnitude if magnitude > 0 else 3,
				"Takes %d fire damage each turn" % (magnitude if magnitude > 0 else 3)
			)
		"attack_up":
			return StatusEffect.new(
				"attack_up", "Empower", true, max(1, duration),
				magnitude if magnitude > 0 else 3,
				"+%d Attack power" % (magnitude if magnitude > 0 else 3)
			)
		"defense_up":
			return StatusEffect.new(
				"defense_up", "Fortify", true, max(1, duration),
				magnitude if magnitude > 0 else 3,
				"+%d Defense" % (magnitude if magnitude > 0 else 3)
			)
		"evade_up":
			return StatusEffect.new(
				"evade_up", "Shadow Veil", true, max(1, duration),
				magnitude if magnitude > 0 else 20,
				"+%d%% Evasion" % (magnitude if magnitude > 0 else 20)
			)
		_:
			return StatusEffect.new(status_id, status_id.capitalize(), true, max(1, duration), magnitude, "")

func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_buff": is_buff,
		"remaining_turns": remaining_turns,
		"magnitude": magnitude,
		"description": description
	}
