class_name BTStage3D
extends Control
## A stage with a real 3D scene that the player can turn. Drag to turn, pinch or wheel to come
## closer. Games fill it every frame with put(), like drawing, and draw words over it in _over().

signal turned

## World size that always has to fit, and the height the camera looks at.
var fit := Vector2(10, 9)
var target := Vector3(0, 1, 0)
var yaw := 0.5
var pitch := 0.55
var pitch_min := 0.12
var pitch_max := 1.35
var zoom := 1.0
var zoom_min := 0.55
var zoom_max := 1.35
## Radians in a second while nobody touches, or 0. With swing it turns to and fro instead.
var idle_turn := 0.05
var idle_swing := 0.0
## Moves the picture up (below 0) to make room for buttons, as part of the height.
var lift := 0.0
var font: Font
var view := SubViewport.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var toy := ShaderMaterial.new()
var sky := ShaderMaterial.new()
var over := Control.new()
var has_turned := false
var _pic := TextureRect.new()
var _dome := MeshInstance3D.new()
var _models := {}
var _crowd := {}
var _still := {}
var _clock := 0.0
var _fingers := {}
var _pressed := false
var _drag := false
var _own := false
var _from := Vector2.ZERO
var _last := Vector2.ZERO
var _held := 0.0
var _speed := 0.0
var _rest := 9.0
var _swing := 0.0
var _sharp := 1.0
var _slow := 0.0
var _float: Array = []
var _bits: Array = []

# ---- to override ----
## Put everything that moves. Called once a frame.
func _scene(_real: float) -> void: pass
## Draw on `over`: words, rings and buttons above the 3D picture.
func _over() -> void: pass
## A short touch.
func _tap(_at: Vector2) -> void: pass
## True when the finger took something, so that dragging moves it and does not turn the view.
func _grab(_at: Vector2) -> bool: return false
func _carry(_at: Vector2) -> void: pass
func _let_go(_at: Vector2) -> void: pass
## The finger rests without moving; called about seven times a second.
func _hold(_at: Vector2) -> void: pass

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_pic.mouse_filter = MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_pic)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(64, 64)
	add_child(view)
	_pic.texture = view.get_texture()
	cam.fov = 34.0
	cam.near = 0.3
	cam.far = 400.0
	view.add_child(cam)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_opacity = 0.72
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	view.add_child(sun)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var w := WorldEnvironment.new()
	w.environment = env
	view.add_child(w)
	toy.shader = load("res://addons/bt_engine/three/toy.gdshader")
	sky.shader = load("res://addons/bt_engine/three/sky.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 150.0
	ball.height = 300.0
	ball.radial_segments = 24
	ball.rings = 12
	_dome.mesh = ball
	_dome.material_override = sky
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(_dome)
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.set_anchors_preset(PRESET_FULL_RECT)
	over.draw.connect(_draw_over)
	add_child(over)
	light(Vector3(-50, 35, 0), Color("fff0d4"), 0.74, Color("c2d6f0"), 0.43)
	air(Color("3f8fdc"), Color("cfeaff"), Color("7fb0c8"))

func models(path: String) -> void:
	_models.merge(BTModels.read(path), true)

## Sun: direction in degrees, colour and strength; then the light from everywhere.
func light(turn: Vector3, color: Color, energy: float, around: Color, around_energy: float) -> void:
	sun.rotation_degrees = turn
	sun.light_color = color
	sun.light_energy = energy
	env.ambient_light_color = around
	env.ambient_light_energy = around_energy
	sky.set_shader_parameter("sun_dir", sun.basis.z)
	sky.set_shader_parameter("sun_color", color)

func air(high: Color, low: Color, under: Color, clouds := 0.6, stars := 0.0) -> void:
	for p in {"high": high, "low": low, "under": under}:
		sky.set_shader_parameter(p, {"high": high, "low": low, "under": under}[p])
	sky.set_shader_parameter("clouds", clouds)
	sky.set_shader_parameter("stars", stars)

func _holder(id: String, cast := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _models[id]
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = toy
	n.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(n)
	return n

static func _pack(to: PackedFloat32Array, t: Transform3D, act: Color, tint: Color) -> void:
	var b := t.basis
	to.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, tint.r, tint.g, tint.b, 1.0, act.r, act.g, act.b, act.a]))

func put_t(id: String, t: Transform3D, act := Color(0, 0, 0, 0), tint := Color.WHITE) -> void:
	if not _crowd.has(id):
		if not _models.has(id):
			push_error("No model " + id)
			return
		_crowd[id] = {"node": _holder(id), "buf": PackedFloat32Array(), "cap": 0}
	_pack(_crowd[id].buf, t, act, tint)

## Shows a model in this frame. act = (phase, how much it walks, light from inside, bend).
func put(id: String, at: Vector3, turn := 0.0, grow := 1.0, act := Color(0, 0, 0, 0), tint := Color.WHITE) -> void:
	put_t(id, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * grow), at), act, tint)

