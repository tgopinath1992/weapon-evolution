extends BTShell
## Screen and controls of Weapon Evolution.

const UP_ART := {"bellows": "bellows", "hammer": "hammer", "steady": "gloves", "name": "coin", "helper": "tongs"}
var game: WeaponGame
var view: WeaponStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _piece: Label
var _age: Label
var _note: Label

func _ready() -> void:
	tabs = ["forge", "tools", "museum", "more"]
	tab_icons = {"forge": "tools/anvil.webp", "tools": "tools/hammer.webp", "museum": "tools/trophy.webp", "more": "tools/blueprint.webp"}
	save_name = "weapon_evolution"
	save_version = WeaponGame.SAVE_VERSION
	stage_share = 0.56
	lively = true
	gift_icon = "tools/trophy.webp"
	coin_icon = "tools/coin.webp"
	goal_defs = [{"stat": "made", "step": 3, "growth": 1.35}, {"stat": "perfect", "step": 1, "growth": 1.3}, {"stat": "buys", "step": 2, "growth": 1.2}]
	colors.merge({"paper": Color("efdfcd"), "card": Color("fff9f1"), "ink": Color("2e1c18"), "soft": Color("74564a"), "line": Color("dcc3a8"), "accent": Color("bb4413"), "good": Color("2c7a45"), "night": Color("1d1116")}, true)
	for s in ["pour", "hit", "miss", "cool", "buy", "good", "done"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	game = WeaponGame.new()
	game.step_done.connect(_moment)
	game.finished.connect(_finished)
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

var _hands := 0.0

func _make_stage() -> Control:
	view = WeaponStage.new()
	view.game = game
	view.font = heading
	view.by_hand.connect(func() -> void: _hands = 3.0)
	return view

func _moment(score: float) -> void:
	view.moment(score)
	match game.step:
		WeaponGame.HAMMER:
			BT.audio.play("hit" if not game.strikes.is_empty() and score > 0.35 else ("pour" if game.strikes.is_empty() else "miss"), randf_range(0.94, 1.08) + (0.12 if score >= 0.95 else 0.0), 0.8)
		WeaponGame.COOL:
			BT.audio.play("cool", 1.0, 0.8)
	BT.haptics.pulse(24 if score >= 0.95 else 10)

func _finished(id: String, q: float, coins: float, first: bool) -> void:
	var m := WeaponGame.mark(q)
	BT.audio.play("done" if m >= 2 else "buy", 1.0 + minf(game.streak, 8) * 0.03)
	view.earned(coins)
	fly_coins(view.middle(), 4 + m * 3)
	if first:
		store()
		later(func() -> void:
			await get_tree().create_timer(0.9 if BT.motion() else 0.1).timeout
			game.holding = false
			popup(load("res://assets/pieces/%s.webp" % id), BT.t("new.piece"), BT.t("piece." + id), BT.t("piece.%s.fact" % id), [[BT.t("ui.ok"), "accent", _next_piece]])
			if game.best.size() == 18:
				later(popup.bind(load("res://assets/tools/trophy.webp"), "", BT.t("win.title"), BT.t("win.info"))))
	if tab != "tools":
		open_tab.call_deferred(tab)

## After a new piece, put the next missing one of this age on the anvil.
func _next_piece() -> void:
	for p in game.cfg.ages[game.age].pieces:
		if not game.best.has(p):
			game.pick(p)
			break
	open_tab(tab)

func _worth() -> float:
	return maxf(game.helper_rate() + game.price(game.piece) / 11.0, 0.5)

func _auto() -> void:
	if auto_buy(game.upgrades, 0.3):
		game.stats.add("buys")

func _big() -> Callable:
	return _advance if game.can_advance() and game.wallet.get_amount("coins") >= float(game.cfg.ages[game.age + 1].cost) else Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	_money.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(BTUI.icon(load("res://assets/tools/coin.webp"), 44))
	_coins = title("0", 36, Color("ffe08a"))
	h.add_child(_coins)
	_rate = BTUI.label("", 20, Color("f0d9c6"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -8)
	_where.add_child(w)
	_piece = title("", 27, Color.WHITE)
	_piece.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_piece)
	_age = BTUI.label("", 20, Color("f0d9c6"))
	_age.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_age)
	_note = title("", 23, Color("ffe08a"))
	_note.add_theme_color_override("font_outline_color", col("night"))
	_note.add_theme_constant_override("outline_size", 11)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(_note)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_note.position = Vector2(20, 112 + inset)
	_note.size = Vector2(hud.size.x - 40, 36)

func _tick(delta: float) -> void:
	# Your own hand always wins: the apprentice waits while you work.
	_hands -= delta
	if auto and _hands <= 0.0 and not is_busy() and game.help(delta):
		view.strike()
	game.tick(delta)

