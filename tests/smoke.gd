extends Node
func _ready() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var ok := main.get_child_count() > 0
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
