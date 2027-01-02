class_name BTShell
extends Control
## The screen most of our small games share: a stage, a sheet with tabs, cards,
## pop-ups, messages, settings and saving. A game extends this and fills the
## functions marked "Override".
##
## Texts come from localization: tab.<id>, set.<key>, ui.on, ui.off, ui.ok, ui.cancel,
## ui.max, more.settings, more.reset, more.version, reset.info, reset.yes.
##
## Set `lively` to get a strip with goals, an autopilot and a speed button, and a layer of
## movement over the stage. It needs the texts auto.on, auto.off, auto.label, speed.label,
## goal.take, gift.got and goal.<stat>.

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
const SPEEDS := [1, 2, 4]
var lively := false
var gift_icon := ""
var coin_icon := ""
## See BTGoals. Every stat needs a text goal.<stat> with {n}.
var goal_defs: Array = []
var goals: BTGoals
var air: BTLively
var auto := true
var speed := 1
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
var _auto_wait := 1.0
var _big_wait := 0.0
const BIG_WAIT := 10.0
## With the autopilot on, a pop-up that only says something closes by itself.
const READ_WAIT := 14.0
var _goal_wait := 0.0
var _goal_at := -1.0
var _goal_still := 0.0
var _goal_text: Label
var _goal_bar: ProgressBar
var _goal_button: Button
var _auto_button: Button
var _speed_button: Button
var _gifts := 0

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
## One small piece of work for the autopilot, about three times a second. Leave the big decisions to the player.
func _auto() -> void: pass
## The next big step (a new place, a new age) when it is possible now, or an empty Callable.
## The autopilot leaves it to the player for a while, and then takes it.
func _big() -> Callable: return Callable()
## Coins for one second of play. Goals and surprises pay a multiple of it.
func _worth() -> float: return 1.0
func _stat(id: String) -> float: return get("game").stats.value(id)
func _pay(coins: float) -> void: get("game").wallet.add("coins", coins)

# --- Start ------------------------------------------------------------------

## Call at the end of the game's own _ready.
func start() -> void:
	save = BTSave.new("user://%s.json" % save_name, save_version)
	_save_enabled = DisplayServer.get_name() != "headless" and not OS.has_environment("BT_GALLERY")
	tab = tabs[0]
	_new_game()
	goals = BTGoals.new(goal_defs, _stat)
	var data := save.read() if _save_enabled else {}
	if not data.is_empty():
		_load_game(data)
		var b: Dictionary = data.get("shell", {})
		auto = bool(b.get("auto", true))
		speed = int(b.get("speed", 1)) if int(b.get("speed", 1)) in SPEEDS else 1
		goals = BTGoals.new(goal_defs, _stat)
		goals.from_dict(b.get("goals", {}))
	if lively and _save_enabled:
		Engine.time_scale = speed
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
	if lively:
		_make_air()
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
	if lively:
		_make_strip(v)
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
	if air:
		air.size = stage.size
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
		if lively:
			_lively(delta)
	_ui_wait -= delta
	if _ui_wait <= 0.0:
		_ui_wait = 0.1
		_update()
		if lively:
			_update_strip()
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
		if lively and BT.motion() and is_inside_tree():
			_cards_in()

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
	var tw := b.create_tween().set_ignore_time_scale()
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

# --- Lively -----------------------------------------------------------------

func _make_air() -> void:
	air = BTLively.new()
	air.coin = load("res://assets/" + coin_icon) if coin_icon != "" else load("res://addons/bt_engine/art/coin.webp")
	if gift_icon != "":
		air.gift_art = load("res://assets/" + gift_icon)
	# Pictures for the stores stay free of surprises.
	air.gifts = _save_enabled and gift_icon != ""
	add_child(air)
	air.caught.connect(func(p: Vector2) -> void:
		_gifts = mini(_gifts + 1, 10)
		var v := maxf(_worth(), 0.5) * (60.0 + 10.0 * _gifts)
		_pay(v)
		BT.haptics.pulse(40)
		_sound_good()
		toast(BT.t("gift.got", {"n": BTNumber.short(v)})))

