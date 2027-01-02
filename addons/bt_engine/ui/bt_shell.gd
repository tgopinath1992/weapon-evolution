class_name BTShell
extends Control
## The screen most of our small games share: a stage, a sheet with tabs, cards,
## pop-ups, messages, settings and saving. A game extends this and fills the
## functions marked "Override".
##
## Texts come from localization: tab.<id>, set.<key>, ui.on, ui.off, ui.ok, ui.cancel,
## ui.max, more.settings, more.reset, more.version, reset.info, reset.yes.

var tabs: Array = ["more"]
var tab_icons := {}
## Share of a tall screen given to the stage.
var stage_share := 0.5
var save_name := "game"
var save_version := 1
var offline_cap := 8.0 * 3600.0
var option_keys: Array = ["haptics", "reduced_motion", "high_contrast", "large_text"]
var colors := {
	"paper": Color("efe0c4"), "card": Color("fffaf0"), "ink": Color("33211a"), "soft": Color("76594a"),
	"line": Color("dcc6a0"), "accent": Color("c94f0c"), "good": Color("2c7a45"), "night": Color("1a1210"), "bad": Color("a3200f"),
}
var tab := ""
var stage: Control
var hud: Control
var sheet: PanelContainer
var list: VBoxContainer
var live: Array[Callable] = []
var heading: Font
var save: BTSave
var _c := {}
var _scroll: ScrollContainer
var _tab_buttons := {}
var _badges := {}
var _overlay: Control
var _queue: Array[Callable] = []
var _ui_wait := 0.0
var _save_wait := 10.0
var _wall := 0.0
var _save_enabled := true
var _started := false

# --- Override ---------------------------------------------------------------

func _new_game() -> void: pass
func _load_game(_data: Dictionary) -> void: pass
func _save_game() -> Dictionary: return {}
func _make_stage() -> Control: return Control.new()
func _make_hud() -> void: pass
func _layout_hud(_inset: float) -> void: pass
func _fill_tab(_id: String) -> void: pass
func _tick(_delta: float) -> void: pass
func _update() -> void: pass
func _came_back(_seconds: float) -> void: pass
func _key(_code: Key) -> void: pass

# --- Start ------------------------------------------------------------------

## Call at the end of the game's own _ready.
func start() -> void:
	save = BTSave.new("user://%s.json" % save_name, save_version)
	_save_enabled = DisplayServer.get_name() != "headless" and not OS.has_environment("BT_GALLERY")
	tab = tabs[0]
	_new_game()
	var data := save.read() if _save_enabled else {}
	if not data.is_empty():
		_load_game(data)
	_started = true
	build()
	_wall = Time.get_unix_time_from_system()
	var away := BTOffline.elapsed(float(data.get("time", 0.0)), _wall, offline_cap)
	if away >= 60.0:
		_came_back(away)
	BT.settings.changed.connect(_setting_changed)
	resized.connect(layout)
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)

func col(id: String) -> Color:
	return _c[id]

func build() -> void:
	BTUI.clear(self)
	live.clear()
	_overlay = null
	_c = colors.duplicate()
	if BT.settings.get_value("high_contrast"):
		_c.merge({"paper": Color.WHITE, "card": Color.WHITE, "ink": Color.BLACK, "soft": Color("2b2b2b"), "line": Color("8a8a8a")}, true)
	get_window().content_scale_factor = 1.14 if BT.settings.get_value("large_text") else 1.0
	var base: Font = load("res://assets/fonts/BalooThambi2.ttf")
	heading = BTUI.weight(base, 800)
	theme = Theme.new()
	theme.default_font = BTUI.weight(base, 600)
	theme.default_font_size = 24
	stage = _make_stage()
	stage.clip_contents = true
	add_child(stage)
	hud = Control.new()
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	_make_hud()
	sheet = PanelContainer.new()
	add_child(sheet)
	_build_sheet()
	layout()
	open_tab(tab)
	_update()

func _build_sheet() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	sheet.add_child(v)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 14
	v.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.mouse_filter = MOUSE_FILTER_PASS
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	_scroll.add_child(pad)
	list = VBoxContainer.new()
	list.mouse_filter = MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 12)
	pad.add_child(list)
	var bar := PanelContainer.new()
	var bs := BTUI.box(col("card"), 0, 6)
	bs.border_width_top = 2
	bs.border_color = col("line")
	bar.add_theme_stylebox_override("panel", bs)
	v.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	for id in tabs:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		b.icon = load("res://assets/" + tab_icons[id])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = BT.t("tab." + id)
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(open_tab.bind(id))
		row.add_child(b)
		_tab_buttons[id] = b
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", BTUI.box(col("accent"), 9, 0, 3, col("card")))
		dot.size = Vector2(20, 20)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.visible = false
		b.add_child(dot)
		b.resized.connect(func() -> void: dot.position = Vector2(b.size.x * 0.5 + 22, 6))
		_badges[id] = dot

