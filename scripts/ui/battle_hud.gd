class_name BattleHUD
extends CanvasLayer

signal move_pressed
signal attack_pressed
signal skill_selected(skill: SkillData)
signal item_selected(item: ItemData)
signal wait_pressed
signal undo_pressed
signal end_turn_pressed
signal unit_chip_clicked(unit: BattleUnit)
signal result_continue_pressed
signal result_retry_pressed
signal result_menu_pressed

# Top turn order & phase
var _phase_label: Label
var _arena_label: Label
var _turn_order_box: HBoxContainer
var _phase_banner_panel: PanelContainer
var _phase_banner_label: Label

# Left selected hero character panel
var _hero_name_lbl: Label
var _hero_role_lbl: Label
var _hero_hp_lbl: Label
var _hero_hp_bar: ProgressBar
var _hero_mp_lbl: Label
var _hero_mp_bar: ProgressBar
var _hero_stats_lbl: Label
var _hero_status_lbl: Label

# Right enemy health inspector panel
var _enemy_panel: PanelContainer
var _enemy_name_lbl: Label
var _enemy_hp_lbl: Label
var _enemy_hp_bar: ProgressBar
var _enemy_mp_lbl: Label
var _enemy_stats_lbl: Label
var _enemy_status_lbl: Label

# Action bar + sub-panels
var _hint_label: Label
var _btn_move: Button
var _btn_attack: Button
var _btn_skill: Button
var _btn_item: Button
var _btn_wait: Button
var _btn_undo: Button
var _btn_end_turn: Button

var _sub_panel: PanelContainer
var _sub_title: Label
var _sub_list: VBoxContainer
var _sub_desc: Label
var _sub_mode: String = "" # "skill" or "item"

# Battle log
var _battle_log: RichTextLabel

# Battle result overlay
var _result_overlay: ColorRect
var _result_title: Label
var _result_body: RichTextLabel
var _result_continue_btn: Button
var _result_retry_btn: Button
var _result_menu_btn: Button

