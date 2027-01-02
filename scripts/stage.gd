class_name WeaponStage
extends BTStage3D
## The workshop in 3D: one piece over the anvil, the three moments that make it, the smiths who
## work, and all round a ring of pedestals with the pieces that were made before.

const STARS := [Color("c9d3e6"), Color("ffffff"), Color("ffe08a"), Color("ffb020")]
const SCENE_OF := [0, 1, 1, 1, 2, 2]
const HEIGHT := 1.0
signal by_hand
var game: WeaponGame
var _blow := 1.0
var _flash := 0.0
var _word := ""
var _word_col := Color.WHITE
var _word_t := 9.0
var _shown := 0.0
var _gain := ""
var _gain_t := 9.0
var _shake := 0.0
var _steam: Array = []
var _built := -1
var _all: Array = []
var _far_press := false

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	for a in game.cfg.ages:
		_all.append_array(a.pieces)
	idle_turn = 0.0
	idle_swing = 0.35
	yaw = 0.25
	pitch = 0.24
	pitch_min = 0.05
	pitch_max = 1.0
	fit = Vector2(4.1, 4.5)
	target = Vector3(0, 1.62, 0)
	lift = 0.03
	turn_hint_at = 0.16
	zoom_max = 1.5
	_build()
	_aim(0.0)

func middle() -> Vector2:
	return spot(Vector3(0, HEIGHT + 0.9, 0))

func big() -> float:
	return clampf(scale_at(Vector3(0, HEIGHT + 0.9, 0)) * 1.9, 90.0, minf(size.x * 0.5, size.y * 0.5))

func earned(coins: float) -> void:
	_gain = "+" + BTNumber.short(coins)
	_gain_t = 0.0

# ---- fingers: the piece is worked where it is touched, the rest turns the view ----
func _grab(at: Vector2) -> bool:
	if at.distance_to(middle()) > big() * 0.85 and not (game.step == WeaponGame.COOL and absf(at.y - middle().y) < big()):
		return false
	_work()
	return true

func _let_go(_at: Vector2) -> void:
	by_hand.emit()
	game.release()

func _tap(_at: Vector2) -> void:
	if game.step != WeaponGame.POUR:
		_work()

func _hold(_at: Vector2) -> void:
	if game.step == WeaponGame.POUR and not game.holding:
		_far_press = true
		_work()

func release(at: Vector2) -> void:
	super(at)
	if _far_press:
		_far_press = false
		_let_go(at)

func _work() -> void:
	by_hand.emit()
	strike()

## For the keyboard and the autopilot too.
func strike() -> void:
	if game.step == WeaponGame.HAMMER and game._rest <= 0.0:
		_blow = 0.0
	game.press()

## Called for each moment, with its score.
func moment(score: float) -> void:
	var n := 2 if score >= 0.95 else (1 if score > 0.35 else 0)
	_word = BT.t("hit.%d" % n)
	_word_col = [Color("ffb9a0"), Color.WHITE, Color("ffe08a")][n]
	_word_t = 0.0
	_flash = 1.0 if n > 0 else 0.3
	_shake = [0.4, 0.7, 1.0][n]
	var at := Vector3(0, HEIGHT + 0.8, 0.1)
	if game.step == WeaponGame.COOL and BT.motion():
		for i in 20:
			_steam.append({"p": Vector3(randf_range(-0.6, 0.6), HEIGHT + randf_range(-0.1, 0.9), randf_range(-0.4, 0.4)), "t": -randf() * 0.5, "s": randf_range(0.7, 1.5)})
	burst(at, Color("ffb03a") if game.age < 4 else Color("8fc8ff"), 8 + n * 10, 3.4, 8.0)
	burst(at, Color("fff0a0"), 4 + n * 5, 2.4, 6.0)

