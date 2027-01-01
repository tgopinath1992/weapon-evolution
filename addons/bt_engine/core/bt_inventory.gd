class_name BTInventory
extends RefCounted
## Whole-number item stacks with an optional per-stack limit.

signal changed(id: String, count: int)

var stack_limit := 0
var _items := {}

func count(id: String) -> int:
	return int(_items.get(id, 0))

## Returns how many were actually added.
func add(id: String, amount := 1) -> int:
	if amount <= 0:
		return 0
	var room := amount if stack_limit <= 0 else mini(amount, maxi(stack_limit - count(id), 0))
	if room > 0:
		_items[id] = count(id) + room
		changed.emit(id, _items[id])
	return room

func has_all(costs: Dictionary) -> bool:
	for id in costs:
		if count(id) < int(costs[id]):
			return false
	return true

func remove_all(costs: Dictionary) -> bool:
	if not has_all(costs):
		return false
	for id in costs:
		_items[id] = count(id) - int(costs[id])
		changed.emit(id, _items[id])
	return true

func clear() -> void:
	_items.clear()

func to_dict() -> Dictionary:
	return _items.duplicate()

func from_dict(data: Dictionary) -> void:
	_items.clear()
	for id in data:
		_items[str(id)] = maxi(int(data[id]), 0)
