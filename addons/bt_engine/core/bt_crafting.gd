class_name BTCrafting
extends RefCounted
## One-time recipes that turn inventory items into permanent parts.
## A recipe needs: id, items (Dictionary id -> count).

signal crafted(id: String)

var recipes := {}
var made := {}

func _init(definitions: Array = []) -> void:
	for d in definitions:
		recipes[d.id] = d

func is_made(id: String) -> bool:
	return bool(made.get(id, false))

func can_craft(id: String, inventory: BTInventory) -> bool:
	return recipes.has(id) and not is_made(id) and inventory.has_all(recipes[id].items)

func craft(id: String, inventory: BTInventory) -> bool:
	if not can_craft(id, inventory) or not inventory.remove_all(recipes[id].items):
		return false
	made[id] = true
	crafted.emit(id)
	return true

func to_dict() -> Dictionary:
	return made.duplicate()

func from_dict(data: Dictionary) -> void:
	made.clear()
	for id in data:
		if recipes.has(id) and data[id]:
			made[id] = true
