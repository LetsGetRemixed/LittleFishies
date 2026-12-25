extends Control

const Portrait = preload("res://fish/portrait.gd")
const Catalog = preload("res://fish/catalog.gd")
const Title = preload("res://art/Lilita.ttf")
const INK := Color("503932")
const MUTED := Color("79614e")
const TEAL := Color("306d68")
const SEA := Color("8ed9c2")
const CREAM := Color("fff6db")
const PAPER := Color("fff9e6")
const SAND := Color("f5e7c7")
const GOLD := Color("ffc953")
const CORAL := Color("ff9a72")
const SHADE := Color("244c5159")
var body := FontVariation.new()


func _init():
	size = Vector2(1440, 810)
	mouse_filter = MOUSE_FILTER_IGNORE
	body.base_font = preload("res://art/Nunito.ttf")
	body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 800.0}


func place(parent: Node, c: Control, x: float, y: float, w: float, h: float):
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func clear():
	for child in get_children():
		remove_child(child)
		child.queue_free()


func style(bg: Color, r: int, border: int = 0, outline: Color = INK, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(border)
	s.border_color = outline
	s.set_corner_radius_all(r)
	s.corner_detail = 14
	if shadow > 0:
		s.shadow_color = Color("39281c63")
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow)
	return s


func box(
	p: Node,
	x: float,
	y: float,
	w: float,
	h: float,
	color: Color = CREAM,
	r := 18,
	border := 0,
	outline := INK,
	shadow := 0
) -> Panel:
	var c: Panel = place(p, Panel.new(), x, y, w, h)
	c.add_theme_stylebox_override("panel", style(color, r, border, outline, shadow))
	return c


func label(
	p: Node,
	caption: String,
	x: float,
	y: float,
	w: float,
	h: float,
	px: int,
	color := INK,
	title := false,
	align := HORIZONTAL_ALIGNMENT_CENTER,
	outline := 0
) -> Label:
	var c: Label = place(p, Label.new(), x, y, w, h)
	c.add_theme_font_override("font", Title if title else body)
	c.add_theme_font_size_override("font_size", px)
	c.add_theme_color_override("font_color", color)
	if outline:
		c.add_theme_constant_override("outline_size", outline)
		c.add_theme_color_override("font_outline_color", Color("294c50"))
		c.add_theme_color_override("font_shadow_color", Color("18444688"))
		c.add_theme_constant_override("shadow_offset_y", 3)
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.horizontal_alignment = align
	c.text = caption
	return c


func icon(p: Node, key: String, x: float, y: float, dim: float) -> TextureRect:
	var c: TextureRect = place(p, TextureRect.new(), x, y, dim, dim)
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.texture = load("res://art/" + key + ".svg")
	return c


func portrait(p: Node, id: int, x: float, y: float, w: float, h: float, hidden_fish := false) -> Control:
	var c = Portrait.new()
	c.fish_id = id
	c.silhouette = hidden_fish
	place(p, c, x, y, w, h)
	return c


func knob(color: Color, dim := 22) -> ImageTexture:
	var img := Image.create(dim, dim, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := dim * 0.5
	var inner := r - 1.0
	for y in dim:
		for x in dim:
			if Vector2(x + 0.5 - r, y + 0.5 - r).length() <= inner:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)


func slider(
	p: Node,
	x: float,
	y: float,
	w: float,
	h: float,
	value: float,
	changed: Callable
) -> HSlider:
	var s: HSlider = place(p, HSlider.new(), x, y, w, h)
	s.mouse_filter = MOUSE_FILTER_STOP
	s.focus_mode = FOCUS_ALL
	s.min_value = 0
	s.max_value = 100
	s.step = 1
	s.value = value
	s.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var track := style(SAND, 8, 2, INK)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", style(SEA, 8))
	s.add_theme_stylebox_override("grabber_area_highlight", style(SEA.lightened(.12), 8))
	s.add_theme_icon_override("grabber", knob(INK))
	s.add_theme_icon_override("grabber_highlight", knob(Color("95502b")))
	if changed.is_valid():
		s.value_changed.connect(changed)
	return s


func button(
	p: Node,
	caption: String,
	x: float,
	y: float,
	w: float,
	h: float,
	cb: Callable,
	bg := CREAM,
	px := 23,
	r := 20,
	disabled := false
) -> Button:
	var c: Button = place(p, Button.new(), x, y, w, h)
	c.mouse_filter = MOUSE_FILTER_STOP
	c.focus_mode = FOCUS_NONE
	c.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	c.disabled = disabled
	c.add_theme_stylebox_override("normal", style(bg, r, 3, INK, 3))
	c.add_theme_stylebox_override("hover", style(bg.lightened(.25), r, 3, Color("95502b"), 4))
	c.add_theme_stylebox_override("pressed", style(bg.darkened(.08), r, 3, INK, 1))
	c.add_theme_stylebox_override("disabled", style(Color("eadfc4"), r, 2, Color("cabb9b")))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		c.add_theme_color_override(k, INK)
	c.add_theme_color_override("font_disabled_color", Color("927e6a"))
	c.add_theme_font_override("font", Title)
	c.add_theme_font_size_override("font_size", px)
	c.text = caption
	c.pivot_offset = c.size * .5
	if cb.is_valid():
		c.pressed.connect(cb)
	if not disabled:
		c.mouse_entered.connect(func(): c.scale = Vector2.ONE * 1.035)
		c.mouse_exited.connect(func(): c.scale = Vector2.ONE)
	return c


func stars(p: Node, num: int, cx: float, y: float, sz: int):
	for i in range(5):
		var a := icon(p, "star", cx + (i - 2.5) * sz, y, sz)
		if i >= num:
			a.modulate = Color(.7, .71, .75, .29)


func coin(p: Node, amount: int, x: float, y: float):
	box(p, x, y, 144, 57, CREAM, 30, 3, INK, 3)
	icon(p, "coin", x + 9, y + 7, 43)
	label(p, str(amount), x + 50, y, 85, 55, 26 if amount < 100000 else 19, INK, true)


func window(title: String, symbol: String, w: float, h: float, close: Callable) -> Panel:
	box(self, 0, 0, 1440, 810, Color("14374282"), 0)
	var p = box(self, (1440 - w) / 2, (810 - h) / 2, w, h, CREAM, 36, 4, INK, 7)
	box(p, 13, 13, w - 26, h - 26, Color.TRANSPARENT, 26, 2, Color("e4c997"))
	if symbol != "":
		icon(p, symbol, 34, 25, 56)
	label(p, title, 102, 25, w - 200, 56, 39, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	var b = button(p, "", w - 83, 29, 48, 48, close, CORAL, 20, 24)
	icon(b, "close", 8, 8, 32)
	return p


func amount(p: Node, num: int, x: float, y: float):
	icon(p, "coin", x, y + 4, 32)
	label(p, str(num), x + 37, y, 100, 40, 26, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
