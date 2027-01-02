class_name WeaponStage
extends Control
## The forge: one piece on the anvil, and the three moments that make it.

## Scene for each age, and the middle of the anvil's top as shares of the picture.
const SCENES := [["cave", 0.49, 0.665], ["smithy", 0.475, 0.665], ["stars", 0.49, 0.61]]
const SCENE_OF := [0, 1, 1, 1, 2, 2]
const STARS := [Color("c9d3e6"), Color("ffffff"), Color("ffe08a"), Color("ffb020")]
signal by_hand
var game: WeaponGame
var font: Font
var _back: Array = []
var _art := {}
var _tool := {}
var _time := 0.0
var _swing := 1.0
var _flash := 0.0
var _word := ""
var _word_col := Color.WHITE
var _word_t := 9.0
var _sparks: Array = []
var _shown := 0.0
var _glow: GradientTexture2D
var _shake := 0.0
var _gain := ""
var _gain_t := 9.0
var _steam: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for s in SCENES:
		_back.append(load("res://assets/places/%s.webp" % s[0]))
	for a in game.cfg.ages:
		for p in a.pieces:
			_art[p] = load("res://assets/pieces/%s.webp" % p)
	for t in ["hammer", "crucible", "barrel"]:
		_tool[t] = load("res://assets/tools/%s.webp" % t)
	_glow = GradientTexture2D.new()
	_glow.gradient = Gradient.new()
	_glow.gradient.set_color(0, Color.WHITE)
	_glow.gradient.set_color(1, Color(1, 1, 1, 0))
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = 128
	_glow.height = 128

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		by_hand.emit()
		if event.pressed:
			press()
		else:
			game.release()

func press() -> void:
	if game.step == WeaponGame.HAMMER and game._rest <= 0.0:
		_swing = 0.0
	game.press()

## Called for each moment, with its score.
func moment(score: float) -> void:
	var n := 2 if score >= 0.95 else (1 if score > 0.35 else 0)
	_word = BT.t("hit.%d" % n)
	_word_col = [Color("ffb9a0"), Color.WHITE, Color("ffe08a")][n]
	_word_t = 0.0
	_flash = 1.0 if n > 0 else 0.3
	_shake = [0.4, 0.7, 1.0][n]
	if game.step == WeaponGame.COOL and BT.motion():
		for i in 22:
			_steam.append({"p": middle() + Vector2(randf_range(-0.35, 0.35), randf_range(-0.1, 0.25)) * big(), "t": -randf() * 0.5, "s": randf_range(0.8, 1.5)})
	if BT.motion():
		for i in 6 + n * 8:
			var a := randf_range(-PI, 0.0)
			_sparks.append({"p": middle(), "v": Vector2(cos(a), sin(a)) * randf_range(140, 460), "t": 0.0})

func _process(delta: float) -> void:
	_time += delta
	_swing = minf(_swing + delta * 5.0, 1.0)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_shake = maxf(_shake - delta * 4.5, 0.0)
	_gain_t += delta
	for s in _steam:
		s.t += delta
	_steam = _steam.filter(func(s: Dictionary) -> bool: return s.t < 1.2)
	_word_t += delta
	_shown = minf(_shown + delta * 3.0, 1.0) if game.step == WeaponGame.DONE else 0.0
	for s in _sparks:
		s.t += delta
		s.v.y += 900.0 * delta
		s.p += s.v * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.t < 0.7)
	queue_redraw()

func _scene() -> Array:
	return SCENES[SCENE_OF[game.age]]

func _view() -> Rect2:
	var t: Texture2D = _back[SCENE_OF[game.age]]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := t.get_size() * k
	return Rect2(Vector2(clampf(size.x * 0.5 - ts.x * _scene()[1], size.x - ts.x, 0.0), size.y - ts.y), ts)

func anvil() -> Vector2:
	var v := _view()
	return v.position + v.size * Vector2(_scene()[1], _scene()[2])

func big() -> float:
	return minf(size.x * 0.44, size.y * 0.4)

func middle() -> Vector2:
	return anvil() - Vector2(0, big() * 0.42)

func earned(coins: float) -> void:
	_gain = "+" + BTNumber.short(coins)
	_gain_t = 0.0