func layout() -> void:
	if stage == null:
		return
	var inset := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile"):
		var k := size.y / maxf(get_window().size.y, 1.0)
		var safe := DisplayServer.get_display_safe_area()
		inset = safe.position.y * k
		bottom = maxf(get_window().size.y - safe.end.y, 0.0) * k
	var style := BTUI.box(col("paper"), 0, 0)
	if size.x > size.y * 1.05:
		var pw := clampf(size.x * 0.36, 560.0, 740.0)
		stage.position = Vector2.ZERO
		stage.size = Vector2(size.x - pw, size.y)
		sheet.position = Vector2(size.x - pw, 0)
		sheet.size = Vector2(pw, size.y)
	else:
		var h := roundf(size.y * stage_share)
		stage.position = Vector2.ZERO
		stage.size = Vector2(size.x, h + 26)
		sheet.position = Vector2(0, h)
		sheet.size = Vector2(size.x, size.y - h)
		style.corner_radius_top_left = 28
		style.corner_radius_top_right = 28
	style.content_margin_bottom = bottom
	sheet.add_theme_stylebox_override("panel", style)
	hud.size = stage.size
	_layout_hud(inset)
	if _overlay:
		_overlay.size = size

func _process(delta: float) -> void:
	if not _started:
		return
	var now := Time.get_unix_time_from_system()
	var away := now - _wall
	_wall = now
	if away > 30.0:
		if away >= 60.0:
			_came_back(minf(away, offline_cap))
	elif _overlay == null:
		_tick(minf(delta, 0.25))
	_ui_wait -= delta
	if _ui_wait <= 0.0:
		_ui_wait = 0.1
		_update()
		for f in live:
			f.call()
	if _overlay == null and not _queue.is_empty():
		(_queue.pop_front() as Callable).call()
	_save_wait -= delta
	if _save_wait <= 0.0:
		store()

# --- Sheet pieces -----------------------------------------------------------

func open_tab(id: String) -> void:
	var same := tab == id
	tab = id
	for t in tabs:
		var on: bool = t == id
		var b: Button = _tab_buttons[t]
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, BTUI.box(col("line") if on else Color.TRANSPARENT, 18, 6))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, col("ink") if on else col("soft"))
	BTUI.clear(list)
	live.clear()
	_fill_tab(id)
	for f in live:
		f.call()
	if not same:
		_scroll.scroll_vertical = 0

func badge(id: String, on: bool) -> void:
	_badges[id].visible = on

func title(text: String, font_size: int, color: Color, wrap := false) -> Label:
	var l := BTUI.label(text, font_size, color, wrap)
	l.add_theme_font_override("font", heading)
	return l

func dark_panel(pad := 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", BTUI.box(Color(col("night"), 0.82), 22, pad))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p

func card(into: Control = null) -> HBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", BTUI.box(col("card"), 20, 12, 2, col("line")))
	(into if into else list).add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_PASS
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	return h

## Adds a title and a smaller line under it. Returns both labels.
func words(h: HBoxContainer, heading_text: String, info := "") -> Array:
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	var t := title(heading_text, 26, col("ink"), true)
	v.add_child(t)
	var s := BTUI.label(info, 22, col("soft"), true)
	v.add_child(s)
	return [t, s]

func side_button(h: HBoxContainer, text: String, face: Color, action: Callable, icon: Texture2D = null) -> Button:
	var b := BTUI.button(text, face, Color.WHITE, 24)
	b.custom_minimum_size = Vector2(168, 78)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.icon = icon
	b.add_theme_constant_override("icon_max_width", 34)
	b.add_theme_color_override("font_disabled_color", col("soft"))
	b.pressed.connect(action)
	h.add_child(b)
	return b

func bounce(b: Control) -> void:
	if not BT.motion():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * 1.07, 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.12)

