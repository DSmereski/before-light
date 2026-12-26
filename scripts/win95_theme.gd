class_name Win95Theme
extends RefCounted
## Windows 95 theme for the app shell. Bevels are tiny generated nine-patch
## textures because StyleBoxFlat only supports one border colour, and the Win95
## look depends on light top/left edges against dark bottom/right edges.

const SILVER := Color8(192, 192, 192)
const LIGHT := Color8(223, 223, 223)
const SHADOW := Color8(128, 128, 128)
const NAVY := Color8(0, 0, 128)
const TITLE_BLUE := Color8(16, 132, 208)


static func _bevel(fill: Color, tl_out: Color, br_out: Color, tl_in: Color, br_in: Color,
		pad_x: float, pad_y: float) -> StyleBoxTexture:
	var n := 12
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	for i in n:
		img.set_pixel(i, 0, tl_out)
		img.set_pixel(0, i, tl_out)
	for i in range(1, n - 1):
		img.set_pixel(i, 1, tl_in)
		img.set_pixel(1, i, tl_in)
	for i in range(1, n - 1):
		img.set_pixel(i, n - 2, br_in)
		img.set_pixel(n - 2, i, br_in)
	for i in n:
		img.set_pixel(i, n - 1, br_out)
		img.set_pixel(n - 1, i, br_out)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(4)  # past the bevel, so filtering cannot smear it
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func raised(pad_x := 4.0, pad_y := 4.0) -> StyleBoxTexture:
	return _bevel(SILVER, Color.WHITE, Color.BLACK, LIGHT, SHADOW, pad_x, pad_y)


static func pressed(pad_x := 4.0, pad_y := 4.0) -> StyleBoxTexture:
	return _bevel(SILVER, Color.BLACK, Color.WHITE, SHADOW, LIGHT, pad_x, pad_y)


static func sunken(fill := Color.WHITE, pad_x := 4.0, pad_y := 4.0) -> StyleBoxTexture:
	return _bevel(fill, SHADOW, Color.WHITE, Color.BLACK, LIGHT, pad_x, pad_y)


static func title_gradient() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, NAVY)
	g.set_color(1, TITLE_BLUE)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 4
	return tex


static func build() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft Sans Serif", "Tahoma", "Arial"])
	t.default_font = font
	t.default_font_size = 14

	t.set_stylebox("panel", "PanelContainer", raised())
	t.set_stylebox("panel", "Panel", raised())
	t.set_stylebox("panel", "PopupMenu", raised(3, 3))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	t.set_color("font_color", "Label", Color.BLACK)

	var highlight := StyleBoxFlat.new()
	highlight.bg_color = NAVY
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = SHADOW
	focus.set_border_width_all(1)
	focus.set_expand_margin_all(-4)

	for type in ["Button", "OptionButton"]:
		for state in ["normal", "hover", "disabled"]:
			t.set_stylebox(state, type, raised(8, 5))
		t.set_stylebox("pressed", type, pressed(8, 5))
		t.set_stylebox("hover_pressed", type, pressed(8, 5))
		t.set_stylebox("focus", type, focus)
	for type in ["Button", "OptionButton", "CheckBox"]:
		for c in ["font_color", "font_hover_color", "font_pressed_color",
				"font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, type, Color.BLACK)
		t.set_color("font_disabled_color", type, SHADOW)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	t.set_icon("arrow", "OptionButton", _arrow(false))
	for icon in ["checked", "unchecked"]:
		t.set_icon(icon, "CheckBox", _check(icon == "checked"))

	t.set_stylebox("normal", "LineEdit", sunken(Color.WHITE, 6, 4))
	t.set_stylebox("read_only", "LineEdit", sunken(SILVER, 6, 4))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", Color.BLACK)
	t.set_color("font_placeholder_color", "LineEdit", Color8(96, 96, 96))
	t.set_color("caret_color", "LineEdit", Color.BLACK)
	t.set_color("selection_color", "LineEdit", NAVY)
	t.set_color("font_selected_color", "LineEdit", Color.WHITE)

	t.set_stylebox("panel", "ItemList", sunken(Color.WHITE, 3, 3))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("hovered", "ItemList", StyleBoxEmpty.new())
	for state in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		t.set_stylebox(state, "ItemList", highlight)
	for state in ["cursor", "cursor_unfocused"]:
		t.set_stylebox(state, "ItemList", StyleBoxEmpty.new())
	t.set_color("font_color", "ItemList", Color.BLACK)
	t.set_color("font_hovered_color", "ItemList", Color.BLACK)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_color("font_hovered_selected_color", "ItemList", Color.WHITE)
	t.set_color("guide_color", "ItemList", Color.TRANSPARENT)

	t.set_stylebox("hover", "PopupMenu", highlight)
	t.set_color("font_color", "PopupMenu", Color.BLACK)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)

	var track := StyleBoxFlat.new()
	track.bg_color = LIGHT
	track.content_margin_left = 8
	track.content_margin_right = 8
	t.set_stylebox("scroll", "VScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", raised(8, 8))

	t.set_stylebox("slider", "HSlider", sunken(Color.BLACK, 2, 2))
	t.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	t.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(icon, "HSlider", _knob())
	t.set_icon("updown", "SpinBox", _arrow(true))
	return t


static func _arrow(both: bool) -> ImageTexture:
	var h := 16 if both else 8
	var img := Image.create_empty(12, h, false, Image.FORMAT_RGBA8)
	for r in 4:
		for x in range(2 + r, 9 - r):
			img.set_pixel(x, (11 if both else 2) + r, Color.BLACK)
			if both:
				img.set_pixel(x, 4 - r, Color.BLACK)
	return ImageTexture.create_from_image(img)


static func _knob() -> ImageTexture:
	var img := Image.create_empty(11, 21, false, Image.FORMAT_RGBA8)
	img.fill(SILVER)
	for y in 21:
		img.set_pixel(0, y, Color.WHITE)
		img.set_pixel(9, y, SHADOW)
		img.set_pixel(10, y, Color.BLACK)
	for x in 11:
		img.set_pixel(x, 0, Color.WHITE)
		img.set_pixel(x, 19, SHADOW)
		img.set_pixel(x, 20, Color.BLACK)
	return ImageTexture.create_from_image(img)


static func _check(on: bool) -> ImageTexture:
	var img := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	for i in 13:
		img.set_pixel(i, 12, LIGHT)
		img.set_pixel(12, i, LIGHT)
		img.set_pixel(i, 0, SHADOW)
		img.set_pixel(0, i, SHADOW)
	for i in range(1, 12):
		img.set_pixel(i, 1, Color.BLACK)
		img.set_pixel(1, i, Color.BLACK)
	if on:
		for i in 7:
			var y := 5 + i if i < 3 else 9 - i
			for k in 3:
				img.set_pixel(3 + i, y + k, Color.BLACK)
	return ImageTexture.create_from_image(img)
