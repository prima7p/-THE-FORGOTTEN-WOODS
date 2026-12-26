class_name ChibiModelBuilder
extends RefCounted

static func _make_mat(color: Color, roughness: float = 0.68, metallic: float = 0.05, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE, node_name: String = "Part") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func _sphere(r: float, rings: int = 8, segs: int = 12) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.rings = rings
	m.radial_segments = segs
	return m

static func _capsule(r: float, h: float, segs: int = 10) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = segs
	m.rings = 4
	return m

static func _cylinder(top_r: float, bot_r: float, h: float, segs: int = 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = h
	m.radial_segments = segs
	return m

static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

static func _add_chibi_eyes(head_pivot: Node3D, z_offset: float, eye_color: Color = Color(0.08, 0.10, 0.14), glow: bool = false) -> void:
	var eye_mat := _make_mat(eye_color, 0.2, 0.0, eye_color if glow else Color.BLACK, 2.2 if glow else 0.0)
	var shine_mat := _make_mat(Color.WHITE, 0.1, 0.0, Color.WHITE, 0.6)
	for side in [-1.0, 1.0]:
		_add_mesh(head_pivot, _sphere(0.065, 6, 8), eye_mat, Vector3(side * 0.14, 0.02, z_offset), Vector3.ZERO, Vector3(0.9, 1.15, 0.6), "Eye")
		if not glow:
			_add_mesh(head_pivot, _sphere(0.024, 4, 6), shine_mat, Vector3(side * 0.155, 0.045, z_offset + 0.032), Vector3.ZERO, Vector3.ONE, "EyeShine")

static func build_character_rig(archetype: String) -> Node3D:
	var root := Node3D.new()
	root.name = "ChibiRig"

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	root.add_child(body_pivot)

	var head_pivot := Node3D.new()
	head_pivot.name = "HeadPivot"
	body_pivot.add_child(head_pivot)

	var left_arm := Node3D.new()
	left_arm.name = "LeftArm"
	body_pivot.add_child(left_arm)

	var right_arm := Node3D.new()
	right_arm.name = "RightArm"
	body_pivot.add_child(right_arm)

	var left_leg := Node3D.new()
	left_leg.name = "LeftLeg"
	body_pivot.add_child(left_leg)

	var right_leg := Node3D.new()
	right_leg.name = "RightLeg"
	body_pivot.add_child(right_leg)

	var weapon_pivot := Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	right_arm.add_child(weapon_pivot)

	var glow_node := Node3D.new()
	glow_node.name = "GlowNode"
	body_pivot.add_child(glow_node)

	match archetype:
		"mira":
			_build_mira(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, weapon_pivot)
		"elowen":
			_build_elowen(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, weapon_pivot, glow_node)
		"rowan":
			_build_rowan(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, weapon_pivot)
		"mushroom_slime":
			_build_mushroom_slime(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, glow_node)
		"forest_goblin":
			_build_forest_goblin(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, weapon_pivot)
		"shadow_cat":
			_build_shadow_cat(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, glow_node)
		"ancient_mushroom":
			_build_ancient_mushroom(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, glow_node)
		_:
			_build_mira(body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg, weapon_pivot)

	return root

static func _build_humanoid_base(
	body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D,
	left_leg: Node3D, right_leg: Node3D,
	skin_col: Color, tunic_col: Color, trim_col: Color, boot_col: Color
) -> void:
	var skin := _make_mat(skin_col, 0.72)
	var tunic := _make_mat(tunic_col, 0.70)
	var trim := _make_mat(trim_col, 0.55)
	var boot := _make_mat(boot_col, 0.78)

	# Chibi legs
	left_leg.position = Vector3(-0.14, 0.34, 0.0)
	right_leg.position = Vector3(0.14, 0.34, 0.0)
	_add_mesh(left_leg, _capsule(0.095, 0.34), boot, Vector3(0, -0.17, 0), Vector3.ZERO, Vector3.ONE, "BootL")
	_add_mesh(right_leg, _capsule(0.095, 0.34), boot, Vector3(0, -0.17, 0), Vector3.ZERO, Vector3.ONE, "BootR")

	# Chibi torso
	_add_mesh(body_pivot, _cylinder(0.22, 0.31, 0.56, 10), tunic, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, "Torso")
	_add_mesh(body_pivot, _cylinder(0.26, 0.27, 0.11, 10), trim, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, "Belt")

	# Chibi arms
	left_arm.position = Vector3(-0.30, 0.78, 0.0)
	right_arm.position = Vector3(0.30, 0.78, 0.0)
	_add_mesh(left_arm, _capsule(0.085, 0.34), tunic, Vector3(0, -0.14, 0), Vector3(0, 0, 14), Vector3.ONE, "ArmL")
	_add_mesh(left_arm, _sphere(0.085, 6, 8), skin, Vector3(-0.04, -0.30, 0), Vector3.ZERO, Vector3.ONE, "HandL")
	_add_mesh(right_arm, _capsule(0.085, 0.34), tunic, Vector3(0, -0.14, 0), Vector3(0, 0, -14), Vector3.ONE, "ArmR")
	_add_mesh(right_arm, _sphere(0.085, 6, 8), skin, Vector3(0.04, -0.30, 0), Vector3.ZERO, Vector3.ONE, "HandR")

	# Oversized cute chibi head
	head_pivot.position = Vector3(0.0, 1.18, 0.0)
	_add_mesh(head_pivot, _sphere(0.35, 10, 14), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.04, 0.96, 1.0), "Head")
	_add_chibi_eyes(head_pivot, 0.31)
	# Blush cheeks
	var blush := _make_mat(Color(0.95, 0.56, 0.56), 0.8)
	_add_mesh(head_pivot, _sphere(0.045, 5, 6), blush, Vector3(-0.21, -0.05, 0.28), Vector3.ZERO, Vector3(1.2, 0.7, 0.4), "BlushL")
	_add_mesh(head_pivot, _sphere(0.045, 5, 6), blush, Vector3(0.21, -0.05, 0.28), Vector3.ZERO, Vector3(1.2, 0.7, 0.4), "BlushR")

