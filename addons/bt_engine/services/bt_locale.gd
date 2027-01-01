class_name BTLocale
extends RefCounted
## Text from res://localization/<code>.json, falling back to English.

const DIR := "res://localization"
var code := "en"
var _base := {}
var _table := {}

func setup(wanted := "") -> void:
	_base = _load("en")
	code = wanted if wanted != "" else OS.get_locale_language()
	if not available().has(code):
		code = "en"
	_table = _base if code == "en" else _load(code)

func available() -> Array:
	var out := []
	for f in ResourceLoader.list_directory(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out

func text(key: String, args: Dictionary = {}) -> String:
	var s := str(_table.get(key, _base.get(key, key)))
	return s.format(args) if not args.is_empty() else s

func _load(c: String) -> Dictionary:
	var p := "%s/%s.json" % [DIR, c]
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}