# ---- the place ----
func _build() -> void:
	var s: int = SCENE_OF[game.age]
	if s == _built:
		return
	_built = s
	clear_still()
	match s:
		0:
			air(Color("2c2238"), Color("e8965a"), Color("4a3440"), 0.25, 0.5)
			light(Vector3(-46, 40, 0), Color("ffcf9a"), 0.66, Color("b8a0c0"), 0.42)
			slab(Vector3(0, 0, 0), Vector3(90, 1, 90), Color("8a6450"))
			still("disc", Vector3(0, 0.03, 0), 0.0, 1.0, Color("a87a5c"))
			still_t("disc", Transform3D(Basis.from_scale(Vector3(5.6, 0.05, 5.6)), Vector3(0, 0.03, 0)), Color("a87a5c"))
			still("block", Vector3.ZERO)
			still("campfire", Vector3(-1.9, 0.03, -1.3), 0.0, 1.1)
			for i in 16:
				var a := i * 2.4
				still(["grass", "rock", "crystal", "bush"][i % 4], Vector3(sin(a) * (6.4 + i % 3), 0, cos(a) * (6.4 + i % 3)), a, 0.9)
		1:
			air(Color("4a86c8"), Color("ffe0b8"), Color("7aa860"), 0.6)
			light(Vector3(-50, 36, 0), Color("ffe6c0"), 0.72, Color("d0c8d8"), 0.44)
			slab(Vector3(0, -0.06, 0), Vector3(120, 1, 120), Color("86b85a"))
			slab(Vector3(0, 0.0, 0), Vector3(10.4, 0.3, 10.4), Color("6a5a50"))
			for x in 7:
				for z in 7:
					slab(Vector3((x - 3) * 1.46, 0.03, (z - 3) * 1.46), Vector3(1.42, 0.2, 1.42), [Color("a89a8c"), Color("b8aa9a"), Color("9c8e82")][(x * 3 + z * 5) % 3])
			still("anvil", Vector3(0, 0.03, 0))
			still("furnace", Vector3(-2.5, 0.03, -2.3), 0.55, 1.15)
			still("barrel", Vector3(1.9, 0.03, -0.9), 0.0, 1.0)
			for i in 24:
				var a := i * 2.4
				still(["tree", "pine", "bush", "flower"][i % 4], Vector3(sin(a) * (11.0 + i % 5), -0.06, cos(a) * (11.0 + i % 5)), a, [1.9, 2.1, 1.2, 1.0][i % 4])
		2:
			air(Color("0c0f34"), Color("3a2a78"), Color("141a4a"), 0.3, 1.0)
			sky.set_shader_parameter("drop", 0.3)
			light(Vector3(-42, 30, 0), Color("dfe6ff"), 0.72, Color("9aa4e8"), 0.48)
			still_t("disc", Transform3D(Basis.from_scale(Vector3(5.7, 0.4, 5.7)), Vector3.ZERO), Color("4a5498"))
			still_t("disc", Transform3D(Basis.from_scale(Vector3(5.2, 0.42, 5.2)), Vector3(0, 0.03, 0)), Color("6a76c8"))
			still_t("disc", Transform3D(Basis.from_scale(Vector3(2.2, 0.42, 2.2)), Vector3(0, 0.05, 0)), Color("8a96e8"))
			still("staranvil", Vector3(0, 0.05, 0))
			still("starforge", Vector3(-2.5, 0.03, -2.0), 0.0, 1.1)
			for i in 6:
				still("crystal", Vector3(sin(i * 1.05 + 0.5) * 5.1, 0, cos(i * 1.05 + 0.5) * 5.1), i, 0.9)
	if s != 2:
		sky.set_shader_parameter("drop", 0.0)
	keep()