static func _build_mira(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, weapon_pivot: Node3D) -> void:
	_build_humanoid_base(
		body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg,
		Color(0.98, 0.85, 0.74), Color(0.18, 0.56, 0.38), Color(0.55, 0.36, 0.18), Color(0.32, 0.22, 0.14)
	)
	var hair_mat := _make_mat(Color(0.42, 0.23, 0.13), 0.65)
	var cape_mat := _make_mat(Color(0.14, 0.44, 0.31), 0.72)
	var scarf_mat := _make_mat(Color(0.92, 0.74, 0.26), 0.6)
	var blade_mat := _make_mat(Color(0.84, 0.92, 0.96), 0.22, 0.78, Color(0.3, 0.85, 0.65), 0.25)
	var hilt_mat := _make_mat(Color(0.76, 0.58, 0.22), 0.35, 0.6)

	# Hair + ponytail
	_add_mesh(head_pivot, _sphere(0.37, 8, 12), hair_mat, Vector3(0, 0.06, -0.04), Vector3.ZERO, Vector3(1.06, 0.96, 1.05), "HairCap")
	_add_mesh(head_pivot, _capsule(0.12, 0.36), hair_mat, Vector3(0, -0.02, -0.34), Vector3(32, 0, 0), Vector3.ONE, "Ponytail")
	# Scarf & hooded cloak back
	_add_mesh(body_pivot, _cylinder(0.28, 0.30, 0.14, 10), scarf_mat, Vector3(0, 0.88, 0), Vector3.ZERO, Vector3.ONE, "Scarf")
	_add_mesh(body_pivot, _box(Vector3(0.46, 0.54, 0.12)), cape_mat, Vector3(0, 0.56, -0.24), Vector3(14, 0, 0), Vector3.ONE, "Cape")

	# Sword
	weapon_pivot.position = Vector3(0.06, -0.28, 0.14)
	_add_mesh(weapon_pivot, _cylinder(0.03, 0.03, 0.22, 6), hilt_mat, Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3.ONE, "Hilt")
	_add_mesh(weapon_pivot, _box(Vector3(0.22, 0.045, 0.06)), hilt_mat, Vector3(0, 0, 0.12), Vector3.ZERO, Vector3.ONE, "Guard")
	_add_mesh(weapon_pivot, _box(Vector3(0.08, 0.025, 0.72)), blade_mat, Vector3(0, 0, 0.48), Vector3.ZERO, Vector3.ONE, "Blade")

