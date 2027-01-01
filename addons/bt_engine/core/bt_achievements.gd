class_name BTAchievements
extends RefCounted
## Unlocks when a stat reaches a goal. A definition needs: id, stat, goal.

signal unlocked(id: String)

var defs: Array = []
var done := {}

func _init(definitions: Array = []) -> void:
	defs = definitions

func check(stats: BTStats) -> Array:
	var fresh := []
	for d in defs:
		if not done.has(d.id) and stats.value(d.stat) >= float(d.goal):
			done[d.id] = true
			fresh.append(d.id)
			unlocked.emit(d.id)
	return fresh

func count() -> int:
	return done.size()

func from_dict(data: Dictionary) -> void:
	done.clear()
	for d in defs:
		if data.get(d.id, false):
			done[d.id] = true