func _round_about(calm: float) -> void:
	# Pedestals with everything that was made; those before the player step aside.
	for i in _all.size():
		var a := PI + (i - (_all.size() - 1) * 0.5) * TAU / _all.size()
		var p := Vector3(sin(a) * 4.5, 0.03, cos(a) * 4.5)
		if (p - target).dot(cam.basis.z) > 0.8:
			continue
		put("pedestal", p, a, 0.9, Color(0, 0, 0, 0), [Color("b8a090"), Color.WHITE, Color("9aa6e8")][_built])
		if game.best.has(_all[i]):
			var m := WeaponGame.mark(float(game.best[_all[i]]))
			put(_all[i], p + Vector3(0, 0.66 + 0.04 * sin(_clock * 1.5 + i) * calm, 0), a + PI + 0.5 * sin(_clock * 0.5 + i) * calm, 0.62, Color(i, 0, 0.1 * m, 0))
			if m == 3:
				put("star", p + Vector3(0, 1.95, 0), _clock * 1.5 * calm + i, 0.28, Color(0, 0, 0.4, 0))
		else:
			put(_all[i], p + Vector3(0, 0.66, 0), a + PI, 0.62, Color(0, 0, 0, 0), Color(0.16, 0.15, 0.2))
	match _built:
		0:
			for i in 15:
				var a := i * TAU / 15.0
				var p := Vector3(sin(a) * 7.4, -0.3, cos(a) * 7.4)
				if not hides(p):
					put("dark", p, a * 3.0, 4.2 + 1.3 * sin(i * 2.0))
			for i in 4:
				var p := Vector3(sin(i * 1.6 + 2.4) * 5.5, 0.03, cos(i * 1.6 + 2.4) * 5.5)
				if not hides(p):
					put("torch", p)
					_fire(p + Vector3(0, 1.42, 0), 0.7, i)
		1:
			for side in 4:
				var out := Vector3(sin(side * PI * 0.5), 0, cos(side * PI * 0.5))
				if out.dot(cam.basis.z) > -0.02:
					continue
				for i in 5:
					put("wallwin" if i % 2 == 1 else "wall", out * 5.2 + Vector3(out.z, 0, -out.x) * (i - 2) * 2.08, side * PI * 0.5 + PI, 1.04)
		2:
			for i in 9:
				var a := i * 0.75 + _clock * 0.02 * calm
				var p := Vector3(sin(a) * (11.0 + i % 3 * 3.0), 1.0 + 2.5 * sin(i * 1.7), cos(a) * (11.0 + i % 3 * 3.0))
				if not hides(p):
					put("asteroid", p, _clock * 0.2 * calm + i, 0.9 + 0.4 * (i % 3))
			put("planet", Vector3(-14, 7, -26), _clock * 0.05 * calm, 4.0, Color(0, 0, 0.15, 0))

func _fire(at: Vector3, big_: float, k: float) -> void:
	for j in 3:
		put("flame", at + Vector3((j - 1) * 0.16 * big_, 0, 0.05 * (j % 2)), _clock + j, big_ * (0.75 + 0.3 * sin(_clock * 11.0 + j * 2.0 + k)))

func _scene(real: float) -> void:
	var calm := 1.0 if BT.motion() else 0.0
	_build()
	_blow = minf(_blow + real * 5.0, 1.0)
	_flash = maxf(_flash - real * 4.0, 0.0)
	_shake = maxf(_shake - real * 4.5, 0.0)
	_gain_t += real
	_word_t += real
	_shown = minf(_shown + real * 3.0, 1.0) if game.step == WeaponGame.DONE else 0.0
	cam.h_offset = sin(_clock * 83.0) * 0.03 * _shake * calm
	_round_about(calm)
	var hot := Color(1.5, 0.62, 0.2) if game.age < 4 else Color(0.75, 0.95, 1.9)
	# The fire of the workshop.
	match _built:
		0:
			_fire(Vector3(-1.9, 0.25, -1.3), 1.5 + 0.4 * _flash, 0.0)
		1:
			_fire(Vector3(-2.5, 0.72, -2.3) + Vector3(sin(0.55), 0, cos(0.55)) * 0.78, 0.7 + 0.3 * _flash, 0.0)
			put("barrel", Vector3(1.9, 0.03, -0.9), 0.0, 0.01)
			for j in 4:
				var q := fmod(_clock * 0.3 + j * 0.25, 1.0)
				put("puff", Vector3(-2.6 + q * 0.5, 3.5 + q * 2.2, -2.5), j, 0.8 * sin(q * PI) + 0.01, Color(0, 0, 0, 0), Color(0.75, 0.72, 0.75))
		2:
			for j in 6:
				var a := _clock * 1.4 * calm + j * TAU / 6.0
				put("bit", Vector3(-2.5 + sin(a) * 0.95, 1.1 + 0.3 * sin(a * 2.0), -2.0 + cos(a) * 0.95), a, 1.1, Color(0, 0, 1.0, 0), Color("bfe6ff"))
	_smiths(calm)
	_piece(hot, calm)
	for s in _steam:
		s.t += real
		if s.t > 0.0:
			var u: float = s.t / 1.2
			put("puff", s.p + Vector3(0.15 * sin(u * 5.0 + s.s * 9.0), u * 1.6, 0), s.s * 5.0, s.s * 1.6 * sin(clampf(u, 0.0, 1.0) * PI) + 0.01, Color(0, 0, 0.15, 0))
	_steam = _steam.filter(func(s: Dictionary) -> bool: return s.t < 1.2)