static func _build_elowen(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, weapon_pivot: Node3D, glow_node: Node3D) -> void:
	_build_humanoid_base(
		body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg,
		Color(0.99, 0.88, 0.79), Color(0.26, 0.28, 0.62), Color(0.86, 0.72, 0.28), Color(0.22, 0.18, 0.36)
	)
	var hair_mat := _make_mat(Color(0.94, 0.82, 0.48), 0.55)
	var hat_mat := _make_mat(Color(0.20, 0.22, 0.52), 0.7)
	var hat_band := _make_mat(Color(0.96, 0.78, 0.28), 0.4, 0.4)
	var wood_mat := _make_mat(Color(0.46, 0.30, 0.16), 0.8)
	var orb_mat := _make_mat(Color(0.40, 0.96, 0.92), 0.1, 0.2, Color(0.32, 0.95, 0.88), 2.4)

	# Long mage robe skirt
	_add_mesh(body_pivot, _cylinder(0.26, 0.40, 0.48, 10), _make_mat(Color(0.22, 0.24, 0.56), 0.7), Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, "RobeSkirt")
	# Hair
	_add_mesh(head_pivot, _sphere(0.36, 8, 12), hair_mat, Vector3(0, 0.02, -0.05), Vector3.ZERO, Vector3(1.06, 0.95, 1.05), "Hair")
	# Pointed Mage Hat
	_add_mesh(head_pivot, _cylinder(0.52, 0.54, 0.06, 12), hat_mat, Vector3(0, 0.26, 0), Vector3(-6, 0, 0), Vector3.ONE, "HatBrim")
	_add_mesh(head_pivot, _cylinder(0.30, 0.32, 0.10, 12), hat_band, Vector3(0, 0.33, 0), Vector3(-6, 0, 0), Vector3.ONE, "HatBand")
	_add_mesh(head_pivot, _cylinder(0.04, 0.30, 0.58, 10), hat_mat, Vector3(0, 0.62, -0.06), Vector3(-14, 0, 0), Vector3.ONE, "HatCone")

	# Crystal Staff
	weapon_pivot.position = Vector3(0.08, -0.22, 0.12)
	_add_mesh(weapon_pivot, _cylinder(0.032, 0.038, 1.35, 8), wood_mat, Vector3(0, 0.26, 0.05), Vector3(8, 0, 0), Vector3.ONE, "StaffShaft")
	var crystal := _add_mesh(weapon_pivot, _sphere(0.14, 6, 8), orb_mat, Vector3(0, 0.98, 0.14), Vector3.ZERO, Vector3(0.9, 1.2, 0.9), "StaffCrystal")
	var light := OmniLight3D.new()
	light.light_color = Color(0.45, 0.96, 0.92)
	light.light_energy = 1.1
	light.omni_range = 3.2
	light.position = crystal.position
	weapon_pivot.add_child(light)
	glow_node.position = Vector3(0, 1.1, 0)

