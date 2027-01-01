class_name BTAnalytics
extends RefCounted
## Event hook. Nothing leaves the device unless a game installs a sink AND the
## player turned analytics on. No sink ships with the engine.

var sink := Callable()
var _settings: BTSettings

func _init(settings: BTSettings) -> void:
	_settings = settings

func event(event_name: String, data: Dictionary = {}) -> bool:
	if not _settings.get_value("analytics") or not sink.is_valid():
		return false
	sink.call(event_name, data)
	return true