func _smiths(calm: float) -> void:
	var kind := ["cave", "", "star"][_built] as String
	# The smith stands at the side of the anvil and looks at the work.
	var k := 1.0 - absf(_blow * 2.0 - 1.0) if BT.motion() else 0.0
	var at_work := game.step == WeaponGame.HAMMER
	var hop := 0.1 * k + 0.02 * sin(_clock * 2.0) * calm
	put(kind + "bear", Vector3(1.5, 0.05 + hop, -0.5), -1.25 + 0.15 * k, 1.12, Color(_clock * 2.0 + k * 3.0, 0.15 * calm + 0.8 * k, 0, 0))
	if at_work:
		var b := Basis(Vector3.BACK, lerpf(-0.35, 1.15, k))
		put_t("mallet", Transform3D(b, Vector3(1.02, HEIGHT + 0.12, 0.3)))
	# Helpers keep the fire going.
	var n := clampi(1 + game.upgrades.level("helper") / 3, 1, 3)
	for i in n:
		var p: Vector3 = [Vector3(-1.45, 0.05, -1.9), Vector3(2.6, 0.05, -2.3), Vector3(0.6, 0.05, -2.9)][i]
		var beat := _clock * 3.4 + i * 1.7
		var who: String = (kind + "fox") if i != 1 or _built != 1 else "badger"
		put(who, p + Vector3(0, absf(sin(beat)) * 0.1 * calm, 0), [-1.9, -0.6, 0.2][i], 1.0, Color(beat * 2.0, 0.7 * calm, 0, 0))
	if _built == 1:
		put_t("bellows", Transform3D(Basis(Vector3.UP, 2.4).scaled(Vector3(1, 0.85 + 0.2 * sin(_clock * 3.4) * calm, 1)), Vector3(-1.2, 0.03, -2.6)))