static func _build_rowan(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, weapon_pivot: Node3D) -> void:
	_build_humanoid_base(
		body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg,
		Color(0.95, 0.80, 0.68), Color(0.45, 0.50, 0.58), Color(0.82, 0.62, 0.24), Color(0.28, 0.30, 0.34)
	)
	var steel := _make_mat(Color(0.68, 0.74, 0.80), 0.32, 0.72)
	var gold := _make_mat(Color(0.90, 0.68, 0.24), 0.32, 0.65)
	var shield_wood := _make_mat(Color(0.18, 0.45, 0.32), 0.55, 0.15)
	var plume := _make_mat(Color(0.92, 0.42, 0.22), 0.65)

	# Heavy armor shoulders & chestplate
	_add_mesh(body_pivot, _box(Vector3(0.56, 0.46, 0.40)), steel, Vector3(0, 0.64, 0.02), Vector3.ZERO, Vector3.ONE, "ChestPlate")
	_add_mesh(left_arm, _sphere(0.16, 6, 8), steel, Vector3(-0.04, 0.04, 0), Vector3.ZERO, Vector3.ONE, "PauldronL")
	_add_mesh(right_arm, _sphere(0.16, 6, 8), steel, Vector3(0.04, 0.04, 0), Vector3.ZERO, Vector3.ONE, "PauldronR")

	# Knight Helm & Plume
	_add_mesh(head_pivot, _sphere(0.38, 8, 12), steel, Vector3(0, 0.08, -0.02), Vector3.ZERO, Vector3(1.06, 0.96, 1.06), "Helm")
	_add_mesh(head_pivot, _box(Vector3(0.52, 0.12, 0.22)), gold, Vector3(0, 0.18, 0.24), Vector3.ZERO, Vector3.ONE, "VisorRim")
	_add_mesh(head_pivot, _capsule(0.08, 0.34), plume, Vector3(0, 0.48, -0.06), Vector3(-28, 0, 0), Vector3.ONE, "Plume")

	# Tower Shield on Left Arm
	_add_mesh(left_arm, _box(Vector3(0.10, 0.64, 0.48)), gold, Vector3(-0.18, -0.18, 0.18), Vector3(0, 18, 0), Vector3.ONE, "ShieldRim")
	_add_mesh(left_arm, _box(Vector3(0.12, 0.54, 0.38)), shield_wood, Vector3(-0.19, -0.18, 0.18), Vector3(0, 18, 0), Vector3.ONE, "ShieldFace")

	# Mace on Right Arm
	weapon_pivot.position = Vector3(0.06, -0.28, 0.14)
	_add_mesh(weapon_pivot, _cylinder(0.035, 0.035, 0.52, 8), _make_mat(Color(0.42, 0.28, 0.16), 0.75), Vector3(0, 0, 0.22), Vector3(90, 0, 0), Vector3.ONE, "MaceHandle")
	_add_mesh(weapon_pivot, _sphere(0.14, 6, 8), steel, Vector3(0, 0, 0.50), Vector3.ZERO, Vector3.ONE, "MaceHead")