func fill_settings() -> void:
	list.add_child(title(BT.t("more.settings"), 26, col("ink")))
	for key in ["sound", "music"]:
		_option(BT.t("set." + key), "%d%%" % roundi(float(BT.settings.get_value(key)) * 100), func() -> void:
			var v := float(BT.settings.get_value(key)) + 0.25
			BT.settings.set_value(key, 0.0 if v > 1.01 else minf(snappedf(v, 0.25), 1.0)))
	for key in option_keys:
		_option(BT.t("set." + key), BT.t("ui.on") if BT.settings.get_value(key) else BT.t("ui.off"), func() -> void:
			BT.settings.set_value(key, not BT.settings.get_value(key)))
	var r := BTUI.button(BT.t("more.reset"), col("card"), col("bad"), 22)
	r.pressed.connect(ask_reset)
	list.add_child(r)
	list.add_child(BTUI.label(BT.t("more.version", {"v": ProjectSettings.get_setting("application/config/version")}), 18, col("soft"), true))

func _option(name_text: String, value: String, action: Callable) -> void:
	var h := card()
	var l := BTUI.label(name_text, 24, col("ink"), true)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(l)
	var b := BTUI.button(value, col("line"), col("ink"), 22)
	b.custom_minimum_size = Vector2(150, 64)
	b.accessibility_name = name_text + ": " + value
	b.pressed.connect(action)
	h.add_child(b)

func _setting_changed(key: String) -> void:
	if key in ["language", "high_contrast", "large_text"]:
		build.call_deferred()
	elif tab == "more":
		open_tab.call_deferred("more")

# --- Pop-ups and messages ---------------------------------------------------

## Show a pop-up as soon as no other one is open.
func later(action: Callable) -> void:
	_queue.append(action)

func is_busy() -> bool:
	return _overlay != null or not _queue.is_empty()

## Each button is [text, colour name, Callable or null].
func popup(art: Texture2D, small: String, heading_text: String, text: String, buttons: Array = [], art_size := 220.0) -> void:
	close_popup()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(col("night"), 0.72)
	_overlay.size = size
	add_child(_overlay)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(PRESET_FULL_RECT)
	_overlay.add_child(mid)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = minf(size.x - 60, 580)
	p.add_theme_stylebox_override("panel", BTUI.box(col("card"), 34, 28))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	if art:
		v.add_child(BTUI.icon(art, art_size))
	for part in [[small, 22, "accent", false], [heading_text, 36, "ink", true], [text, 25, "soft", false]]:
		if part[0] == "":
			continue
		var l: Label = title(part[0], part[1], col(part[2]), true) if part[3] else BTUI.label(part[0], part[1], col(part[2]), true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if buttons.is_empty():
		buttons = [[BT.t("ui.ok"), "accent", null]]
	var first: Button = null
	for b in buttons:
		var quiet: bool = b[1] == "line"
		var btn := BTUI.button(b[0], col(b[1]), col("ink") if quiet else Color.WHITE, 25)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void:
			close_popup()
			if b[2] is Callable:
				b[2].call())
		v.add_child(btn)
		if first == null:
			first = btn
	first.grab_focus.call_deferred(true)
	if BT.motion():
		p.scale = Vector2.ONE * 0.9
		p.modulate.a = 0.0
		p.resized.connect(func() -> void: p.pivot_offset = p.size * 0.5)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 1.0, 0.15)

func close_popup() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null

func toast(text: String, icon: Texture2D = null) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BTUI.box(col("good"), 24, 14))
	var h := HBoxContainer.new()
	if icon:
		h.add_child(BTUI.icon(icon, 34))
	h.add_child(BTUI.label(text, 23, Color.WHITE))
	p.add_child(h)
	p.set_meta("toast", true)
	hud.add_child(p)
	p.reset_size()
	p.position = Vector2((stage.size.x - p.size.x) * 0.5, stage.size.y * 0.235)
	var tw := p.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

func ask_reset() -> void:
	popup(null, "", BT.t("more.reset"), BT.t("reset.info"), [[BT.t("ui.cancel"), "line", null], [BT.t("reset.yes"), "bad", func() -> void:
		save.erase()
		_queue.clear()
		_new_game()
		tab = tabs[0]
		build()]])

# --- Keys and lifecycle -----------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).keycode
	if _overlay:
		return
	if code >= KEY_1 and code < KEY_1 + tabs.size():
		open_tab(tabs[code - KEY_1])
	else:
		_key(code)

func store() -> void:
	_save_wait = 10.0
	if _save_enabled and _started:
		var data := _save_game()
		data["time"] = Time.get_unix_time_from_system()
		if not save.write(data):
			push_warning("Could not save: " + save.last_error)

func _notification(what: int) -> void:
	if not _started:
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST:
			store()
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			store()
