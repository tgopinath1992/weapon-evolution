class_name BTLevels
extends RefCounted
## Levelled purchases: upgrades, machines, buildings.
## Each definition needs: id, base_cost, growth. Optional: max_level, currency.

signal bought(id: String, level: int)

var defs := {}
var levels := {}

func _init(definitions: Array = []) -> void:
	for d in definitions:
		defs[d.id] = d

func level(id: String) -> int:
	return int(levels.get(id, 0))

func is_maxed(id: String) -> bool:
	var m := int(defs[id].get("max_level", 0))
	return m > 0 and level(id) >= m

func currency(id: String) -> String:
	return str(defs[id].get("currency", "coins"))

func next_cost(id: String, count := 1) -> float:
	return BTEconomy.bulk_cost(float(defs[id].base_cost), float(defs[id].growth), level(id), count)

func buy(id: String, wallet: BTWallet, count := 1) -> bool:
	if not defs.has(id) or count < 1:
		return false
	var m := int(defs[id].get("max_level", 0))
	if m > 0 and level(id) + count > m:
		return false
	if not wallet.spend({currency(id): next_cost(id, count)}):
		return false
	levels[id] = level(id) + count
	bought.emit(id, levels[id])
	return true

func to_dict() -> Dictionary:
	return levels.duplicate()

func from_dict(data: Dictionary) -> void:
	levels.clear()
	for id in data:
		if defs.has(id):
			var l := maxi(int(data[id]), 0)
			var m := int(defs[id].get("max_level", 0))
			levels[id] = mini(l, m) if m > 0 else l