## The piece over the anvil: dark, then filled from below, red hot, and cooler with every blow.
func _piece(hot: Color, calm: float) -> void:
	var at := Vector3(0, HEIGHT, 0)
	var id: String = game.piece
	var face := 0.35 * sin(_clock * 0.6) * calm
	match game.step:
		WeaponGame.POUR:
			put(id, at, face, 1.0, Color(0, 0, 0, 0), Color(0.2, 0.16, 0.2))
			if game.fill > 0.0:
				var b := Basis(Vector3.UP, face).scaled(Vector3(1.04, maxf(game.fill, 0.02) * 1.01, 1.06))
				put_t(id, Transform3D(b, at), Color(0, 0, 0.7 + 0.15 * sin(_clock * 9.0), 0), hot)
			# The pot tips while it pours. Flint is only warmed by the fire, so it has none.
			if game.age_of(id) > 0:
				var tip := -0.95 if game.holding else -0.1
				var p := Vector3(-0.72, HEIGHT + 2.15, 0.05)
				put_t("pot", Transform3D(Basis(Vector3.BACK, tip + 0.03 * sin(_clock * 30.0) * calm * float(game.holding)), p), Color(0, 0, 0.1, 0))
				if game.holding:
					var from := p + Vector3(0.56, -0.02, 0)
					var low := HEIGHT + 1.7 * game.fill
					put_t("bit", Transform3D(Basis.from_scale(Vector3(0.7 + 0.15 * sin(_clock * 20.0), (from.y - low) * 10.0, 0.7)), Vector3(from.x * 0.3, (from.y + low) * 0.5, 0.05)), Color(0, 0, 1.0, 0), Color("ff9a2a") if game.age < 4 else Color("8fc8ff"))
			elif game.holding:
				_fire(at + Vector3(0, -0.1, 0.3), 1.2, 0.0)
		WeaponGame.HAMMER:
			var left := 1.0 - game.strikes.size() / float(game.strike_count())
			var heat := 0.25 + 0.75 * left
			var b := Basis(Vector3.UP, face) * Basis(Vector3.BACK, 0.07 * _flash * calm * (1.0 if game.strikes.size() % 2 else -1.0))
			put_t(id, Transform3D(b.scaled(Vector3(1.0 + 0.05 * _flash, 1.0 - 0.05 * _flash, 1.0)), at), Color(0, 0, heat * 0.7 + 0.3 * _flash, 0), Color.WHITE.lerp(hot, heat))
		WeaponGame.COOL:
			put(id, at, face, 1.0, Color(0, 0, 0.2, 0), Color.WHITE.lerp(hot, 0.3))
			for i in 8:
				var q := fmod(_clock * 0.8 + i * 0.125, 1.0)
				put("bit", at + Vector3(sin(i * 2.4) * 0.55, q * 1.8, cos(i * 2.4) * 0.4), i + q * 4.0, 0.8 * sin(q * PI), Color(0, 0, 0.6, 0), Color("9fe0ff"))
		WeaponGame.DONE:
			var m := WeaponGame.mark(game.quality())
			var grow := 1.0 + 0.2 * sin(_shown * PI) * calm
			put(id, at + Vector3(0, 0.12 + 0.05 * sin(_clock * 2.0) * calm, 0), _clock * 1.3 * calm, grow, Color(0, 0, 0.12 * m, 0))
			for i in m * 4:
				var a := _clock * 0.9 * calm + i * TAU / (m * 4.0)
				put("star", at + Vector3(sin(a) * 1.05, 0.9 + 0.7 * sin(a * 2.0 + i), cos(a) * 1.05), yaw, 0.2 * _shown, Color(0, 0, 0.5, 0))

# ---- drawn over the picture ----
func _over() -> void:
	var c := middle()
	var s := big()
	match game.step:
		WeaponGame.POUR: _gauge(c, s)
		WeaponGame.HAMMER:
			_rings(c, s)
			_pips(c + Vector2(0, s * 0.72))
		WeaponGame.COOL: _bar(c + Vector2(0, s * 0.66), s)
		WeaponGame.DONE: _marks(c, s)
	if _gain_t < 1.3:
		word(c - Vector2(0, s * 0.66 + _gain_t * 46.0), _gain, 46, Color(Color("ffe08a"), 1.0 - smoothstep(0.8, 1.3, _gain_t)))
	if _word_t < 0.7:
		word(c - Vector2(0, s * 0.5 + 24.0 + _word_t * 50.0), _word, 42, Color(_word_col, 1.0 - smoothstep(0.35, 0.7, _word_t)))
	_prompt()

func _gauge(c: Vector2, s: float) -> void:
	var f := game.fill
	var g := Rect2(minf(c.x + s * 0.72, size.x - 66.0), c.y - s * 0.62, 44, s * 1.16)
	_round(g.grow(8), Color(0.07, 0.05, 0.08, 0.85), 24)
	var goal: float = game.cfg.pour_goal
	var z := game.pour_zone()
	over.draw_rect(Rect2(g.position.x, g.end.y - g.size.y * f, g.size.x, g.size.y * f), Color("ff8a2a") if game.age < 4 else Color("8a9cff"))
	over.draw_rect(Rect2(g.position.x, g.end.y - g.size.y * (goal + z), g.size.x, g.size.y * z * 2.0), Color(0.45, 0.95, 0.5, 0.6))
	var y := g.end.y - g.size.y * goal
	over.draw_line(Vector2(g.position.x - 14, y), Vector2(g.end.x + 14, y), Color.WHITE, 5.0, true)


