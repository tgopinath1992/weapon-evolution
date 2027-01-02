extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var ok := true
	main.game.wallet.add("coins", 1e12)
	for age in 6:
		for p in main.game.cfg.ages[age].pieces:
			main.game.pick(p)
			for n in 400:
				if n % 9 == 0:
					main._key(KEY_SPACE)
				main.game.tick(0.03)
				if main.game.step == WeaponGame.DONE:
					break
			main.view.queue_redraw()
			await get_tree().process_frame
			ok = ok and main.game.best.has(p)
		main._advance()
		main.close_popup()
	ok = ok and main.game.best.size() == 18
	await get_tree().create_timer(1.2).timeout
	main._queue.clear()
	main.close_popup()
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		ok = ok and main.list.get_child_count() > 0
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
