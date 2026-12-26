class_name EnvironmentPropBuilder
extends RefCounted

static func _mat(col: Color, rough: float = 0.8, metal: float = 0.0, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func create_low_poly_tree(dark_variant: bool = false, scale_mult: float = 1.0) -> Node3D:
	var node := Node3D.new()
	node.name = "LowPolyTree"
	var trunk_col := Color(0.24, 0.16, 0.16) if dark_variant else Color(0.42, 0.27, 0.15)
	var leaf_a := Color(0.14, 0.18, 0.34) if dark_variant else Color(0.16, 0.48, 0.24)
	var leaf_b := Color(0.20, 0.22, 0.44) if dark_variant else Color(0.22, 0.58, 0.28)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.30
	trunk.height = 1.6
	trunk.radial_segments = 6
	_add(node, trunk, _mat(trunk_col, 0.9), Vector3(0, 0.8, 0))

	for i in range(3):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 1.25 - i * 0.26
		cone.height = 1.45 - i * 0.15
		cone.radial_segments = 7
		_add(node, cone, _mat(leaf_a if i % 2 == 0 else leaf_b, 0.82), Vector3(0, 1.75 + i * 0.82, 0), Vector3(0, i * 24.0, 0))

	node.scale = Vector3.ONE * scale_mult
	return node

static func create_glowing_mushroom(cap_color: Color = Color(0.22, 0.92, 0.82), scale_mult: float = 1.0, add_light: bool = false) -> Node3D:
	var node := Node3D.new()
	node.name = "GlowingMushroom"
	var stem := CylinderMesh.new()
	stem.top_radius = 0.14
	stem.bottom_radius = 0.22
	stem.height = 0.9
	stem.radial_segments = 7
	_add(node, stem, _mat(Color(0.88, 0.86, 0.78), 0.7), Vector3(0, 0.45, 0))

	var cap := SphereMesh.new()
	cap.radius = 0.62
	cap.height = 0.75
	cap.radial_segments = 10
	cap.rings = 6
	_add(node, cap, _mat(cap_color, 0.35, 0.0, cap_color, 1.35), Vector3(0, 0.92, 0), Vector3.ZERO, Vector3(1.1, 0.62, 1.1))

	if add_light:
		var light := OmniLight3D.new()
		light.light_color = cap_color
		light.light_energy = 1.2
		light.omni_range = 5.5
		light.position = Vector3(0, 1.25, 0)
		node.add_child(light)

	node.scale = Vector3.ONE * scale_mult
	return node

static func create_rock(scale_mult: float = 1.0) -> Node3D:
	var node := Node3D.new()
	node.name = "LowPolyRock"
	var rock_mat := _mat(Color(0.46, 0.49, 0.50), 0.92)
	var moss_mat := _mat(Color(0.24, 0.46, 0.26), 0.88)

	var main := SphereMesh.new()
	main.radius = 0.62
	main.height = 0.95
	main.radial_segments = 6
	main.rings = 4
	_add(node, main, rock_mat, Vector3(0, 0.34, 0), Vector3(12, 22, 0), Vector3(1.15, 0.78, 0.95))

	var sub := SphereMesh.new()
	sub.radius = 0.38
	sub.height = 0.6
	sub.radial_segments = 6
	sub.rings = 3
	_add(node, sub, rock_mat, Vector3(0.44, 0.22, 0.26), Vector3(0, 40, 15), Vector3(1.0, 0.7, 0.9))
	_add(node, sub, moss_mat, Vector3(-0.15, 0.58, 0.05), Vector3.ZERO, Vector3(0.85, 0.28, 0.8))

	node.scale = Vector3.ONE * scale_mult
	return node

static func create_ruin_pillar(broken: bool = false, scale_mult: float = 1.0) -> Node3D:
	var node := Node3D.new()
	node.name = "RuinPillar"
	var stone := _mat(Color(0.62, 0.64, 0.62), 0.88)
	var rune := _mat(Color(0.34, 0.90, 0.86), 0.2, 0.0, Color(0.32, 0.88, 0.86), 1.8)

	var base := BoxMesh.new()
	base.size = Vector3(1.05, 0.28, 1.05)
	_add(node, base, stone, Vector3(0, 0.14, 0))

	var h := 1.45 if broken else 2.55
	var col := CylinderMesh.new()
	col.top_radius = 0.34
	col.bottom_radius = 0.40
	col.height = h
	col.radial_segments = 8
	_add(node, col, stone, Vector3(0, 0.28 + h * 0.5, 0), Vector3(4 if broken else 0, 0, -3 if broken else 0))

	var band := CylinderMesh.new()
	band.top_radius = 0.38
	band.bottom_radius = 0.38
	band.height = 0.12
	band.radial_segments = 8
	_add(node, band, rune, Vector3(0, 0.95, 0))

	if not broken:
		_add(node, base, stone, Vector3(0, 0.28 + h + 0.14, 0))

	node.scale = Vector3.ONE * scale_mult
	return node

static func create_flower_cluster(flower_color: Color = Color(0.98, 0.82, 0.26)) -> Node3D:
	var node := Node3D.new()
	node.name = "FlowerCluster"
	var grass_mat := _mat(Color(0.24, 0.62, 0.28), 0.85)
	var petal_mat := _mat(flower_color, 0.5, 0.0, flower_color, 0.2)
	for i in range(4):
		var angle := i * 1.57 + 0.3
		var offset := Vector3(cos(angle) * 0.26, 0.0, sin(angle) * 0.26)
		var blade := CylinderMesh.new()
		blade.top_radius = 0.02
		blade.bottom_radius = 0.06
		blade.height = 0.32
		blade.radial_segments = 5
		_add(node, blade, grass_mat, offset + Vector3(0, 0.16, 0), Vector3(8, i * 45, 0))
		if i < 2:
			var bloom := SphereMesh.new()
			bloom.radius = 0.09
			bloom.height = 0.12
			bloom.radial_segments = 6
			bloom.rings = 4
			_add(node, bloom, petal_mat, offset + Vector3(0, 0.34, 0))
	return node

static func create_lantern_post() -> Node3D:
	var node := Node3D.new()
	node.name = "LanternPost"
	var wood := _mat(Color(0.38, 0.24, 0.14), 0.85)
	var lamp := _mat(Color(1.0, 0.88, 0.48), 0.2, 0.0, Color(1.0, 0.82, 0.36), 2.4)

	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.10
	post.height = 2.4
	post.radial_segments = 6
	_add(node, post, wood, Vector3(0, 1.2, 0))

	var arm := BoxMesh.new()
	arm.size = Vector3(0.55, 0.09, 0.09)
	_add(node, arm, wood, Vector3(0.24, 2.25, 0))

	var lantern := BoxMesh.new()
	lantern.size = Vector3(0.24, 0.34, 0.24)
	_add(node, lantern, lamp, Vector3(0.46, 1.98, 0))

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.84, 0.45)
	light.light_energy = 1.6
	light.omni_range = 7.5
	light.position = Vector3(0.46, 1.95, 0)
	node.add_child(light)
	return node