var _selected_hero: BattleUnit = null
var _inspected_enemy: BattleUnit = null
var _banner_tween: Tween = null

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP BAR: Arena & Turn Order ---
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(16, 12)
	top_bar.custom_minimum_size = Vector2(880, 74)
	top_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 10, 2))
	root.add_child(top_bar)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 5)
	top_bar.add_child(top_vb)

	var top_hdr := HBoxContainer.new()
	top_vb.add_child(top_hdr)

	_phase_label = UIThemeHelper.create_label("TURN 1  |  PLAYER PHASE", 15, UIThemeHelper.COL_BORDER_GOLD)
	_phase_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hdr.add_child(_phase_label)

	_arena_label = UIThemeHelper.create_label("Forgotten Woods — Tactical Grid (15x15)", 13, UIThemeHelper.COL_TEXT_MUTED)
	top_hdr.add_child(_arena_label)

	_turn_order_box = HBoxContainer.new()
	_turn_order_box.add_theme_constant_override("separation", 6)
	top_vb.add_child(_turn_order_box)

	# --- TOP-RIGHT: Enemy Health Inspector Panel ---
	_enemy_panel = PanelContainer.new()
	_enemy_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_enemy_panel.position = Vector2(-354, 12)
	_enemy_panel.custom_minimum_size = Vector2(338, 134)
	_enemy_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_DANGER, 10, 2))
	root.add_child(_enemy_panel)

	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 4)
	_enemy_panel.add_child(evb)

	_enemy_name_lbl = UIThemeHelper.create_label("Enemy Inspector", 16, Color(1.0, 0.72, 0.68))
	evb.add_child(_enemy_name_lbl)

	var ehp_row := HBoxContainer.new()
	evb.add_child(ehp_row)
	_enemy_hp_lbl = UIThemeHelper.create_label("HP: --/--", 12, UIThemeHelper.COL_TEXT)
	_enemy_hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ehp_row.add_child(_enemy_hp_lbl)
	_enemy_mp_lbl = UIThemeHelper.create_label("MP: --/--", 12, Color(0.55, 0.80, 1.0))
	ehp_row.add_child(_enemy_mp_lbl)

	_enemy_hp_bar = ProgressBar.new()
	UIThemeHelper.style_progress_bar(_enemy_hp_bar, Color(0.90, 0.25, 0.32), 14)
	evb.add_child(_enemy_hp_bar)

	_enemy_stats_lbl = UIThemeHelper.create_label("ATK --  |  DEF --  |  MOV --  |  RNG --", 12, UIThemeHelper.COL_TEXT_MUTED)
	evb.add_child(_enemy_stats_lbl)

	_enemy_status_lbl = UIThemeHelper.create_label("Status: None", 11, Color(0.86, 0.68, 1.0))
	evb.add_child(_enemy_status_lbl)

	# --- BOTTOM-LEFT: Selected Hero Character Panel ---
	var char_panel := PanelContainer.new()
	char_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	char_panel.position = Vector2(16, -186)
	char_panel.custom_minimum_size = Vector2(316, 172)
	char_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 10, 2))
	root.add_child(char_panel)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 4)
	char_panel.add_child(cvb)

	_hero_name_lbl = UIThemeHelper.create_label("Mira  Lv.6", 18, Color.WHITE)
	cvb.add_child(_hero_name_lbl)

	_hero_role_lbl = UIThemeHelper.create_label("The Wanderer — Balanced Fighter", 12, UIThemeHelper.COL_BORDER_GOLD)
	cvb.add_child(_hero_role_lbl)

	_hero_hp_lbl = UIThemeHelper.create_label("HP 24 / 24", 12, Color(0.56, 0.96, 0.68))
	cvb.add_child(_hero_hp_lbl)
	_hero_hp_bar = ProgressBar.new()
	UIThemeHelper.style_progress_bar(_hero_hp_bar, Color(0.24, 0.82, 0.46), 12)
	cvb.add_child(_hero_hp_bar)

	_hero_mp_lbl = UIThemeHelper.create_label("MP 12 / 12", 12, Color(0.56, 0.80, 1.0))
	cvb.add_child(_hero_mp_lbl)
	_hero_mp_bar = ProgressBar.new()
	UIThemeHelper.style_progress_bar(_hero_mp_bar, Color(0.28, 0.56, 0.96), 10)
	cvb.add_child(_hero_mp_bar)

	_hero_stats_lbl = UIThemeHelper.create_label("ATK 6  |  DEF 3  |  MOV 4  |  RNG 1", 12, UIThemeHelper.COL_TEXT)
	cvb.add_child(_hero_stats_lbl)

	_hero_status_lbl = UIThemeHelper.create_label("Status: Ready", 11, Color(0.56, 0.95, 0.88))
	cvb.add_child(_hero_status_lbl)

	# --- BOTTOM-CENTER: Hint + Action Bar ---
	var action_container := VBoxContainer.new()
	action_container.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	action_container.position = Vector2(344, -118)
	action_container.custom_minimum_size = Vector2(582, 104)
	action_container.add_theme_constant_override("separation", 6)
	root.add_child(action_container)

	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.11, 0.12, 0.88), UIThemeHelper.COL_BORDER, 8, 1))
	action_container.add_child(hint_panel)
	_hint_label = UIThemeHelper.create_label("Select a hero and choose an action.", 13, Color(0.96, 0.94, 0.72))
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_panel.add_child(_hint_label)

	var action_panel := PanelContainer.new()
	action_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER_GOLD, 10, 2))
	action_container.add_child(action_panel)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	action_panel.add_child(action_row)

	_btn_move = _make_action_btn("1 Move", Color(0.20, 0.68, 0.94), func():
		close_sub_panel()
		move_pressed.emit()
	)
	_btn_attack = _make_action_btn("2 Attack", Color(0.90, 0.30, 0.32), func():
		close_sub_panel()
		attack_pressed.emit()
	)
	_btn_skill = _make_action_btn("3 Skill", Color(0.62, 0.38, 0.94), _toggle_skill_panel)
	_btn_item = _make_action_btn("4 Item", Color(0.24, 0.78, 0.50), _toggle_item_panel)
	_btn_wait = _make_action_btn("5 Wait", Color(0.54, 0.58, 0.62), func():
		close_sub_panel()
		wait_pressed.emit()
	)
	_btn_undo = _make_action_btn("Z Undo", Color(0.84, 0.64, 0.24), func():
		close_sub_panel()
		undo_pressed.emit()
	)
	_btn_end_turn = _make_action_btn("End Turn", Color(0.86, 0.44, 0.18), func():
		close_sub_panel()
		end_turn_pressed.emit()
	)

	for b in [_btn_move, _btn_attack, _btn_skill, _btn_item, _btn_wait, _btn_undo, _btn_end_turn]:
		action_row.add_child(b)

	# --- SKILL / ITEM SUB-PANEL ---
	_sub_panel = PanelContainer.new()
	_sub_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_sub_panel.position = Vector2(344, -360)
	_sub_panel.custom_minimum_size = Vector2(560, 232)
	_sub_panel.visible = false
	_sub_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, Color(0.68, 0.46, 0.98), 12, 2))
	root.add_child(_sub_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	_sub_panel.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	_sub_title = UIThemeHelper.create_label("SKILLS", 16, UIThemeHelper.COL_BORDER_GOLD)
	_sub_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(_sub_title)
	var close_sub := Button.new()
	close_sub.text = "X"
	UIThemeHelper.style_button(close_sub, UIThemeHelper.COL_DANGER, 12)
	close_sub.pressed.connect(close_sub_panel)
	shdr.add_child(close_sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(scroll)

	_sub_list = VBoxContainer.new()
	_sub_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_sub_list)

	_sub_desc = UIThemeHelper.create_label("Hover or click an option for details.", 12, UIThemeHelper.COL_TEXT_MUTED)
	_sub_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	svb.add_child(_sub_desc)

	# --- BOTTOM-RIGHT: Battle Log ---
	var log_panel := PanelContainer.new()
	log_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	log_panel.position = Vector2(-340, -214)
	log_panel.custom_minimum_size = Vector2(326, 200)
	log_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.09, 0.11, 0.90), UIThemeHelper.COL_BORDER, 10, 2))
	root.add_child(log_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 4)
	log_panel.add_child(lvb)
	lvb.add_child(UIThemeHelper.create_label("BATTLE LOG", 13, UIThemeHelper.COL_BORDER_GOLD))

	_battle_log = RichTextLabel.new()
	_battle_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_log.scroll_following = true
	_battle_log.bbcode_enabled = true
	_battle_log.add_theme_font_size_override("normal_font_size", 11)
	lvb.add_child(_battle_log)

	# --- CENTER PHASE BANNER ---
	_phase_banner_panel = PanelContainer.new()
	_phase_banner_panel.set_anchors_preset(Control.PRESET_CENTER)
	_phase_banner_panel.position = Vector2(-230, -40)
	_phase_banner_panel.custom_minimum_size = Vector2(460, 76)
	_phase_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_banner_panel.modulate.a = 0.0
	_phase_banner_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.04, 0.10, 0.12, 0.94), UIThemeHelper.COL_BORDER_GOLD, 14, 3))
	root.add_child(_phase_banner_panel)

	_phase_banner_label = UIThemeHelper.create_label("PLAYER PHASE", 28, UIThemeHelper.COL_BORDER_GOLD)
	_phase_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_phase_banner_panel.add_child(_phase_banner_label)

	# --- BATTLE RESULT OVERLAY (Victory / Defeat) ---
	_build_result_overlay(root)

