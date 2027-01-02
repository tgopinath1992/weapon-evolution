class_name BTGoals
extends RefCounted
## One small goal after another, without an end. Each definition needs: stat, step. It can have
## growth (each round asks for more) and top (the stat's highest value: the goal is then "one more").

var defs: Array = []
var number := 0
var from := 0.0
## Reads a stat by its name.
var read: Callable

func _init(definitions: Array = [], reader := Callable()) -> void:
	defs = definitions
	read = reader
	if not defs.is_empty():
		_settle()

func def() -> Dictionary:
	return defs[number % defs.size()]

func target() -> float:
	var d := def()
	@warning_ignore("integer_division")
	var goal := roundf(float(d.step) * pow(float(d.get("growth", 1.0)), number / defs.size()))
	return minf(goal, float(d.top) - from) if d.has("top") else goal

func progress() -> float:
	return clampf(float(read.call(def().stat)) - from, 0.0, target())

func is_done() -> bool:
	return not defs.is_empty() and progress() >= target()

## Takes the finished goal and sets the next one.
func next() -> void:
	number += 1
	_settle()

func _settle() -> void:
	for i in defs.size():
		from = float(read.call(def().stat))
		if target() > 0.0:
			return
		number += 1

func to_dict() -> Dictionary:
	return {"number": number, "from": from}

func from_dict(d: Dictionary) -> void:
	if defs.is_empty() or d.is_empty():
		return
	number = maxi(int(d.get("number", 0)), 0)
	from = float(d.get("from", 0.0))
	if target() <= 0.0:
		_settle()
