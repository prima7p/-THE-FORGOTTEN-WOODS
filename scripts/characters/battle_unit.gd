class_name BattleUnit
extends Node3D

signal stats_changed(unit: BattleUnit)
signal died(unit: BattleUnit)

var unit_id: String = ""
var display_name: String = ""
var title: String = ""
var role: String = ""
var is_player_unit: bool = true
var is_boss: bool = false
var ai_archetype: EnemyStatsData.AIArchetype = EnemyStatsData.AIArchetype.BRUISER_SLIME
var model_archetype: String = "mira"
var accent_color: Color = Color(0.28, 0.80, 0.56)

var level: int = 1
var max_hp: int = 20
var current_hp: int = 20
var max_mp: int = 10
var current_mp: int = 10
var base_attack: int = 5
var base_defense: int = 3
var base_movement: int = 4
var attack_range: int = 1
var crit_chance: float = 0.12

var exp_reward: int = 0
var gold_reward: int = 0
var drop_item_id: String = ""

var grid_coords: Vector2i = Vector2i.ZERO
var skills: Array[SkillData] = []
var skill_cooldowns: Dictionary = {} # skill_id -> int turns remaining
var status_effects: Array[StatusEffect] = []

var has_moved: bool = false
var has_acted: bool = false
var is_done: bool = false
var is_alive: bool = true

var party_member_ref: PartyMemberState = null

var rig: Node3D
var animator: ChibiAnimator
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _hp_bar_fill: MeshInstance3D
var _name_label: Label3D
var _shield_aura: MeshInstance3D
var _is_selected: bool = false

func setup_from_party_member(member: PartyMemberState, spawn_coords: Vector2i) -> void:
	party_member_ref = member
	unit_id = member.id
	display_name = member.display_name
	title = member.title
	role = member.role
	is_player_unit = true
	is_boss = false
	model_archetype = member.model_archetype
	accent_color = member.accent_color
	level = member.level
	max_hp = member.get_max_hp()
	current_hp = clampi(member.current_hp, 1, max_hp)
	max_mp = member.get_max_mp()
	current_mp = clampi(member.current_mp, 0, max_mp)
	base_attack = member.get_attack()
	base_defense = member.get_defense()
	base_movement = member.get_movement()
	attack_range = member.attack_range
	crit_chance = member.get_crit_chance()
	grid_coords = spawn_coords
	skills.clear()
	for sid in member.unlocked_skill_ids:
		var sk := DataRegistry.get_skill(sid)
		if sk != null:
			skills.append(sk)
	skill_cooldowns.clear()
	status_effects.clear()
	is_alive = true

func setup_from_enemy_data(data: EnemyStatsData, spawn_coords: Vector2i, suffix: String = "") -> void:
	party_member_ref = null
	unit_id = data.id + suffix
	display_name = data.display_name + (suffix if suffix != "" else "")
	title = data.title
	role = "Boss" if data.is_boss else "Enemy"
	is_player_unit = false
	is_boss = data.is_boss
	ai_archetype = data.ai_archetype
	model_archetype = data.model_archetype
	accent_color = data.accent_color
	level = data.level
	max_hp = data.max_hp
	current_hp = data.max_hp
	max_mp = data.max_mp
	current_mp = data.max_mp
	base_attack = data.attack
	base_defense = data.defense
	base_movement = data.movement
	attack_range = data.attack_range
	crit_chance = data.crit_chance
	exp_reward = data.exp_reward
	gold_reward = data.gold_reward
	drop_item_id = data.drop_item_id
	grid_coords = spawn_coords
	skills.clear()
	for sid in data.skill_ids:
		var sk := DataRegistry.get_skill(sid)
		if sk != null:
			skills.append(sk)
	skill_cooldowns.clear()
	status_effects.clear()
	is_alive = true

func _ready() -> void:
	_build_visuals()
	refresh_visual_bars()