## Scenery that never moves: set once, then keep() shows it.
func still(id: String, at: Vector3, turn := 0.0, grow := 1.0, tint := Color.WHITE) -> void:
	still_t(id, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * grow), at), tint)

func still_t(id: String, t: Transform3D, tint := Color.WHITE) -> void:
	if not _still.has(id):
		_still[id] = {"node": _holder(id), "buf": PackedFloat32Array(), "cap": 0}
	_pack(_still[id].buf, t, Color(fmod(t.origin.x * 3.7 + t.origin.z * 5.1, TAU), 0, 0, 0), tint)

## A rounded slab: middle of its top, size and colour. For floors, roads and water.
func slab(at: Vector3, wide: Vector3, tint: Color) -> void:
	still_t("slab", Transform3D(Basis.from_scale(wide), at), tint)

func keep() -> void:
	_flush(_still)

func clear_still() -> void:
	for id in _still:
		_still[id].buf.clear()

static func _flush(all: Dictionary) -> void:
	for id in all:
		var c: Dictionary = all[id]
		var buf: PackedFloat32Array = c.buf
		@warning_ignore("integer_division")
		var n := buf.size() / 20
		var mm: MultiMesh = c.node.multimesh
		c.node.visible = n > 0
		if n > 0:
			if n > c.cap:
				c.cap = ceili(n / 8.0) * 8
				mm.instance_count = c.cap
			buf.resize(c.cap * 20)
			mm.buffer = buf
			mm.visible_instance_count = n
		c.buf = PackedFloat32Array()

# ---- camera and places ----
func _aim(real: float) -> void:
	var tall := maxf(size.y, 1.0)
	var aspect := maxf(size.x, 1.0) / tall
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var dist := maxf(fit.y * 0.5 / half, fit.x * 0.5 / (half * aspect)) * zoom
	pitch = clampf(pitch, pitch_min, pitch_max)
	var y := yaw + sin(_swing * 0.35) * idle_swing
	var back := Vector3(sin(y) * cos(pitch), sin(pitch), cos(y) * cos(pitch))
	cam.look_at_from_position(target + back * dist, target)
	cam.v_offset = lift * dist * half * 2.0
	cam.far = maxf(dist * 3.0, 320.0)
	_dome.position = cam.position
	sun.directional_shadow_max_distance = dist + maxf(fit.x, fit.y)
	if real > 0.0:
		_rest += real
		if not _pressed:
			yaw -= _speed * real
			_speed = move_toward(_speed * (1.0 - minf(real * 2.5, 1.0)), 0.0, real * 0.05)
		if _rest > 2.5 and BT.motion():
			var k := clampf((_rest - 2.5) * 0.5, 0.0, 1.0)
			yaw += idle_turn * real * k
			_swing += real * k

## Where a place of the world is on the stage.
func spot(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * size / Vector2(view.size) if cam.is_inside_tree() else Vector2.ZERO

## True for things between the player and the middle of the scene, like a passing cloud.
func hides(p: Vector3) -> bool:
	return (p - target).dot(cam.basis.z) > 2.0

func in_front(p: Vector3) -> bool:
	return not cam.is_position_behind(p)

## How many points of the stage one unit of the world has at this place.
func scale_at(p: Vector3) -> float:
	return spot(p).distance_to(spot(p + cam.basis.x))

func ray(at: Vector2) -> Array:
	var q := at * Vector2(view.size) / size
	return [cam.project_ray_origin(q), cam.project_ray_normal(q)]

## The place on level ground under a touch.
func ground(at: Vector2, y := 0.0) -> Vector3:
	var r := ray(at)
	var d: Vector3 = r[1]
	var o: Vector3 = r[0]
	if d.y > -0.001:
		return Vector3(INF, y, INF)
	return o + d * ((y - o.y) / d.y)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_clock += real
	var keys := Input.get_axis("ui_left", "ui_right") if get_viewport().gui_get_focus_owner() == null else 0.0
	if keys != 0.0:
		turn(keys * real * 1.6, 0.0)
	_fit_view(real)
	_aim(real)
	toy.set_shader_parameter("clock", _clock if BT.motion() else 0.0)
	sky.set_shader_parameter("clock", _clock if BT.motion() else 0.0)
	if _pressed and not _drag and not _own and _fingers.size() < 2:
		_held += real
		if _held > 0.25:
			_held = 0.11
			_hold(_last)
	for f in _float:
		f.t += real
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
	for b in _bits:
		b.t += real * 1.3
		b.p += b.v * real
		b.v.y -= b.g * real
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < 1.0)
	_scene(real)
	if _models.has("bit"):
		for b in _bits:
			put("bit", b.p, b.t * 5.0, b.s * (1.0 - b.t), Color(0, 0, 0.35, 0), b.c)
	_flush(_crowd)
	over.queue_redraw()