func _make_action_btn(label_text: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(72, 42)
	UIThemeHelper.style_button(b, col, 13)
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		cb.call()
	)
	return b

func _build_result_overlay(parent: Control) -> void:
	_result_overlay = ColorRect.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.color = Color(0.02, 0.05, 0.06, 0.78)
	_result_overlay.visible = false
	parent.add_child(_result_overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330, -250)
	panel.custom_minimum_size = Vector2(660, 500)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER_GOLD, 16, 3))
	_result_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_result_title = UIThemeHelper.create_label("VICTORY!", 34, UIThemeHelper.COL_BORDER_GOLD)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_title)
	vb.add_child(HSeparator.new())

	_result_body = RichTextLabel.new()
	_result_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_body.bbcode_enabled = true
	_result_body.add_theme_font_size_override("normal_font_size", 15)
	vb.add_child(_result_body)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	_result_continue_btn = Button.new()
	_result_continue_btn.text = "Continue to Forgotten Woods"
	_result_continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_continue_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(_result_continue_btn, UIThemeHelper.COL_ACCENT, 16)
	_result_continue_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		result_continue_pressed.emit()
	)
	btn_row.add_child(_result_continue_btn)

	_result_retry_btn = Button.new()
	_result_retry_btn.text = "Retry Battle"
	_result_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_retry_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(_result_retry_btn, Color(0.86, 0.56, 0.22), 16)
	_result_retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		result_retry_pressed.emit()
	)
	btn_row.add_child(_result_retry_btn)

	_result_menu_btn = Button.new()
	_result_menu_btn.text = "Main Menu"
	_result_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_menu_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(_result_menu_btn, Color(0.45, 0.48, 0.54), 16)
	_result_menu_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		result_menu_pressed.emit()
	)
	btn_row.add_child(_result_menu_btn)

