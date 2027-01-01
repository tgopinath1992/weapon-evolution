extends BTTest

func test_info_matches_project() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game_info.json"))
	eq(info.title, ProjectSettings.get_setting("application/config/name"))
	eq(info.version, ProjectSettings.get_setting("application/config/version"))
	var text: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://localization/en.json"))
	eq(text["app.name"], info.title)
