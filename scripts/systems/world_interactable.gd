class_name WorldInteractable
extends Node3D

enum Kind {
	CAMP_SHRINE,
	TREASURE_CHEST
}

var kind: Kind = Kind.CAMP_SHRINE
var interactable_id: String = ""
var prompt_text: String = "[E] Interact"
var reward_item_id: String = ""
var reward_gold: int = 30
var interact_radius: float = 3.0
var is_consumed: bool = false

var _label_3d: Label3D
var _visual: Node3D

func configure_shrine(p_id: String) -> void:
	kind = Kind.CAMP_SHRINE
	interactable_id = p_id
	prompt_text = "[E] Rest & Save at Forest Shrine"
	interact_radius = 3.2

func configure_chest(p_id: String, p_item_id: String, p_gold: int) -> void:
	kind = Kind.TREASURE_CHEST
	interactable_id = p_id
	reward_item_id = p_item_id
	reward_gold = p_gold
	prompt_text = "[E] Open Treasure Chest"
	interact_radius = 2.6

func _ready() -> void:
	if kind == Kind.TREASURE_CHEST and GameManager.opened_chests.get(interactable_id, false):
		is_consumed = true

	if kind == Kind.CAMP_SHRINE:
		_visual = _build_shrine_visual()
	else:
		_visual = EnvironmentPropBuilder.create_treasure_chest()
		if is_consumed:
			_visual.scale = Vector3(0.8, 0.5, 0.8)
	add_child(_visual)

	_label_3d = Label3D.new()
	_label_3d.text = "Forest Shrine (Heal & Save)" if kind == Kind.CAMP_SHRINE else ("Opened Chest" if is_consumed else "Treasure Chest")
	_label_3d.font_size = 30
	_label_3d.modulate = Color(0.54, 0.98, 0.82) if kind == Kind.CAMP_SHRINE else Color(1.0, 0.88, 0.42)
	_label_3d.outline_size = 8
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.position = Vector3(0, 2.35 if kind == Kind.CAMP_SHRINE else 1.65, 0)
	add_child(_label_3d)

func _build_shrine_visual() -> Node3D:
	var n := Node3D.new()
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.2
	bm.bottom_radius = 1.45
	bm.height = 0.35
	bm.radial_segments = 8
	base.mesh = bm
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.54, 0.58, 0.56)
	stone.roughness = 0.85
	base.material_override = stone
	base.position = Vector3(0, 0.175, 0)
	n.add_child(base)

	var crystal := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.34
	cm.height = 1.45
	cm.radial_segments = 6
	crystal.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.32, 0.96, 0.78)
	cmat.emission_enabled = true
	cmat.emission = Color(0.28, 0.94, 0.76)
	cmat.emission_energy_multiplier = 2.2
	crystal.material_override = cmat
	crystal.position = Vector3(0, 1.15, 0)
	n.add_child(crystal)

	var light := OmniLight3D.new()
	light.light_color = Color(0.42, 0.98, 0.82)
	light.light_energy = 1.8
	light.omni_range = 8.0
	light.position = Vector3(0, 1.6, 0)
	n.add_child(light)
	return n

func distance_to_player(player_pos: Vector3) -> float:
	return Vector2(global_position.x, global_position.z).distance_to(Vector2(player_pos.x, player_pos.z))

func interact() -> String:
	if kind == Kind.CAMP_SHRINE:
		GameManager.heal_entire_party()
		GameManager.save_to_disk()
		AudioManager.play_sfx("heal")
		return "Party fully restored (HP & MP) and game saved!"
	else:
		if is_consumed:
			return "This treasure chest is already empty."
		is_consumed = true
		GameManager.opened_chests[interactable_id] = true
		GameManager.inventory.add_gold(reward_gold)
		var reward_text := "+%d Gold" % reward_gold
		if reward_item_id != "":
			GameManager.inventory.add_item(reward_item_id, 1)
			var item := DataRegistry.get_item(reward_item_id)
			reward_text += " & %s" % (item.display_name if item else reward_item_id)
		AudioManager.play_sfx("level_up")
		if _visual:
			_visual.scale = Vector3(0.8, 0.5, 0.8)
		if _label_3d:
			_label_3d.text = "Opened Chest"
			_label_3d.modulate = Color(0.6, 0.65, 0.65)
		GameManager.save_to_disk()
		return "Treasure found: %s!" % reward_text
