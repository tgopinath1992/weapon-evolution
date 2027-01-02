class_name BTLively
extends Control
## Small movement on top of a stage: drifting leaves, bubbles or sparks, soft light, coins that
## fly to the purse, and a golden surprise that floats by. Draws nothing extra with "less movement".

signal caught(where: Vector2)
signal landed

## What drifts: "leaves", "petals", "bubbles", "sparks", "motes", "snow", "stars" or "".
var kind := "motes"
var color := Color(1.0, 0.95, 0.75)
## Strength of the slow beams of light, 0 to turn them off.
var rays := 0.05
var coin: Texture2D
var gift_art: Texture2D
## Where the coins fly to.
var purse := Vector2(70, 50)
var gift_every := 70.0
var gifts := true
var _bits: Array = []
var _coins: Array = []
var _rings: Array = []
var _gift := {}
var _wait := 35.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 26:
		_bits.append({"p": Vector2(randf(), randf()), "z": randf_range(0.4, 1.0), "s": randf() * TAU})

func fly(from: Vector2, n := 6) -> void:
	if coin == null or not BT.motion():
		return
	for i in mini(n, 90 - _coins.size()):
		_coins.append({"a": from, "b": from + Vector2.from_angle(randf() * TAU) * randf_range(30, 90), "t": -0.05 * i, "s": randf_range(26, 38)})

func ring(at: Vector2, c: Color) -> void:
	if BT.motion():
		_rings.append({"p": at, "c": c, "t": 0.0})

func gift_open() -> bool:
	return not _gift.is_empty()

func bring_gift() -> void:
	if _gift.is_empty() and gift_art:
		_gift = {"t": 0.0, "left": randf() < 0.5}

func gift_place() -> Vector2:
	var u: float = _gift.t / 13.0
	var x := lerpf(-60.0, size.x + 60.0, u if _gift.left else 1.0 - u)
	return Vector2(x, size.y * 0.33 + sin(_gift.t * 1.6) * size.y * 0.06)

## Returns true when the touch caught the surprise.
func touch(at: Vector2) -> bool:
	if _gift.is_empty() or at.distance_to(gift_place()) > 74.0:
		return false
	var p := gift_place()
	_gift = {}
	_wait = gift_every * randf_range(0.8, 1.3)
	ring(p, Color("ffe08a"))
	fly(p, 16)
	caught.emit(p)
	return true

func _process(delta: float) -> void:
	# At high speed the air does not race along with the game.
	var real := delta / maxf(Engine.time_scale, 0.01)
	_time += real
	for b in _bits:
		var v := Vector2.ZERO
		match kind:
			"leaves", "petals": v = Vector2(0.018 * sin(_time + b.s), 0.045)
			"snow": v = Vector2(0.01 * sin(_time + b.s), 0.06)
			"bubbles": v = Vector2(0.008 * sin(_time * 1.5 + b.s), -0.06)
			"sparks": v = Vector2(0.02 * sin(_time * 2.0 + b.s), -0.1)
			"motes": v = Vector2(0.01 * sin(_time * 0.5 + b.s), -0.012)
		b.p += v * b.z * real
		b.p = Vector2(fposmod(b.p.x, 1.0), fposmod(b.p.y, 1.0))
	var down := false
	for c in _coins:
		var before: float = c.t
		c.t += real * 1.5
		if before < 1.0 and c.t >= 1.0:
			down = true
	if down:
		landed.emit()
	_coins = _coins.filter(func(c: Dictionary) -> bool: return c.t < 1.0)
	for r in _rings:
		r.t += real * 1.8
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < 1.0)
	if not _gift.is_empty():
		_gift.t += real
		if _gift.t > 13.0:
			_gift = {}
			_wait = gift_every
	elif gifts:
		_wait -= real
		if _wait <= 0.0:
			bring_gift()
	queue_redraw()

