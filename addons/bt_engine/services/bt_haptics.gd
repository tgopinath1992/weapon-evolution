class_name BTHaptics
extends RefCounted
## Short vibrations on phones, only when the player allows them.

var _settings: BTSettings

func _init(settings: BTSettings) -> void:
	_settings = settings

func pulse(ms := 12) -> void:
	if _settings.get_value("haptics") and (OS.has_feature("mobile") or OS.has_feature("web_android")):
		Input.vibrate_handheld(ms)