func _rings(c: Vector2, s: float) -> void:
	if game._rest > 0.0:
		return
	var r := s * 0.56
	var near: bool = absf(game.beat - 1.0) <= game.beat_zone()
	over.draw_arc(c, r, 0, TAU, 72, Color(0.05, 0.04, 0.06, 0.5), 16.0, true)
	over.draw_arc(c, r, 0, TAU, 72, Color("7ef08a") if near else Color(1, 1, 1, 0.9), 8.0, true)
	var now := r * (1.0 + maxf(1.0 - game.beat, -0.35) * 0.85)
	over.draw_arc(c, now, 0, TAU, 72, Color("ffd24a"), 9.0, true)

func _pips(c: Vector2) -> void:
	var n := game.strike_count()
	for i in n:
		var p := c + Vector2((i - (n - 1) * 0.5) * 38.0, 0)
		over.draw_circle(p, 15, Color(0.07, 0.05, 0.08, 0.8))
		if i < game.strikes.size():
			var v: float = game.strikes[i]
			over.draw_circle(p, 11, Color("ffd24a") if v >= 0.95 else (Color("e8e8f0") if v > 0.35 else Color("c5563c")))

func _bar(c: Vector2, s: float) -> void:
	var w := minf(s * 1.9, size.x - 80.0)
	var r := Rect2(c.x - w * 0.5, c.y - 20, w, 40)
	_round(r.grow(9), Color(0.07, 0.05, 0.08, 0.88), 26)
	_round(r, Color("35506e"), 18)
	var z := game.cool_zone()
	_round(Rect2(r.position.x + w * (game.cool_goal() - z), r.position.y, w * z * 2.0, 40), Color("6fe07c"), 8)
	var x := r.position.x + w * game.marker
	over.draw_line(Vector2(x, r.position.y - 14), Vector2(x, r.end.y + 14), Color(0.05, 0.04, 0.06), 16.0, true)
	over.draw_line(Vector2(x, r.position.y - 11), Vector2(x, r.end.y + 11), Color.WHITE, 9.0, true)

func _marks(c: Vector2, s: float) -> void:
	var m := WeaponGame.mark(game.quality())
	var y := c.y + s * 0.5 + 34.0
	for i in 3:
		_star(Vector2(c.x + (i - 1) * 62.0, y), 27.0, Color("ffc62e") if i < m else Color(0.15, 0.12, 0.16, 0.75))
	word(Vector2(c.x, y + 66.0), BT.t("mark.%d" % m), 36, STARS[m])

func _star(c: Vector2, r: float, color: Color) -> void:
	for pass_ in 2:
		var pts := PackedVector2Array()
		var q := r + (6.0 if pass_ == 0 else 0.0)
		for i in 10:
			var a := -PI * 0.5 + i * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (q if i % 2 == 0 else q * 0.48))
		over.draw_colored_polygon(pts, Color(0.1, 0.06, 0.08, 0.9) if pass_ == 0 else color)

func _round(r: Rect2, color: Color, corner: int) -> void:
	over.draw_style_box(BTUI.box(color, corner, 0), r)

func prompt_text() -> String:
	var old := ".stone" if game.age_of(game.piece) == 0 else ""
	match game.step:
		WeaponGame.POUR: return BT.t("step.pour" + old) if not game.holding else BT.t("step.pour.info")
		WeaponGame.HAMMER: return "%s · %s" % [BT.t("step.hammer" + old), BT.t("step.hammer.info")]
		WeaponGame.COOL: return "%s · %s" % [BT.t("step.cool" + old), BT.t("step.cool.info")]
	return BT.t("step.next")

func _prompt() -> void:
	var t := prompt_text()
	var fs := 28
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(size.x * 0.5 - w * 0.5 - 26, size.y - 92, w + 52, 54)
	_round(r, Color(0.1, 0.06, 0.08, 0.86), 27)
	over.draw_string(font, r.position + Vector2(26, 37), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff2d8"))