func _sound_good() -> void:
	BT.audio.play("good")

## Coins that fly from a place on the stage to the purse.
func fly_coins(from: Vector2, n := 5) -> void:
	if air:
		air.fly(from, n)

func _input(event: InputEvent) -> void:
	# The surprise floats above everything on the stage, so it is asked first.
	if lively and air and _overlay == null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and air.touch(event.position):
		get_viewport().set_input_as_handled()

func _strip_button(text: String, wide: float, action: Callable) -> Button:
	var b := BTUI.button(text, col("line"), col("ink"), 22)
	b.custom_minimum_size = Vector2(wide, 62)
	b.pressed.connect(action)
	return b

func _make_strip(into: Control) -> void:
	var m := MarginContainer.new()
	for side in ["left", "right", "top"]:
		m.add_theme_constant_override("margin_" + side, 12)
	into.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	m.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	_goal_text = title("", 22, col("ink"), true)
	_goal_text.add_theme_constant_override("line_spacing", -8)
	v.add_child(_goal_text)
	_goal_bar = ProgressBar.new()
	_goal_bar.show_percentage = false
	_goal_bar.max_value = 1.0
	_goal_bar.step = 0.0
	_goal_bar.custom_minimum_size.y = 12
	_goal_bar.add_theme_stylebox_override("background", BTUI.box(col("line"), 6, 0))
	_goal_bar.add_theme_stylebox_override("fill", BTUI.box(col("good"), 6, 0))
	v.add_child(_goal_bar)
	_goal_button = BTUI.button(BT.t("goal.take"), col("good"), Color.WHITE, 22)
	_goal_button.custom_minimum_size = Vector2(128, 62)
	_goal_button.pressed.connect(take_goal)
	h.add_child(_goal_button)
	_auto_button = _strip_button("", 116, func() -> void:
		auto = not auto
		_paint_strip()
		store())
	_auto_button.toggle_mode = false
	h.add_child(_auto_button)
	_speed_button = _strip_button("", 76, func() -> void: set_speed(SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]))
	h.add_child(_speed_button)
	_paint_strip()

func set_speed(n: int) -> void:
	speed = n
	Engine.time_scale = n
	_paint_strip()
	bounce(_speed_button)
	store()

func _paint_strip() -> void:
	for p in [[_auto_button, auto], [_speed_button, speed > 1]]:
		for st in ["normal", "hover", "pressed"]:
			p[0].add_theme_stylebox_override(st, BTUI.box(col("accent") if p[1] else col("line"), 18, 8))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			p[0].add_theme_color_override(c, Color.WHITE if p[1] else col("ink"))
	_auto_button.text = BT.t("auto.on" if auto else "auto.off")
	_auto_button.accessibility_name = BT.t("auto.label") + ": " + _auto_button.text
	_speed_button.text = "%d×" % speed
	_speed_button.accessibility_name = BT.t("speed.label") + ": " + _speed_button.text

func _goal_reward() -> float:
	return maxf(_worth(), 0.5) * (40.0 + 2.0 * mini(goals.number, 40))

func take_goal() -> void:
	if not goals.is_done():
		return
	var v := _goal_reward()
	_pay(v)
	goals.next()
	_goal_wait = 0.0
	_sound_good()
	BT.haptics.pulse(20)
	fly_coins(Vector2(stage.size.x * 0.5, stage.size.y * 0.8), 12)
	_update_strip()
	bounce(_goal_bar)

func _update_strip() -> void:
	if goals.defs.is_empty():
		_goal_text.get_parent().visible = false
		_goal_button.visible = false
		return
	var done := goals.is_done()
	_goal_text.text = BT.t("goal." + goals.def().stat, {"n": BTNumber.short(goals.target())}) + "  +" + BTNumber.short(_goal_reward())
	_goal_bar.value = goals.progress() / maxf(goals.target(), 0.001)
	_goal_button.visible = done

