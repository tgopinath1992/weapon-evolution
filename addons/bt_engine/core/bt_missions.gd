class_name BTMissions
extends RefCounted
## A guided queue of goals, one active at a time.
## A definition needs: id, stat, goal. With "relative": true the goal counts
## from when the mission starts instead of from the beginning of the save.

signal completed(id: String)

var defs: Array = []
var index := 0
var start_value := 0.0

func _init(definitions: Array = []) -> void:
	defs = definitions

func current() -> Dictionary:
	return defs[index] if index < defs.size() else {}

func progress(stats: BTStats) -> float:
	var d := current()
	if d.is_empty():
		return 1.0
	var base := start_value if d.get("relative", false) else 0.0
	return clampf((stats.value(d.stat) - base) / float(d.goal), 0.0, 1.0)

func is_ready(stats: BTStats) -> bool:
	return not current().is_empty() and progress(stats) >= 1.0

func claim(stats: BTStats) -> Dictionary:
	if not is_ready(stats):
		return {}
	var d := current()
	index += 1
	var next := current()
	start_value = stats.value(next.stat) if not next.is_empty() else 0.0
	completed.emit(d.id)
	return d

func to_dict() -> Dictionary:
	return {"index": index, "start": start_value}

func from_dict(data: Dictionary) -> void:
	index = clampi(int(data.get("index", 0)), 0, defs.size())
	start_value = float(data.get("start", 0.0))
