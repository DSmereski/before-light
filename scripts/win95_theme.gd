class_name Win95Theme
## Builds the After Dark-era Windows 95 look for the app shell window:
## silver beveled panels, inset white fields, raised buttons, navy title bar.
## Reuses Desktop95's palette so the frame matches the painted reference desktop.

static func build() -> Theme:
	var t := Theme.new()
	var silver := Color8(192, 192, 192)
	var face := StyleBoxFlat.new()
	face.bg_color = silver
	face.border_width_left = 1
	face.border_width_top = 1
	face.border_width_right = 1
	face.border_width_bottom = 1
	face.border_color = Color8(255, 255, 255)   # light edge (outer bevel highlight)
	t.set_stylebox("panel", "Panel", face)
	t.set_stylebox("panel", "AppShell", face)

	var field := StyleBoxFlat.new()
	field.bg_color = Color.WHITE
	field.border_width_left = 1
	field.border_width_top = 1
	field.border_width_right = 1
	field.border_width_bottom = 1
	field.border_color = Color8(128, 128, 128)  # inset shadow edge
	field.content_margin_left = 6
	field.content_margin_right = 6
	field.content_margin_top = 3
	field.content_margin_bottom = 3
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "TextEdit", field)

	for sname in ["normal", "hover", "pressed", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = silver
		if sname == "pressed":
			b.bg_color = Color8(192, 192, 192)
			b.border_width_left = 1
			b.border_width_top = 1
			b.border_color = Color8(128, 128, 128)
			b.border_width_right = 1
			b.border_width_bottom = 1
		else:
			b.border_width_left = 1
			b.border_width_top = 1
			b.border_color = Color8(255, 255, 255)
			b.border_width_right = 1
			b.border_width_bottom = 1
			b.corner_radius_top_left = 0
		b.content_margin_left = 10
		b.content_margin_right = 10
		b.content_margin_top = 4
		b.content_margin_bottom = 4
		t.set_stylebox(sname, "Button", b)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color8(0, 0, 128)
	for side in ["border_width_left", "border_width_top", "border_width_right", "border_width_bottom"]:
		focus.set(side, 1)
	t.set_stylebox("focus", "Button", focus)

	var item := StyleBoxFlat.new()
	item.bg_color = Color.WHITE
	item.border_width_left = 1
	item.border_width_top = 1
	item.border_width_right = 1
	item.border_width_bottom = 1
	item.border_color = Color8(128, 128, 128)
	t.set_stylebox("normal", "ItemList", item)
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color8(0, 0, 128)
	t.set_stylebox("selected", "ItemList", sel)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color8(16, 132, 208)  # TITLE_BLUE from Desktop95
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	t.set_stylebox("panel", "TitleBar", sb)

	t.default_font_size = 13
	t.set_color("font_color", "Label", Color.BLACK)
	t.set_color("font_pressed_color", "Button", Color.BLACK)
	t.set_color("font_hover_color", "Button", Color.BLACK)
	t.set_color("font_color", "LineEdit", Color.BLACK)
	t.set_color("font_color", "ItemList", Color.BLACK)
	t.set_color("selected_font_color", "ItemList", Color.WHITE)
	return t
