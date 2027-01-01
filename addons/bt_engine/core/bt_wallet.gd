class_name BTWallet
extends RefCounted
## Named resource balances. Refuses to go negative or to accept NaN/INF.

signal changed(id: String, amount: float)

var _amounts := {}

func get_amount(id: String) -> float:
	return float(_amounts.get(id, 0.0))

func add(id: String, amount: float) -> void:
	if amount <= 0.0 or is_nan(amount) or is_inf(amount):
		return
	_amounts[id] = minf(get_amount(id) + amount, 1e300)
	changed.emit(id, _amounts[id])

func can_afford(costs: Dictionary) -> bool:
	for id in costs:
		if get_amount(id) < float(costs[id]):
			return false
	return true

## Spends all costs or none of them.
func spend(costs: Dictionary) -> bool:
	for id in costs:
		var c := float(costs[id])
		if c < 0.0 or is_nan(c):
			return false
	if not can_afford(costs):
		return false
	for id in costs:
		_amounts[id] = get_amount(id) - float(costs[id])
		changed.emit(id, _amounts[id])
	return true

func clear(id: String) -> void:
	_amounts[id] = 0.0
	changed.emit(id, 0.0)

func to_dict() -> Dictionary:
	return _amounts.duplicate()

func from_dict(data: Dictionary) -> void:
	_amounts.clear()
	for id in data:
		var v := float(data[id])
		if not is_nan(v) and not is_inf(v) and v >= 0.0:
			_amounts[str(id)] = v