func _build_visuals() -> void:
	rig = ChibiModelBuilder.build_character_rig(model_archetype)
	if is_boss:
		rig.scale = Vector3.ONE * 1.32
	add_child(rig)

	animator = ChibiAnimator.new()
	add_child(animator)
	animator.bind_rig(rig)

	# Ground selection/team ring
	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72 if is_boss else 0.56
	torus.outer_radius = 0.84 if is_boss else 0.66
	torus.rings = 16
	torus.ring_segments = 8
	_ring_mesh.mesh = torus
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.emission_enabled = true
	_ring_mesh.material_override = _ring_mat
	_ring_mesh.position = Vector3(0.0, 0.06, 0.0)
	add_child(_ring_mesh)

	# Shield aura visual (shown while Guardian Shield active)
	_shield_aura = MeshInstance3D.new()
	var s_mesh := SphereMesh.new()
	s_mesh.radius = 1.15 if is_boss else 0.86
	s_mesh.height = 2.3 if is_boss else 1.72
	s_mesh.radial_segments = 14
	s_mesh.rings = 8
	_shield_aura.mesh = s_mesh
	var s_mat := StandardMaterial3D.new()
	s_mat.albedo_color = Color(0.32, 0.92, 0.82, 0.22)
	s_mat.emission_enabled = true
	s_mat.emission = Color(0.32, 0.95, 0.86)
	s_mat.emission_energy_multiplier = 1.1
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_aura.material_override = s_mat
	_shield_aura.position = Vector3(0.0, 0.95, 0.0)
	_shield_aura.visible = false
	add_child(_shield_aura)

	# World-space HP bar & Name overhead
	var overhead := Node3D.new()
	overhead.name = "Overhead"
	overhead.position = Vector3(0.0, 3.05 if is_boss else 2.15, 0.0)
	add_child(overhead)

	_name_label = Label3D.new()
	_name_label.text = display_name
	_name_label.font_size = 34 if is_boss else 26
	_name_label.modulate = Color(1.0, 0.56, 0.80) if is_boss else (Color(0.75, 0.98, 0.86) if is_player_unit else Color(1.0, 0.72, 0.64))
	_name_label.outline_size = 8
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.position = Vector3(0.0, 0.28, 0.0)
	overhead.add_child(_name_label)

	var bar_bg := MeshInstance3D.new()
	var bg_quad := QuadMesh.new()
	bg_quad.size = Vector2(1.45 if is_boss else 1.05, 0.14)
	bar_bg.mesh = bg_quad
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.08, 0.08, 0.10, 0.88)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_bg.material_override = bg_mat
	overhead.add_child(bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fill_quad := QuadMesh.new()
	fill_quad.size = Vector2(1.38 if is_boss else 0.98, 0.09)
	_hp_bar_fill.mesh = fill_quad
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.24, 0.86, 0.48) if is_player_unit else Color(0.92, 0.26, 0.34)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.no_depth_test = true
	_hp_bar_fill.material_override = fill_mat
	_hp_bar_fill.position = Vector3(0.0, 0.0, 0.01)
	overhead.add_child(_hp_bar_fill)

	_update_ring_color()

func set_selected(selected: bool) -> void:
	_is_selected = selected
	_update_ring_color()

func _update_ring_color() -> void:
	if _ring_mat == null:
		return
	var col := Color(0.22, 0.82, 0.56, 0.72) if is_player_unit else Color(0.92, 0.26, 0.34, 0.68)
	if _is_selected:
		col = Color(1.0, 0.88, 0.28, 0.96)
	elif is_done and is_player_unit:
		col = Color(0.42, 0.48, 0.50, 0.42)
	_ring_mat.albedo_color = col
	_ring_mat.emission = col
	_ring_mat.emission_energy_multiplier = 2.0 if _is_selected else 0.85

func refresh_visual_bars() -> void:
	if _hp_bar_fill != null:
		var ratio := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		_hp_bar_fill.scale.x = maxf(0.001, ratio)
	if _shield_aura != null:
		_shield_aura.visible = has_status("guardian_shield")
	_update_ring_color()