func set_arena_title(title_text: String) -> void:
	if _arena_label:
		_arena_label.text = title_text

func set_hint(text: String) -> void:
	if _hint_label:
		_hint_label.text = text

func append_log(msg: String) -> void:
	if _battle_log == null:
		return
	var col := "#dfe8e2"
	if msg.contains("CRITICAL") or msg.contains("VICTORY"):
		col = "#ffd966"
	elif msg.contains("defeated") or msg.contains("damage") or msg.contains("STUNNED"):
		col = "#ff8585"
	elif msg.contains("restored") or msg.contains("gained") or msg.contains("Cleansed"):
		col = "#6ef2a8"
	elif msg.contains("PHASE"):
		col = "#7ce8ff"
	_battle_log.append_text("[color=%s]%s[/color]\n" % [col, msg])

func show_phase_banner(phase: TurnManager.Phase, turn_num: int) -> void:
	var is_player := (phase == TurnManager.Phase.PLAYER_PHASE)
	var text := ("PLAYER PHASE — TURN %d" % turn_num) if is_player else ("ENEMY PHASE — TURN %d" % turn_num)
	_phase_label.text = text
	_phase_label.add_theme_color_override("font_color", UIThemeHelper.COL_BORDER_GOLD if is_player else Color(1.0, 0.45, 0.48))

	_phase_banner_label.text = text
	_phase_banner_label.add_theme_color_override("font_color", Color(0.55, 0.98, 0.78) if is_player else Color(1.0, 0.42, 0.46))
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_phase_banner_panel.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_phase_banner_panel, "modulate:a", 1.0, 0.22)
	_banner_tween.tween_interval(0.95)
	_banner_tween.tween_property(_phase_banner_panel, "modulate:a", 0.0, 0.35)

func update_turn_order(units: Array[BattleUnit], active_unit: BattleUnit) -> void:
	if _turn_order_box == null:
		return
	for c in _turn_order_box.get_children():
		c.queue_free()
	for u in units:
		if not u.is_alive:
			continue
		var chip := Button.new()
		var done_mark := " [Done]" if (u.is_player_unit and u.is_done) else ""
		chip.text = "%s%s" % [u.display_name, done_mark]
		var col := u.accent_color
		if u == active_unit:
			col = UIThemeHelper.COL_BORDER_GOLD
		elif u.is_player_unit and u.is_done:
			col = Color(0.32, 0.38, 0.40)
		UIThemeHelper.style_button(chip, col, 11)
		var u_ref := u
		chip.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			unit_chip_clicked.emit(u_ref)
		)
		_turn_order_box.add_child(chip)

func update_selected_hero(unit: BattleUnit) -> void:
	_selected_hero = unit
	if unit == null:
		_hero_name_lbl.text = "No Hero Selected"
		_hero_role_lbl.text = "Click a hero on the grid"
		return
	_hero_name_lbl.text = "%s  Lv.%d" % [unit.display_name, unit.level]
	_hero_role_lbl.text = "%s — %s" % [unit.title, unit.role]
	_hero_hp_lbl.text = "HP: %d / %d" % [unit.current_hp, unit.max_hp]
	_hero_hp_bar.max_value = unit.max_hp
	_hero_hp_bar.value = unit.current_hp
	_hero_mp_lbl.text = "MP: %d / %d" % [unit.current_mp, unit.max_mp]
	_hero_mp_bar.max_value = unit.max_mp
	_hero_mp_bar.value = unit.current_mp
	_hero_stats_lbl.text = "ATK %d | DEF %d | MOV %d | RNG %d" % [
		unit.get_effective_attack(), unit.get_effective_defense(), unit.get_effective_movement(), unit.attack_range
	]
	_hero_status_lbl.text = "Status: " + _format_statuses(unit)
	if _sub_panel.visible:
		if _sub_mode == "skill":
			_populate_skills()
		elif _sub_mode == "item":
			_populate_items()

