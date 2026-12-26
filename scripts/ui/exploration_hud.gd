class_name ExplorationHUD
extends CanvasLayer

signal modal_toggled(is_open: bool)
signal quick_save_requested
signal respawn_enemies_requested

var _area_label: Label
var _quest_label: Label
var _gold_label: Label
var _banner_panel: PanelContainer
var _banner_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_label: Label
var _party_box: HBoxContainer

var _modal_root: Control
var _modal_tab_idx: int = 0
var _selected_hero_idx: int = 0
var _hero_detail_box: VBoxContainer
var _items_list_box: VBoxContainer
var _quests_list_box: VBoxContainer
var _modal_feedback: Label

var _banner_tween: Tween = null
var _toast_tween: Tween = null

func _ready() -> void:
	_build_hud()
	GameManager.party_updated.connect(refresh_all)
	GameManager.inventory.inventory_changed.connect(refresh_all)
	GameManager.quests.quests_updated.connect(refresh_all)
	GameManager.toast_requested.connect(show_toast)
	refresh_all()

func is_modal_open() -> bool:
	return _modal_root != null and _modal_root.visible

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left: Area + Active Quest + Gold
	var top_left := PanelContainer.new()
	top_left.position = Vector2(18, 16)
	top_left.custom_minimum_size = Vector2(360, 0)
	top_left.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 10, 2))
	root.add_child(top_left)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	top_left.add_child(tl_vb)

	var top_row := HBoxContainer.new()
	tl_vb.add_child(top_row)
	_area_label = UIThemeHelper.create_label("Forest Entrance", 18, UIThemeHelper.COL_BORDER_GOLD)
	_area_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_area_label)

	_gold_label = UIThemeHelper.create_label("40 G", 15, Color(1.0, 0.88, 0.36))
	top_row.add_child(_gold_label)

	_quest_label = UIThemeHelper.create_label("Quest: Clear the Forest Entrance", 13, UIThemeHelper.COL_TEXT_MUTED)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl_vb.add_child(_quest_label)

	# Top-center: Area Transition Banner
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.position = Vector2(-180, 24)
	_banner_panel.custom_minimum_size = Vector2(360, 52)
	_banner_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.12, 0.14, 0.90), UIThemeHelper.COL_BORDER_GOLD, 12, 2))
	_banner_panel.modulate.a = 0.0
	root.add_child(_banner_panel)

	_banner_label = UIThemeHelper.create_label("Forgotten Woods", 20, UIThemeHelper.COL_BORDER_GOLD)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_panel.add_child(_banner_label)

	# Top-right: Quick buttons
	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.position = Vector2(-470, 16)
	top_right.custom_minimum_size = Vector2(452, 42)
	top_right.add_theme_constant_override("separation", 8)
	root.add_child(top_right)

	var btn_party := Button.new()
	btn_party.text = "Party & Gear [I]"
	UIThemeHelper.style_button(btn_party, UIThemeHelper.COL_ACCENT, 13)
	btn_party.pressed.connect(func(): open_modal(0))
	top_right.add_child(btn_party)

	var btn_quests := Button.new()
	btn_quests.text = "Quests"
	UIThemeHelper.style_button(btn_quests, Color(0.76, 0.58, 0.24), 13)
	btn_quests.pressed.connect(func(): open_modal(1))
	top_right.add_child(btn_quests)

	var btn_save := Button.new()
	btn_save.text = "Save [F5]"
	UIThemeHelper.style_button(btn_save, Color(0.28, 0.58, 0.84), 13)
	btn_save.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		quick_save_requested.emit()
	)
	top_right.add_child(btn_save)

	var btn_menu := Button.new()
	btn_menu.text = "Menu"
	UIThemeHelper.style_button(btn_menu, Color(0.45, 0.45, 0.52), 13)
	btn_menu.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		GameManager.go_to_main_menu()
	)
	top_right.add_child(btn_menu)

	# Bottom-left: Party Status Cards
	_party_box = HBoxContainer.new()
	_party_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_party_box.position = Vector2(18, -118)
	_party_box.add_theme_constant_override("separation", 10)
	root.add_child(_party_box)

	# Bottom-center: Interaction prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.position = Vector2(-200, -156)
	_prompt_panel.custom_minimum_size = Vector2(400, 44)
	_prompt_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.08, 0.16, 0.14, 0.94), UIThemeHelper.COL_BORDER_GOLD, 10, 2))
	_prompt_panel.visible = false
	root.add_child(_prompt_panel)

	_prompt_label = UIThemeHelper.create_label("[E] Interact", 15, Color(0.98, 0.95, 0.72))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	# Bottom-right: Controls hint
	var controls_panel := PanelContainer.new()
	controls_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	controls_panel.position = Vector2(-340, -96)
	controls_panel.custom_minimum_size = Vector2(322, 80)
	controls_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.09, 0.10, 0.82), UIThemeHelper.COL_BORDER, 8, 1))
	root.add_child(controls_panel)

	var hint_lbl := UIThemeHelper.create_label("WASD / Arrows: Explore Woods\nE: Interact / Battle   |   Scroll / Q-R: Camera\nRight-Drag: Pan   |   I: Party & Gear   |   F5: Save", 11, UIThemeHelper.COL_TEXT_MUTED)
	controls_panel.add_child(hint_lbl)

	# Toast Notification
	_toast_label = UIThemeHelper.create_label("", 15, Color(0.56, 0.98, 0.76))
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-240, 86)
	_toast_label.custom_minimum_size = Vector2(480, 32)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	_build_modal(root)

