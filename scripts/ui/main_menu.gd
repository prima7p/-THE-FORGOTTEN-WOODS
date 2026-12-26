extends Node3D

var _orbit_pivot: Node3D
var _settings_panel: PanelContainer
var _continue_btn: Button
var _master_slider: HSlider
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_check: CheckButton
var _vsync_check: CheckButton
var _status_label: Label

func _ready() -> void:
	_build_3d_diorama()
	_build_menu_ui()
	AudioManager.play_bgm("bgm_menu")
	AudioManager.play_ambient(false)

func _process(delta: float) -> void:
	if _orbit_pivot:
		_orbit_pivot.rotate_y(delta * 0.14)

func _build_3d_diorama() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.12, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.52, 0.48)
	e.ambient_light_energy = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color(0.10, 0.22, 0.22)
	e.fog_density = 0.025
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.88, 0.96, 0.88)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48, 35, 0)
	add_child(sun)

	# Island ground
	var ground := MeshInstance3D.new()
	var gmesh := CylinderMesh.new()
	gmesh.top_radius = 9.5
	gmesh.bottom_radius = 7.2
	gmesh.height = 1.4
	gmesh.radial_segments = 16
	ground.mesh = gmesh
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.18, 0.39, 0.24)
	gmat.roughness = 0.88
	ground.material_override = gmat
	ground.position = Vector3(0, -0.7, 0)
	add_child(ground)

	# Trees, glowing mushrooms, lantern, ruin pillars
	var tree_positions := [
		Vector3(-5.2, 0, -4.4), Vector3(-2.6, 0, -5.8), Vector3(2.8, 0, -5.4),
		Vector3(5.6, 0, -3.2), Vector3(-6.0, 0, 1.8), Vector3(5.8, 0, 2.5)
	]
	for i in range(tree_positions.size()):
		var t := EnvironmentPropBuilder.create_low_poly_tree(i % 2 == 1, 0.95 + (i % 3) * 0.18)
		t.position = tree_positions[i]
		add_child(t)

	var mush_positions := [
		Vector3(-3.0, 0, 2.2), Vector3(3.4, 0, 1.8), Vector3(-1.4, 0, -2.8), Vector3(2.6, 0, -2.5)
	]
	for i in range(mush_positions.size()):
		var col := Color(0.24, 0.94, 0.84) if i % 2 == 0 else Color(0.86, 0.36, 0.88)
		var m := EnvironmentPropBuilder.create_glowing_mushroom(col, 0.72, i < 2)
		m.position = mush_positions[i]
		add_child(m)

	var pillar := EnvironmentPropBuilder.create_ruin_pillar(true, 1.0)
	pillar.position = Vector3(-4.2, 0, -1.6)
	add_child(pillar)

	var lantern := EnvironmentPropBuilder.create_lantern_post()
	lantern.position = Vector3(3.6, 0, -0.5)
	add_child(lantern)

	# Party heroes posing in center clearing
	var hero_specs := [
		{"arch": "mira", "pos": Vector3(0.0, 0.0, 0.4), "rot": 15.0},
		{"arch": "elowen", "pos": Vector3(-1.5, 0.0, -0.4), "rot": 28.0},
		{"arch": "rowan", "pos": Vector3(1.5, 0.0, -0.3), "rot": -20.0}
	]
	for hs in hero_specs:
		var holder := Node3D.new()
		holder.position = hs["pos"]
		holder.rotation_degrees.y = hs["rot"]
		var rig := ChibiModelBuilder.build_character_rig(hs["arch"])
		holder.add_child(rig)
		var anim := ChibiAnimator.new()
		holder.add_child(anim)
		anim.bind_rig(rig)
		add_child(holder)

	# Orbit camera pivot
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0, 1.0, 0)
	add_child(_orbit_pivot)

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(4.5, 5.2, 10.2)
	cam.rotation_degrees = Vector3(-24, 22, 0)
	cam.current = true
	_orbit_pivot.add_child(cam)