func _update() -> void:
	air.kind = "sparks" if game.age < 5 else "stars"
	air.color = Color("ff9a3c") if game.age < 4 else Color("9fd0ff")
	var own := game.wallet.get_amount("coins")
	_coins.text = BTNumber.short(own)
	_rate.visible = game.helper_rate() > 0.0
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.helper_rate())})
	_money.reset_size()
	_piece.text = BT.t("piece." + game.piece)
	_age.text = BT.t("age." + game.cfg.ages[game.age].id)
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	_note.text = BT.t("hud.streak", {"n": game.streak, "p": roundi(game.streak_bonus() * 100)}) if game.streak >= 2 else ""
	badge("forge", game.can_advance() and own >= float(game.cfg.ages[game.age + 1].cost))
	badge("tools", game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and own >= game.upgrades.next_cost(u.id)))

func _fill_tab(id: String) -> void:
	match id:
		"forge": _tab_forge()
		"tools": _tab_tools()
		"museum": _tab_museum()
		"more": _tab_more()

func _tab_forge() -> void:
	if game.age + 1 < game.cfg.ages.size():
		var n: Dictionary = game.cfg.ages[game.age + 1]
		var here := BT.t("age." + game.cfg.ages[game.age].id).to_lower()
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/tools/%s.webp" % ("ore" if n.id == "star" else "furnace")), 84))
		words(h, BT.t("age.next", {"n": BT.t("age." + n.id)}), BT.t("age.ready" if game.set_done(game.age) else "age.need", {"n": here}))
		var b := side_button(h, BTNumber.short(n.cost), col("good"), _advance)
		live.append(func() -> void: b.disabled = not game.can_advance() or game.wallet.get_amount("coins") < float(n.cost))
	for i in range(game.age, -1, -1):
		list.add_child(title(BT.t("age." + game.cfg.ages[i].id), 25, col("ink")))
		for p in game.cfg.ages[i].pieces:
			var h := card()
			h.add_child(BTUI.icon(load("res://assets/pieces/%s.webp" % p), 84))
			var w := words(h, BT.t("piece." + p))
			var b := side_button(h, "", col("accent"), func() -> void:
				if game.pick(p):
					BT.audio.play("buy"))
			live.append(func() -> void:
				var state := BT.t("forge.best", {"n": BT.t("mark.%d" % WeaponGame.mark(game.best[p])).to_lower()}) if game.best.has(p) else BT.t("forge.new")
				w[1].text = BT.t("forge.info", {"n": BTNumber.short(game.price(p))}) + "\n" + state
				b.text = BT.t("forge.picked" if game.piece == p else "forge.pick")
				b.disabled = game.piece == p or game.busy())

func _advance() -> void:
	if game.advance():
		BT.audio.play("good", 0.8)
		BT.haptics.pulse(50)
		store()
		open_tab("forge")
		var id: String = game.cfg.ages[game.age].id
		popup(load("res://assets/pieces/%s.webp" % game.cfg.ages[game.age].pieces[0]), BT.t("age.new"), BT.t("age." + id), BT.t("age.%s.info" % id))

func _tab_tools() -> void:
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/tools/%s.webp" % UP_ART[id]), 84))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass, load("res://assets/tools/coin.webp"))
		b.pressed.connect(func() -> void:
			if game.upgrades.buy(id, game.wallet):
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := game.upgrades.level(id)
			var full := game.upgrades.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": n})]
			var v := BTNumber.short(game.helper_rate()) if id == "helper" else str({"bellows": n * 14, "hammer": game.strike_count(), "steady": n * 15, "name": n * 25}[id])
			w[1].text = BT.t("up.helper.none") if id == "helper" and n == 0 else BT.t("up.%s.info" % id, {"n": v})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _tab_museum() -> void:
	list.add_child(title(BT.t("museum.done", {"a": game.best.size(), "b": 18}), 27, col("ink")))
	list.add_child(BTUI.label(BT.t("museum.info"), 22, col("soft"), true))
	for i in game.cfg.ages.size():
		list.add_child(title(BT.t("age." + game.cfg.ages[i].id), 25, col("ink")))
		if game.set_done(i):
			list.add_child(BTUI.label(BT.t("museum.set") + (" " + BT.t("museum.master") if game.set_masters(i) else ""), 21, col("good"), true))
		for p in game.cfg.ages[i].pieces:
			var h := card()
			var ic := BTUI.icon(load("res://assets/pieces/%s.webp" % p), 96)
			h.add_child(ic)
			if game.best.has(p):
				var m := WeaponGame.mark(game.best[p])
				words(h, "%s · %s" % [BT.t("piece." + p), BT.t("mark.%d" % m)], BT.t("piece.%s.fact" % p) + ("\n" + BT.t("museum.made") if i >= 4 else ""))
			else:
				ic.modulate = Color(0.12, 0.08, 0.1, 0.4)
				words(h, "?", BT.t("museum.unknown"))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/tools/anvil.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

## Space does everything: in the first step press once to start and again to stop.
func _key(code: Key) -> void:
	if code == KEY_SPACE:
		if game.step == WeaponGame.POUR and game.holding:
			game.release()
		else:
			view.strike()