func _draw() -> void:
	if BT.motion():
		if rays > 0.0:
			for i in 4:
				var x := size.x * (0.1 + 0.27 * i + 0.05 * sin(_time * 0.17 + i * 2.1))
				var a := rays * (0.6 + 0.4 * sin(_time * 0.4 + i * 1.7))
				var w := size.x * 0.09
				draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w * 2.6 - size.x * 0.12, size.y * 0.9), Vector2(x - size.x * 0.12, size.y * 0.9)]), PackedColorArray([Color(1, 1, 0.9, a), Color(1, 1, 0.9, a), Color(1, 1, 0.9, 0), Color(1, 1, 0.9, 0)]))
		for b in _bits:
			_bit(b)
		for r in _rings:
			draw_arc(r.p, 20.0 + 110.0 * r.t, 0, TAU, 40, Color(r.c, 1.0 - r.t), 9.0 * (1.0 - r.t) + 1.0, true)
	if not _gift.is_empty():
		var p := gift_place()
		var z := 1.0 + 0.06 * sin(_time * 5.0)
		for i in 10:
			var a := _time * 0.7 + TAU * i / 10.0
			draw_polygon(PackedVector2Array([p, p + Vector2.from_angle(a - 0.12) * 92.0 * z, p + Vector2.from_angle(a + 0.12) * 92.0 * z]), PackedColorArray([Color(1, 0.9, 0.45, 0.7), Color(1, 0.9, 0.45, 0), Color(1, 0.9, 0.45, 0)]))
		draw_circle(p, 50.0 * z, Color(1, 0.96, 0.75, 0.92))
		draw_arc(p, 50.0 * z, 0, TAU, 40, Color("f0a81c"), 6.0, true)
		draw_texture_rect(gift_art, Rect2(p - Vector2(38, 38) * z, Vector2(76, 76) * z), false)
	for c in _coins:
		if c.t < 0.0:
			continue
		var u: float = c.t
		var q: Vector2 = c.a.lerp(c.b, minf(u * 3.0, 1.0)) if u < 0.33 else c.b.lerp(purse, ease((u - 0.33) / 0.67, 2.2))
		var turn := absf(cos(u * 9.0 + c.s))
		draw_texture_rect(coin, Rect2(q - Vector2(c.s * 0.5 * (0.35 + 0.65 * turn), c.s * 0.5), Vector2(c.s * (0.35 + 0.65 * turn), c.s)), false)

func _bit(b: Dictionary) -> void:
	var p: Vector2 = b.p * size
	var edge := clampf(minf(b.p.y, 1.0 - b.p.y) * 7.0, 0.0, 1.0)
	var z: float = b.z
	match kind:
		"leaves", "petals":
			draw_set_transform(p, _time * 0.9 * z + b.s, Vector2(1.0, 0.35 + 0.5 * absf(sin(_time * 1.3 + b.s))))
			draw_colored_polygon(PackedVector2Array([Vector2(-11, 0) * z, Vector2(-3, -6) * z, Vector2(6, -4) * z, Vector2(12, 0) * z, Vector2(6, 4) * z, Vector2(-3, 6) * z]), Color(color, 0.7 * edge))
			draw_set_transform(Vector2.ZERO)
		"bubbles":
			draw_arc(p, 8.0 * z, 0, TAU, 18, Color(color, 0.5 * edge), 1.6, true)
			draw_circle(p + Vector2(-2.5, -2.5) * z, 1.8 * z, Color(1, 1, 1, 0.6 * edge))
		"snow":
			draw_circle(p, 4.0 * z, Color(color, 0.7 * edge))
		"stars":
			var a := 0.35 + 0.6 * absf(sin(_time * 1.4 * z + b.s))
			draw_line(p - Vector2(7, 0) * z, p + Vector2(7, 0) * z, Color(color, a), 1.6, true)
			draw_line(p - Vector2(0, 7) * z, p + Vector2(0, 7) * z, Color(color, a), 1.6, true)
		"sparks":
			draw_circle(p, 3.4 * z, Color(color, (0.5 + 0.5 * sin(_time * 7.0 + b.s)) * edge))
			draw_circle(p, 8.0 * z, Color(color, 0.14 * edge))
		"motes":
			draw_circle(p, 3.0 * z, Color(color, (0.3 + 0.3 * sin(_time * 1.2 + b.s)) * edge))
			draw_circle(p, 7.5 * z, Color(color, 0.1 * edge))

## Draws a picture that bends. The shift is asked for each line of it: 0 is the top (or the left
## side when across is true) and 1 is the other end.
static func bend(on: CanvasItem, t: Texture2D, r: Rect2, shift: Callable, tint := Color.WHITE, across := false, parts := 8) -> void:
	var tints := PackedColorArray([tint, tint, tint, tint])
	var a := 0.0
	var sa: float = shift.call(0.0)
	for i in parts:
		var b := (i + 1.0) / parts
		var sb: float = shift.call(b)
		if across:
			on.draw_primitive(PackedVector2Array([r.position + Vector2(a * r.size.x, sa), r.position + Vector2(b * r.size.x, sb), r.position + Vector2(b * r.size.x, r.size.y + sb), r.position + Vector2(a * r.size.x, r.size.y + sa)]), tints, PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1)]), t)
		else:
			on.draw_primitive(PackedVector2Array([r.position + Vector2(sa, a * r.size.y), r.position + Vector2(r.size.x + sa, a * r.size.y), r.position + Vector2(r.size.x + sb, b * r.size.y), r.position + Vector2(sb, b * r.size.y)]), tints, PackedVector2Array([Vector2(0, a), Vector2(1, a), Vector2(1, b), Vector2(0, b)]), t)
		a = b
		sa = sb
