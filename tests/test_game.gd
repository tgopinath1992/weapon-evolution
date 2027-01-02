extends BTTest

## Makes one piece. `skill` is how far from perfect each moment is, in zones.
func _forge(g: WeaponGame, skill: float) -> float:
	var t := 0.0
	var d := 1.0 / 60.0
	if g.step == WeaponGame.DONE:
		while g._rest > 0.0:
			g.tick(d)
			t += d
		g.press()
	g.press()
	while g.step == WeaponGame.POUR:
		g.tick(d)
		t += d
		if g.fill >= float(g.cfg.pour_goal) + skill * g.pour_zone():
			g.release()
	while g.step == WeaponGame.HAMMER:
		g.tick(d)
		t += d
		if g.beat >= 1.0 + skill * g.beat_zone():
			g.press()
	while g.step == WeaponGame.COOL:
		g.tick(d)
		t += d
		if absf(g.marker - g.cool_goal()) <= 0.02 + skill * g.cool_zone() and t > 1.0:
			g.press()
	return t

func test_forge() -> void:
	var g := WeaponGame.new()
	var got := []
	g.finished.connect(func(id: String, q: float, c: float, first: bool) -> void: got.append([id, q, c, first]))
	_forge(g, 0.0)
	eq(got.size(), 1, "one piece made")
	ok(got[0][1] > 0.95, "perfect timing gives a masterpiece, got %.2f" % got[0][1])
	ok(got[0][3], "first of its kind")
	_forge(g, 2.6)
	ok(got[1][1] < got[0][1] - 0.2, "poor timing gives a rougher piece, got %.2f" % got[1][1])
	ok(got[1][2] < got[0][2], "which sells for less")
	ok(g.best.knife > 0.95, "the museum keeps the best copy")

func test_nothing_is_ever_lost() -> void:
	var g := WeaponGame.new()
	g.press()
	for i in 6000:
		g.tick(0.02)
		if g.step == WeaponGame.COOL:
			g.press()
	ok(g.best.has("knife"), "even a careless piece goes to the museum")
	ok(g.wallet.get_amount("coins") > 0.0, "and is paid for")

func test_ages() -> void:
	var g := WeaponGame.new()
	g.wallet.add("coins", 1e9)
	ok(not g.advance(), "needs the three pieces")
	ok(not g.pick("khopesh"), "bronze is closed")
	for p in g.cfg.ages[0].pieces:
		g.best[p] = 0.5
	ok(g.advance(), "then opens the bronze age")
	ok(g.pick("bronze_shield"), "and its pieces")
	near(g.museum_bonus(), 1.15)
	for p in g.cfg.ages[0].pieces:
		g.best[p] = 0.95
	near(g.museum_bonus(), 1.25)

func test_upgrades_help() -> void:
	var g := WeaponGame.new()
	var a := _forge(g, 0.0)
	g.upgrades.levels = {"bellows": 5, "hammer": 3, "steady": 4}
	ok(_forge(g, 0.0) < a * 0.75, "better tools are quicker")
	ok(g.strike_count() == 3, "three strikes at most upgrade")

func test_offline_needs_helpers() -> void:
	var g := WeaponGame.new()
	near(g.apply_offline(3600.0), 0.0)
	g.upgrades.levels["helper"] = 2
	ok(g.apply_offline(3600.0) > 50.0, "apprentices earn")

func test_save() -> void:
	var g := WeaponGame.new()
	g.age = 2
	g.best = {"knife": 0.8, "axe": 0.6}
	g.piece = "axe"
	g.wallet.add("coins", 12.0)
	var h := WeaponGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.age, 2)
	eq(h.piece, "axe")
	near(h.best.axe, 0.6)
	var odd := WeaponGame.new()
	odd.from_dict({"age": 40, "piece": "toaster", "best": {"toaster": 9, "knife": 7}})
	eq(odd.age, 5)
	eq(odd.piece, "star_sword")
	ok(not odd.best.has("toaster"), "unknown pieces are dropped")
	near(odd.best.knife, 1.0)

## A player who is a little late each time, makes the newest pieces and buys what is cheap.
func test_pacing() -> void:
	var g := WeaponGame.new()
	var t := 0.0
	var marks := []
	var made := []
	while t < 7200.0 and g.best.size() < 18:
		var pick: String = ""
		for p in g.cfg.ages[g.age].pieces:
			if not g.best.has(p) and pick == "":
				pick = p
		g.pick(pick if pick != "" else g.cfg.ages[g.age].pieces[2])
		t += _forge(g, 1.3) + 1.6
		var goal: float = float(g.cfg.ages[mini(g.age + 1, 5)].cost)
		for u in g.cfg.upgrades:
			if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) < goal * 0.2:
				g.upgrades.buy(u.id, g.wallet)
		if g.advance():
			marks.append(snappedf(t / 60.0, 0.1))
			made.append(int(g.stats.value("made")))
	marks.append(snappedf(t / 60.0, 0.1))
	print("     ages at minutes: ", marks, " pieces made: ", made, " quality %.2f" % g.best.comet_hammer if g.best.has("comet_hammer") else "")
	eq(g.best.size(), 18, "fills the museum")
	ok(marks[0] > 1.5 and marks[0] < 8.0, "first age at %.1f" % marks[0])
	ok(marks[-1] > 22.0 and marks[-1] < 70.0, "end at %.1f" % marks[-1])
	for i in range(1, marks.size()):
		ok(marks[i] - marks[i - 1] < 14.0, "no long wait before age %d" % (i + 1))