func _draw() -> void:
	var calm := 1.0 if BT.motion() else 0.0
	var view := _view()
	view.position += Vector2(sin(_time * 83.0), cos(_time * 67.0)) * 7.0 * _shake * calm
	draw_texture_rect(_back[SCENE_OF[game.age]], view, false)
	# The fire of the workshop breathes.
	var fire := 0.5 + 0.3 * sin(_time * 5.0) + 0.2 * sin(_time * 11.3)
	draw_texture_rect(_glow, Rect2(Vector2(-size.x * 0.25, size.y * 0.25), size * Vector2(1.5, 1.1)), false, Color(1.0, 0.5, 0.16, 0.1 * fire * calm) if game.age < 4 else Color(0.35, 0.6, 1.0, 0.1 * fire * calm))
	var c := middle() + Vector2(0, 5.0 * _flash * calm)
	var s := big()
	var art: Texture2D = _art[game.piece]
	var hot := Color(3.0, 1.35, 0.5) if game.age < 4 else Color(1.5, 1.6, 3.0)
	match game.step:
		WeaponGame.POUR:
			_pour(c, s, art, hot)
		WeaponGame.HAMMER:
			var left := 1.0 - game.strikes.size() / float(game.strike_count())
			_light(c, s, hot, 0.55 + 0.4 * _flash)
			_put(art, c, s * (1.0 + 0.05 * _flash * calm), Color.WHITE.lerp(hot, 0.25 + 0.75 * left + 0.06 * sin(_time * 7.0) * calm), 0.05 * _flash * calm * (1.0 if game.strikes.size() % 2 else -1.0))
			_rings(c, s)
			_pips(c + Vector2(0, s * 0.72))
			_hammer(c, s)
		WeaponGame.COOL:
			_light(c, s, Color(0.5, 0.8, 1.0), 0.35)
			_put(art, c, s, Color.WHITE.lerp(hot, 0.18))
			_bar(c + Vector2(0, s * 0.66), s)
		WeaponGame.DONE:
			_done(c, s, art)
	for p in _sparks:
		var tail: Vector2 = p.p - p.v * 0.035
		draw_line(tail, p.p, Color(1.0, 0.62, 0.2, 0.7 * (1.0 - p.t / 0.7)), 4.0, true)
		draw_circle(p.p, 5.0 * (1.0 - p.t / 0.7) + 1.0, Color(1.0, 0.85, 0.45, 1.0 - p.t / 0.7))
	for p in _steam:
		if p.t > 0.0:
			var u: float = p.t / 1.2
			var r: float = s * (0.1 + 0.22 * u) * p.s
			draw_texture_rect(_glow, Rect2(p.p - Vector2(r + sin(u * 5.0 + p.s * 9.0) * 14.0, r + u * s * 0.8), Vector2.ONE * r * 2.0), false, Color(0.93, 0.96, 1.0, 0.4 * sin(u * PI)))
	if _gain_t < 1.3:
		_text(_gain, c - Vector2(0, s * 0.66 + _gain_t * 46.0), 46, Color(Color("ffe08a"), 1.0 - smoothstep(0.8, 1.3, _gain_t)))
	if _word_t < 0.7:
		_text(_word, c - Vector2(0, s * 0.5 + 24.0 + _word_t * 50.0), 42, Color(_word_col, 1.0 - smoothstep(0.35, 0.7, _word_t)))
	_prompt()

func _put(t: Texture2D, c: Vector2, s: float, m: Color, turn := 0.0) -> void:
	draw_set_transform(c, turn, Vector2.ONE)
	draw_texture_rect(t, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, m)
	draw_set_transform(Vector2.ZERO)

func _light(c: Vector2, s: float, color: Color, a: float) -> void:
	draw_texture_rect(_glow, Rect2(c - Vector2.ONE * s * 0.95, Vector2.ONE * s * 1.9), false, Color(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0), a))

func _pour(c: Vector2, s: float, art: Texture2D, hot: Color) -> void:
	var f := game.fill
	draw_texture_rect(_glow, Rect2(c - Vector2.ONE * s * 0.8, Vector2.ONE * s * 1.6), false, Color(1, 0.9, 0.7, 0.22))
	_put(art, c, s, Color(0.12, 0.08, 0.08, 0.62))
	if f > 0.0:
		_light(c, s, hot, f * 0.6)
		var tall := art.get_height() * f
		draw_texture_rect_region(art, Rect2(c.x - s * 0.5, c.y + s * 0.5 - s * f, s, s * f), Rect2(0, art.get_height() - tall, art.get_width(), tall), hot)
	# The pot tips while it pours. Flint is only warmed by the fire, so it has none.
	if game.age_of(game.piece) > 0:
		var shake := 0.02 * sin(_time * 30.0) if BT.motion() else 0.0
		_put(_tool.crucible, c + Vector2(-s * 0.78, -s * 0.38), s * 0.62, Color.WHITE, 0.5 + shake if game.holding else 0.0)
	# The gauge.
	var g := Rect2(c.x + s * 0.68, c.y - s * 0.62, 44, s * 1.16)
	_round(g.grow(8), Color(0.07, 0.05, 0.08, 0.85), 24)
	var goal: float = game.cfg.pour_goal
	var z := game.pour_zone()
	draw_rect(Rect2(g.position.x, g.end.y - g.size.y * f, g.size.x, g.size.y * f), Color("ff8a2a") if game.age < 4 else Color("8a9cff"))
	draw_rect(Rect2(g.position.x, g.end.y - g.size.y * (goal + z), g.size.x, g.size.y * z * 2.0), Color(0.45, 0.95, 0.5, 0.6))
	var y := g.end.y - g.size.y * goal
	draw_line(Vector2(g.position.x - 14, y), Vector2(g.end.x + 14, y), Color.WHITE, 5.0, true)