static func create_treasure_chest() -> Node3D:
	var node := Node3D.new()
	node.name = "TreasureChest"
	var wood := _mat(Color(0.52, 0.30, 0.14), 0.72)
	var gold := _mat(Color(0.95, 0.76, 0.24), 0.28, 0.72, Color(0.95, 0.76, 0.24), 0.35)
	var base := BoxMesh.new()
	base.size = Vector3(0.95, 0.56, 0.68)
	_add(node, base, wood, Vector3(0, 0.28, 0))
	var lid := BoxMesh.new()
	lid.size = Vector3(0.98, 0.24, 0.72)
	_add(node, lid, wood, Vector3(0, 0.66, 0))
	var clasp := BoxMesh.new()
	clasp.size = Vector3(0.18, 0.22, 0.76)
	_add(node, clasp, gold, Vector3(0, 0.52, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.84, 0.36)
	light.light_energy = 1.1
	light.omni_range = 4.0
	light.position = Vector3(0, 1.05, 0)
	node.add_child(light)
	return node

static func create_wooden_bridge(length: float = 9.0, width: float = 4.6) -> Node3D:
	var node := Node3D.new()
	node.name = "WoodenBridge"
	var plank_mat := _mat(Color(0.52, 0.34, 0.18), 0.85)
	var post_mat := _mat(Color(0.36, 0.22, 0.12), 0.88)
	var plank_count := int(length / 0.75)
	for i in range(plank_count):
		var px := -length * 0.5 + 0.38 + i * 0.75
		var plank := BoxMesh.new()
		plank.size = Vector3(0.66, 0.16, width)
		_add(node, plank, plank_mat, Vector3(px, 0.12, 0))

	for side in [-1.0, 1.0]:
		var rail := BoxMesh.new()
		rail.size = Vector3(length, 0.12, 0.12)
		_add(node, rail, post_mat, Vector3(0, 1.05, side * (width * 0.48)))
		for j in range(4):
			var post_x := -length * 0.44 + j * (length * 0.88 / 3.0)
			var post := BoxMesh.new()
			post.size = Vector3(0.18, 1.15, 0.18)
			_add(node, post, post_mat, Vector3(post_x, 0.60, side * (width * 0.48)))
	return node