func _build_menu_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(root)

	# Subtle gradient left panel overlay
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(52, 64)
	left_panel.custom_minimum_size = Vector2(440, 580)
	left_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.10, 0.11, 0.88), UIThemeHelper.COL_BORDER, 16, 2))
	root.add_child(left_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	left_panel.add_child(vbox)

	var badge := UIThemeHelper.create_label("3D TACTICAL FANTASY RPG", 12, Color(0.54, 0.94, 0.78))
	vbox.add_child(badge)

	var title := UIThemeHelper.create_label("FORESTBOUND", 42, Color(0.97, 0.99, 0.94))
	vbox.add_child(title)

	var subtitle := UIThemeHelper.create_label("THE FORGOTTEN WOODS", 20, UIThemeHelper.COL_BORDER_GOLD)
	vbox.add_child(subtitle)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var desc := UIThemeHelper.create_label("Lead Mira, Elowen, and Rowan through the enchanted woods. Explore six mysterious zones and master turn-based 15x15 tactical grid combat.", 13, UIThemeHelper.COL_TEXT_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(spacer)

	var btn_new := Button.new()
	btn_new.name = "NewGameButton"
	btn_new.text = "New Game"
	btn_new.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(btn_new, UIThemeHelper.COL_ACCENT, 17)
	btn_new.pressed.connect(_on_new_game_pressed)
	vbox.add_child(btn_new)

	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = "Continue"
	_continue_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(_continue_btn, Color(0.28, 0.64, 0.86), 17)
	_continue_btn.disabled = not SaveManager.has_save_file()
	_continue_btn.pressed.connect(_on_continue_pressed)
	vbox.add_child(_continue_btn)

	var btn_settings := Button.new()
	btn_settings.name = "SettingsButton"
	btn_settings.text = "Settings"
	btn_settings.custom_minimum_size = Vector2(0, 46)
	UIThemeHelper.style_button(btn_settings, Color(0.55, 0.56, 0.68), 16)
	btn_settings.pressed.connect(_on_settings_pressed)
	vbox.add_child(btn_settings)

	var btn_exit := Button.new()
	btn_exit.name = "ExitButton"
	btn_exit.text = "Exit"
	btn_exit.custom_minimum_size = Vector2(0, 46)
	UIThemeHelper.style_button(btn_exit, UIThemeHelper.COL_DANGER, 16)
	btn_exit.pressed.connect(_on_exit_pressed)
	vbox.add_child(btn_exit)

	_status_label = UIThemeHelper.create_label("", 12, Color(0.95, 0.82, 0.40))
	vbox.add_child(_status_label)

	var footer := UIThemeHelper.create_label("Godot 4.4  |  WASD Explore  |  Mouse & Hotkeys Tactical Grid", 11, UIThemeHelper.COL_TEXT_MUTED)
	vbox.add_child(footer)

	# Settings Modal
	_build_settings_modal(root)

	# Smooth fade-in animation
	left_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(left_panel, "modulate:a", 1.0, 0.45)

func _build_settings_modal(parent: Control) -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.visible = false
	_settings_panel.position = Vector2(540, 130)
	_settings_panel.custom_minimum_size = Vector2(460, 420)
	_settings_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER_GOLD, 14, 2))
	parent.add_child(_settings_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_settings_panel.add_child(vb)

	vb.add_child(UIThemeHelper.create_label("SETTINGS", 22, UIThemeHelper.COL_BORDER_GOLD))
	vb.add_child(HSeparator.new())

	vb.add_child(UIThemeHelper.create_label("Master Volume", 14))
	_master_slider = HSlider.new()
	_master_slider.min_value = 0.0
	_master_slider.max_value = 1.0
	_master_slider.step = 0.05
	_master_slider.value = float(GameManager.settings.get("master_volume", 0.85))
	vb.add_child(_master_slider)

	vb.add_child(UIThemeHelper.create_label("Music & Ambient Volume", 14))
	_bgm_slider = HSlider.new()
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	_bgm_slider.value = float(GameManager.settings.get("bgm_volume", 0.70))
	vb.add_child(_bgm_slider)

	vb.add_child(UIThemeHelper.create_label("Sound Effects Volume", 14))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = float(GameManager.settings.get("sfx_volume", 0.85))
	vb.add_child(_sfx_slider)

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.text = "Fullscreen Mode"
	_fullscreen_check.button_pressed = bool(GameManager.settings.get("fullscreen", false))
	vb.add_child(_fullscreen_check)

	_vsync_check = CheckButton.new()
	_vsync_check.text = "VSync (60 FPS Lock)"
	_vsync_check.button_pressed = bool(GameManager.settings.get("vsync", true))
	vb.add_child(_vsync_check)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)

	var apply_btn := Button.new()
	apply_btn.text = "Apply & Save"
	apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(apply_btn, UIThemeHelper.COL_ACCENT, 15)
	apply_btn.pressed.connect(_on_apply_settings)
	hb.add_child(apply_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(close_btn, Color(0.48, 0.50, 0.56), 15)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_settings_panel.visible = false
	)
	hb.add_child(close_btn)

func _on_new_game_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameManager.start_new_game()

func _on_continue_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if not GameManager.load_game_and_play():
		_status_label.text = "Save file could not be loaded."
		_continue_btn.disabled = true

func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_settings_panel.visible = not _settings_panel.visible

func _on_apply_settings() -> void:
	AudioManager.play_sfx("ui_click")
	GameManager.apply_settings({
		"master_volume": _master_slider.value,
		"bgm_volume": _bgm_slider.value,
		"sfx_volume": _sfx_slider.value,
		"fullscreen": _fullscreen_check.button_pressed,
		"vsync": _vsync_check.button_pressed
	})
	_status_label.text = "Settings saved!"
	_settings_panel.visible = false

func _on_exit_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	get_tree().quit()
