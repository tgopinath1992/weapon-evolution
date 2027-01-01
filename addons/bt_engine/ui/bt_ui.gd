class_name BTUI
## Small building blocks for touch-friendly game UI. Colours come from the game.

static func box(color: Color, radius := 18, pad := 16, border := 0, border_color := Color.BLACK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.anti_aliasing_size = 1.0
	return s

## A button that looks pressed into its base. PASS lets lists scroll by touch.
static func button(text: String, face: Color, ink: Color, font_size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_size_override("font_size", font_size)
	style_button(b, face, ink)
	return b

static func style_button(b: Button, face: Color, ink: Color) -> void:
	var n := box(face, 16, 12)
	n.border_width_bottom = 6
	n.border_color = face.darkened(0.28)
	var p := n.duplicate() as StyleBoxFlat
	p.border_width_bottom = 2
	p.content_margin_top = 16
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = face.lightened(0.08)
	var d := box(Color(0.25, 0.15, 0.1, 0.12), 16, 12)
	var f := box(Color.TRANSPARENT, 18, 12, 4, Color("2f7de1"))
	f.set_expand_margin_all(3)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_stylebox_override("focus", f)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)

## A weight of a variable font, for example 800 for headings.
static func weight(base: Font, value: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = base
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): value}
	return f

static func label(text: String, size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func bar(fill: Color, track: Color, height := 14) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.0
	p.custom_minimum_size.y = height
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", box(track, height / 2, 0))
	p.add_theme_stylebox_override("fill", box(fill, height / 2, 0))
	return p

static func icon(texture: Texture2D, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