func _rings(c: Vector2, s: float) -> void:
	if game._rest > 0.0:
		return
	var r := s * 0.56
	var near: bool = absf(game.beat - 1.0) <= game.beat_zone()
	draw_arc(c, r, 0, TAU, 72, Color(0.05, 0.04, 0.06, 0.5), 16.0, true)
	draw_arc(c, r, 0, TAU, 72, Color("7ef08a") if near else Color(1, 1, 1, 0.9), 8.0, true)
	var now := r * (1.0 + maxf(1.0 - game.beat, -0.35) * 0.85)
	draw_arc(c, now, 0, TAU, 72, Color("ffd24a"), 9.0, true)

func _pips(c: Vector2) -> void:
	var n := game.strike_count()
	for i in n:
		var p := c + Vector2((i - (n - 1) * 0.5) * 38.0, 0)
		draw_circle(p, 15, Color(0.07, 0.05, 0.08, 0.8))
		if i < game.strikes.size():
			var v: float = game.strikes[i]
			draw_circle(p, 11, Color("ffd24a") if v >= 0.95 else (Color("e8e8f0") if v > 0.35 else Color("c5563c")))

func _hammer(c: Vector2, s: float) -> void:
	var k := 1.0 - absf(_swing * 2.0 - 1.0) if BT.motion() else 0.0
	var hs := s * 0.72
	_put(_tool.hammer, c + Vector2(s * 0.74, -s * 0.42).lerp(Vector2(s * 0.34, -s * 0.16), k), hs, Color.WHITE, lerpf(0.5, -0.5, k))

func _bar(c: Vector2, s: float) -> void:
	var w := minf(s * 1.9, size.x - 80.0)
	var r := Rect2(c.x - w * 0.5, c.y - 20, w, 40)
	_round(r.grow(9), Color(0.07, 0.05, 0.08, 0.88), 26)
	_round(r, Color("35506e"), 18)
	var z := game.cool_zone()
	_round(Rect2(r.position.x + w * (game.cool_goal() - z), r.position.y, w * z * 2.0, 40), Color("6fe07c"), 8)
	var x := r.position.x + w * game.marker
	draw_line(Vector2(x, r.position.y - 14), Vector2(x, r.end.y + 14), Color(0.05, 0.04, 0.06), 16.0, true)
	draw_line(Vector2(x, r.position.y - 11), Vector2(x, r.end.y + 11), Color.WHITE, 9.0, true)
	_put(_tool.barrel, middle() + Vector2(-s * 0.84, s * 0.08), s * 0.55, Color.WHITE)

func _done(c: Vector2, s: float, art: Texture2D) -> void:
	var m := WeaponGame.mark(game.quality())
	var e := 1.0 + 0.2 * sin(_shown * PI) if BT.motion() else 1.0
	if m >= 2:
		for i in 12:
			var a := _time * 0.3 + i * TAU / 12.0
			var d := Vector2(cos(a), sin(a))
			var w := d.orthogonal() * s * 0.09
			draw_colored_polygon([c + d * s * 0.2, c + d * s * 0.95 + w, c + d * s * 0.95 - w], Color(1.0, 0.86, 0.4, 0.22 if m == 2 else 0.36))
	_light(c, s, STARS[m], 0.5)
	_put(art, c, s * e, Color.WHITE)
	var y := c.y + s * 0.5 + 34.0
	for i in 3:
		_star(Vector2(c.x + (i - 1) * 62.0, y), 27.0, Color("ffc62e") if i < m else Color(0.15, 0.12, 0.16, 0.75))
	_text(BT.t("mark.%d" % m), Vector2(c.x, y + 66.0), 36, STARS[m])

func _star(c: Vector2, r: float, color: Color) -> void:
	for pass_ in 2:
		var pts := PackedVector2Array()
		var q := r + (6.0 if pass_ == 0 else 0.0)
		for i in 10:
			var a := -PI * 0.5 + i * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (q if i % 2 == 0 else q * 0.48))
		draw_colored_polygon(pts, Color(0.1, 0.06, 0.08, 0.9) if pass_ == 0 else color)

func _round(r: Rect2, color: Color, corner: int) -> void:
	draw_style_box(BTUI.box(color, corner, 0), r)

func _text(t: String, at: Vector2, fs: int, color: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(clampf(at.x - w * 0.5, 12, maxf(size.x - w - 12, 12)), at.y)
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 13, Color(0.08, 0.04, 0.06, color.a))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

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
	draw_string(font, r.position + Vector2(26, 37), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff2d8"))