func _fit_view(real: float) -> void:
	var k := 1.0
	var win := get_window()
	if win and win.content_scale_size.x > 0:
		k = get_viewport().get_screen_transform().get_scale().x
	# A slow phone gets fewer points and then no shadows, and stays smooth.
	if real > 0.03 and real < 0.3:
		_slow += real
	else:
		_slow = maxf(_slow - real * 0.5, 0.0)
	if _slow > 2.5:
		_slow = 0.0
		if _sharp > 0.6:
			_sharp -= 0.2
		else:
			sun.shadow_enabled = false
	var s := Vector2i((size * clampf(k, 1.0, 2.5) * _sharp).max(Vector2(16, 16)))
	if view.size != s:
		view.size = s

func say(at: Vector3, text: String, color: Color, big := 30) -> void:
	_float.append({"p": at, "text": text, "c": color, "t": 0.0, "s": big, "x": randf_range(-12, 12)})

func burst(at: Vector3, color: Color, n := 12, wide := 2.0, fall := 5.0) -> void:
	if BT.motion():
		for i in n:
			var d := Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)).normalized()
			_bits.append({"p": at, "v": d * wide * randf_range(0.5, 1.3), "t": randf() * 0.2, "c": color, "s": randf_range(0.5, 1.2), "g": fall})

func word(at: Vector2, text: String, s: int, c := Color.WHITE, edge := Color(0.06, 0.07, 0.12)) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var p := Vector2(clampf(at.x - w * 0.5, 6, maxf(size.x - w - 6, 6)), at.y)
	over.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 10, Color(edge, c.a))
	over.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)

func _draw_over() -> void:
	if _clock <= 0.0 or view.size.x < 20:
		return
	_over()
	for f in _float:
		var p := spot(f.p) + Vector2(f.x, -f.t * 74.0)
		word(p, f.text, int(f.s * (1.0 + 3.0 * maxf(0.15 - f.t, 0.0))), Color(f.c, clampf((1.0 - f.t) * 3.0, 0.0, 1.0)))
	if not has_turned and _clock > 1.0 and BT.t("hint.turn") != "hint.turn":
		_turn_hint()

func _turn_hint() -> void:
	var t := BT.t("hint.turn")
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var p := Vector2(size.x * 0.5, size.y * turn_hint_at)
	over.draw_style_box(BTUI.box(Color(0.05, 0.07, 0.12, 0.62), 22, 0), Rect2(p - Vector2(w * 0.5 + 62, 23), Vector2(w + 124, 46)))
	over.draw_string(font, p + Vector2(-w * 0.5, 8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var s := sin(_clock * 3.0) * 5.0 * float(BT.motion())
	for k in [-1.0, 1.0]:
		var q := p + Vector2(k * (w * 0.5 + 34 + s), 0)
		over.draw_polyline(PackedVector2Array([q + Vector2(-5 * k, -9), q + Vector2(5 * k, 0), q + Vector2(-5 * k, 9)]), Color.WHITE, 4.0, true)

## Height of the small "drag to turn" note, as part of the stage.
var turn_hint_at := 0.2

# ---- fingers ----
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		if _fingers.size() > 1:
			_pressed = false
	elif event is InputEventScreenDrag and _fingers.size() > 1 and _fingers.has(event.index):
		var k: Array = _fingers.values()
		var was: Vector2 = k[1] - k[0]
		_fingers[event.index] = event.position
		k = _fingers.values()
		var now: Vector2 = k[1] - k[0]
		if was.length() > 10.0 and now.length() > 10.0:
			zoom = clampf(zoom * was.length() / now.length(), zoom_min, zoom_max)
			turn(was.angle_to(now), 0.0)
	elif event is InputEventMagnifyGesture:
		zoom = clampf(zoom / event.factor, zoom_min, zoom_max)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = clampf(zoom * 0.94, zoom_min, zoom_max)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = clampf(zoom * 1.06, zoom_min, zoom_max)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				press(event.position)
			else:
				release(event.position)
	elif event is InputEventMouseMotion and _pressed and _fingers.size() < 2:
		move(event.position)

func turn(x: float, y: float) -> void:
	yaw -= x
	pitch = clampf(pitch + y, pitch_min, pitch_max)
	_rest = 0.0
	if absf(x) > 0.0 and not has_turned:
		has_turned = true
		turned.emit()

func press(at: Vector2) -> void:
	_pressed = true
	_drag = false
	_held = 0.0
	_speed = 0.0
	_from = at
	_last = at
	_own = _grab(at)

func move(at: Vector2) -> void:
	if not _pressed:
		return
	if not _drag and at.distance_to(_from) > 12.0:
		_drag = true
		_last = at
	if _drag:
		if _own:
			_carry(at)
		else:
			var d := (at - _last) * 3.4 / maxf(minf(size.x, size.y), 200.0)
			turn(d.x, d.y * 0.7)
			_speed = clampf(lerpf(_speed, d.x / maxf(get_process_delta_time() / maxf(Engine.time_scale, 0.01), 0.008), 0.4), -4.0, 4.0)
	_last = at

func release(at: Vector2) -> void:
	if not _pressed:
		return
	_pressed = false
	if _own:
		_let_go(at)
	elif not _drag and _held < 0.25:
		_tap(at)
	_own = false
	_rest = 0.0