func _build_modal(parent: Control) -> void:
	_modal_root = ColorRect.new()
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.color = Color(0.02, 0.05, 0.06, 0.65)
	_modal_root.visible = false
	parent.add_child(_modal_root)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-460, -280)
	panel.custom_minimum_size = Vector2(920, 560)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER_GOLD, 14, 2))
	_modal_root.add_child(panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 12)
	panel.add_child(main_vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	main_vb.add_child(header)

	var title := UIThemeHelper.create_label("EXPEDITION CAMP & GEAR", 20, UIThemeHelper.COL_BORDER_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var tab_party := Button.new()
	tab_party.text = "Party, Items & Equipment"
	UIThemeHelper.style_button(tab_party, UIThemeHelper.COL_ACCENT, 13)
	tab_party.pressed.connect(func(): open_modal(0))
	header.add_child(tab_party)

	var tab_quests := Button.new()
	tab_quests.text = "Quests & Regions"
	UIThemeHelper.style_button(tab_quests, Color(0.76, 0.58, 0.24), 13)
	tab_quests.pressed.connect(func(): open_modal(1))
	header.add_child(tab_quests)

	var btn_respawn := Button.new()
	btn_respawn.text = "Respawn Foes"
	UIThemeHelper.style_button(btn_respawn, Color(0.68, 0.34, 0.58), 13)
	btn_respawn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		respawn_enemies_requested.emit()
		close_modal()
	)
	header.add_child(btn_respawn)

	var btn_close := Button.new()
	btn_close.text = "Close [Esc]"
	UIThemeHelper.style_button(btn_close, UIThemeHelper.COL_DANGER, 13)
	btn_close.pressed.connect(close_modal)
	header.add_child(btn_close)

	main_vb.add_child(HSeparator.new())

	# Content area
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	main_vb.add_child(split)

	_hero_detail_box = VBoxContainer.new()
	_hero_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_detail_box.add_theme_constant_override("separation", 8)
	split.add_child(_hero_detail_box)

	var scroll_items := ScrollContainer.new()
	scroll_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll_items)

	_items_list_box = VBoxContainer.new()
	_items_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_list_box.add_theme_constant_override("separation", 8)
	scroll_items.add_child(_items_list_box)

	_quests_list_box = VBoxContainer.new()
	_quests_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_quests_list_box.add_theme_constant_override("separation", 10)
	_quests_list_box.visible = false
	main_vb.add_child(_quests_list_box)

	_modal_feedback = UIThemeHelper.create_label("", 13, Color(0.56, 0.96, 0.78))
	main_vb.add_child(_modal_feedback)

func open_modal(tab_idx: int = 0) -> void:
	AudioManager.play_sfx("ui_click")
	_modal_tab_idx = tab_idx
	_modal_root.visible = true
	_modal_feedback.text = ""
	modal_toggled.emit(true)
	_refresh_modal_contents()

func close_modal() -> void:
	AudioManager.play_sfx("ui_click")
	_modal_root.visible = false
	modal_toggled.emit(false)

func set_area_name(area_name: String, announce: bool = true) -> void:
	if _area_label:
		_area_label.text = area_name
	if announce and _banner_panel and _banner_label:
		_banner_label.text = "— %s —" % area_name
		if _banner_tween and _banner_tween.is_valid():
			_banner_tween.kill()
		_banner_panel.modulate.a = 0.0
		_banner_tween = create_tween()
		_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.35)
		_banner_tween.tween_interval(1.8)
		_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 0.55)

func set_interaction_prompt(text: String) -> void:
	if _prompt_panel == null:
		return
	if text == "":
		_prompt_panel.visible = false
	else:
		_prompt_label.text = text
		_prompt_panel.visible = true

func show_toast(msg: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.6)

func refresh_all() -> void:
	if _gold_label:
		_gold_label.text = "%d G" % GameManager.inventory.gold
	if _quest_label:
		var aq := GameManager.quests.get_active_quest()
		if aq.is_empty():
			_quest_label.text = "All Forgotten Woods Quests Completed!"
		else:
			_quest_label.text = "Quest: %s — %s" % [str(aq["title"]), str(aq["description"])]
	_refresh_party_cards()
	if is_modal_open():
		_refresh_modal_contents()

