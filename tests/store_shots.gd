extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [6]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 7:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: WeaponGame = main.game
	g.age = [3, 1, 5, 4, 2, 0, 2][i]
	g.piece = ["urumi", "khopesh", "star_sword", "ice_bow", "axe", "knife", "armour"][i]
	for a in g.age + (1 if i in [0, 2] else 0):
		for p in g.cfg.ages[a].pieces:
			g.best[p] = 0.8 + 0.15 * (p.length() % 2)
	if i < 5:
		g.upgrades.levels = {"bellows": 2, "hammer": 1, "steady": 2, "name": 3 + i, "helper": 2 + i}
		g.streak = 4
	g.wallet.add("coins", [52300.0, 1800.0, 9.4e6, 820000.0, 14000.0, 0.0, 3000.0][i])
	g.stats.values["made"] = 60 + i
	match i:
		0, 6:
			g.step = WeaponGame.DONE
			g._scores = [1.0, 0.95, 0.98]
			main.view._shown = 1.0
		1:
			g.fill = 0.5
			g.holding = true
		2, 4:
			g.step = WeaponGame.HAMMER
			g.fill = 0.8
			g.strikes = [1.0, 0.7, 1.0]
			g.beat = 0.35
		3:
			g.step = WeaponGame.COOL
			g.fill = 0.8
			g.marker = 0.3
	main.open_tab(["museum", "forge", "forge", "tools", "tools", "forge", "forge"][i])
	if i == 6:
		main.popup(load("res://assets/pieces/armour.webp"), BT.t("new.piece"), BT.t("piece.armour"), BT.t("piece.armour.fact"))
	if i == 1:
		g._rest = 9.0