static func _build_mushroom_slime(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, glow_node: Node3D) -> void:
	var slime_mat := _make_mat(Color(0.90, 0.88, 0.76), 0.28, 0.05)
	var cap_mat := _make_mat(Color(0.86, 0.22, 0.28), 0.45, 0.05, Color(0.45, 0.08, 0.12), 0.3)
	var spot_mat := _make_mat(Color(0.98, 0.95, 0.84), 0.3, 0.0, Color(0.98, 0.92, 0.72), 0.5)

	left_leg.position = Vector3(-0.18, 0.14, 0)
	right_leg.position = Vector3(0.18, 0.14, 0)
	left_arm.position = Vector3(-0.34, 0.36, 0)
	right_arm.position = Vector3(0.34, 0.36, 0)
	_add_mesh(left_arm, _sphere(0.10, 6, 8), slime_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BlobL")
	_add_mesh(right_arm, _sphere(0.10, 6, 8), slime_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BlobR")

	# Squishy body
	_add_mesh(body_pivot, _sphere(0.40, 10, 14), slime_mat, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3(1.1, 0.92, 1.05), "SlimeBody")
	head_pivot.position = Vector3(0, 0.44, 0)
	_add_chibi_eyes(head_pivot, 0.39, Color(0.14, 0.06, 0.08))

	# Mushroom Cap
	_add_mesh(head_pivot, _sphere(0.56, 10, 14), cap_mat, Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.12, 0.58, 1.12), "MushroomCap")
	for spot_pos in [Vector3(0.28, 0.52, 0.24), Vector3(-0.30, 0.48, 0.18), Vector3(0.05, 0.62, -0.22), Vector3(-0.18, 0.55, -0.26)]:
		_add_mesh(head_pivot, _sphere(0.09, 6, 8), spot_mat, spot_pos, Vector3.ZERO, Vector3(1.0, 0.55, 1.0), "Spot")
	glow_node.position = Vector3(0, 0.75, 0)

static func _build_forest_goblin(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, weapon_pivot: Node3D) -> void:
	_build_humanoid_base(
		body_pivot, head_pivot, left_arm, right_arm, left_leg, right_leg,
		Color(0.44, 0.68, 0.28), Color(0.42, 0.28, 0.16), Color(0.28, 0.20, 0.12), Color(0.24, 0.17, 0.10)
	)
	var ear_mat := _make_mat(Color(0.38, 0.62, 0.24), 0.7)
	var dagger_mat := _make_mat(Color(0.76, 0.80, 0.84), 0.3, 0.7)
	# Replace cute eyes with mischievous yellow eyes
	for child in head_pivot.get_children():
		if child.name.begins_with("Eye") or child.name.begins_with("Blush"):
			child.queue_free()
	_add_chibi_eyes(head_pivot, 0.32, Color(0.98, 0.82, 0.16), true)
	# Long pointy ears
	_add_mesh(head_pivot, _cylinder(0.02, 0.11, 0.38, 6), ear_mat, Vector3(-0.42, 0.04, 0), Vector3(0, 0, 78), Vector3.ONE, "EarL")
	_add_mesh(head_pivot, _cylinder(0.02, 0.11, 0.38, 6), ear_mat, Vector3(0.42, 0.04, 0), Vector3(0, 0, -78), Vector3.ONE, "EarR")
	# Notched Dagger
	weapon_pivot.position = Vector3(0.06, -0.26, 0.12)
	_add_mesh(weapon_pivot, _box(Vector3(0.07, 0.03, 0.52)), dagger_mat, Vector3(0, 0, 0.30), Vector3.ZERO, Vector3.ONE, "GoblinDagger")

static func _build_shadow_cat(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, glow_node: Node3D) -> void:
	var fur := _make_mat(Color(0.14, 0.11, 0.24), 0.62, 0.1, Color(0.22, 0.10, 0.38), 0.35)
	var inner := _make_mat(Color(0.62, 0.32, 0.92), 0.4, 0.0, Color(0.62, 0.32, 0.92), 1.4)

	# Quadruped-chibi nimble stance
	left_leg.position = Vector3(-0.18, 0.32, -0.18)
	right_leg.position = Vector3(0.18, 0.32, -0.18)
	left_arm.position = Vector3(-0.18, 0.32, 0.22)
	right_arm.position = Vector3(0.18, 0.32, 0.22)
	for limb in [left_leg, right_leg, left_arm, right_arm]:
		_add_mesh(limb, _capsule(0.075, 0.34), fur, Vector3(0, -0.16, 0), Vector3.ZERO, Vector3.ONE, "Paw")

	_add_mesh(body_pivot, _capsule(0.24, 0.68), fur, Vector3(0, 0.46, 0.0), Vector3(90, 0, 0), Vector3.ONE, "CatBody")
	# Swishing tail
	_add_mesh(body_pivot, _capsule(0.055, 0.54), fur, Vector3(0, 0.66, -0.44), Vector3(-42, 0, 0), Vector3.ONE, "Tail")
	_add_mesh(body_pivot, _sphere(0.07, 6, 8), inner, Vector3(0, 0.88, -0.62), Vector3.ZERO, Vector3.ONE, "TailTip")

	# Oversized chibi cat head
	head_pivot.position = Vector3(0, 0.78, 0.34)
	_add_mesh(head_pivot, _sphere(0.32, 10, 12), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.08, 0.92, 0.96), "CatHead")
	_add_chibi_eyes(head_pivot, 0.28, Color(0.95, 0.55, 1.0), true)
	# Cat ears
	_add_mesh(head_pivot, _cylinder(0.02, 0.13, 0.26, 6), fur, Vector3(-0.20, 0.30, 0.02), Vector3(0, 0, 14), Vector3.ONE, "CatEarL")
	_add_mesh(head_pivot, _cylinder(0.02, 0.13, 0.26, 6), fur, Vector3(0.20, 0.30, 0.02), Vector3(0, 0, -14), Vector3.ONE, "CatEarR")
	glow_node.position = Vector3(0, 0.6, 0)

