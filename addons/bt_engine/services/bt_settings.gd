class_name BTSettings
extends RefCounted
## Player preferences, including accessibility options.

signal changed(key: String)

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"language": "", "sound": 0.8, "music": 0.5, "haptics": true,
	"reduced_motion": false, "high_contrast": false, "large_text": false,
	"hold_to_dig": true, "analytics": false,
}
var values := DEFAULTS.duplicate()
var persist := true

func load_file() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for key in DEFAULTS:
		var v: Variant = cfg.get_value("settings", key, DEFAULTS[key])
		if typeof(v) == typeof(DEFAULTS[key]):
			values[key] = v

func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))

func set_value(key: String, value: Variant) -> void:
	if values.get(key) == value:
		return
	values[key] = value
	if persist:
		var cfg := ConfigFile.new()
		for k in values:
			cfg.set_value("settings", k, values[k])
		cfg.save(PATH)
	changed.emit(key)