func _refresh_party_cards() -> void:
	if _party_box == null:
		return
	for c in _party_box.get_children():
		c.queue_free()
	for member in GameManager.party:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(215, 98)
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_PANEL, member.accent_color, 10, 2))
		_party_box.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var name_lbl := UIThemeHelper.create_label("%s  Lv.%d" % [member.display_name, member.level], 14, Color.WHITE)
		vb.add_child(name_lbl)

		var hp_lbl := UIThemeHelper.create_label("HP %d/%d   MP %d/%d" % [member.current_hp, member.get_max_hp(), member.current_mp, member.get_max_mp()], 11, UIThemeHelper.COL_TEXT_MUTED)
		vb.add_child(hp_lbl)

		var hp_bar := ProgressBar.new()
		hp_bar.max_value = member.get_max_hp()
		hp_bar.value = member.current_hp
		UIThemeHelper.style_progress_bar(hp_bar, Color(0.24, 0.80, 0.44), 10)
		vb.add_child(hp_bar)

		var mp_bar := ProgressBar.new()
		mp_bar.max_value = member.get_max_mp()
		mp_bar.value = member.current_mp
		UIThemeHelper.style_progress_bar(mp_bar, Color(0.28, 0.56, 0.96), 8)
		vb.add_child(mp_bar)

func _refresh_modal_contents() -> void:
	var split: HBoxContainer = _hero_detail_box.get_parent()
	split.visible = (_modal_tab_idx == 0)
	_quests_list_box.visible = (_modal_tab_idx == 1)

	if _modal_tab_idx == 0:
		_rebuild_party_gear_tab()
	else:
		_rebuild_quests_tab()