func update_enemy_inspector(enemy: BattleUnit) -> void:
	_inspected_enemy = enemy
	if enemy == null or not enemy.is_alive:
		_enemy_name_lbl.text = "No Enemy Selected"
		_enemy_hp_lbl.text = "HP: --/--"
		_enemy_mp_lbl.text = "MP: --/--"
		_enemy_hp_bar.value = 0
		_enemy_stats_lbl.text = "Hover or click an enemy to inspect"
		_enemy_status_lbl.text = "Status: None"
		return
	var boss_tag := "[BOSS] " if enemy.is_boss else ""
	_enemy_name_lbl.text = "%s%s (Lv.%d)" % [boss_tag, enemy.display_name, enemy.level]
	_enemy_hp_lbl.text = "HP: %d / %d" % [enemy.current_hp, enemy.max_hp]
	_enemy_mp_lbl.text = "MP: %d / %d" % [enemy.current_mp, enemy.max_mp]
	_enemy_hp_bar.max_value = enemy.max_hp
	_enemy_hp_bar.value = enemy.current_hp
	_enemy_stats_lbl.text = "ATK %d | DEF %d | MOV %d | RNG %d" % [
		enemy.get_effective_attack(), enemy.get_effective_defense(), enemy.get_effective_movement(), enemy.attack_range
	]
	_enemy_status_lbl.text = "Status: " + _format_statuses(enemy)

func update_action_buttons(player_phase: bool, unit: BattleUnit, can_undo_flag: bool, busy: bool) -> void:
	var active := player_phase and not busy and unit != null and unit.is_player_unit and unit.is_alive
	_btn_move.disabled = not (active and not unit.is_done and not unit.has_moved)
	_btn_attack.disabled = not (active and not unit.is_done and not unit.has_acted)
	_btn_skill.disabled = not (active and not unit.is_done and not unit.has_acted)
	_btn_item.disabled = not (active and not unit.is_done and not unit.has_acted)
	_btn_wait.disabled = not (active and not unit.is_done)
	_btn_undo.disabled = not (player_phase and not busy and can_undo_flag)
	_btn_end_turn.disabled = not (player_phase and not busy)

func close_sub_panel() -> void:
	if _sub_panel:
		_sub_panel.visible = false
		_sub_mode = ""

func _toggle_skill_panel() -> void:
	if _sub_panel.visible and _sub_mode == "skill":
		close_sub_panel()
		return
	_sub_mode = "skill"
	_sub_title.text = "SKILLS — %s (MP %d/%d)" % [
		_selected_hero.display_name if _selected_hero else "",
		_selected_hero.current_mp if _selected_hero else 0,
		_selected_hero.max_mp if _selected_hero else 0
	]
	_populate_skills()
	_sub_panel.visible = true

func _toggle_item_panel() -> void:
	if _sub_panel.visible and _sub_mode == "item":
		close_sub_panel()
		return
	_sub_mode = "item"
	_sub_title.text = "BATTLE ITEMS (Consumables)"
	_populate_items()
	_sub_panel.visible = true

func _populate_skills() -> void:
	for c in _sub_list.get_children():
		c.queue_free()
	if _selected_hero == null:
		return
	for sk in _selected_hero.skills:
		var cd := _selected_hero.get_skill_cooldown(sk.id)
		var usable := _selected_hero.can_use_skill(sk)
		var cd_txt := (" [CD:%d]" % cd) if cd > 0 else ""
		var aoe_txt := (" [AoE %d]" % sk.aoe_radius) if sk.aoe_radius > 0 else ""
		var btn := Button.new()
		btn.text = "%s  |  MP %d  |  Rng %d-%d%s%s" % [sk.display_name, sk.mp_cost, sk.range_min, sk.range_max, aoe_txt, cd_txt]
		btn.disabled = not usable
		UIThemeHelper.style_button(btn, Color(0.56, 0.36, 0.92) if usable else Color(0.32, 0.34, 0.38), 13)
		var sk_ref := sk
		btn.mouse_entered.connect(func():
			_sub_desc.text = "%s: %s" % [sk_ref.display_name, sk_ref.description]
		)
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			close_sub_panel()
			skill_selected.emit(sk_ref)
		)
		_sub_list.add_child(btn)
	if _selected_hero.skills.size() > 0:
		var first_sk := _selected_hero.skills[0]
		_sub_desc.text = "%s: %s" % [first_sk.display_name, first_sk.description]