static func _build_ancient_mushroom(body_pivot: Node3D, head_pivot: Node3D, left_arm: Node3D, right_arm: Node3D, left_leg: Node3D, right_leg: Node3D, glow_node: Node3D) -> void:
	var bark := _make_mat(Color(0.32, 0.26, 0.24), 0.85)
	var cap_outer := _make_mat(Color(0.46, 0.14, 0.48), 0.42, 0.1, Color(0.55, 0.15, 0.62), 0.6)
	var cap_glow := _make_mat(Color(0.32, 0.95, 0.86), 0.15, 0.1, Color(0.28, 0.96, 0.88), 2.5)
	var moss := _make_mat(Color(0.18, 0.48, 0.34), 0.8)

	# Massive rooted legs & vine arms
	left_leg.position = Vector3(-0.34, 0.45, 0)
	right_leg.position = Vector3(0.34, 0.45, 0)
	_add_mesh(left_leg, _cylinder(0.16, 0.24, 0.52, 8), bark, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, "RootL")
	_add_mesh(right_leg, _cylinder(0.16, 0.24, 0.52, 8), bark, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, "RootR")

	left_arm.position = Vector3(-0.56, 0.96, 0.05)
	right_arm.position = Vector3(0.56, 0.96, 0.05)
	_add_mesh(left_arm, _capsule(0.14, 0.62), bark, Vector3(-0.10, -0.24, 0.06), Vector3(0, 0, 22), Vector3.ONE, "VineArmL")
	_add_mesh(right_arm, _capsule(0.14, 0.62), bark, Vector3(0.10, -0.24, 0.06), Vector3(0, 0, -22), Vector3.ONE, "VineArmR")

	# Boss trunk torso
	_add_mesh(body_pivot, _cylinder(0.44, 0.58, 1.10, 12), bark, Vector3(0, 0.86, 0), Vector3.ZERO, Vector3.ONE, "BossTrunk")
	_add_mesh(body_pivot, _cylinder(0.52, 0.60, 0.24, 12), moss, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, "MossSkirt")

	# Glowing face + giant tiered mushroom crown
	head_pivot.position = Vector3(0, 1.32, 0)
	_add_chibi_eyes(head_pivot, 0.45, Color(0.35, 1.0, 0.90), true)

	_add_mesh(head_pivot, _sphere(0.98, 12, 16), cap_outer, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1.18, 0.54, 1.18), "CrownLower")
	_add_mesh(head_pivot, _sphere(0.62, 10, 14), cap_outer, Vector3(0, 0.82, 0), Vector3.ZERO, Vector3(1.05, 0.52, 1.05), "CrownUpper")

	for i in range(6):
		var angle := (TAU / 6.0) * i
		var pos := Vector3(cos(angle) * 0.72, 0.56, sin(angle) * 0.72)
		_add_mesh(head_pivot, _sphere(0.13, 6, 8), cap_glow, pos, Vector3.ZERO, Vector3(1.0, 0.6, 1.0), "GlowSpot_%d" % i)

	# Orbiting spore orbs inside GlowNode
	glow_node.position = Vector3(0, 1.45, 0)
	for i in range(3):
		var a := (TAU / 3.0) * i
		_add_mesh(glow_node, _sphere(0.10, 6, 8), cap_glow, Vector3(cos(a) * 1.15, 0.18 * sin(a * 2.0), sin(a) * 1.15), Vector3.ZERO, Vector3.ONE, "SporeOrb_%d" % i)

	var boss_light := OmniLight3D.new()
	boss_light.light_color = Color(0.68, 0.35, 0.96)
	boss_light.light_energy = 2.0
	boss_light.omni_range = 6.0
	boss_light.position = Vector3(0, 1.8, 0)
	body_pivot.add_child(boss_light)