func get_effective_attack() -> int:
	var total := base_attack
	for st in status_effects:
		if st.id == "attack_up":
			total += st.magnitude
	return maxi(1, total)

func get_effective_defense() -> int:
	var total := base_defense
	for st in status_effects:
		if st.id == "guardian_shield" or st.id == "defense_up":
			total += st.magnitude
	return maxi(0, total)

func get_effective_movement() -> int:
	var total := base_movement
	for st in status_effects:
		if st.id == "quick_step":
			total += st.magnitude
		elif st.id == "slow":
			total -= st.magnitude
	return maxi(1, total)

func get_damage_reduction() -> float:
	if has_status("guardian_shield"):
		return 0.35
	return 0.0

func get_evade_chance() -> float:
	for st in status_effects:
		if st.id == "evade_up":
			return float(st.magnitude) / 100.0
	return 0.0

func is_stunned() -> bool:
	return has_status("stun")

func has_status(status_id: String) -> bool:
	for st in status_effects:
		if st.id == status_id:
			return true
	return false

func add_status(effect: StatusEffect) -> void:
	for st in status_effects:
		if st.id == effect.id:
			st.remaining_turns = maxi(st.remaining_turns, effect.remaining_turns)
			st.magnitude = maxi(st.magnitude, effect.magnitude)
			refresh_visual_bars()
			stats_changed.emit(self)
			return
	status_effects.append(effect)
	refresh_visual_bars()
	stats_changed.emit(self)

func clear_debuffs() -> int:
	var removed := 0
	var kept: Array[StatusEffect] = []
	for st in status_effects:
		if st.is_buff:
			kept.append(st)
		else:
			removed += 1
	status_effects = kept
	refresh_visual_bars()
	stats_changed.emit(self)
	return removed

func get_skill_cooldown(skill_id: String) -> int:
	return int(skill_cooldowns.get(skill_id, 0))

func can_use_skill(skill: SkillData) -> bool:
	if skill == null:
		return false
	if current_mp < skill.mp_cost:
		return false
	if get_skill_cooldown(skill.id) > 0:
		return false
	return true

func put_skill_on_cooldown(skill: SkillData) -> void:
	if skill != null and skill.cooldown > 0:
		skill_cooldowns[skill.id] = skill.cooldown

func tick_cooldowns() -> void:
	var keys := skill_cooldowns.keys()
	for k in keys:
		var rem: int = int(skill_cooldowns[k]) - 1
		if rem <= 0:
			skill_cooldowns.erase(k)
		else:
			skill_cooldowns[k] = rem

func reset_turn_flags() -> void:
	has_moved = false
	has_acted = false
	is_done = false
	_update_ring_color()

func mark_done() -> void:
	is_done = true
	has_acted = true
	_update_ring_color()
	stats_changed.emit(self)

func face_world_position(target_world: Vector3) -> void:
	var diff := target_world - global_position
	diff.y = 0.0
	if diff.length_squared() > 0.001:
		rotation.y = atan2(diff.x, diff.z)

func move_along_path(path: Array[Vector2i], grid_manager: GridManager) -> void:
	if path.size() <= 1:
		return
	if animator:
		animator.set_moving(true)
	for i in range(1, path.size()):
		var next_coords := path[i]
		var target_pos := grid_manager.grid_to_world(next_coords)
		face_world_position(target_pos)
		AudioManager.play_sfx("footstep", 0.1)
		var tw := create_tween()
		tw.tween_property(self, "global_position", target_pos, 0.16).set_trans(Tween.TRANS_SINE)
		await tw.finished
		grid_coords = next_coords
	if animator:
		animator.set_moving(false)
	grid_manager.set_unit_tile(self, grid_coords)

func sync_back_to_party() -> void:
	if party_member_ref != null:
		party_member_ref.current_hp = clampi(current_hp, 0, party_member_ref.get_max_hp())
		party_member_ref.current_mp = clampi(current_mp, 0, party_member_ref.get_max_mp())
