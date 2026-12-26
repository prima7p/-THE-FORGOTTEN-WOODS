class_name VFXManager
extends Node3D

func spawn_floating_text(world_pos: Vector3, text: String, color: Color = Color.WHITE, font_size: int = 44) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.modulate = color
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.05, 0.05, 0.08, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = world_pos + Vector3(randf_range(-0.35, 0.35), 2.1, randf_range(-0.25, 0.25))
	add_child(lbl)

	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.35, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.55)
	tw.finished.connect(lbl.queue_free)

func spawn_vfx(vfx_type: String, origin_pos: Vector3, target_pos: Vector3) -> void:
	match vfx_type:
		"fireball":
			_spawn_fireball(origin_pos, target_pos)
		"heal":
			_spawn_heal_effect(target_pos)
		"shield":
			_spawn_shield_effect(target_pos)
		"buff":
			_spawn_buff_effect(target_pos)
		"power_slash", "slash":
			_spawn_slash_effect(target_pos, vfx_type == "power_slash")
		"shield_bash":
			_spawn_impact_ring(target_pos, Color(1.0, 0.80, 0.26), 1.9)
		"spore_nova":
			_spawn_impact_ring(target_pos, Color(0.76, 0.26, 0.96), 4.6)
			_spawn_burst_orbs(target_pos, Color(0.45, 0.98, 0.65), 14, 2.8)
		"poison":
			_spawn_impact_ring(target_pos, Color(0.42, 0.92, 0.34), 2.2)
			_spawn_burst_orbs(target_pos, Color(0.68, 0.26, 0.92), 8, 1.4)
		_:
			_spawn_slash_effect(target_pos, false)

func spawn_hit_sparks(world_pos: Vector3, is_crit: bool = false) -> void:
	var col := Color(1.0, 0.86, 0.24) if is_crit else Color(1.0, 0.42, 0.34)
	_spawn_burst_orbs(world_pos + Vector3(0, 1.0, 0), col, 10 if is_crit else 6, 1.4 if is_crit else 0.95)
	if is_crit:
		_spawn_impact_ring(world_pos, Color(1.0, 0.88, 0.28), 2.4)

func _make_emissive_mat(col: Color, energy: float = 2.2, alpha: float = 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _spawn_fireball(origin_pos: Vector3, target_pos: Vector3) -> void:
	var proj := Node3D.new()
	proj.position = origin_pos + Vector3(0, 1.35, 0)
	add_child(proj)

	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.36
	sm.height = 0.72
	core.mesh = sm
	core.material_override = _make_emissive_mat(Color(1.0, 0.48, 0.12), 3.0)
	proj.add_child(core)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.50, 0.14)
	light.light_energy = 2.6
	light.omni_range = 5.5
	proj.add_child(light)

	var end_pos := target_pos + Vector3(0, 1.0, 0)
	var tw := create_tween()
	tw.tween_property(proj, "position", end_pos, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(func():
		proj.queue_free()
		_spawn_impact_ring(target_pos, Color(1.0, 0.42, 0.12), 3.4)
		_spawn_burst_orbs(end_pos, Color(1.0, 0.65, 0.18), 12, 2.2)
	)

func _spawn_heal_effect(target_pos: Vector3) -> void:
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.78
	cm.bottom_radius = 0.92
	cm.height = 2.6
	pillar.mesh = cm
	var mat := _make_emissive_mat(Color(0.30, 0.96, 0.62), 2.0, 0.48)
	pillar.material_override = mat
	pillar.position = target_pos + Vector3(0, 1.3, 0)
	add_child(pillar)

	_spawn_burst_orbs(target_pos + Vector3(0, 0.4, 0), Color(0.54, 1.0, 0.72), 10, 1.6, true)

	var tw := create_tween()
	tw.tween_property(pillar, "scale", Vector3(1.25, 1.35, 1.25), 0.45)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.finished.connect(pillar.queue_free)

func _spawn_shield_effect(target_pos: Vector3) -> void:
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.1
	sm.height = 2.2
	dome.mesh = sm
	var mat := _make_emissive_mat(Color(0.32, 0.90, 0.96), 2.2, 0.55)
	dome.material_override = mat
	dome.position = target_pos + Vector3(0, 1.0, 0)
	dome.scale = Vector3(0.3, 0.3, 0.3)
	add_child(dome)

	var tw := create_tween()
	tw.tween_property(dome, "scale", Vector3(1.25, 1.25, 1.25), 0.32).set_trans(Tween.TRANS_BACK)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.finished.connect(dome.queue_free)

func _spawn_buff_effect(target_pos: Vector3) -> void:
	_spawn_impact_ring(target_pos, Color(0.42, 0.96, 0.92), 2.0)
	_spawn_burst_orbs(target_pos + Vector3(0, 0.5, 0), Color(0.55, 0.98, 1.0), 8, 1.4, true)

func _spawn_slash_effect(target_pos: Vector3, heavy: bool) -> void:
	var arc := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.8 if heavy else 1.2, 0.14, 0.22)
	arc.mesh = box
	var col := Color(0.98, 0.84, 0.26) if heavy else Color(0.86, 0.96, 1.0)
	var mat := _make_emissive_mat(col, 2.8, 0.92)
	arc.material_override = mat
	arc.position = target_pos + Vector3(0, 1.05, 0)
	arc.rotation_degrees = Vector3(0, -35, 30)
	add_child(arc)

	var tw := create_tween()
	tw.tween_property(arc, "rotation_degrees:y", 65.0, 0.18).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(arc, "scale", Vector3(1.35, 1.35, 1.35), 0.18)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.finished.connect(arc.queue_free)

func _spawn_impact_ring(target_pos: Vector3, color: Color, final_scale: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.65
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var mat := _make_emissive_mat(color, 2.5, 0.85)
	ring.material_override = mat
	ring.position = target_pos + Vector3(0, 0.25, 0)
	ring.scale = Vector3(0.3, 0.3, 0.3)
	add_child(ring)

	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(final_scale, 0.5, final_scale), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.38)
	tw.finished.connect(ring.queue_free)

func _spawn_burst_orbs(origin: Vector3, color: Color, count: int, spread: float, rise_only: bool = false) -> void:
	for i in range(count):
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		orb.mesh = sm
		var mat := _make_emissive_mat(color, 2.4, 0.95)
		orb.material_override = mat
		orb.position = origin
		add_child(orb)

		var angle := randf_range(0.0, TAU)
		var dist := randf_range(0.4, spread)
		var dy := randf_range(1.0, 2.3) if rise_only else randf_range(-0.2, 1.5)
		var dest := origin + Vector3(cos(angle) * dist, dy, sin(angle) * dist)
		var tw := create_tween()
		tw.tween_property(orb, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(orb, "scale", Vector3(0.05, 0.05, 0.05), 0.42)
		tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.42)
		tw.finished.connect(orb.queue_free)
