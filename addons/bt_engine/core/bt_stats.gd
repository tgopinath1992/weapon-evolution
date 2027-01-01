class_name BTStats
extends RefCounted
## Lifetime counters that achievements and missions read.

signal changed(id: String, value: float)

var values := {}

func value(id: String) -> float:
	return float(values.get(id, 0.0))

func add(id: String, amount := 1.0) -> void:
	if amount <= 0.0 or is_nan(amount) or is_inf(amount):
		return
	values[id] = minf(value(id) + amount, 1e300)
	changed.emit(id, values[id])

func raise_to(id: String, v: float) -> void:
	if v > value(id):
		values[id] = v
		changed.emit(id, v)
