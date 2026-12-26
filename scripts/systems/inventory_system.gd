class_name InventorySystem
extends RefCounted

signal inventory_changed

var gold: int = 40
var items: Dictionary = {} # item_id -> quantity

func reset_defaults() -> void:
	gold = 40
	items = {
		"health_potion": 4,
		"mana_dew": 3,
		"antidote_herb": 2
	}
	inventory_changed.emit()

func add_item(item_id: String, count: int = 1) -> void:
	if item_id == "" or count <= 0:
		return
	items[item_id] = int(items.get(item_id, 0)) + count
	inventory_changed.emit()

func remove_item(item_id: String, count: int = 1) -> bool:
	var current := int(items.get(item_id, 0))
	if current < count or count <= 0:
		return false
	var remaining := current - count
	if remaining <= 0:
		items.erase(item_id)
	else:
		items[item_id] = remaining
	inventory_changed.emit()
	return true

func get_count(item_id: String) -> int:
	return int(items.get(item_id, 0))

func add_gold(amount: int) -> void:
	gold = max(0, gold + amount)
	inventory_changed.emit()

func get_consumables() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item_id in items.keys():
		var count := int(items[item_id])
		if count <= 0:
			continue
		var data := DataRegistry.get_item(item_id)
		if data != null and data.category == ItemData.ItemCategory.CONSUMABLE:
			result.append({"item": data, "count": count})
	return result

func get_equipment() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item_id in items.keys():
		var count := int(items[item_id])
		if count <= 0:
			continue
		var data := DataRegistry.get_item(item_id)
		if data != null and data.category != ItemData.ItemCategory.CONSUMABLE:
			result.append({"item": data, "count": count})
	return result

func equip_item(member: PartyMemberState, item_id: String) -> String:
	var data := DataRegistry.get_item(item_id)
	if data == null or data.category == ItemData.ItemCategory.CONSUMABLE:
		return "Cannot equip this item."
	if get_count(item_id) <= 0:
		return "Item not in inventory."
	if data.allowed_roles.size() > 0 and not data.allowed_roles.has(member.id):
		return "%s cannot equip %s." % [member.display_name, data.display_name]

	var previous := ""
	match data.category:
		ItemData.ItemCategory.WEAPON:
			previous = member.equipped_weapon
			member.equipped_weapon = item_id
		ItemData.ItemCategory.ARMOR:
			previous = member.equipped_armor
			member.equipped_armor = item_id
		ItemData.ItemCategory.ACCESSORY:
			previous = member.equipped_accessory
			member.equipped_accessory = item_id

	remove_item(item_id, 1)
	if previous != "":
		add_item(previous, 1)
	member.clamp_vitals()
	inventory_changed.emit()
	return "%s equipped %s!" % [member.display_name, data.display_name]

func unequip_slot(member: PartyMemberState, slot: String) -> String:
	var previous := ""
	match slot:
		"weapon":
			previous = member.equipped_weapon
			member.equipped_weapon = ""
		"armor":
			previous = member.equipped_armor
			member.equipped_armor = ""
		"accessory":
			previous = member.equipped_accessory
			member.equipped_accessory = ""
	if previous == "":
		return ""
	add_item(previous, 1)
	member.clamp_vitals()
	inventory_changed.emit()
	var data := DataRegistry.get_item(previous)
	return "%s unequipped %s." % [member.display_name, data.display_name if data else previous]

func use_consumable_out_of_battle(member: PartyMemberState, item_id: String) -> String:
	var data := DataRegistry.get_item(item_id)
	if data == null or data.category != ItemData.ItemCategory.CONSUMABLE:
		return "Item cannot be used."
	if get_count(item_id) <= 0:
		return "Out of %s." % data.display_name
	var hp_before := member.current_hp
	var mp_before := member.current_mp
	if data.heal_hp > 0:
		member.current_hp = mini(member.get_max_hp(), member.current_hp + data.heal_hp)
	if data.restore_mp > 0:
		member.current_mp = mini(member.get_max_mp(), member.current_mp + data.restore_mp)
	var hp_gain := member.current_hp - hp_before
	var mp_gain := member.current_mp - mp_before
	if hp_gain == 0 and mp_gain == 0:
		return "%s is already at full HP and MP." % member.display_name
	remove_item(item_id, 1)
	var parts: Array[String] = []
	if hp_gain > 0:
		parts.append("+%d HP" % hp_gain)
	if mp_gain > 0:
		parts.append("+%d MP" % mp_gain)
	return "%s used %s (%s)." % [member.display_name, data.display_name, ", ".join(parts)]

func to_dict() -> Dictionary:
	return {
		"gold": gold,
		"items": items.duplicate(true)
	}

func apply_dict(d: Dictionary) -> void:
	gold = int(d.get("gold", 40))
	items.clear()
	var saved_items = d.get("items", {})
	if saved_items is Dictionary:
		for k in saved_items.keys():
			var qty := int(saved_items[k])
			if qty > 0:
				items[str(k)] = qty
	inventory_changed.emit()
