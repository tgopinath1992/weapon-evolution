extends Node
## Autoload "BT": the services every game shares.

const VERSION := "0.4.1"

var settings := BTSettings.new()
var locale := BTLocale.new()
var audio := BTAudio.new()
var haptics := BTHaptics.new(settings)
var analytics := BTAnalytics.new(settings)
var monetization := BTMonetization.new()

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		settings.persist = false
	else:
		settings.load_file()
	locale.setup(str(settings.get_value("language")))
	add_child(audio)
	audio.setup(settings)

func t(key: String, args: Dictionary = {}) -> String:
	return locale.text(key, args)

func motion() -> bool:
	return not settings.get_value("reduced_motion")
