class_name BTSave
extends RefCounted
## Versioned JSON save with a checksum and a backup copy.
## The checksum catches damaged files; it is not an anti-cheat measure.

var path: String
var version: int
## Callables by source version: migrations[1] turns a v1 dictionary into v2.
var migrations := {}
var last_error := ""

func _init(save_path := "user://save.json", save_version := 1) -> void:
	path = save_path
	version = save_version

func write(data: Dictionary) -> bool:
	var body := JSON.stringify(data)
	var text := JSON.stringify({"version": version, "sum": body.sha256_text(), "body": body})
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "open failed: %d" % FileAccess.get_open_error()
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path) and not _parse(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		last_error = "rename failed: %d" % err
		return false
	return true

## Returns {} when there is no usable save.
func read() -> Dictionary:
	for p in [path, path + ".bak"]:
		var data := _parse(p)
		if not data.is_empty():
			return data
	return {}

func erase() -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

func _parse(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(p)) != OK or not parser.data is Dictionary:
		last_error = "damaged file: " + p
		return {}
	var outer: Dictionary = parser.data
	var body := str(outer.get("body", ""))
	if body.sha256_text() != str(outer.get("sum", "")):
		last_error = "checksum mismatch: " + p
		return {}
	if parser.parse(body) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	var v := int(outer.get("version", 1))
	if v > version:
		last_error = "save is from a newer version"
		return {}
	while v < version:
		if migrations.has(v):
			data = migrations[v].call(data)
		v += 1
	return data