func _rebuild_party_gear_tab() -> void:
	for c in _hero_detail_box.get_children():
		c.queue_free()
	for c in _items_list_box.get_children():
		c.queue_free()

	var hero_tabs := HBoxContainer.new()
	hero_tabs.add_theme_constant_override("separation", 8)
	_hero_detail_box.add_child(hero_tabs)

	for i in range(GameManager.party.size()):
		var m := GameManager.party[i]
		var b := Button.new()
		b.text = "%s (Lv.%d)" % [m.display_name, m.level]
		UIThemeHelper.style_button(b, m.accent_color if i == _selected_hero_idx else Color(0.32, 0.38, 0.40), 13)
		var idx_copy := i
		b.pressed.connect(func():
			_selected_hero_idx = idx_copy
			_refresh_modal_contents()
		)
		hero_tabs.add_child(b)

	if GameManager.party.is_empty():
		return
	var member := GameManager.party[clampi(_selected_hero_idx, 0, GameManager.party.size() - 1)]

	_hero_detail_box.add_child(UIThemeHelper.create_label("%s — %s (%s)" % [member.display_name, member.title, member.role], 16, UIThemeHelper.COL_BORDER_GOLD))
	_hero_detail_box.add_child(UIThemeHelper.create_label(
		"HP: %d/%d   MP: %d/%d   EXP: %d/%d\nATK: %d   DEF: %d   MOV: %d   RNG: %d   CRIT: %d%%" % [
			member.current_hp, member.get_max_hp(),
			member.current_mp, member.get_max_mp(),
			member.exp, member.exp_to_next_level(),
			member.get_attack(), member.get_defense(),
			member.get_movement(), member.attack_range,
			int(member.get_crit_chance() * 100.0)
		],
		13, UIThemeHelper.COL_TEXT
	))

	# Equipped slots
	_hero_detail_box.add_child(UIThemeHelper.create_label("Equipped Gear:", 14, Color(0.54, 0.94, 0.78)))
	var slots := [
		{"key": "weapon", "label": "Weapon", "id": member.equipped_weapon},
		{"key": "armor", "label": "Armor", "id": member.equipped_armor},
		{"key": "accessory", "label": "Accessory", "id": member.equipped_accessory}
	]
	for s in slots:
		var row := HBoxContainer.new()
		_hero_detail_box.add_child(row)
		var sid: String = str(s["id"])
		var item_data := DataRegistry.get_item(sid) if sid != "" else null
		var txt := "%s: %s" % [str(s["label"]), item_data.display_name if item_data else "(None)"]
		var l := UIThemeHelper.create_label(txt, 13, UIThemeHelper.COL_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if sid != "":
			var un_btn := Button.new()
			un_btn.text = "Unequip"
			UIThemeHelper.style_button(un_btn, Color(0.62, 0.36, 0.36), 11)
			var slot_key: String = str(s["key"])
			un_btn.pressed.connect(func():
				_modal_feedback.text = GameManager.inventory.unequip_slot(member, slot_key)
				GameManager.party_updated.emit()
				_refresh_modal_contents()
			)
			row.add_child(un_btn)

	# Skills list
	_hero_detail_box.add_child(UIThemeHelper.create_label("Skills:", 14, Color(0.54, 0.94, 0.78)))
	for skill_id in member.unlocked_skill_ids:
		var sk := DataRegistry.get_skill(skill_id)
		if sk:
			var sl := UIThemeHelper.create_label("• %s (MP %d, Rng %d-%d): %s" % [sk.display_name, sk.mp_cost, sk.range_min, sk.range_max, sk.description], 12, UIThemeHelper.COL_TEXT_MUTED)
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_hero_detail_box.add_child(sl)

	# Right side: Inventory items (Consumables + Equipment)
	_items_list_box.add_child(UIThemeHelper.create_label("Inventory (%d Gold)" % GameManager.inventory.gold, 15, UIThemeHelper.COL_BORDER_GOLD))

	var consumables := GameManager.inventory.get_consumables()
	_items_list_box.add_child(UIThemeHelper.create_label("Consumables:", 13, Color(0.54, 0.94, 0.78)))
	if consumables.is_empty():
		_items_list_box.add_child(UIThemeHelper.create_label("  (No consumables)", 12, UIThemeHelper.COL_TEXT_MUTED))
	for entry in consumables:
		var item: ItemData = entry["item"]
		var qty: int = int(entry["count"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_CARD, UIThemeHelper.COL_BORDER, 8, 1))
		_items_list_box.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var info := UIThemeHelper.create_label("%s x%d\n%s" % [item.display_name, qty, item.description], 12)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var use_btn := Button.new()
		use_btn.text = "Use on %s" % member.display_name
		UIThemeHelper.style_button(use_btn, UIThemeHelper.COL_ACCENT, 12)
		var iid := item.id
		use_btn.pressed.connect(func():
			AudioManager.play_sfx("heal")
			_modal_feedback.text = GameManager.inventory.use_consumable_out_of_battle(member, iid)
			GameManager.party_updated.emit()
			_refresh_modal_contents()
		)
		row.add_child(use_btn)

	var equips := GameManager.inventory.get_equipment()
	_items_list_box.add_child(UIThemeHelper.create_label("Equipment:", 13, Color(0.95, 0.80, 0.42)))
	if equips.is_empty():
		_items_list_box.add_child(UIThemeHelper.create_label("  (Find gear from battles & chests!)", 12, UIThemeHelper.COL_TEXT_MUTED))
	for entry in equips:
		var item: ItemData = entry["item"]
		var qty: int = int(entry["count"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_CARD, UIThemeHelper.COL_BORDER_GOLD, 8, 1))
		_items_list_box.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var info := UIThemeHelper.create_label("%s x%d\n%s" % [item.display_name, qty, item.description], 12)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var eq_btn := Button.new()
		eq_btn.text = "Equip"
		UIThemeHelper.style_button(eq_btn, Color(0.84, 0.64, 0.24), 12)
		var iid := item.id
		eq_btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			_modal_feedback.text = GameManager.inventory.equip_item(member, iid)
			GameManager.party_updated.emit()
			_refresh_modal_contents()
		)
		row.add_child(eq_btn)

func _rebuild_quests_tab() -> void:
	for c in _quests_list_box.get_children():
		c.queue_free()

	_quests_list_box.add_child(UIThemeHelper.create_label("FORGOTTEN WOODS EXPEDITION LOG (%d / %d Completed)" % [GameManager.quests.get_completed_count(), GameManager.quests.quests.size()], 16, UIThemeHelper.COL_BORDER_GOLD))

	for q in GameManager.quests.quests:
		var done: bool = bool(q["completed"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_CARD, Color(0.28, 0.85, 0.52) if done else UIThemeHelper.COL_BORDER, 8, 2))
		_quests_list_box.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var status_tag := "[COMPLETED] " if done else "[ACTIVE] "
		vb.add_child(UIThemeHelper.create_label(status_tag + str(q["title"]), 15, Color(0.45, 0.96, 0.68) if done else Color.WHITE))
		var d := UIThemeHelper.create_label("%s  |  Reward: %d EXP, %d G" % [str(q["description"]), int(q["reward_exp"]), int(q["reward_gold"])], 13, UIThemeHelper.COL_TEXT_MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(d)

	_quests_list_box.add_child(UIThemeHelper.create_label("Regions to Explore: Forest Entrance (SW) • Mushroom Garden (NW) • Wooden Bridge (Center) • River Side (SE) • Ancient Ruins (East) • Dark Forest Boss (NE)", 12, Color(0.62, 0.90, 0.86)))