func _populate_items() -> void:
	for c in _sub_list.get_children():
		c.queue_free()
	var consumables := GameManager.inventory.get_consumables()
	if consumables.is_empty():
		_sub_list.add_child(UIThemeHelper.create_label("No consumable items available in bag.", 13, UIThemeHelper.COL_TEXT_MUTED))
		_sub_desc.text = "Open chests or defeat enemies to earn potions!"
		return
	for entry in consumables:
		var item: ItemData = entry["item"]
		var qty: int = int(entry["count"])
		var btn := Button.new()
		btn.text = "%s  (x%d)  —  %s" % [item.display_name, qty, item.description]
		UIThemeHelper.style_button(btn, UIThemeHelper.COL_ACCENT, 13)
		var item_ref := item
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			close_sub_panel()
			item_selected.emit(item_ref)
		)
		_sub_list.add_child(btn)
	_sub_desc.text = "Select an item, then click an ally (or self) within 2 tiles."

func show_battle_result(is_victory: bool, summary: Dictionary) -> void:
	close_sub_panel()
	_result_overlay.visible = true
	_result_body.clear()

	if is_victory:
		_result_title.text = "VICTORY!"
		_result_title.add_theme_color_override("font_color", UIThemeHelper.COL_BORDER_GOLD)
		_result_continue_btn.visible = true
		_result_retry_btn.visible = false
		_result_menu_btn.visible = false

		_result_body.append_text("[color=#ffd966][b]Rewards Earned:[/b][/color]\n")
		_result_body.append_text("  • EXP Gained: [color=#6ef2a8]+%d EXP[/color] (to each hero)\n" % int(summary.get("total_exp", 0)))
		_result_body.append_text("  • Gold Earned: [color=#ffd966]+%d Gold[/color]\n" % int(summary.get("total_gold", 0)))

		var item_ids: Array = summary.get("items", [])
		if item_ids.size() > 0:
			var names: Array[String] = []
			for iid in item_ids:
				var it := DataRegistry.get_item(str(iid))
				names.append(it.display_name if it else str(iid))
			_result_body.append_text("  • Items Looted: [color=#7ce8ff]%s[/color]\n" % ", ".join(names))

		var quests_done: Array = summary.get("completed_quests", [])
		if quests_done.size() > 0:
			_result_body.append_text("\n[color=#6ef2a8][b]Quest Completed:[/b][/color] %s\n" % ", ".join(quests_done))

		_result_body.append_text("\n[color=#ffd966][b]Party Progression:[/b][/color]\n")
		var reports: Array = summary.get("level_reports", [])
		for rep in reports:
			var nm: String = str(rep["name"])
			if bool(rep["leveled_up"]):
				_result_body.append_text("  ★ [color=#ffd966]%s LEVELED UP! Lv.%d -> Lv.%d[/color] (+%d HP, +%d MP, +%d ATK, +%d DEF)\n" % [
					nm, int(rep["old_level"]), int(rep["new_level"]),
					int(rep["hp_gain"]), int(rep["mp_gain"]), int(rep["atk_gain"]), int(rep["def_gain"])
				])
				var new_skills: Array = rep.get("unlocked_skills", [])
				if new_skills.size() > 0:
					_result_body.append_text("     [color=#c58cff]New Skill Unlocked: %s![/color]\n" % ", ".join(new_skills))
			else:
				_result_body.append_text("  • %s (Lv.%d): +%d EXP\n" % [nm, int(rep["new_level"]), int(rep["exp_gained"])])
	else:
		_result_title.text = "DEFEAT..."
		_result_title.add_theme_color_override("font_color", Color(1.0, 0.36, 0.40))
		_result_continue_btn.visible = false
		_result_retry_btn.visible = true
		_result_menu_btn.visible = true
		_result_body.append_text("[color=#ff8585]Your party fell in the Forgotten Woods.[/color]\n\n")
		_result_body.append_text("Tip: Position Rowan in front with Guardian Shield, heal with Elowen, and use Mira's Quick Step + Power Slash to eliminate dangerous foes quickly!")

func _format_statuses(unit: BattleUnit) -> String:
	if unit.status_effects.is_empty():
		return "Ready" if not unit.is_done else "Turn Ended"
	var parts: Array[String] = []
	for st in unit.status_effects:
		parts.append("%s (%dt)" % [st.display_name, st.remaining_turns])
	return ", ".join(parts)