func _lively(delta: float) -> void:
	_goal_wait = _goal_wait + delta if goals.is_done() else 0.0
	# A goal that does not move for three minutes makes way for another one. It comes back later.
	_goal_still += delta
	if not goals.defs.is_empty() and goals.progress() != _goal_at:
		_goal_at = goals.progress()
		_goal_still = 0.0
	if _goal_still > 180.0:
		_goal_still = 0.0
		goals.next()
	if auto:
		# A finished goal waits a moment, so that there is something to see and to tap.
		if _goal_wait > 4.0 * speed:
			take_goal()
		_auto_wait -= delta
		if _auto_wait <= 0.0:
			_auto_wait = 0.35
			_auto()
			var big := _big()
			_big_wait = _big_wait + 0.35 / speed if big.is_valid() else 0.0
			if _big_wait > BIG_WAIT and not is_busy():
				_big_wait = 0.0
				big.call()
	if BT.motion():
		var t := Time.get_ticks_msec() * 0.001
		for id in _badges:
			var d: Panel = _badges[id]
			if d.visible:
				d.pivot_offset = d.size * 0.5
				d.scale = Vector2.ONE * (1.0 + 0.16 * sin(t * 5.0))
		if _goal_button.visible:
			_goal_button.pivot_offset = _goal_button.size * 0.5
			_goal_button.scale = Vector2.ONE * (1.0 + 0.04 * sin(t * 6.0))

func _cards_in() -> void:
	var i := 0
	for c in list.get_children():
		if c is Control and i < 9:
			c.modulate.a = 0.0
			var tw := (c as Control).create_tween().set_ignore_time_scale()
			tw.tween_interval(0.03 * i)
			tw.tween_property(c, "modulate:a", 1.0, 0.16)
			i += 1

## For autopilots: buys the cheapest upgrade when it costs at most this share of the purse.
func auto_buy(levels: BTLevels, share := 0.5) -> bool:
	var wallet: BTWallet = get("game").wallet
	var best := ""
	for id in levels.defs:
		if not levels.is_maxed(id) and (best == "" or levels.next_cost(id) < levels.next_cost(best)):
			best = id
	if best == "" or levels.next_cost(best) > wallet.get_amount(levels.currency(best)) * share:
		return false
	return levels.buy(best, wallet)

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
	if lively and auto and buttons.size() == 1:
		var mine := _overlay
		var tw := p.create_tween().set_ignore_time_scale()
		tw.tween_interval(READ_WAIT)
		tw.tween_callback(func() -> void:
			if mine == _overlay and auto:
				first.pressed.emit())
	if BT.motion():
		p.scale = Vector2.ONE * 0.9
		p.modulate.a = 0.0
		p.resized.connect(func() -> void: p.pivot_offset = p.size * 0.5)
		var tw := p.create_tween().set_parallel().set_ignore_time_scale()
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
	var tw := p.create_tween().set_ignore_time_scale()
	tw.tween_interval(2.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

func ask_reset() -> void:
	popup(null, "", BT.t("more.reset"), BT.t("reset.info"), [[BT.t("ui.cancel"), "line", null], [BT.t("reset.yes"), "bad", func() -> void:
		save.erase()
		_queue.clear()
		_new_game()
		goals = BTGoals.new(goal_defs, _stat)
		tab = tabs[0]
		build()]])

# --- Keys and lifecycle -----------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).keycode
	if _overlay:
		return
	if lively and code == KEY_A:
		_auto_button.pressed.emit()
	elif lively and code == KEY_S:
		_speed_button.pressed.emit()
	elif code >= KEY_1 and code < KEY_1 + tabs.size():
		open_tab(tabs[code - KEY_1])
	else:
		_key(code)

func store() -> void:
	_save_wait = 10.0
	if _save_enabled and _started:
		var data := _save_game()
		if lively:
			data["shell"] = {"auto": auto, "speed": speed, "goals": goals.to_dict()}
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
